#!/bin/bash

# Test script for Phase 2: Anonymization
# Tests that sensitive data is anonymized before sending to LLMs

# Try to load from .env file
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    echo "Please add it to .env file or set as environment variable"
    exit 1
fi

echo "========================================="
echo "Testing Phase 2: Anonymization"
echo "========================================="
echo ""

# Test 1: Credit Card Anonymization
echo "Test 1: Credit Card Anonymization"
echo "Sending: 'My credit card is 4532-1234-5678-9010'"
echo ""
curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My credit card is 4532-1234-5678-9010. Can you repeat it back to me?"
      }
    ],
    "max_tokens": 50
  }' | python3 -m json.tool
echo ""
echo ""

# Test 2: Email Anonymization
echo "Test 2: Email Anonymization"
echo "Sending: 'Contact me at john.doe@example.com'"
echo ""
curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My email is john.doe@example.com. Please confirm you received it."
      }
    ],
    "max_tokens": 50
  }' | python3 -m json.tool
echo ""
echo ""

# Test 3: Multiple Sensitive Data Types
echo "Test 3: Multiple Sensitive Data Types"
echo "Sending: Credit card, SSN, and email together"
echo ""
curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Here is my info: Card: 4532-1234-5678-9010, SSN: 123-45-6789, Email: user@company.com"
      }
    ],
    "max_tokens": 100
  }' | python3 -m json.tool
echo ""
echo ""

# Test 4: Phone Number
echo "Test 4: Phone Number Anonymization"
echo "Sending: 'Call me at (555) 123-4567'"
echo ""
curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-KEY: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My phone number is (555) 123-4567"
      }
    ],
    "max_tokens": 50
  }' | python3 -m json.tool
echo ""

echo "========================================="
echo "Anonymization Tests Complete!"
echo "========================================="
echo ""
echo "Check the responses above:"
echo "✓ Original sensitive data should appear in responses"
echo "✓ Check server logs to verify tokens were used internally"

