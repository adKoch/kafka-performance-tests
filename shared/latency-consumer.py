#!/usr/bin/env python3
"""
Latency consumer - measures end-to-end latency from Kafka record timestamps.
Outputs latency statistics to stdout and optionally to a results file.
"""

import argparse
import json
import signal
import sys
import time
from dataclasses import dataclass, field
from typing import List

from kafka import KafkaConsumer


@dataclass
class LatencyStats:
    latencies: List[float] = field(default_factory=list)
    start_time: float = field(default_factory=time.time)

    def add(self, latency_ms: float):
        self.latencies.append(latency_ms)

    def summary(self) -> dict:
        if not self.latencies:
            return {"error": "no messages received"}

        sorted_lat = sorted(self.latencies)
        count = len(sorted_lat)

        return {
            "count": count,
            "min_ms": sorted_lat[0],
            "max_ms": sorted_lat[-1],
            "avg_ms": sum(sorted_lat) / count,
            "p50_ms": sorted_lat[int(count * 0.50)],
            "p95_ms": sorted_lat[int(count * 0.95)],
            "p99_ms": sorted_lat[int(count * 0.99)],
            "duration_s": time.time() - self.start_time,
            "throughput_msg_s": count / (time.time() - self.start_time),
        }


def main():
    parser = argparse.ArgumentParser(description="Measure Kafka end-to-end latency")
    parser.add_argument("--bootstrap-server", default="localhost:9092")
    parser.add_argument("--topic", default="perf-test")
    parser.add_argument("--group-id", default="latency-consumer")
    parser.add_argument("--output", help="Output file for results JSON")
    parser.add_argument("--max-messages", type=int, default=0, help="Stop after N messages (0=unlimited)")
    args = parser.parse_args()

    stats = LatencyStats()
    running = True

    def handle_signal(sig, frame):
        nonlocal running
        running = False
        print("\nStopping consumer...", file=sys.stderr)

    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGTERM, handle_signal)

    consumer = KafkaConsumer(
        args.topic,
        bootstrap_servers=args.bootstrap_server,
        group_id=args.group_id,
        auto_offset_reset="latest",
        consumer_timeout_ms=1000,
    )

    print(f"Consuming from {args.topic} on {args.bootstrap_server}...", file=sys.stderr)

    try:
        while running:
            try:
                for message in consumer:
                    now_ms = time.time() * 1000
                    latency_ms = now_ms - message.timestamp
                    stats.add(latency_ms)

                    if len(stats.latencies) % 1000 == 0:
                        print(f"Received {len(stats.latencies)} messages, avg latency: {sum(stats.latencies)/len(stats.latencies):.2f}ms", file=sys.stderr)

                    if args.max_messages > 0 and len(stats.latencies) >= args.max_messages:
                        running = False
                        break

                    if not running:
                        break
            except StopIteration:
                continue
    finally:
        consumer.close()

    summary = stats.summary()
    print("\n=== Latency Summary ===", file=sys.stderr)
    print(json.dumps(summary, indent=2))

    if args.output:
        with open(args.output, "w") as f:
            json.dump(summary, f, indent=2)
        print(f"Results written to {args.output}", file=sys.stderr)


if __name__ == "__main__":
    main()
