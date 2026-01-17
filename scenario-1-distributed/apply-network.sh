#!/usr/bin/env bash
# Apply network conditions using tc (traffic control)
# Requires root/sudo for tc commands
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/config.sh"

# Usage: ./apply-network.sh <interface> <latency_ms> <loss_percent> [rate_mbit]
INTERFACE=${1:-lo}
LATENCY_MS=${2:-0}
LOSS_PERCENT=${3:-0}
RATE_MBIT=${4:-0}

log "Applying network conditions to $INTERFACE:"
log "  Latency: ${LATENCY_MS}ms"
log "  Packet loss: ${LOSS_PERCENT}%"
log "  Max throughput: ${RATE_MBIT}mbit (0 = unlimited)"

# Clear existing qdisc
sudo tc qdisc del dev "$INTERFACE" root 2>/dev/null || true

if [ "$LATENCY_MS" -eq 0 ] && [ "$LOSS_PERCENT" -eq 0 ] && [ "$RATE_MBIT" -eq 0 ]; then
    log "No network degradation applied"
    exit 0
fi

# Apply netem for latency and packet loss
NETEM_OPTS=""
if [ "$LATENCY_MS" -gt 0 ]; then
    NETEM_OPTS="$NETEM_OPTS delay ${LATENCY_MS}ms"
fi
if [ "$LOSS_PERCENT" -gt 0 ]; then
    NETEM_OPTS="$NETEM_OPTS loss ${LOSS_PERCENT}%"
fi
if [ "$RATE_MBIT" -gt 0 ]; then
    NETEM_OPTS="$NETEM_OPTS rate ${RATE_MBIT}mbit"
fi

sudo tc qdisc add dev "$INTERFACE" root netem $NETEM_OPTS

log "Network conditions applied"
