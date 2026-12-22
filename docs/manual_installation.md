# Manual Service Installation

It is also possible to install the web service manually without using an installation script.  
To get started, you need a clean Ubuntu system — all required packages and repositories will be installed during the setup process.

**To manually install this web service, follow the steps below:**

### 1. Install the required packages:

```bash
sudo apt-get update
sudo apt-get install -y curl libmariadb-dev gcc git
```

Install Python 3.12 (on Ubuntu 22.04 it is not provided by Ubuntu, so the deadsnakes PPA is added first):

```bash
if ! apt-cache show python3.12-venv > /dev/null 2>&1; then
    sudo apt-get install -y software-properties-common
    sudo add-apt-repository -y ppa:deadsnakes/ppa
    sudo apt-get update
fi
sudo apt-get install -y python3.12 python3.12-venv python3.12-dev
```

**Important:** The service requires Python 3.12. On Ubuntu 22.04, Python 3.12 is installed alongside the system Python 3.10, which stays the default `python3` (e.g. for the X-Road Security Server).

### 2. Add the MariaDB repository:

```bash
curl -LsS https://r.mariadb.com/downloads/mariadb_repo_setup | sudo bash
```

### 3. Install the MariaDB database server:

```bash
sudo apt-get update
sudo apt-get install -y mariadb-server
```

### 4. Start MariaDB and enable it to start on boot:

```bash
sudo systemctl start mariadb
sudo systemctl enable mariadb
```

### 5. Verify that MariaDB is running:

```bash
sudo systemctl status mariadb
```

**Note:** If the database is running, proceed to the next steps.  
Otherwise, review previous steps for any errors.

### 6. Create the database and user:

6.1. Log into the MariaDB console:

```bash
sudo mysql
```

6.2. Create the database:
```sql
CREATE DATABASE IF NOT EXISTS your_db_name CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```
Where `your_db_name` is your desired database name.

6.3. Create the user:
```sql
CREATE USER IF NOT EXISTS 'your_db_user'@'%' IDENTIFIED BY 'your_db_password';
```
Where:
- `your_db_user` is the database username;
- `your_db_password` is the password for that user.

6.4. Grant the user full privileges on the database, replacing `your_db_name` and `your_db_user` accordingly:
```sql
GRANT ALL PRIVILEGES ON your_db_name.* TO 'your_db_user'@'%';
```

6.5. Apply the privileges:
```sql
FLUSH PRIVILEGES;
```

The database and user have been successfully created.

6.6. Exit the MariaDB console:

```bash
exit
```

### 7. Clone the repository:

```bash
git clone https://github.com/e-governance-academy/X-Road_REST_service_example.git
```

### 8. Navigate to the project directory:

```bash
cd X-Road_REST_service_example
```

### 9. Create a virtual environment:

```bash
python3.12 -m venv venv
```

### 10. Activate the virtual environment:

```bash
source venv/bin/activate
```

### 11. Install dependencies:

```bash
pip install --upgrade pip
pip install -r requirements.txt
```

### 12. Configure the web service according to the [configuration guide](/docs/configuration.md)

### 13. Create the database structure:

13.1. Create the initial migration (only once — skip this step if `migrations/versions/` already contains a migration `.py` file, otherwise an empty extra migration is created):

```bash
alembic revision --autogenerate -m "Init migration"
```

13.2. Apply the migrations to create the database schema:

```bash
alembic upgrade head
```

13.3. (Optional) Fill the empty database with fake test records (1000 by default, see [Populating the Database with Test Records](../README.md#populating-the-database-with-test-records)):

```bash
python populate_fake_data.py
```

### 14. Create a `systemd` unit file to run the web service:

**Note:** Before executing the command, ensure you're in the `X-Road_REST_service_example` directory by running `pwd`.

Create the unit file:

```bash
sudo bash -c "cat > /etc/systemd/system/x-road_rest_service_example.service" << EOL
[Unit]
Description=X-Road_REST_service_example
After=network.target

[Service]
User=$USER
WorkingDirectory=$PWD
ExecStart=$PWD/venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOL
```

### 15. Reload the systemd configuration:

```bash
sudo systemctl daemon-reload
```

### 16. Start the service and enable it to start on boot:

```bash
sudo systemctl start x-road_rest_service_example
sudo systemctl enable x-road_rest_service_example
```

---

Materials created with support from the EU Technical Assistance Project "Bangladesh e-governance (BGD)".