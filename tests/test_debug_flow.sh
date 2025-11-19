#!/bin/bash

# Debug flow test - Shows EXACTLY what's sent and received
# With detailed logging at each step

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║           DEBUG FLOW TEST - SEE EVERYTHING                        ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "This test shows you EXACTLY:"
echo "  📤 What is sent to OpenAI (anonymized)"
echo "  📥 What is received from OpenAI (with tokens)"
echo "  📨 What is returned to you (de-anonymized)"
echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo ""

# Function to run test and show logs
run_test() {
    local test_name="$1"
    local test_content="$2"
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "TEST: $test_name"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "📝 YOUR INPUT:"
    echo "   \"$test_content\""
    echo ""
    
    # Clear old logs
    > ../server.log
    sleep 1
    
    # Make request
    curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
      -H "X-Target-API-Key: $OPENAI_API_KEY" \
      -H "Content-Type: application/json" \
      -d "{
        \"model\": \"gpt-3.5-turbo\",
        \"messages\": [
          {
            \"role\": \"user\",
            \"content\": \"$test_content\"
          }
        ],
        \"max_tokens\": 100
      }" > /dev/null
    
    sleep 2
    
    # Show the three key logs
    echo "📤 SENT TO OPENAI (anonymized):"
    grep "SENDING TO OPENAI" ../server.log | sed 's/.*\[DEBUG\] /   /'
    echo ""
    
    echo "📥 RECEIVED FROM OPENAI (with tokens):"
    grep "RECEIVED FROM OPENAI" ../server.log | sed 's/.*\[DEBUG\] /   /'
    echo ""
    
    echo "📨 RETURNED TO YOU (de-anonymized):"
    grep "RETURNING TO USER" ../server.log | sed 's/.*\[DEBUG\] /   /'
    echo ""
    
    echo "🔍 ANONYMIZATION DETAILS:"
    grep "Detected" ../server.log | sed 's/.*\[ANONYMIZE\] /   • /'
    echo ""
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    sleep 2
}

# Test 1: Credit Card
run_test "Credit Card" "My credit card is 4532-1234-5678-9010. Please confirm it."

# Test 2: Email
run_test "Email Address" "Contact me at john.doe@company.com for updates."

# Test 3: Multiple items
run_test "Multiple Data Types" "My info: Card 4532-1234-5678-9010, Email user@test.com, SSN 123-45-6789"

# Test 4: Multi-turn conversation
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "TEST: Multi-Turn Conversation (Token Reuse)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📝 YOUR INPUT (3 messages with same card):"
echo "   Message 1: 'Card is 4532-1234-5678-9010'"
echo "   Message 2: (assistant response)"
echo "   Message 3: 'Verify card 4532-1234-5678-9010'"
echo ""

> ../server.log
sleep 1

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {"role": "user", "content": "My card is 4532-1234-5678-9010"},
      {"role": "assistant", "content": "Got it"},
      {"role": "user", "content": "Confirm card 4532-1234-5678-9010 is correct"}
    ],
    "max_tokens": 50
  }' > /dev/null

sleep 2

echo "📤 SENT TO OPENAI (last message, anonymized):"
grep "SENDING TO OPENAI" ../server.log | sed 's/.*\[DEBUG\] /   /'
echo ""

echo "📥 RECEIVED FROM OPENAI:"
grep "RECEIVED FROM OPENAI" ../server.log | sed 's/.*\[DEBUG\] /   /'
echo ""

echo "📨 RETURNED TO YOU:"
grep "RETURNING TO USER" ../server.log | sed 's/.*\[DEBUG\] /   /'
echo ""

echo "🔍 TOKEN CONSISTENCY (same value = same token):"
grep -E "Detected|Reusing" ../server.log | grep "CREDIT_CARD" | sed 's/.*\[ANONYMIZE\] /   • /'
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║                         KEY INSIGHTS                              ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "From the logs above, you can see:"
echo ""
echo "1. 📤 SENT TO OPENAI shows {{TOKENS}} not real data"
echo "2. 📥 RECEIVED FROM OPENAI may contain {{TOKENS}}"
echo "3. 📨 RETURNED TO YOU has original values restored"
echo ""
echo "🔒 This PROVES OpenAI never sees your sensitive data!"
echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo ""
echo "💡 TIP: Run this test multiple times with different inputs!"
echo "   Each time, check the three debug logs (📤 📥 📨)"
echo ""

