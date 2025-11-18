#!/bin/bash

# Quick test script for OpenAI proxy
# Loads API key from .env file or environment variable

# Try to load from .env file
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    echo "Please add it to .env file or set as environment variable"
    echo "Example: export OPENAI_API_KEY='sk-...'"
    exit 1
fi

echo "Testing OpenAI Proxy..."
echo ""

curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "messages": [
      {
        "role": "user",
        "content": "Say hello in one sentence!"
      }
    ],
    "max_tokens": 50
  }' | python3 -m json.tool

echo ""
echo "Test complete!"

