#!/bin/bash

# Creates /dev/ttyVIRTUAL that mirrors /dev/ttyUSB0 and logs all traffic

REAL_PORT="/dev/ttyUSB0"
VIRTUAL_PORT="/tmp/ttyVIRTUAL"
LOG_FILE="radio_sniff.log"

echo "Setting up serial sniffer..."
echo "Real port: $REAL_PORT"
echo "Virtual port: $VIRTUAL_PORT (use this in your programming software)"
echo "Log file: $LOG_FILE"
echo ""
echo "Press Ctrl+C to stop"
echo ""

# Create virtual serial port that logs all bidirectional traffic
# Pass through modem control signals
socat -d -d -x \
  pty,raw,echo=0,link=$VIRTUAL_PORT,mode=666,waitslave \
  $REAL_PORT,b115200,raw,echo=0 \
  2>&1 | tee -a $LOG_FILE
