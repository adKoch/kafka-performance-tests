#!/usr/bin/env bash
# Scenario 1: Distributed - One Kafka broker per publisher node
# Simulates multiple publishers each with their own local broker
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHARED_DIR="$SCRIPT_DIR/../shared"
source "$SHARED_DIR/config.sh"

# Number of publisher nodes (each with own broker)
NUM_PUBLISHERS=${NUM_PUBLISHERS:-3}

# Network conditions per publisher (latency in ms, loss in %)
# Format: "LATENCY_MS:LOSS_PERCENT" - applied via tc
NETWORK_CONDITIONS=${NETWORK_CONDITIONS:-"0:0,50:1,100:5"}

export RESULTS_DIR="$SCRIPT_DIR/results"
ensure_results_dir

log "=== Scenario 1: Distributed Brokers ==="
log "Publishers: $NUM_PUBLISHERS"
log "Message size: $MESSAGE_SIZE bytes"
log "Network conditions: $NETWORK_CONDITIONS"

cleanup() {
    log "Cleaning up..."
    for i in $(seq 0 $((NUM_PUBLISHERS - 1))); do
        "$SHARED_DIR/stop-kafka.sh" "$i" 2>/dev/null || true
    done
}
trap cleanup EXIT

# Start brokers (in real scenario, these would be on different nodes)
# For local testing, we use different ports
BASE_PORT=9092
for i in $(seq 0 $((NUM_PUBLISHERS - 1))); do
    PORT=$((BASE_PORT + i))
    log "Starting broker $i on port $PORT..."

    # Each broker needs its own ZK port for local testing
    export ZK_PORT=$((2181 + i))
    "$SHARED_DIR/start-kafka.sh" "$i" "$PORT"
done

log "All brokers started. Waiting for stabilization..."
sleep 5

# Run producer tests against each broker
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
for i in $(seq 0 $((NUM_PUBLISHERS - 1))); do
    PORT=$((BASE_PORT + i))
    log "Running producer test against broker $i (port $PORT)..."

    # Start latency consumer in background
    python3 "$SHARED_DIR/latency-consumer.py" \
        --bootstrap-server "localhost:$PORT" \
        --topic "$TOPIC_NAME" \
        --max-messages "$NUM_MESSAGES" \
        --output "$RESULTS_DIR/latency_broker${i}_${TIMESTAMP}.json" &
    CONSUMER_PID=$!

    sleep 2  # Let consumer connect

    # Run producer
    RESULTS_FILE="$RESULTS_DIR/producer_broker${i}_${TIMESTAMP}.txt"
    kafka-producer-perf-test \
        --topic "$TOPIC_NAME" \
        --num-records "$NUM_MESSAGES" \
        --record-size "$MESSAGE_SIZE" \
        --throughput "$THROUGHPUT" \
        --producer-props bootstrap.servers="localhost:$PORT" \
        | tee "$RESULTS_FILE"

    # Wait for consumer to finish
    wait $CONSUMER_PID || true
done

log "=== Scenario 1 Complete ==="
log "Results saved to $RESULTS_DIR"
