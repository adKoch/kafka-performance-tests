#!/usr/bin/env bash
# Scenario 2: Centralized - 3 Kafka brokers on 1 publisher node
# Simulates a Kafka cluster co-located with one publisher
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHARED_DIR="$SCRIPT_DIR/../shared"
source "$SHARED_DIR/config.sh"

# Number of brokers in the cluster
NUM_BROKERS=${NUM_BROKERS:-3}

# Number of remote publishers (simulated with network latency)
NUM_REMOTE_PUBLISHERS=${NUM_REMOTE_PUBLISHERS:-2}

export RESULTS_DIR="$SCRIPT_DIR/results"
ensure_results_dir

log "=== Scenario 2: Centralized Cluster ==="
log "Brokers: $NUM_BROKERS (on single node)"
log "Remote publishers: $NUM_REMOTE_PUBLISHERS"
log "Message size: $MESSAGE_SIZE bytes"

cleanup() {
    log "Cleaning up..."
    # Stop all Kafka processes
    pkill -f kafka-server-start || true
    pkill -f zookeeper-server-start || true
    sleep 2
}
trap cleanup EXIT

# Start single Zookeeper
ZK_DATA="${KAFKA_DATA_BASE}/zk-centralized"
mkdir -p "$ZK_DATA"

ZK_CONFIG="$ZK_DATA/zookeeper.properties"
cat > "$ZK_CONFIG" <<EOF
dataDir=$ZK_DATA
clientPort=$ZK_PORT
maxClientCnxns=0
admin.enableServer=false
EOF

log "Starting Zookeeper on port $ZK_PORT..."
zookeeper-server-start.sh "$ZK_CONFIG" &
ZK_PID=$!
echo $ZK_PID > "$ZK_DATA/zookeeper.pid"
sleep 3

# Start multiple brokers sharing the Zookeeper
BASE_PORT=9092
BOOTSTRAP_SERVERS=""
for i in $(seq 0 $((NUM_BROKERS - 1))); do
    PORT=$((BASE_PORT + i))
    BROKER_DATA="${KAFKA_DATA_BASE}/broker-central-$i"
    mkdir -p "$BROKER_DATA"

    KAFKA_CONFIG="$BROKER_DATA/server.properties"
    cat > "$KAFKA_CONFIG" <<EOF
broker.id=$i
listeners=PLAINTEXT://localhost:$PORT
log.dirs=$BROKER_DATA/logs
zookeeper.connect=localhost:$ZK_PORT
num.partitions=3
offsets.topic.replication.factor=$NUM_BROKERS
transaction.state.log.replication.factor=$NUM_BROKERS
transaction.state.log.min.isr=2
log.retention.hours=1
EOF

    log "Starting broker $i on port $PORT..."
    kafka-server-start.sh "$KAFKA_CONFIG" &
    echo $! > "$BROKER_DATA/kafka.pid"

    if [ -n "$BOOTSTRAP_SERVERS" ]; then
        BOOTSTRAP_SERVERS="$BOOTSTRAP_SERVERS,"
    fi
    BOOTSTRAP_SERVERS="${BOOTSTRAP_SERVERS}localhost:$PORT"
done

sleep 10  # Wait for cluster to form

log "Creating topic $TOPIC_NAME with replication..."
kafka-topics.sh --create --topic "$TOPIC_NAME" \
    --bootstrap-server "$BOOTSTRAP_SERVERS" \
    --partitions 3 --replication-factor "$NUM_BROKERS" \
    --if-not-exists

log "Cluster ready: $BOOTSTRAP_SERVERS"

# Run performance test
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')

# Start latency consumer
log "Starting latency consumer..."
python3 "$SHARED_DIR/latency-consumer.py" \
    --bootstrap-server "$BOOTSTRAP_SERVERS" \
    --topic "$TOPIC_NAME" \
    --max-messages "$NUM_MESSAGES" \
    --output "$RESULTS_DIR/latency_${TIMESTAMP}.json" &
CONSUMER_PID=$!

sleep 2

# Run producer (simulating local publisher)
log "Running producer test (local publisher)..."
RESULTS_FILE="$RESULTS_DIR/producer_local_${TIMESTAMP}.txt"
kafka-producer-perf-test \
    --topic "$TOPIC_NAME" \
    --num-records "$NUM_MESSAGES" \
    --record-size "$MESSAGE_SIZE" \
    --throughput "$THROUGHPUT" \
    --producer-props bootstrap.servers="$BOOTSTRAP_SERVERS" acks=all \
    | tee "$RESULTS_FILE"

wait $CONSUMER_PID || true

log "=== Scenario 2 Complete ==="
log "Results saved to $RESULTS_DIR"
