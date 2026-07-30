"""
Cricket Registration - Flask Backend
Runs alongside nginx on SUSE Linux.
Data is persisted to data/registrations.json on disk.

Start:  python3 server.py
        (or use gunicorn for production: gunicorn -w 1 -b 127.0.0.1:5000 server:app)
"""

import json
import os
from pathlib import Path
from flask import Flask, request, jsonify, send_from_directory

app = Flask(__name__)

# ── Storage ──────────────────────────────────────────────────────────────────
BASE_DIR  = Path(__file__).parent
DATA_DIR  = BASE_DIR / "data"
DATA_FILE = DATA_DIR / "registrations.json"


def load_data() -> list:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    if DATA_FILE.exists():
        with open(DATA_FILE, "r", encoding="utf-8") as f:
            return json.load(f)
    return []


def save_data(data: list) -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    tmp = DATA_FILE.with_suffix(".tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    tmp.replace(DATA_FILE)          # atomic write – avoids corrupt file on crash


# ── API routes ────────────────────────────────────────────────────────────────

@app.route("/api/registrations", methods=["GET"])
def get_registrations():
    return jsonify(load_data())


@app.route("/api/registrations", methods=["POST"])
def add_registration():
    team = request.get_json(silent=True)
    if not team or not isinstance(team, dict):
        return jsonify({"error": "Invalid JSON body"}), 400

    required = {"teamName", "captain", "players"}
    if not required.issubset(team.keys()):
        return jsonify({"error": f"Missing fields: {required - team.keys()}"}), 400

    if not isinstance(team["players"], list) or len(team["players"]) != 6:
        return jsonify({"error": "Exactly 6 players required"}), 400

    data = load_data()

    # Server-side duplicate check
    if any(s.get("teamName", "").strip().lower() == team["teamName"].strip().lower()
           for s in data):
        return jsonify({"error": f"Team '{team['teamName']}' already registered"}), 409

    # Server-side gender composition check
    males   = sum(1 for p in team["players"] if p.get("gender") == "Male")
    females = sum(1 for p in team["players"] if p.get("gender") == "Female")
    if males != 5 or females != 1:
        return jsonify({
            "error": f"Invalid composition: {males} Male, {females} Female. Need 5M + 1F."
        }), 422

    data.append(team)
    save_data(data)
    return jsonify({"success": True, "total": len(data)}), 201


@app.route("/api/registrations/<int:idx>", methods=["DELETE"])
def delete_registration(idx: int):
    data = load_data()
    if idx < 0 or idx >= len(data):
        return jsonify({"error": "Index out of range"}), 404
    data.pop(idx)
    save_data(data)
    return jsonify({"success": True, "remaining": len(data)})


# ── Serve the static HTML (optional – nginx normally handles this) ─────────
@app.route("/", defaults={"path": "index.html"})
@app.route("/<path:path>")
def serve_static(path):
    return send_from_directory(BASE_DIR, path)


# ── Entry point ───────────────────────────────────────────────────────────────
if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    # Bind only to localhost; nginx will reverse-proxy from port 80
    app.run(host="127.0.0.1", port=port, debug=False)
