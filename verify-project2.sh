#!/usr/bin/env bash
set -Eeuo pipefail
D="/home/YJulio/Downloads/Linux-Final-P2-28213"
IP=192.168.213.20
SSH=(ssh -o BatchMode=yes -o ConnectTimeout=5 "root@$IP")
CERT="$D/p2-lab-certificate.crt"
LOG="$D/verification-28213.txt"
exec > >(tee "$LOG") 2>&1
echo "=== PROJECT 2 VERIFICATION $(date) ==="
scp -q -o BatchMode=yes "root@$IP:/etc/nginx/ssl-exam-sid28213/sites.crt" "$CERT"
request() { local site="$1"; shift; curl -fsS --cacert "$CERT" --resolve "$site.sid28213.lab.test:443:$IP" --connect-timeout 4 --max-time 8 "$@" "https://$site.sid28213.lab.test/"; }
headers() { curl -fsSI --cacert "$CERT" --resolve "$1.sid28213.lab.test:443:$IP" --connect-timeout 4 --max-time 8 "https://$1.sid28213.lab.test/"; }
test_sites() {
  for site in portfolio manual reports; do
    request "$site" -o /dev/null
    echo "$site HTTPS 200"
    curl -sS -o /dev/null -w "HTTP %{http_code} → %{redirect_url}\n" --resolve "$site.sid28213.lab.test:80:$IP" "http://$site.sid28213.lab.test/"
  done
}
rotation() { for n in $(seq 1 9); do headers portfolio | grep -i '^X-Backend-ID:' | tr -d '\r'; done; }
echo "=== SERVICES AND NETWORK ==="
"${SSH[@]}" 'hostname; ip -br -4 addr; systemctl is-active docker nginx ssh; docker compose -f /opt/final-sid28213/compose.yaml ps; nginx -t; ss -lntp; docker stats --no-stream; glances --version; systemctl --failed --no-pager'
echo "=== HOST-SIDE HTTPS AND CERTIFICATE ==="
test_sites
openssl x509 -in "$CERT" -noout -ext subjectAltName -fingerprint -sha256
echo "=== ROUND ROBIN ==="
rotation | tee "$D/backend-baseline.txt"
for n in 1 2 3; do grep -q "app$n-sid28213" "$D/backend-baseline.txt"; done
echo "=== BACKEND PORTS NOT ACCESSIBLE FROM HOST ==="
for port in 8081 8082 8083; do
  if curl -fsS --connect-timeout 2 --max-time 3 "http://$IP:$port/portfolio/" >/dev/null 2>&1; then echo "ERROR: $port exposed"; exit 1; else echo "$port direct access denied (expected)"; fi
done
echo "=== BASELINE HASHES ==="
"${SSH[@]}" 'cd /opt/final-sid28213 && sha256sum -c site-hashes.sha256 && docker compose ps'
trap '"${SSH[@]}" "cd /opt/final-sid28213 && docker compose start app2" >/dev/null 2>&1 || true' EXIT
echo "=== FAILOVER: APP2 STOPPED ==="
"${SSH[@]}" 'cd /opt/final-sid28213 && docker compose stop app2 && docker compose ps'
rotation | tee "$D/backend-failover.txt"
grep -q app1-sid28213 "$D/backend-failover.txt"
grep -q app3-sid28213 "$D/backend-failover.txt"
if grep -q app2-sid28213 "$D/backend-failover.txt"; then echo ERROR; exit 1; fi
test_sites
echo "=== APP2 RECOVERY AND ALL CONTAINERS RESTART ==="
"${SSH[@]}" 'cd /opt/final-sid28213 && docker compose start app2 && docker compose restart && sha256sum -c site-hashes.sha256'
sleep 12
rotation | tee "$D/backend-recovered.txt"
for n in 1 2 3; do grep -q "app$n-sid28213" "$D/backend-recovered.txt"; done
trap - EXIT
echo "=== REBOOT RECOVERY ==="
"${SSH[@]}" 'systemctl reboot' || true
sleep 5
for n in $(seq 1 60); do
  if "${SSH[@]}" 'systemctl is-active --quiet docker nginx ssh && test "$(docker ps -q | wc -l)" -eq 3' 2>/dev/null && headers portfolio >/dev/null 2>&1; then break; fi
  sleep 3
done
test_sites
rotation
"${SSH[@]}" 'cd /opt/final-sid28213 && sha256sum -c site-hashes.sha256 && docker compose ps && systemctl is-active docker nginx ssh && nginx -t && systemctl --failed --no-pager'
echo "P2_ALL_INFRASTRUCTURE_TESTS_PASSED"
