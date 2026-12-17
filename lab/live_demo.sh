#!/usr/bin/env bash
# Live classroom demo: shows the normal user's response time in real time while
# we go normal -> under attack -> defense on. Green = fast, yellow = slow, red = failed.
set -u
cd "$(dirname "$0")"
V=172.30.0.10

banner(){ printf '\n\033[1;37;41m  %s  \033[0m\n\n' "$1"; }

probe(){  # $1 = seconds to show
  end=$(( $(date +%s) + $1 ))
  while [ "$(date +%s)" -lt "$end" ]; do
    r=$(docker exec client curl -o /dev/null -s -m2 -w "%{http_code} %{time_total}" http://$V/ 2>/dev/null)
    [ -z "$r" ] && r="000 2.0"
    code=${r%% *}; t=${r##* }
    ms=$(awk "BEGIN{printf \"%.0f\", $t*1000}")
    if [ "$code" = "200" ] && [ "$ms" -lt 100 ]; then col=32; label="OK   "
    elif [ "$code" = "200" ]; then col=33; label="SLOW "
    else col=31; ms="----"; label="FAIL "; fi
    printf "   \033[1;%sm%s\033[0m  response: \033[1;%sm%5s ms\033[0m   (HTTP %s)\n" "$col" "$label" "$col" "$ms" "$code"
    sleep 0.5
  done
}

docker exec victim iptables -F >/dev/null 2>&1

banner "PHASE 1  -  NORMAL TRAFFIC  (no attack)"
probe 8

banner "PHASE 2  -  DDoS ATTACK  (HTTP flood from 2 machines)"
docker exec -d attacker  bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
docker exec -d attacker2 bash -c "ab -n 5000000 -c 100 http://$V/ >/dev/null 2>&1"
probe 15

banner "PHASE 3  -  DEFENSE ON  (firewall limits each source IP)"
docker exec victim iptables -A INPUT -p tcp --dport 80 -m connlimit --connlimit-above 8 --connlimit-mask 32 -j REJECT --reject-with tcp-reset
probe 15

banner "DEMO COMPLETE  -  cleaning up"
docker exec attacker  pkill -x ab >/dev/null 2>&1
docker exec attacker2 pkill -x ab >/dev/null 2>&1
docker exec victim iptables -F >/dev/null 2>&1
echo "   Attack stopped, firewall reset. Ready to run again."
