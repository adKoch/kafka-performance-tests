# Kafka Performance Testing

This repository is for running performance tests on Kafka under dubious network conditions.

## Tools Used

- **JMeter** - Load testing and performance measurement
- **Kafka** - Message broker under test
- **tc (traffic control)** - Linux command for simulating network conditions (latency, packet loss, bandwidth limits)
- **kafka-producer-perf-test** - Built-in Kafka producer performance testing
- **Python latency consumer** - Custom consumer for end-to-end latency measurement

## Setup

### Option 1: Podman (Recommended)

```bash
./podman-run.sh start          # Start Kafka + producer containers
./podman-run.sh shell          # Access producer shell
./podman-run.sh network 50 2   # Apply 50ms latency, 2% loss
./podman-run.sh test           # Run producer perf test
./podman-run.sh reset          # Reset network
./podman-run.sh stop           # Tear down
```

### Option 2: Nix (local)

```bash
nix develop
```

## Configuration

Adjust these environment variables before running scenarios:

```bash
export MESSAGE_SIZE=1024      # Message size in bytes
export NUM_MESSAGES=10000     # Number of messages to send
export THROUGHPUT=-1          # Messages/sec (-1 = unlimited)
```

## Scenarios

### Scenario 1: Distributed (scenario-1-distributed/)

Each publisher has its own local Kafka broker. Simulates a distributed deployment.

```bash
cd scenario-1-distributed
MESSAGE_SIZE=1024 ./run.sh
```

**Network simulation:**
```bash
./apply-network.sh lo 50 1    # 50ms latency, 1% packet loss
./reset-network.sh lo         # Reset to normal
```

### Scenario 2: Centralized (scenario-2-centralized/)

3 Kafka brokers co-located on one publisher node. Other publishers connect remotely.

```bash
cd scenario-2-centralized
MESSAGE_SIZE=1024 ./run.sh
```

## Results

Each scenario saves results to its own `results/` directory:
- `producer_*.txt` - Producer throughput and latency stats
- `latency_*.json` - End-to-end latency measurements (min, max, avg, p50, p95, p99)

## Directory Structure

```
shared/                      # Common scripts
  config.sh                  # Configuration variables
  start-kafka.sh             # Start local Kafka broker
  stop-kafka.sh              # Stop Kafka broker
  run-producer.sh            # Run producer perf test
  latency-consumer.py        # E2E latency measurement

scenario-1-distributed/      # Broker per publisher
  run.sh                     # Main scenario script
  apply-network.sh           # Apply tc network conditions
  reset-network.sh           # Reset network

scenario-2-centralized/      # 3 brokers on 1 node
  run.sh
  apply-network.sh
  reset-network.sh
```
