#!/bin/bash
# Removes everything installed by x-road_rest_service_deploy.sh (and by the HTTPS/mTLS guide):
#   systemd unit, database and database user, log file, Nginx site and TLS files of this service,
#   virtual environment and the cloned repository.
# Run it from the X-Road_REST_service_example directory: ./remove.sh
#
# System packages are kept by default, because other software on the host may use them.
# Set REMOVE_PACKAGES="true" to also remove the packages installed only for this service (see below).
REMOVE_PACKAGES="${REMOVE_PACKAGES:-false}"

PROJECT_DIR="X-Road_REST_service_example"
SERVICE_NAME="x-road_rest_service_example"
CONFIG_FILE="config.ini"
PYTHON_VERSION="3.12"   # must match PYTHON_VERSION of x-road_rest_service_deploy.sh

# Files created by the HTTPS/mTLS guide (docs/https_nginx_reverse_proxy.md) and generate_certs.sh
NGINX_SITE="rest_service"
TLS_KEY_FILE="/etc/ssl/private/nginx-selfsigned.key"
TLS_CERT_FILE="/etc/ssl/certs/nginx-selfsigned.crt"
XROAD_SS_CERT_FILE="/etc/ssl/certs/xroad-ss.crt"

# Read a value from config.ini: exact key match inside the given section, inline "# comment" removed
function get_config_value() {
    awk -v section="$1" -v key="$2" '
        /^[[:space:]]*\[/ { in_section = ($0 ~ "^[[:space:]]*\\[" section "\\]") ; next }
        in_section {
            line = $0; sub(/[[:space:]]+#.*$/, "", line)
            split(line, kv, "="); k = kv[1]; gsub(/[[:space:]]/, "", k)
            if (k == key) { v = substr(line, index(line, "=") + 1); gsub(/^[[:space:]]+|[[:space:]]+$/, "", v); print v; exit }
        }' "$CONFIG_FILE"
}

# Ensure the script is run from inside the project directory
if [ "$(basename "$PWD")" != "$PROJECT_DIR" ] || [ ! -f "$CONFIG_FILE" ]; then
    echo "Please run this script from the $PROJECT_DIR directory (with $CONFIG_FILE)."
    exit 1
fi

# Read everything needed from config.ini before the repository is deleted
DB_NAME=$(get_config_value "database" "name")
DB_USER=$(get_config_value "database" "username")
LOG_FILE=$(get_config_value "logging" "filename")

# Stop and remove the systemd service
echo "Stopping and removing the systemd service..."
sudo systemctl disable --now "$SERVICE_NAME" 2>/dev/null || true
sudo rm -f "/etc/systemd/system/$SERVICE_NAME.service"
sudo systemctl daemon-reload
sudo systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true

# Delete the database and user (the deployment script creates them on the local MariaDB server)
if command -v mysql > /dev/null 2>&1 && [ -n "$DB_NAME" ] && [ -n "$DB_USER" ]; then
    echo "Deleting the database $DB_NAME and user $DB_USER..."
    sudo mysql -e "DROP DATABASE IF EXISTS \`$DB_NAME\`;"
    sudo mysql -e "DROP USER IF EXISTS '$DB_USER'@'%';"
    sudo mysql -e "FLUSH PRIVILEGES;"
else
    echo "MariaDB client or database settings not found, skipping database removal."
fi

# Remove the log file
if [ -n "$LOG_FILE" ] && [ -f "$LOG_FILE" ]; then
    sudo rm -f "$LOG_FILE"
    echo "Log file $LOG_FILE removed."
fi

# Remove the Nginx site and the TLS files of this service (only if they exist)
if [ -e "/etc/nginx/sites-enabled/$NGINX_SITE" ] || [ -e "/etc/nginx/sites-available/$NGINX_SITE" ]; then
    echo "Removing the Nginx site $NGINX_SITE..."
    sudo rm -f "/etc/nginx/sites-enabled/$NGINX_SITE" "/etc/nginx/sites-available/$NGINX_SITE"
    if systemctl is-active --quiet nginx; then
        sudo nginx -t && sudo systemctl reload nginx
    fi
fi
for FILE in "$TLS_KEY_FILE" "$TLS_CERT_FILE" "$XROAD_SS_CERT_FILE"; do
    if sudo test -f "$FILE"; then
        sudo rm -f "$FILE"
        echo "Removed $FILE"
    fi
done

# Delete the cloned repository (including the virtual environment and migrations)
echo "Removing the project directory..."
cd ..
rm -rf "$PROJECT_DIR"

# Optionally remove the packages installed only for this service
if [ "$REMOVE_PACKAGES" = "true" ]; then
    echo "Removing packages installed for this service..."
    sudo apt-get purge -y mariadb-server libmariadb-dev nginx
    # MariaDB repository added by mariadb_repo_setup
    sudo rm -f /etc/apt/sources.list.d/mariadb.list /etc/apt/keyrings/mariadb-keyring-*.pgp
    # Python from the deadsnakes PPA - only where it is not the system Python (e.g. Ubuntu 22.04)
    if [ "$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null)" != "$PYTHON_VERSION" ]; then
        sudo apt-get purge -y "python$PYTHON_VERSION" "python$PYTHON_VERSION-venv" "python$PYTHON_VERSION-dev"
        sudo add-apt-repository -y --remove ppa:deadsnakes/ppa 2>/dev/null || true
    fi
    sudo apt-get autoremove -y
    sudo apt-get update
fi

echo "Removal complete!"
