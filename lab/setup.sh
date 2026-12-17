#!/usr/bin/env bash
# Build the isolated DDoS lab: one private network, victim + client + attacker.
set -e
cd "$(dirname "$0")"

echo "== Cleaning up any previous lab =="
docker rm -f victim client attacker attacker2 ddos-lab-server >/dev/null 2>&1 || true
docker network rm ddoslab >/dev/null 2>&1 || true

echo "== Creating isolated network ddoslab (172.30.0.0/24) =="
docker network create --subnet 172.30.0.0/24 ddoslab

echo "== Building images (first time pulls base layers) =="
docker build -q -t victim:lab   -f Dockerfile.victim   .
docker build -q -t attacker:lab -f Dockerfile.attacker .
docker build -q -t client:lab   -f Dockerfile.client   .

echo "== Starting victim (nginx + firewall), IP 172.30.0.10, page on host port 8080 =="
docker run -d --name victim --network ddoslab --ip 172.30.0.10 \
  --cap-add=NET_ADMIN --cpus 0.5 --memory 256m \
  --sysctl net.ipv4.tcp_syncookies=0 \
  --sysctl net.core.somaxconn=16 \
  --sysctl net.ipv4.tcp_max_syn_backlog=16 \
  -p 8080:80 victim:lab

echo "== Starting client (normal user), IP 172.30.0.20 =="
docker run -d --name client --network ddoslab --ip 172.30.0.20 \
  -v "$PWD:/lab" client:lab

echo "== Starting attacker, IP 172.30.0.31 =="
docker run -d --name attacker --network ddoslab --ip 172.30.0.31 \
  --cap-add=NET_RAW attacker:lab

echo "== Starting attacker2 (second source), IP 172.30.0.32 =="
docker run -d --name attacker2 --network ddoslab --ip 172.30.0.32 \
  --cap-add=NET_RAW attacker:lab

mkdir -p results
echo "== Done. Containers: =="
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' --filter network=ddoslab
