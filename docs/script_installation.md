## Service Installation Using the Automatic Deployment Script

To automate the installation and setup of the web service, a script named `x-road_rest_service_deploy.sh` has been created.

**This script:**

1. Installs the required system dependencies for the web service, including the Python version set in `PYTHON_VERSION` (from the deadsnakes PPA if Ubuntu does not provide it, e.g. on Ubuntu 22.04).
2. Clones the repository (skipped if the project directory already exists, so the script can be re-run).
3. Creates and activates a virtual environment with the required Python version (recreated if it was made with another version).
4. Installs Python dependencies.
5. Installs the MariaDB database server.
6. Configures the database.
7. Creates the database schema using Alembic (the initial migration is generated only once).
8. Optionally fills the empty database with fake test records using `populate_fake_data.py` (disabled by default, see `POPULATE_FAKE_DATA` below).
9. Creates a systemd service unit file to run the web service.

**To install the web service using the script:**

1. Download the script:

```bash
wget https://raw.githubusercontent.com/e-governance-academy/X-Road_REST_service_example/refs/heads/main/x-road_rest_service_deploy.sh
```

2. Edit the `x-road_rest_service_deploy.sh` script by replacing the values of `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `DB_HOST`, and `DB_PORT` with your actual data, where:

- [DB_NAME] – name of the database;
- [DB_USER] – database user login;
- [DB_PASSWORD] – password for the specified user;
- [DB_HOST] – IP address of the host where the database is located;
- [DB_PORT] – port used to connect to the database.

The script will automatically create and configure the database using the provided parameters.

`PYTHON_VERSION` (default `3.12`) defines the Python version of the virtual environment. The system default `python3` is not changed.

`POPULATE_FAKE_DATA` (default `"false"`) — set to `"true"` to fill the empty database with `FAKE_DATA_COUNT` (default `1000`) fake test records after the database schema is created. See [Populating the Database with Test Records](../README.md#populating-the-database-with-test-records).

3. Make the script executable:

```bash
chmod +x x-road_rest_service_deploy.sh
```

4. Run the script:

```bash
./x-road_rest_service_deploy.sh
```

After the script finishes execution, the service will be automatically started and added to system startup.

The service will be configured automatically. For more details about configuration files, see the [configuration guide](./configuration.md).

---

Materials created with support from the EU Technical Assistance Project "Bangladesh e-governance (BGD)".
