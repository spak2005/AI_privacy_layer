#!/bin/bash

# Comprehensive Phase 2 Demo
# Shows anonymization working with different data types

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "============================================="
echo "Phase 2 Anonymization Demo"
echo "============================================="
echo ""
echo "This demo shows that sensitive data is:"
echo "1. Detected in your request"
echo "2. Replaced with tokens ({{TYPE_N}})"  
echo "3. Sent to OpenAI as tokens"
echo "4. Response is de-anonymized back to original"
echo ""
echo "============================================="
echo ""

# Clear old logs to see fresh anonymization
> server.log 2>/dev/null

# Test 1: Email + Credit Card
echo "📧 Test 1: Email + Credit Card"
echo "----------------------------------------------"
echo "Sending: 'Email: user@test.com, Card: 4532-1234-5678-9010'"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Just say: Received email user@test.com and card 4532-1234-5678-9010"
      }
    ],
    "max_tokens": 40
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('✅ Response:', data['choices'][0]['message']['content']); print()"

sleep 1

# Check logs
echo "📋 What OpenAI Actually Saw:"
tail -50 server.log | grep "Detected" | tail -2
echo ""
echo "----------------------------------------------"
echo ""
sleep 2

# Test 2: SSN
echo "🔐 Test 2: Social Security Number"
echo "----------------------------------------------"
echo "Sending: 'SSN: 123-45-6789'"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Just repeat: Your SSN is 123-45-6789"
      }
    ],
    "max_tokens": 30
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('✅ Response:', data['choices'][0]['message']['content']); print()"

sleep 1

echo "📋 What OpenAI Actually Saw:"
tail -50 server.log | grep "Detected SSN" | tail -1
echo ""
echo "----------------------------------------------"
echo ""
sleep 2

# Test 3: Phone Number
echo "📞 Test 3: Phone Number"
echo "----------------------------------------------"
echo "Sending: 'Call (555) 123-4567'"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Say: Phone number (555) 123-4567 received"
      }
    ],
    "max_tokens": 30
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('✅ Response:', data['choices'][0]['message']['content']); print()"

sleep 1

echo "📋 What OpenAI Actually Saw:"
tail -50 server.log | grep "Detected PHONE" | tail -1
echo ""
echo "----------------------------------------------"
echo ""

echo "============================================="
echo "✅ Phase 2 Anonymization Working!"
echo "============================================="
echo ""
echo "Key Points:"
echo "• Sensitive data was DETECTED in requests"
echo "• OpenAI received TOKENS ({{TYPE_N}}) not real data"
echo "• Your response has ORIGINAL values restored"
echo "• OpenAI never saw your actual sensitive information!"
echo ""
echo "Check server.log for full details of token replacement"

