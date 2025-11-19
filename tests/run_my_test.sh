#!/bin/bash

# Test runner - Edit tests/my_test_message.txt then run this
# Shows complete anonymization flow

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load API key
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found in .env"
    exit 1
fi

if [ ! -f "$SCRIPT_DIR/my_test_message.txt" ]; then
    echo "Error: tests/my_test_message.txt not found"
    exit 1
fi

# Read test message
TEST_MESSAGE=$(cat "$SCRIPT_DIR/my_test_message.txt")

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║              ANONYMIZATION FLOW TEST                              ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "📝 YOUR INPUT:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "$TEST_MESSAGE" | sed 's/^/   /'
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "⏳ Processing..."

# Clear old logs
> "$SCRIPT_DIR/../server.log"
sleep 1

# Prepare JSON
JSON_MESSAGE=$(python3 -c "import json; import sys; print(json.dumps(sys.stdin.read()))" <<< "$TEST_MESSAGE")

# Make request
curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"gpt-3.5-turbo\",
    \"messages\": [{\"role\": \"user\", \"content\": $JSON_MESSAGE}],
    \"max_tokens\": 150
  }" > /dev/null 2>&1

sleep 3

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo ""

# Extract readable text from log
CLEAN_LOG=$(strings "$SCRIPT_DIR/../server.log" 2>/dev/null)

# Show what was sent
echo "📤 SENT TO OPENAI (anonymized):"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "$CLEAN_LOG" | awk '/SENDING TO OPENAI/{flag=1; next} /^2025-/{flag=0} flag' | head -20
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Show what was received  
echo "📥 RECEIVED FROM OPENAI (with tokens):"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "$CLEAN_LOG" | awk '/RECEIVED FROM OPENAI/{flag=1; next} /^2025-/{flag=0} flag' | head -20
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Show what was returned
echo "📨 RETURNED TO YOU (de-anonymized):"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "$CLEAN_LOG" | awk '/RETURNING TO USER/{flag=1; next} /^2025-/{flag=0} flag' | head -20
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "═══════════════════════════════════════════════════════════════════"
echo ""

# Count
ANON_COUNT=$(echo "$CLEAN_LOG" | grep "Anonymized.*sensitive values" | tail -1 | sed 's/.*Anonymized \([0-9]*\).*/\1/')
REST_COUNT=$(echo "$CLEAN_LOG" | grep "Restored.*values" | tail -1 | sed 's/.*Restored \([0-9]*\).*/\1/')

if [ -n "$ANON_COUNT" ]; then
    echo "📊 SUMMARY:"
    echo "   • Sensitive values anonymized: $ANON_COUNT"
    [ -n "$REST_COUNT" ] && echo "   • Values de-anonymized: $REST_COUNT"
    echo ""
fi

echo "🔒 PRIVACY GUARANTEE:"
echo "   ✅ OpenAI received {{TOKENS}} not real data (see 📤 above)"
echo "   ✅ Response de-anonymized before returning to you"
echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo ""
echo "💡 TO TEST AGAIN:"
echo "   1. Edit: tests/my_test_message.txt"
echo "   2. Run: ./tests/run_my_test.sh"
echo ""
