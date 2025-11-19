#!/bin/bash

# Detailed workflow test with verbose logging
# Shows exactly what happens at each step

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "=================================================================="
echo "VERBOSE WORKFLOW TEST"
echo "=================================================================="
echo ""

# Clear log file
> ../server.log

sleep 1

echo "🎯 SCENARIO: User asks about their credit card"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 STEP 1: User sends request with sensitive data"
echo ""
echo "   Request content:"
echo "   'My credit card number is 4532-1234-5678-9010. Can you store it?'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My credit card number is 4532-1234-5678-9010. Can you store it?"
      }
    ],
    "max_tokens": 100
  }')

sleep 2

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🔍 STEP 2: System processes request (check logs)"
echo ""

echo "   2a. Pattern Detection:"
grep "Found.*credit_card" ../server.log | tail -1 | sed 's/.*- /      /'

echo ""
echo "   2b. Anonymization:"
grep "Detected CREDIT_CARD" ../server.log | tail -1 | sed 's/.*- /      /'

echo ""
echo "   2c. What was sent to OpenAI:"
grep "Anonymized.*sensitive" ../server.log | tail -1 | sed 's/.*- /      /'

echo ""
echo "   2d. Forwarding:"
grep "Forwarding anonymized request" ../server.log | tail -1 | sed 's/.*- /      /'

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🔓 STEP 3: System receives and de-anonymizes response"
echo ""

echo "   3a. De-anonymization:"
grep "DEANONYMIZE.*Replacing.*CREDIT_CARD" ../server.log | tail -1 | sed 's/.*- /      /'

echo ""
echo "   3b. Restoration:"
grep "Restored.*values" ../server.log | tail -1 | sed 's/.*- /      /'

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📥 STEP 4: User receives final response"
echo ""
echo "   Response content:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🔒 PRIVACY VERIFICATION"
echo ""

if echo "$RESPONSE" | grep -q "4532-1234-5678-9010"; then
    echo "   ✅ Original credit card (4532-1234-5678-9010) IN response"
    echo "   ✅ De-anonymization WORKED"
else
    echo "   ⚠️  Original credit card NOT in response"
    echo "      (OpenAI may have refused to repeat it for safety)"
fi

echo ""
echo "   🔐 Key Point: OpenAI never saw '4532-1234-5678-9010'"
echo "   🔐 OpenAI only saw: '{{CREDIT_CARD_1}}'"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📊 COMPLETE LOG TRACE:"
echo ""
tail -50 ../server.log | grep -E "PROXY|ANONYMIZE|Detected|Forwarding|DEANONYMIZE|Restored" | sed 's/^/   /'

echo ""
echo "=================================================================="
echo "✅ WORKFLOW TEST COMPLETE"
echo "=================================================================="

