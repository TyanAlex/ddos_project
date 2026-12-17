#!/usr/bin/env bash
cd "$(dirname "$0")/results"
printf "%-15s %5s %5s %6s %8s %8s %7s\n" condition reqs ok succ% avg_ms max_ms cpu
for f in baseline http_1src http_2src http_defense syn_flood syn_defense; do
  [ -f "$f.csv" ] || continue
  stats=$(awk -F, 'NR>1{n++; ms=$3*1000; sum+=ms; if(ms>max)max=ms; if($2==200)ok++}
                   END{if(n==0)n=1; printf "%d %d %.0f %.0f %.0f", n, ok, ok/n*100, sum/n, max}' "$f.csv")
  cpu=$(awk '{print $1}' "$f.cpu" 2>/dev/null)
  printf "%-15s %5s %5s %6s %8s %8s %7s\n" "$f" $stats "${cpu:-NA}"
done
