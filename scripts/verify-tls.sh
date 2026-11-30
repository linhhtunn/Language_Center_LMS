#!/usr/bin/env bash
# Kiem tra 7 tieu chi an toan truyen tai. Chay tren ca 2 nhanh:
#   demo/vulnerable -> nhieu FAIL ;  demo/secure -> 7/7 PASS.
# Dung:  bash scripts/verify-tls.sh [host] [ip]     (mac dinh lms.local 127.0.0.1)
# Dung --resolve nen khong can sua file hosts de chay script.
HOST="${1:-lms.local}"
IP="${2:-127.0.0.1}"
pass=0; fail=0

check() { # $1=ten tieu chi, $2=0 neu dat
  if [ "$2" -eq 0 ]; then echo "PASS  $1"; pass=$((pass+1)); else echo "FAIL  $1"; fail=$((fail+1)); fi
}
tls_ok() { # $1 = co phien ban, vd -tls1_2 ; thanh cong neu server gui chung chi
  echo | timeout 10 openssl s_client -connect "$IP:443" -servername "$HOST" "$1" 2>&1 | grep -q "BEGIN CERTIFICATE"
}
port_open() { (echo > "/dev/tcp/$IP/$1") >/dev/null 2>&1; }

curl_h() { curl -sk --max-time 10 --resolve "$HOST:80:$IP" --resolve "$HOST:443:$IP" "$@"; }

code=$(curl_h -o /dev/null -w '%{http_code}' "http://$HOST/")
check "1. HTTP :80 chuyen huong 301 sang HTTPS (nhan duoc $code)" $([ "$code" = "301" ] && echo 0 || echo 1)

tls_ok -tls1_2; check "2. TLS 1.2 bi tu choi" $([ $? -ne 0 ] && echo 0 || echo 1)
tls_ok -tls1_3; check "3. TLS 1.3 ket noi thanh cong" $?

hdr=$(curl_h -I "https://$HOST/health"; true)
echo "$hdr" | grep -qi '^strict-transport-security:'; check "4. Co header HSTS" $?
echo "$hdr" | grep -qi '^x-powered-by:'; check "5. Khong lo X-Powered-By" $([ $? -ne 0 ] && echo 0 || echo 1)
echo "$hdr" | grep -Eqi '^server: *nginx/[0-9]'; check "6. Header Server khong lo phien ban" $([ $? -ne 0 ] && echo 0 || echo 1)

if port_open 5050 || port_open 3307; then rc=1; else rc=0; fi
check "7. Cong backend 5050 va MySQL 3307 deu dong" $rc

echo "Ket qua: $pass PASS / $fail FAIL"
[ "$fail" -eq 0 ]
