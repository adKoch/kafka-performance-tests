FROM docker.io/apache/kafka:3.7.0

USER root

# Install dependencies (Alpine-based image)
RUN apk add --no-cache \
    iproute2 \
    python3 \
    py3-pip \
    curl

# Install Python kafka client
RUN pip3 install --break-system-packages kafka-python-ng || pip3 install kafka-python-ng

# Copy test scripts
COPY shared/ /opt/kafka-perf/shared/
COPY scenario-1-distributed/ /opt/kafka-perf/scenario-1-distributed/
COPY scenario-2-centralized/ /opt/kafka-perf/scenario-2-centralized/

WORKDIR /opt/kafka-perf

# Make scripts executable
RUN chmod +x /opt/kafka-perf/shared/*.sh /opt/kafka-perf/shared/*.py \
    /opt/kafka-perf/scenario-1-distributed/*.sh \
    /opt/kafka-perf/scenario-2-centralized/*.sh
