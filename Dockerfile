# ── Cricket Registration – Flask Backend ──────────────────────────────────────
FROM python:3.11-slim

WORKDIR /app

# Install only what the app needs
RUN pip install --no-cache-dir flask gunicorn

# Copy application code
COPY server.py .

# Create data directory (will be overridden by PVC in Kubernetes)
RUN mkdir -p data

EXPOSE 5000

# Single worker keeps the JSON file safe from concurrent writes
CMD ["gunicorn", "-w", "1", "-b", "0.0.0.0:5000", "--timeout", "60", "--access-logfile", "-", "server:app"]
