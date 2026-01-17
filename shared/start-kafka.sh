#!/usr/bin/env bash
# Start a local Kafka broker with Zookeeper
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

BROKER_ID=${1:-0}
BROKER_PORT=${2:-$KAFKA_PORT}
DATA_DIR="${KAFKA_DATA_BASE}/broker-${BROKER_ID}"

mkdir -p "$DATA_DIR/zookeeper" "$DATA_DIR/kafka"

# Generate Zookeeper config
ZK_CONFIG="$DATA_DIR/zookeeper.properties"
cat > "$ZK_CONFIG" <<EOF
dataDir=$DATA_DIR/zookeeper
clientPort=$ZK_PORT
maxClientCnxns=0
admin.enableServer=false
EOF

# Generate Kafka broker config
KAFKA_CONFIG="$DATA_DIR/server.properties"
cat > "$KAFKA_CONFIG" <<EOF
broker.id=$BROKER_ID
listeners=PLAINTEXT://localhost:$BROKER_PORT
log.dirs=$DATA_DIR/kafka
zookeeper.connect=localhost:$ZK_PORT
num.partitions=1
offsets.topic.replication.factor=1
transaction.state.log.replication.factor=1
transaction.state.log.min.isr=1
log.retention.hours=1
EOF

log "Starting Zookeeper on port $ZK_PORT..."
zookeeper-server-start.sh "$ZK_CONFIG" &
ZK_PID=$!
echo $ZK_PID > "$DATA_DIR/zookeeper.pid"

sleep 3

log "Starting Kafka broker $BROKER_ID on port $BROKER_PORT..."
kafka-server-start.sh "$KAFKA_CONFIG" &
KAFKA_PID=$!
echo $KAFKA_PID > "$DATA_DIR/kafka.pid"

sleep 5

log "Creating topic $TOPIC_NAME..."
kafka-topics.sh --create --topic "$TOPIC_NAME" \
    --bootstrap-server "localhost:$BROKER_PORT" \
    --partitions 1 --replication-factor 1 \
    --if-not-exists

log "Kafka broker $BROKER_ID ready on port $BROKER_PORT"
