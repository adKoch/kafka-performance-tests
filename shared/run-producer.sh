#!/usr/bin/env bash
# Run kafka-producer-perf-test with configurable parameters
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

BOOTSTRAP_SERVER=${1:-localhost:$KAFKA_PORT}

ensure_results_dir

TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
RESULTS_FILE="$RESULTS_DIR/producer_${TIMESTAMP}.txt"

log "Running producer perf test..."
log "  Bootstrap: $BOOTSTRAP_SERVER"
log "  Topic: $TOPIC_NAME"
log "  Message size: $MESSAGE_SIZE bytes"
log "  Num messages: $NUM_MESSAGES"
log "  Throughput limit: $THROUGHPUT"

kafka-producer-perf-test \
    --topic "$TOPIC_NAME" \
    --num-records "$NUM_MESSAGES" \
    --record-size "$MESSAGE_SIZE" \
    --throughput "$THROUGHPUT" \
    --producer-props bootstrap.servers="$BOOTSTRAP_SERVER" \
    | tee "$RESULTS_FILE"

log "Producer results saved to $RESULTS_FILE"
