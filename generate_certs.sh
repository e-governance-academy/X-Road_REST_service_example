#!/bin/bash
# Generates the web service (information system) private key and self-signed
# certificate for Nginx HTTPS / mTLS with the X-Road Security Server.
set -e

KEY_FILE="${KEY_FILE:-/etc/ssl/private/nginx-selfsigned.key}"
CERT_FILE="${CERT_FILE:-/etc/ssl/certs/nginx-selfsigned.crt}"
CERT_DAYS="${CERT_DAYS:-3650}"
CERT_CN="${CERT_CN:-$(hostname -f 2>/dev/null || uname -n)}"
CERT_IP="${CERT_IP:-$(hostname -I 2>/dev/null | awk '{print $1}')}"

SAN="DNS:$CERT_CN,DNS:localhost,IP:127.0.0.1"
[ -n "$CERT_IP" ] && SAN="$SAN,IP:$CERT_IP"

if [ -f "$KEY_FILE" ] || [ -f "$CERT_FILE" ]; then
    echo "$KEY_FILE or $CERT_FILE already exists. Remove them first to generate new ones."
    exit 1
fi

mkdir -p "$(dirname "$KEY_FILE")" "$(dirname "$CERT_FILE")"

# Private key and self-signed certificate - keep exactly one of the variants uncommented.
# ECDSA P-256 (default; requires ECDSA cipher suites in the Security Server local.ini, see README):
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
    -keyout "$KEY_FILE" -out "$CERT_FILE" -days "$CERT_DAYS" \
    -subj "/CN=$CERT_CN" -addext "subjectAltName=$SAN"
# ECDSA P-384 (requires ECDSA cipher suites in the Security Server local.ini, see README):
#openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-384 -nodes \
#    -keyout "$KEY_FILE" -out "$CERT_FILE" -days "$CERT_DAYS" \
#    -subj "/CN=$CERT_CN" -addext "subjectAltName=$SAN"
# RSA 4096 (works with the Security Server default cipher suites):
#openssl req -x509 -newkey rsa:4096 -nodes \
#    -keyout "$KEY_FILE" -out "$CERT_FILE" -days "$CERT_DAYS" \
#    -subj "/CN=$CERT_CN" -addext "subjectAltName=$SAN"
chmod 600 "$KEY_FILE"

echo "Generated $KEY_FILE and $CERT_FILE (CN=$CERT_CN, SAN=$SAN)."
echo "Upload $CERT_FILE to the X-Road Security Server (subsystem -> Internal servers -> Information System TLS certificate)."