#!/bin/bash

# Start server with logs written to server.log file
# This ensures the demo script can read the logs

cd "$(dirname "$0")"

echo "🚀 Starting AI Privacy Layer with file logging..."
echo ""
echo "Logs will be written to: server.log"
echo "Press Ctrl+C to stop"
echo ""

# Clear old log file
> server.log 2>/dev/null || true

# Redirect both stdout and stderr to server.log with unbuffered output
PYTHONUNBUFFERED=1 python3 -m uvicorn app.main:app --port 8000 2>&1 | tee -a server.log
