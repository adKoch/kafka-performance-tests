#!/usr/bin/env bash
# Stop Kafka and Zookeeper
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

BROKER_ID=${1:-0}
DATA_DIR="${KAFKA_DATA_BASE}/broker-${BROKER_ID}"

log "Stopping Kafka broker $BROKER_ID..."

if [ -f "$DATA_DIR/kafka.pid" ]; then
    kill "$(cat "$DATA_DIR/kafka.pid")" 2>/dev/null || true
    rm "$DATA_DIR/kafka.pid"
fi

if [ -f "$DATA_DIR/zookeeper.pid" ]; then
    kill "$(cat "$DATA_DIR/zookeeper.pid")" 2>/dev/null || true
    rm "$DATA_DIR/zookeeper.pid"
fi

log "Kafka stopped"
