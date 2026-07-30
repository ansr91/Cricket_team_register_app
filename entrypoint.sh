#!/bin/sh
# Runs inside the nginx container at startup.
# Generates /etc/nginx/.htpasswd from ADMIN_USER / ADMIN_PASSWORD env vars.
set -e

if [ -n "${ADMIN_USER}" ] && [ -n "${ADMIN_PASSWORD}" ]; then
    htpasswd -cb /etc/nginx/.htpasswd "${ADMIN_USER}" "${ADMIN_PASSWORD}"
    echo "[entrypoint] Admin user '${ADMIN_USER}' configured."
else
    echo "[entrypoint] WARNING: ADMIN_USER/ADMIN_PASSWORD not set – disabling admin auth."
    # Comment out the auth lines so nginx still starts without a missing htpasswd file
    sed -i 's/auth_basic[^;]*;/# &/' /etc/nginx/conf.d/default.conf
fi

exec nginx -g "daemon off;"
