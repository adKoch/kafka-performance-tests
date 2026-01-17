#!/usr/bin/env bash
# Reset network conditions - remove tc rules
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/config.sh"

INTERFACE=${1:-lo}

log "Resetting network conditions on $INTERFACE..."
sudo tc qdisc del dev "$INTERFACE" root 2>/dev/null || true
log "Network conditions reset"
