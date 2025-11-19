#!/bin/bash

# Simple test to verify anonymization is working

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "Testing Anonymization with Credit Card..."
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Say: Your card 4532-1234-5678-9010 is valid"
      }
    ],
    "max_tokens": 30
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('Response:', data['choices'][0]['message']['content'])"

echo ""
echo "Check if '4532-1234-5678-9010' appears in the response above"
echo ""
echo "Now check server logs:"
tail -5 server.log | grep -E "(ANONYMIZE|CREDIT_CARD)"

