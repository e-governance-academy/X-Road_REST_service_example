## Manual Service Removal

The steps below remove everything installed by the [installation script](./script_installation.md) and the [HTTPS guide](./https_nginx_reverse_proxy.md). They do the same as `remove.sh`.

**Run the commands from the `X-Road_REST_service_example` directory** (step 6 leaves it).

### 1. Note the database settings and the log file

```bash
grep -E '^(name|username|filename)' config.ini
```

### 2. Stop and remove the web service

```bash
sudo systemctl disable --now x-road_rest_service_example
sudo rm -f /etc/systemd/system/x-road_rest_service_example.service
sudo systemctl daemon-reload
sudo systemctl reset-failed x-road_rest_service_example
```

### 3. Delete the database and its user

```bash
sudo mysql -e "DROP DATABASE IF EXISTS your_db_name;"
sudo mysql -e "DROP USER IF EXISTS 'your_db_user'@'%';"
sudo mysql -e "FLUSH PRIVILEGES;"
```

Where `your_db_name` and `your_db_user` are the `name` and `username` values from step 1.

### 4. Delete the log file

```bash
sudo rm -f /tmp/x-road_rest_service_example.log
```

(or the `filename` value from step 1, if it was changed).

### 5. Delete the Nginx site and TLS files (only if HTTPS was configured)

```bash
sudo rm -f /etc/nginx/sites-enabled/rest_service /etc/nginx/sites-available/rest_service
sudo rm -f /etc/ssl/private/nginx-selfsigned.key /etc/ssl/certs/nginx-selfsigned.crt /etc/ssl/certs/xroad-ss.crt
sudo nginx -t && sudo systemctl reload nginx   # only if Nginx stays installed and running
```

### 6. Delete the project directory (repository and virtual environment)

```bash
cd ..
rm -rf X-Road_REST_service_example
```

### 7. Remove the packages (optional)

Only if no other software on the host uses them:

```bash
sudo apt-get purge -y mariadb-server libmariadb-dev nginx
sudo rm -f /etc/apt/sources.list.d/mariadb.list /etc/apt/keyrings/mariadb-keyring-*.pgp
```

On Ubuntu 22.04 (where Python 3.12 was installed from the deadsnakes PPA) also:

```bash
sudo apt-get purge -y python3.12 python3.12-venv python3.12-dev
sudo add-apt-repository -y --remove ppa:deadsnakes/ppa
```

Do **not** remove `python3.12` on Ubuntu 24.04 (it is the system Python there), and do not remove `python3`, `curl`, `git` or `gcc`, which the operating system or other software may need.

```bash
sudo apt-get autoremove -y
sudo apt-get update
```

**Note:** the output of the service printed to the console is kept in the systemd journal (`journalctl -u x-road_rest_service_example`) until the journal rotates it; it cannot be deleted for a single service.

---

Materials were prepared with the support of the international technical assistance project "Bangladesh e-governance (BGD)".
