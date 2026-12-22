# Synchronous REST Service Compatible with the "X-Road" System

The REST service described in this manual is developed in Python using the FastAPI framework and is compatible with the "X-Road" system.

FastAPI is a modern, fast (high-performance) web framework for building APIs with Python 3.10+, based on standard asynchronous calls.

This service is designed to retrieve information about data objects (users) from a database (registry) and manage their status, including handling requests to search, retrieve, create, update, and delete objects.

To demonstrate integration with the "X-Road" system, a [web client](https://github.com/e-governance-academy/X-Road_REST_client_example/) was developed to work with this web service.

## Software Requirements
| Software       | Version   | Note                                                                                                                                                                                                               |
|:---------------|:---------:|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Ubuntu Server  | 24.04     | Recommended virtual machine characteristics:<br/> CPU: 1 <br/> RAM: 512 MB <br/>On Ubuntu 22.04 the script installs Python 3.12 from the deadsnakes PPA alongside the system Python 3.10                                                                                                                                       |
| Python         | **3.12**  | Installed automatically via script (version set by `PYTHON_VERSION` in the script).<br/>You can also install it manually by selecting the appropriate installation type.<br/>**Important!** If Python version is below 3.10, the service will not work.           |
| MariaDB        | 10.5+     | Installed automatically via script.<br/>Can also be installed manually by selecting the appropriate installation type.                                                                                             |
| Git            |           | Required for cloning the repository                                                                                                                                                                                |

## Dependencies

The software dependencies of the web service are listed in the `requirements.txt` file.

## Project Structure

The project has the following structure:

```
X-Road_REST_service_example/
├── main.py                # Application entry point
├── config.ini             # Project configuration
├── alembic.ini            # DB migrations configuration
├── utils/
│   ├── validations.py     # Field validation
│   ├── update_person.py   # Update DB record
│   ├── get_person.py      # Search DB record by criteria
│   ├── get_all_persons.py # Retrieve all DB records
│   ├── delete_person.py   # Delete DB record
│   ├── create_person.py   # Create DB record
│   └── config_utils.py    # Read configuration file
├── models/
│   └── person.py          # Data models
├── migrations/
│   └── env.py             # Alembic model connection
├── docs/                  # Deployment documentation
├── requirements.txt       # Web service dependencies
├── README.md              # Documentation
├── LICENSE                # License (MIT)
├── x-road_rest_service_deploy.sh              # Installation automation script
├── generate_certs.sh      # TLS key and certificate generation for Nginx (HTTPS/mTLS)
├── populate_fake_data.py  # Fills the empty database with fake test records
├── remove.sh              # Script to remove the service and clean the system
```

## Service Installation

The service can be installed using an automatic installation script or manually. It can also run in Docker.

- [Automatic installation script](./docs/script_installation.md)
- [Manual installation](./docs/manual_installation.md)
- [Service configuration](./docs/configuration.md)
- [Deploying the web service with Docker](./docs/docker_installation.md)

## Populating the Database with Test Records

For convenient testing of the developed web service, the database should be populated with test records.  
The `populate_fake_data.py` script fills the **empty** `person` table with fake records (1000 by default): typical English first names, surnames and patronyms (the patronym is omitted in about 20% of records, as it is optional), gender, a date of birth between 1940 and 2008 and a unique `personId` made of the date of birth `YYYYMMDD` (8 digits) followed by 5 random digits (e.g. `1985071942137`).

- The script uses the database settings of the service (`config.ini`, or environment variables if `USE_ENV_CONFIG=true`).
- Every generated record is validated with the same data model as the service uses for `POST /person`, so the test data always follows the service validation rules.
- If the table already contains records, the script does not add anything.

**Automatic run during deployment:** set `POPULATE_FAKE_DATA="true"` (and optionally `FAKE_DATA_COUNT`) at the beginning of `x-road_rest_service_deploy.sh`. By default this option is disabled.

**Manual run** (from the project directory):

```bash
source venv/bin/activate
python populate_fake_data.py                    # 1000 records
python populate_fake_data.py --count 200 --seed 42   # 200 records, reproducible data
```

## Service Administration

### Starting the Web Service

To start the web service, run the following command:

```bash
sudo systemctl start x-road_rest_service_example
```

### Accessing API Documentation

Once the web service is running, you can access the automatically generated **API documentation** at:

- Swagger UI: http://[server-address]:8000/docs  
- ReDoc: http://[server-address]:8000/redoc

### Checking Service Status

```bash
sudo systemctl status x-road_rest_service_example
```

### Stopping the Web Service

```bash
sudo systemctl stop x-road_rest_service_example
```

### Removing the Web Service

To remove the web service and all related components, use the `remove.sh` script.  
Run it from the project directory. It stops and deletes the web service (systemd unit), drops the database and its user, deletes the log file, the Nginx site and TLS files created by the [HTTPS guide](./docs/https_nginx_reverse_proxy.md) (if present), and the project directory with the virtual environment. System packages are kept unless the script is run as `REMOVE_PACKAGES=true ./remove.sh` (removes MariaDB, `libmariadb-dev`, Nginx, the MariaDB repository and, where Python 3.12 is not the system Python, Python 3.12 and the deadsnakes PPA).

To execute the script:

1. Make the file executable:

```bash
chmod +x remove.sh
```

2. Run the script:

```bash
./remove.sh
```

You can also manually remove the service according to the relevant [instructions](/docs/delete.md).

### Viewing the Event Log

By default, the service event log is saved in the file `/tmp/x-road_rest_service_example.log`.

Logging parameters are configured in the `config.ini` file. More details are available in the [configuration guide](/docs/configuration.md).

To view the service event log:

```bash
journalctl -u x-road_rest_service_example -f
```

### HTTPS Configuration

Instructions for setting up HTTPS using a reverse proxy are provided [here](./docs/https_nginx_reverse_proxy.md).

The private key and self-signed certificate of the web service (information system) are generated with:

```bash
sudo ./generate_certs.sh
```

They are written to `/etc/ssl/private/nginx-selfsigned.key` and `/etc/ssl/certs/nginx-selfsigned.crt`, as used by the Nginx configuration. The default key type is ECDSA P-256; ECDSA P-384 and RSA 4096 alternatives are commented out in the script.

**Mutual TLS (mTLS):** the Nginx configuration contains commented-out lines (`return 444;`, `ssl_client_certificate`, `ssl_verify_client on;`). After uncommenting them and saving the X-Road Security Server TLS certificate as `/etc/ssl/certs/xroad-ss.crt`, Nginx accepts only requests from the Security Server. See [Enabling Mutual TLS](./docs/https_nginx_reverse_proxy.md#enabling-mutual-tls-mtls-with-the-x-road-security-server).

**ECDSA certificate:** by default the Security Server supports only RSA cipher suites towards information systems. To use an ECDSA certificate, add the ECDSA cipher suites to `/etc/xroad/conf.d/local.ini` on the Security Server as described [here](./docs/https_nginx_reverse_proxy.md#ecdsa-certificate-and-the-x-road-security-server).

## Using the Service

The web service provides 5 methods to manage records of fictional users (Person) in the database:

- [Create a new record](./docs/using.md#person-post)
- [Retrieve all records from the DB](./docs/using.md#person-get-all)
- [Update a record by unique identifier (personId)](/docs/using.md#person-update)
- [Retrieve a record by search criteria](./docs/using.md#person-get-by-parameter)
- [Delete a record by unique identifier (personId)](./docs/using.md#person-delete)

Each person is identified by `personId`: exactly 13 digits 0-9 (e.g. `1234567890123`). The service validates all request fields itself (HTTP 422 on invalid data), regardless of the validation done by a client — data must be validated on every side: the client front-end, the client back-end and the service.

**Upgrading an existing installation:** the `rnokpp`, `passportNumber` and `unzr` fields were replaced by `personId`. The old `person` table and the old migration in `migrations/versions/` are not converted automatically; for this demonstration service, drop the table (`DROP TABLE person; DROP TABLE alembic_version;`), delete the files in `migrations/versions/` (except `.gitignore`) and run `alembic revision --autogenerate -m "Init migration"` and `alembic upgrade head` again.

After installing the service, the database is empty.  
To demonstrate its capabilities, the first step is to create records in the DB. You can do this using the [web client](https://github.com/e-governance-academy/X-Road_REST_client_example/), the [Person Post method](./docs/using.md#person-post), or the [test data population script](./README.md#populating-the-database-with-test-records).

## Contribution

If you want to contribute to the project, please fork the repository and submit a Pull Request.

## License

This project is licensed under the MIT License, see [LICENSE](./LICENSE).

##

Materials created with support from the EU Technical Assistance Project "Bangladesh e-governance (BGD)".
