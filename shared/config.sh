#!/usr/bin/env bash
# Shared configuration for Kafka performance tests

# Message size in bytes (adjust before running scenarios)
export MESSAGE_SIZE=${MESSAGE_SIZE:-1024}

# Number of messages to send
export NUM_MESSAGES=${NUM_MESSAGES:-10000}

# Throughput limit (-1 for unlimited)
export THROUGHPUT=${THROUGHPUT:--1}

# Topic name
export TOPIC_NAME=${TOPIC_NAME:-perf-test}

# Results directory
export RESULTS_DIR="${RESULTS_DIR:-$(dirname "$0")/../results}"

# Kafka data directory base
export KAFKA_DATA_BASE="${KAFKA_DATA_BASE:-/tmp/kafka-perf}"

# Zookeeper port
export ZK_PORT=${ZK_PORT:-2181}

# Base Kafka broker port
export KAFKA_PORT=${KAFKA_PORT:-9092}

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

ensure_results_dir() {
    mkdir -p "$RESULTS_DIR"
}
