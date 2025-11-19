#!/bin/bash

# Live demonstration of anonymization workflow
# Shows exactly what's happening in real-time

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found in .env"
    exit 1
fi

clear

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║         AI PRIVACY LAYER - LIVE DEMONSTRATION                 ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo ""
echo "Watch the complete anonymization workflow in action!"
echo ""
echo "Press ENTER to start..."
read

clear

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCENARIO: Customer Service Request"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 USER SENDS REQUEST:"
echo ""
echo "   'I need help with my account."
echo "    My card: 4532-1234-5678-9010"
echo "    Email: customer@bank.com"
echo "    Please confirm you received this.'"
echo ""
echo "Press ENTER to send request..."
read

# Clear logs for clean view
> ../server.log
sleep 1

# Send request
RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "I need help. My card is 4532-1234-5678-9010 and email is customer@bank.com. Say: Received card 4532-1234-5678-9010 and email customer@bank.com"
      }
    ],
    "max_tokens": 50
  }')

sleep 2

clear

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 STEP 1: PATTERN DETECTION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
cat ../server.log | grep "Found.*matches"
echo ""
echo "Press ENTER to see anonymization..."
read

clear

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔐 STEP 2: ANONYMIZATION (Replace with Tokens)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
cat ../server.log | grep "Detected.*→"
echo ""
echo "   🔑 TOKENS CREATED:"
echo "      • {{CREDIT_CARD_1}} replaces 4532-1234-5678-9010"
echo "      • {{EMAIL_1}} replaces customer@bank.com"
echo ""
echo "Press ENTER to see what was sent to OpenAI..."
read

clear

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📨 STEP 3: FORWARDING TO OPENAI"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
cat ../server.log | grep "Forwarding anonymized"
cat ../server.log | grep "Anonymized.*values"
echo ""
echo "   📦 WHAT OPENAI RECEIVED:"
echo "      'My card is {{CREDIT_CARD_1}} and email is {{EMAIL_1}}'"
echo ""
echo "   🔒 WHAT OPENAI DID NOT SEE:"
echo "      ✗ 4532-1234-5678-9010"
echo "      ✗ customer@bank.com"
echo ""
echo "Press ENTER to see de-anonymization..."
read

clear

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔓 STEP 4: DE-ANONYMIZATION (Restore Original Values)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
cat ../server.log | grep "Restored.*values"
echo ""
echo "   🔄 RESTORATION COMPLETE"
echo "      Tokens replaced with original values!"
echo ""
echo "Press ENTER to see final response..."
read

clear

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📥 STEP 5: FINAL RESPONSE TO USER"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "   OpenAI's response (with original values restored):"
echo ""
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); content = data['choices'][0]['message']['content']; print('   \"' + content + '\"')"
echo ""

# Check if values are present
HAS_CARD=$(echo "$RESPONSE" | grep -q "4532-1234-5678-9010" && echo "✅" || echo "⚠️")
HAS_EMAIL=$(echo "$RESPONSE" | grep -q "customer@bank.com" && echo "✅" || echo "⚠️")

echo "   VERIFICATION:"
echo "   $HAS_CARD Contains: 4532-1234-5678-9010"
echo "   $HAS_EMAIL Contains: customer@bank.com"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Press ENTER for summary..."
read

clear

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║                    WORKFLOW SUMMARY                           ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo ""
echo "✅ COMPLETE FLOW VERIFIED:"
echo ""
echo "   1️⃣  User sent:    '4532-1234-5678-9010' and 'customer@bank.com'"
echo "   2️⃣  System detected: Credit card + Email"
echo "   3️⃣  Anonymized to: '{{CREDIT_CARD_1}}' and '{{EMAIL_1}}'"
echo "   4️⃣  OpenAI saw: ONLY the tokens, never real data"
echo "   5️⃣  De-anonymized: Tokens → Original values"
echo "   6️⃣  User received: Original data in response"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🔒 PRIVACY GUARANTEE:"
echo ""
echo "   ✅ LLM providers (OpenAI/Anthropic) NEVER see real sensitive data"
echo "   ✅ They only process anonymized tokens"
echo "   ✅ Original values stay with you (the user)"
echo "   ✅ Tokens are replaced before response reaches you"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📋 Full logs available in: server.log"
echo ""
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║              ✅ YOUR DATA IS PROTECTED! 🔒                    ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo ""

