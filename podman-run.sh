#!/usr/bin/env bash
# =============================================================================
# Podman Quick Run Script
# =============================================================================
#
# Starts the Kafka performance testing environment in Podman containers.
#
# USAGE
# =============================================================================
#
#   ./podman-run.sh [command]
#
# Commands:
#   start     - Start containers (default)
#   stop      - Stop and remove containers
#   shell     - Open shell in producer container
#   logs      - Show Kafka logs
#   test      - Run a quick producer test
#   network   - Apply network conditions (args: latency_ms loss_percent [rate_mbit])
#   reset     - Reset network conditions
#
# EXAMPLES
# =============================================================================
#
#   ./podman-run.sh start              # Start environment
#   ./podman-run.sh shell              # Get shell access
#   ./podman-run.sh network 50 2       # Add 50ms latency, 2% loss
#   ./podman-run.sh network 50 2 10    # Add 50ms latency, 2% loss, 10mbit limit
#   ./podman-run.sh test               # Run producer perf test
#   ./podman-run.sh reset              # Remove network conditions
#   ./podman-run.sh stop               # Tear down
#
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

CMD=${1:-start}

case "$CMD" in
    start)
        echo "Starting Kafka performance testing environment..."
        podman-compose up -d
        echo ""
        echo "Waiting for Kafka to be ready..."
        sleep 10
        echo ""
        echo "Creating test topic..."
        podman exec kafka-broker /opt/kafka/bin/kafka-topics.sh \
            --create --topic perf-test \
            --bootstrap-server localhost:9092 \
            --partitions 3 --replication-factor 1 \
            --if-not-exists
        echo ""
        echo "Environment ready!"
        echo "  - Kafka broker: localhost:9092"
        echo "  - Run './podman-run.sh shell' to access producer container"
        ;;

    stop)
        echo "Stopping environment..."
        podman-compose down -v
        ;;

    shell)
        echo "Opening shell in producer container..."
        podman exec -it kafka-producer bash
        ;;

    logs)
        podman-compose logs -f kafka
        ;;

    test)
        echo "Running producer performance test..."
        MESSAGE_SIZE=${MESSAGE_SIZE:-1024}
        NUM_MESSAGES=${NUM_MESSAGES:-10000}
        podman exec kafka-producer /opt/kafka/bin/kafka-producer-perf-test.sh \
            --topic perf-test \
            --num-records "$NUM_MESSAGES" \
            --record-size "$MESSAGE_SIZE" \
            --throughput -1 \
            --producer-props bootstrap.servers=kafka:9092
        ;;

    network)
        LATENCY=${2:-50}
        LOSS=${3:-0}
        RATE=${4:-0}
        echo "Applying network conditions: ${LATENCY}ms latency, ${LOSS}% loss, ${RATE}mbit throughput (0=unlimited)"
        podman exec kafka-producer tc qdisc del dev eth0 root 2>/dev/null || true
        podman exec kafka-producer tc qdisc add dev eth0 root netem delay "${LATENCY}ms" loss "${LOSS}%" ${RATE:+rate ${RATE}mbit}
        echo "Network conditions applied"
        ;;

    reset)
        echo "Resetting network conditions..."
        podman exec kafka-producer tc qdisc del dev eth0 root 2>/dev/null || true
        echo "Network conditions reset"
        ;;

    *)
        echo "Unknown command: $CMD"
        echo "Usage: $0 {start|stop|shell|logs|test|network|reset}"
        exit 1
        ;;
esac
