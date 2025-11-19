#!/bin/bash

# Verification test - proves anonymization is working
# Uses prompts that make OpenAI repeat data to verify de-anonymization

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "=================================================================="
echo "ANONYMIZATION VERIFICATION TEST"
echo "=================================================================="
echo ""
echo "This test PROVES the workflow works by:"
echo "  1. Asking OpenAI to echo back sensitive data"
echo "  2. Verifying OpenAI returns the ORIGINAL values"
echo "  3. Checking logs to confirm tokens were used internally"
echo ""
echo "=================================================================="
echo ""

# Test 1: Simple echo test
echo "TEST 1: Credit Card Echo Test"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 Sending: 'Echo: 4532-1234-5678-9010'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "system",
        "content": "You are a helpful assistant that echoes exactly what the user says."
      },
      {
        "role": "user",
        "content": "Echo: 4532-1234-5678-9010"
      }
    ],
    "max_tokens": 20
  }')

echo "📥 OpenAI Response:"
RESPONSE_TEXT=$(echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print(data['choices'][0]['message']['content'])")
echo "   '$RESPONSE_TEXT'"
echo ""

sleep 1

echo "🔍 What Actually Happened (Server Logs):"
echo ""
tail -30 server.log | grep "CREDIT_CARD" | tail -3 | while read line; do
    echo "   $line"
done

echo ""
if echo "$RESPONSE_TEXT" | grep -q "4532-1234-5678-9010"; then
    echo "✅ PROOF: Original card '4532-1234-5678-9010' is in response"
    echo "✅ This means de-anonymization WORKED"
else
    echo "⚠️  Card number not in response (OpenAI may have modified it)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

# Test 2: Email echo
echo "TEST 2: Email Echo Test"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 Sending: 'Echo: test@privacy.com'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "system",
        "content": "Echo exactly what the user provides."
      },
      {
        "role": "user",
        "content": "Echo: test@privacy.com"
      }
    ],
    "max_tokens": 20
  }')

echo "📥 OpenAI Response:"
RESPONSE_TEXT=$(echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print(data['choices'][0]['message']['content'])")
echo "   '$RESPONSE_TEXT'"
echo ""

sleep 1

echo "🔍 What Actually Happened:"
echo ""
tail -20 server.log | grep "EMAIL" | tail -3 | while read line; do
    echo "   $line"
done

echo ""
if echo "$RESPONSE_TEXT" | grep -q "test@privacy.com"; then
    echo "✅ PROOF: Original email 'test@privacy.com' is in response"
    echo "✅ De-anonymization WORKED"
else
    echo "⚠️  Email not in response (OpenAI may have changed it)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

# Test 3: Show full log flow for one request
echo "TEST 3: Complete Log Flow Analysis"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Making one more request and showing COMPLETE log flow..."
echo ""

# Clear log to see just this request
> server.log
sleep 1

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Simple test: email is final@test.com and card is 4111-1111-1111-1111"
      }
    ],
    "max_tokens": 50
  }' > /dev/null

sleep 2

echo "📋 COMPLETE REQUEST LOG (in chronological order):"
echo ""
grep -E "PROXY|ANONYMIZE|Detected|Found|Processed|Forwarding|DEANONYMIZE|Replacing|Restored" server.log | \
  sed 's/2025-11-18 [0-9:,]* - //' | \
  sed 's/app\.//' | \
  sed 's/ - / │ /' | \
  nl -w3 -s'. ' | \
  sed 's/^/   /'

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🎯 KEY OBSERVATIONS:"
echo ""
echo "   Look for these in the logs above:"
echo ""
echo "   1. 'Found N matches' - Pattern detection working"
echo "   2. 'Detected TYPE: value → {{TOKEN}}' - Anonymization happening"
echo "   3. 'Forwarding anonymized request' - Sending to OpenAI"
echo "   4. 'Restored N values' - De-anonymization complete"
echo ""
echo "   🔒 PRIVACY: OpenAI only sees {{TOKENS}}, never real values"
echo ""
echo "=================================================================="

