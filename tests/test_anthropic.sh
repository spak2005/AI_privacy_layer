#!/bin/bash

# Quick test script for Anthropic Claude proxy
# Loads API key from .env file or environment variable

# Try to load from .env file
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep ANTHROPIC_API_KEY | xargs)
fi

if [ -z "$ANTHROPIC_API_KEY" ]; then
    echo "Error: ANTHROPIC_API_KEY not found"
    echo "Please add it to .env file or set as environment variable"
    echo "Example: export ANTHROPIC_API_KEY='sk-ant-...'"
    exit 1
fi

echo "Testing Anthropic Claude Proxy..."
echo ""

curl -X POST http://localhost:8000/v1/proxy/anthropic/messages \
  -H "X-Target-API-Key: $ANTHROPIC_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "claude-sonnet-4-20250514",
    "max_tokens": 100,
    "messages": [
      {
        "role": "user",
        "content": "Say hello in one sentence!"
      }
    ]
  }' | python3 -m json.tool

echo ""
echo "Test complete!"

