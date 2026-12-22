# HTTPS Configuration

This section describes how to configure Nginx as a reverse proxy to forward client requests to the REST service.

Nginx will act as an intermediary between the client and the service. To secure the traffic, a self-signed SSL certificate will be used.

## General Prerequisites

Before configuring Nginx, ensure that the following components are installed on the server hosting the web service:

| Software | Version   | Notes                             |
|:---------|:---------:|------------------------------------|
| Nginx    | **1.18+** |                                    |
| OpenSSL  |           | For generating SSL certificates    |

## Installing Nginx

1. Update the package list:
   ```bash
   sudo apt update
   ```

2. Install Nginx:
   ```bash
   sudo apt install nginx
   ```

## Configuring Nginx as a Reverse Proxy

1. Navigate to the configuration directory:
   ```bash
   cd /etc/nginx/sites-available
   ```

2. Create a new configuration file for the REST service, e.g., `rest_service`:
   ```bash
   sudo nano /etc/nginx/sites-available/rest_service
   ```

3. Add the following reverse proxy configuration:
   ```nginx
   server {
       listen 80;
       server_name _;

       # mTLS: uncomment to close plain-HTTP connections without a response
       # (otherwise port 80 bypasses the certificate check)
       #return 444;

       location / {
           proxy_pass http://127.0.0.1:8000;
           proxy_set_header Host $host;
           proxy_set_header X-Real-IP $remote_addr;
           proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
           proxy_set_header X-Forwarded-Proto $scheme;
       }
   }

   server {
       listen 443 ssl;
       server_name _;

       ssl_certificate /etc/ssl/certs/nginx-selfsigned.crt;
       ssl_certificate_key /etc/ssl/private/nginx-selfsigned.key;

       # mTLS: uncomment both lines and put the Security Server TLS certificate (PEM) in this file
       #ssl_client_certificate /etc/ssl/certs/xroad-ss.crt;
       #ssl_verify_client on;

       location / {
           proxy_pass http://127.0.0.1:8000;
           proxy_set_header Host $host;
           proxy_set_header X-Real-IP $remote_addr;
           proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
           proxy_set_header X-Forwarded-Proto $scheme;
       }
   }
   ```

4. Create a symbolic link to the configuration in the `sites-enabled` directory:
   ```bash
   sudo ln -s /etc/nginx/sites-available/rest_service /etc/nginx/sites-enabled/
   ```

5. Ensure the symbolic link was created correctly:
   ```bash
   ls -l /etc/nginx/sites-enabled/
   ```

6. Remove the default symbolic link from `/etc/nginx/sites-enabled`:
   ```bash
   sudo rm /etc/nginx/sites-enabled/default
   ```

## Generating a Self-Signed SSL Certificate

Generate an SSL certificate and private key using the following command:
The certificate and key can be generated with the `generate_certs.sh` script from the project directory (non-interactive, ECDSA P-256 by default, same file paths as in the configuration above; P-384 and RSA 4096 alternatives are commented out in the script):

```bash
sudo ./generate_certs.sh    # optional: sudo CERT_CN=<host-name-or-ip> CERT_IP=<ip> CERT_DAYS=<days> ./generate_certs.sh
```

Alternatively, generate an SSL certificate and private key manually using the following command:
```bash
sudo openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -keyout /etc/ssl/private/nginx-selfsigned.key -out /etc/ssl/certs/nginx-selfsigned.crt -days 3650 -nodes
# ECDSA P-384:
#sudo openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-384 -keyout /etc/ssl/private/nginx-selfsigned.key -out /etc/ssl/certs/nginx-selfsigned.crt -days 3650 -nodes
# RSA 4096 (works with the Security Server default cipher suites, no local.ini change needed):
#sudo openssl req -x509 -newkey rsa:4096 -keyout /etc/ssl/private/nginx-selfsigned.key -out /etc/ssl/certs/nginx-selfsigned.crt -days 3650 -nodes
```

During generation, you will be prompted to enter some information (e.g., country, organization, domain). For testing purposes, you can use arbitrary values.

## Enabling Mutual TLS (mTLS) with the X-Road Security Server

With mTLS enabled, Nginx accepts HTTPS requests only from the X-Road Security Server and rejects requests without its certificate (HTTP 400).

1. Export the Security Server internal TLS certificate (subsystem → **Internal servers** → **Security Server certificate**, downloaded as `certs.tar.gz`), extract `cert.pem` and copy it:
   ```bash
   sudo cp cert.pem /etc/ssl/certs/xroad-ss.crt
   ```
2. Upload `/etc/ssl/certs/nginx-selfsigned.crt` to the Security Server (subsystem → **Internal servers** → **Information System TLS certificate**) and use `https://<service-host>/...` as the service URL.
3. Uncomment `return 444;`, `ssl_client_certificate` and `ssl_verify_client on;` in `/etc/nginx/sites-available/rest_service`.
4. The web service itself listens on `0.0.0.0:8000` by default, which bypasses Nginx. Change `--host 0.0.0.0` to `--host 127.0.0.1` in `/etc/systemd/system/x-road_rest_service_example.service` (then `sudo systemctl daemon-reload && sudo systemctl restart x-road_rest_service_example`), or block port 8000 in the firewall.

### ECDSA Certificate and the X-Road Security Server

By default, the Security Server connects to information systems with TLS 1.2 and RSA-only cipher suites (`TLS_ECDHE_RSA_*`, `TLS_DHE_RSA_*`). With an ECDSA certificate, the connection fails with `Received fatal alert: handshake_failure` (e.g. when adding the OpenAPI description).
To allow ECDSA, add the ECDSA cipher suites in `/etc/xroad/conf.d/local.ini` on the Security Server (the list replaces the default one, so the default RSA suites are kept):

```ini
[proxy]
client-tls-protocols=TLSv1.2,TLSv1.3
client-tls-ciphers=TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256,TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256,TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384,TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA384,TLS_DHE_RSA_WITH_AES_128_GCM_SHA256,TLS_DHE_RSA_WITH_AES_128_CBC_SHA256,TLS_DHE_RSA_WITH_AES_256_CBC_SHA256,TLS_DHE_RSA_WITH_AES_256_GCM_SHA384,TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256,TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384,TLS_AES_128_GCM_SHA256,TLS_AES_256_GCM_SHA384
```

Then restart the Security Server services:

```bash
sudo systemctl restart xroad-proxy xroad-proxy-ui-api
```

Check from the Security Server host (should print `Cipher is ECDHE-ECDSA-...`):

```bash
openssl s_client -tls1_2 -cipher 'ECDHE-ECDSA-AES256-GCM-SHA384' -connect <service-host>:443 </dev/null 2>&1 | grep "Cipher is"
```

Alternatively, use an RSA certificate (see the commented RSA 4096 commands), which works with the Security Server defaults without changing `local.ini`.

More details: [How to Configure Enabled TLS Versions and Cipher Suites for Client Proxy](https://nordic-institute.atlassian.net/wiki/spaces/XRDKB/pages/4916142/How+to+Configure+Enabled+TLS+Versions+and+Cipher+Suites+for+Client+Proxy).

## Validating the Configuration

To verify that the Nginx configuration is correct, run:

```bash
sudo nginx -t
```

If the configuration is valid, you will see messages like `syntax is ok` and `test is successful`.

## Restarting Nginx

After making changes, restart Nginx:

```bash
sudo systemctl restart nginx
```

---

Materials created with support from the EU Technical Assistance Project "Bangladesh e-governance (BGD)".