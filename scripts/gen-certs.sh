#!/usr/bin/env bash
# Sinh chung chi cho lms.local vao nginx/certs/. Uu tien mkcert (trinh duyet tin cay, HSTS chay that);
# khong co mkcert thi dung openssl tu ky (du cho openssl/curl -k, trinh duyet se canh bao).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p nginx/certs

if command -v mkcert >/dev/null 2>&1; then
  mkcert -install
  mkcert -cert-file nginx/certs/lms.local.pem -key-file nginx/certs/lms.local-key.pem lms.local localhost 127.0.0.1
  echo "OK: chung chi mkcert da duoc trinh duyet tin cay."
else
  echo "CANH BAO: khong tim thay mkcert (cai: choco install mkcert), dung chung chi tu ky openssl." >&2
  MSYS_NO_PATHCONV=1 openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
    -keyout nginx/certs/lms.local-key.pem -out nginx/certs/lms.local.pem \
    -subj "/CN=lms.local" -addext "subjectAltName=DNS:lms.local,DNS:localhost,IP:127.0.0.1"
fi
