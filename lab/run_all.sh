#!/usr/bin/env bash
# Runs the full experiment battery and writes one CSV per condition into results/.
# Also samples the victim's CPU midway through each condition.
set -u
cd "$(dirname "$0")"
DUR="${DUR:-20}"
V=172.30.0.10

reset_fw()     { docker exec victim iptables -F >/dev/null 2>&1; docker exec victim iptables -P INPUT ACCEPT >/dev/null 2>&1; }
stop_attacks() { docker exec attacker  pkill -x hping3 >/dev/null 2>&1; docker exec attacker2 pkill -x hping3 >/dev/null 2>&1; \
                 docker exec attacker  pkill -x ab     >/dev/null 2>&1; docker exec attacker2 pkill -x ab     >/dev/null 2>&1; true; }

measure() {   # $1 = label
  label="$1"
  ( sleep $((DUR/2)); docker stats --no-stream --format '{{.CPUPerc}} {{.MemUsage}}' victim > "results/${label}.cpu" 2>/dev/null ) &
  docker exec client bash /lab/measure.sh "$label" "$DUR"
  wait
}

mkdir -p results
reset_fw; stop_attacks; sleep 1

echo "### 1/6 baseline (no attack)"
measure baseline

echo "### 2/6 HTTP flood, 1 attacker"
reset_fw
docker exec -d attacker bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
sleep 2; measure http_1src; stop_attacks; sleep 2

echo "### 3/6 HTTP flood, 2 attackers"
reset_fw
docker exec -d attacker  bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
docker exec -d attacker2 bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
sleep 2; measure http_2src; stop_attacks; sleep 2

echo "### 4/6 defense: per-source connection limit (2 attackers + firewall on)"
reset_fw
docker exec victim iptables -A INPUT -p tcp --dport 80 -m connlimit --connlimit-above 8 --connlimit-mask 32 -j REJECT --reject-with tcp-reset
docker exec -d attacker  bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
docker exec -d attacker2 bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
sleep 2; measure http_defense; stop_attacks; reset_fw; sleep 2

echo "### 5/6 SYN flood, 2 attackers"
reset_fw
docker exec -d attacker  hping3 -S --flood -p 80 $V
docker exec -d attacker2 hping3 -S --flood -p 80 $V
sleep 2; measure syn_flood; stop_attacks; sleep 2

echo "### 6/6 defense: block attacker IPs (2 attackers SYN + firewall on)"
reset_fw
docker exec -d attacker  hping3 -S --flood -p 80 $V
docker exec -d attacker2 hping3 -S --flood -p 80 $V
sleep 2
docker exec victim iptables -A INPUT -s 172.30.0.31 -j DROP
docker exec victim iptables -A INPUT -s 172.30.0.32 -j DROP
measure syn_defense; stop_attacks; reset_fw

echo "### done"
ls -1 results/
