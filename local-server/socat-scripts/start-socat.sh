#!/bin/sh
# Make sure socat runs in the background for multiple commands

# Forward HTTP
socat tcp-listen:8764,fork,reuseaddr tcp:192.168.1.23:554 &
# Forward HTTPS
socat tcp-listen:8765,fork,reuseaddr tcp:192.168.1.5:554 &
# Forward PostgreSQL
# Wait for all socat processes
wait

