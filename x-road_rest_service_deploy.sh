#!/bin/bash

# Configuration variables
REPO_URL="https://github.com/e-governance-academy/X-Road_REST_service_example.git"
PROJECT_DIR="X-Road_REST_service_example"
VENV_DIR="venv"
DB_USER="your_db_user"
DB_PASSWORD="your_db_password"
DB_NAME="your_db_name"
DB_HOST="localhost" # Using localhost for installing MariaDB on this server
DB_PORT="3306"      # Default port for MariaDB
SERVICE_NAME="x-road_rest_service_example"
APP_MODULE="main:app" # Specify the correct application module
PYTHON_VERSION="3.12" # Python version required by the service; on Ubuntu 22.04 it is installed from the deadsnakes PPA
                      # alongside the system Python 3.10 (which stays the default python3, e.g. for the X-Road Security Server)
PYTHON_BIN="python$PYTHON_VERSION"
POPULATE_FAKE_DATA="false" # Set to "true" to fill the empty database with fake test records after deployment
FAKE_DATA_COUNT="1000"     # Number of fake records created when POPULATE_FAKE_DATA="true"

# Install system dependencies
echo "Installing system dependencies..."
sudo apt-get update
sudo apt-get install -y curl libmariadb-dev gcc git

# Install the required Python version (from the deadsnakes PPA if Ubuntu does not provide it, e.g. Ubuntu 22.04)
echo "Installing Python $PYTHON_VERSION..."
if ! apt-cache show "$PYTHON_BIN-venv" > /dev/null 2>&1; then
    sudo apt-get install -y software-properties-common
    sudo add-apt-repository -y ppa:deadsnakes/ppa
    sudo apt-get update
fi
sudo apt-get install -y "$PYTHON_BIN" "$PYTHON_BIN-venv" "$PYTHON_BIN-dev"
if ! command -v "$PYTHON_BIN" > /dev/null 2>&1; then
    echo "ERROR: $PYTHON_BIN is not available, aborting."
    exit 1
fi

# Configure MariaDB repository
echo "Configuring MariaDB repository..."
curl -sS https://r.mariadb.com/downloads/mariadb_repo_setup | sudo bash

# Install MariaDB server
echo "Installing MariaDB server..."
sudo apt-get install -y mariadb-server

# Start and enable MariaDB service
echo "Starting and enabling MariaDB..."
sudo systemctl start mariadb
sudo systemctl enable mariadb

# Create database and user
echo "Creating database and user..."
sudo mysql -e "CREATE DATABASE IF NOT EXISTS $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
sudo mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_PASSWORD';"
sudo mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'%';"
sudo mysql -e "FLUSH PRIVILEGES;"

# Clone the repository
echo "Cloning the repository..."
if [ -d "$PROJECT_DIR" ]; then
    echo "Directory $PROJECT_DIR already exists, skipping clone."
else
    git clone $REPO_URL
fi
cd $PROJECT_DIR || exit 1

# Create and activate virtual environment
echo "Creating and activating virtual environment..."
# Recreate the virtual environment if it was created with another Python version
if [ -x "$VENV_DIR/bin/python" ] && [ "$($VENV_DIR/bin/python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" != "$PYTHON_VERSION" ]; then
    echo "Existing virtual environment uses another Python version, recreating..."
    rm -rf "$VENV_DIR"
fi
"$PYTHON_BIN" -m venv $VENV_DIR || exit 1
source $VENV_DIR/bin/activate   # For Windows: venv\Scripts\activate

# Install Python dependencies
echo "Installing Python dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Configure database connection
echo "Configuring database connection..."
sed -i "s/^sqlalchemy.url = .*/sqlalchemy.url = mariadb+mariadbconnector:\/\/$DB_USER:$DB_PASSWORD@$DB_HOST:$DB_PORT\/$DB_NAME/" alembic.ini
sed -i "s/^host = .*/host = $DB_HOST/" config.ini
sed -i "s/^port = .*/port = $DB_PORT/" config.ini
sed -i "s/^name = .*/name = $DB_NAME/" config.ini
sed -i "s/^username = .*/username = $DB_USER/" config.ini
sed -i "s/^password = .*/password = $DB_PASSWORD/" config.ini

# Create the database schema
echo "Creating database schema..."
# Generate the initial migration only once (re-running the script must not add empty migrations)
if ! ls migrations/versions/*.py > /dev/null 2>&1; then
    alembic revision --autogenerate -m "Init migration"
fi
alembic upgrade head

# Optionally fill the empty database with fake test records
if [ "$POPULATE_FAKE_DATA" = "true" ]; then
    echo "Populating the database with $FAKE_DATA_COUNT fake records..."
    "$VENV_DIR/bin/python" populate_fake_data.py --count "$FAKE_DATA_COUNT" || echo "WARNING: populating the database with fake records failed."
fi

# Create a systemd unit file
echo "Creating systemd unit file..."
sudo bash -c "cat > /etc/systemd/system/$SERVICE_NAME.service" << EOL
[Unit]
Description=X-Road_REST_service_example
After=network.target

[Service]
User=$USER
WorkingDirectory=$PWD
ExecStart=$PWD/$VENV_DIR/bin/uvicorn $APP_MODULE --host 0.0.0.0 --port 8000
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOL

# Reload systemd and start the service
echo "Reloading systemd and starting the service..."
sudo systemctl daemon-reload
sudo systemctl start $SERVICE_NAME
sudo systemctl enable $SERVICE_NAME

echo "Installation complete! The service has been started and enabled to launch on boot."