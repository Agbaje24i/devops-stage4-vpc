#!/bin/bash
# Simple VPC CLI Tool - vpcctl.sh
# Usage: ./vpcctl.sh create|delete

VPC_NETWORK="vpc-network"
EXTERNAL_NETWORK="external-net"

create() {
  echo "[+] Creating VPC networks..."
  docker network create --subnet=10.1.0.0/24 $VPC_NETWORK
  docker network create --subnet=192.168.0.0/24 $EXTERNAL_NETWORK

  echo "[+] Creating router..."
  docker run -dit --name router --cap-add=NET_ADMIN --network $VPC_NETWORK --ip 10.1.0.4 alpine sh
  docker network connect $EXTERNAL_NETWORK router

  echo "[+] Installing iptables..."
  docker exec router apk add iptables >/dev/null
  docker exec router sh -c "echo 1 > /proc/sys/net/ipv4/ip_forward" || true
  docker exec router iptables -t nat -A POSTROUTING -o eth1 -j MASQUERADE

  echo "[+] Creating public and external clients..."
  docker run -dit --name public --network $VPC_NETWORK --ip 10.1.0.2 alpine sh
  docker run -dit --name external-client --network $EXTERNAL_NETWORK --ip 192.168.0.10 alpine sh

  echo "[+] Setup complete. Use 'docker ps' to verify containers."
}

delete() {
  echo "[+] Cleaning up VPC..."
  docker rm -f public router external-client >/dev/null 2>&1
  docker network rm $VPC_NETWORK $EXTERNAL_NETWORK >/dev/null 2>&1
  echo "[+] Cleanup complete."
}

case "$1" in
  create) create ;;
  delete) delete ;;
  *) echo "Usage: $0 {create|delete}" ;;
esac
