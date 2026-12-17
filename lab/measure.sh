#!/usr/bin/env bash
# Runs inside the client container. Loads the victim page repeatedly and logs timing.
# Usage: measure.sh <label> <seconds>
label="$1"
dur="${2:-30}"
target="${TARGET:-http://172.30.0.10/}"
mkdir -p /lab/results
out="/lab/results/${label}.csv"
echo "epoch,http_code,time_total_s" > "$out"
end=$(( $(date +%s) + dur ))
n=0; ok=0
while [ "$(date +%s)" -lt "$end" ]; do
  res=$(curl -o /dev/null -s -m 2 -w "%{http_code},%{time_total}" "$target" 2>/dev/null)
  [ -z "$res" ] && res="000,2.000"
  echo "$(date +%s),${res}" >> "$out"
  code="${res%%,*}"
  n=$((n+1)); [ "$code" = "200" ] && ok=$((ok+1))
  sleep 0.2
done
echo "measured $label: $n requests, $ok ok -> $out"
