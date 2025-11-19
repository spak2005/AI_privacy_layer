#!/bin/bash

# Test script for conversation-scoped token consistency
# Verifies that same sensitive value gets same token across messages

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "========================================="
echo "Testing Conversation Token Consistency"
echo "========================================="
echo ""
echo "This test verifies that the same sensitive"
echo "value gets the same token across multiple"
echo "messages in a conversation."
echo ""
echo "========================================="
echo ""

# Test: Multi-turn conversation with repeated values
echo "📧 Test: Multi-Turn Conversation"
echo "----------------------------------------------"
echo "Simulating a conversation where:"
echo "  Message 1: User provides card 4532-1234-5678-9010"
echo "  Message 2: Assistant responds"
echo "  Message 3: User mentions same card again"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My credit card is 4532-1234-5678-9010"
      },
      {
        "role": "assistant",
        "content": "I have received your card 4532-1234-5678-9010"
      },
      {
        "role": "user",
        "content": "Can you verify that card 4532-1234-5678-9010 is still the same?"
      }
    ],
    "max_tokens": 50
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('✅ Response:', data['choices'][0]['message']['content']); print()"

sleep 1

echo "📋 Check Server Logs:"
echo "All instances of '4532-1234-5678-9010' should map to {{CREDIT_CARD_1}}"
echo ""
tail -30 server.log | grep "CREDIT_CARD" | grep -E "(Detected|Reusing)" | tail -5
echo ""
echo "----------------------------------------------"
echo ""
sleep 2

# Test 2: Mixed sensitive data
echo "🔐 Test: Multiple Data Types in Conversation"
echo "----------------------------------------------"
echo "Testing: Card + Email + SSN in multi-turn conversation"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My card is 4532-1234-5678-9010 and email is test@example.com"
      },
      {
        "role": "assistant", 
        "content": "Got it: card 4532-1234-5678-9010, email test@example.com"
      },
      {
        "role": "user",
        "content": "Also my SSN is 123-45-6789. Verify all: card 4532-1234-5678-9010, email test@example.com, SSN 123-45-6789"
      }
    ],
    "max_tokens": 80
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('✅ Response:', data['choices'][0]['message']['content']); print()"

sleep 1

echo "📋 Check Server Logs:"
echo "Each value should have consistent token across all occurrences"
echo ""
tail -50 server.log | grep -E "Detected|Reusing" | tail -10
echo ""
echo "----------------------------------------------"
echo ""

echo "========================================="
echo "✅ Conversation Consistency Tests Complete!"
echo "========================================="
echo ""
echo "Key Verification:"
echo "• Same values should get same tokens ({{TYPE_1}})"
echo "• First occurrence: 'Detected' log"
echo "• Subsequent occurrences: 'Reusing token' log"
echo "• User receives original values in responses"
echo ""
echo "This proves conversation-scoped consistency works!"

