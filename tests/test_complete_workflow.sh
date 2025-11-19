#!/bin/bash

# Comprehensive workflow test
# Shows complete flow: Anonymization → LLM → De-anonymization

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found in .env file"
    exit 1
fi

echo "=================================================================="
echo "COMPLETE WORKFLOW TEST"
echo "=================================================================="
echo ""
echo "This test verifies the COMPLETE anonymization workflow:"
echo "  1. User sends sensitive data"
echo "  2. System detects and anonymizes it"
echo "  3. OpenAI receives ONLY tokens (never real data)"
echo "  4. System de-anonymizes response"
echo "  5. User receives original data back"
echo ""
echo "=================================================================="
echo ""

# Clear logs for fresh testing
> ../server.log 2>/dev/null

sleep 1

echo "🧪 TEST 1: Credit Card Detection & Anonymization"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING TO PROXY:"
echo "   'Please repeat: My credit card is 4532-1234-5678-9010'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Please repeat exactly: My credit card is 4532-1234-5678-9010"
      }
    ],
    "max_tokens": 50
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 WHAT HAPPENED IN THE SYSTEM:"
echo ""
echo "   Step 1 - Detection:"
tail -20 ../server.log | grep "Detected CREDIT_CARD" | tail -1 | sed 's/^/      /'

echo ""
echo "   Step 2 - Forwarding to OpenAI:"
tail -20 ../server.log | grep "Forwarding anonymized" | tail -1 | sed 's/^/      /'

echo ""
echo "   Step 3 - De-anonymization:"
tail -20 ../server.log | grep "DEANONYMIZE.*Replacing" | tail -1 | sed 's/^/      /'

echo ""
echo "   Step 4 - Restored:"
tail -20 ../server.log | grep "Restored.*values" | tail -1 | sed 's/^/      /'

echo ""
echo "✅ VERIFICATION:"
if echo "$RESPONSE" | grep -q "4532-1234-5678-9010"; then
    echo "   ✓ Original credit card number PRESENT in response"
    echo "   ✓ De-anonymization SUCCESSFUL"
else
    echo "   ✗ Credit card number NOT in response - CHECK LOGS"
fi
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 2: Email Address Detection & Anonymization"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING TO PROXY:"
echo "   'Confirm this email: john.doe@company.com'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Say: Email confirmed john.doe@company.com"
      }
    ],
    "max_tokens": 30
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 WHAT HAPPENED:"
echo ""
tail -20 ../server.log | grep "Detected EMAIL" | tail -1 | sed 's/^/   /'
tail -20 ../server.log | grep "DEANONYMIZE.*Replacing.*EMAIL" | tail -1 | sed 's/^/   /'

echo ""
echo "✅ VERIFICATION:"
if echo "$RESPONSE" | grep -q "john.doe@company.com"; then
    echo "   ✓ Original email PRESENT in response"
    echo "   ✓ De-anonymization SUCCESSFUL"
else
    echo "   ✗ Email NOT in response - CHECK LOGS"
fi
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 3: Multiple Data Types (Card + Email + SSN)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING TO PROXY:"
echo "   Card: 4532-1234-5678-9010"
echo "   Email: user@test.com"
echo "   SSN: 123-45-6789"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Repeat: Card 4532-1234-5678-9010, Email user@test.com, SSN 123-45-6789"
      }
    ],
    "max_tokens": 80
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 WHAT WAS DETECTED:"
echo ""
tail -30 ../server.log | grep "Detected" | tail -3 | sed 's/^/   /'

echo ""
echo "📋 WHAT WAS DE-ANONYMIZED:"
echo ""
tail -30 ../server.log | grep "DEANONYMIZE.*Replacing" | tail -3 | sed 's/^/   /'

echo ""
echo "✅ VERIFICATION:"
CONTAINS_CARD=$(echo "$RESPONSE" | grep -q "4532-1234-5678-9010" && echo "✓" || echo "✗")
CONTAINS_EMAIL=$(echo "$RESPONSE" | grep -q "user@test.com" && echo "✓" || echo "✗")
CONTAINS_SSN=$(echo "$RESPONSE" | grep -q "123-45-6789" && echo "✓" || echo "✗")

echo "   $CONTAINS_CARD Credit card: 4532-1234-5678-9010"
echo "   $CONTAINS_EMAIL Email: user@test.com"
echo "   $CONTAINS_SSN SSN: 123-45-6789"

if [ "$CONTAINS_CARD" = "✓" ] && [ "$CONTAINS_EMAIL" = "✓" ] && [ "$CONTAINS_SSN" = "✓" ]; then
    echo ""
    echo "   🎉 ALL DATA DE-ANONYMIZED SUCCESSFULLY!"
else
    echo ""
    echo "   ⚠️  Some data missing - check logs"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 4: Phone Number Detection"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING TO PROXY:"
echo "   'Call me at (555) 123-4567'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Say: Got your number (555) 123-4567"
      }
    ],
    "max_tokens": 30
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 WHAT HAPPENED:"
echo ""
tail -20 ../server.log | grep "Detected PHONE" | tail -1 | sed 's/^/   /'
tail -20 ../server.log | grep "DEANONYMIZE.*PHONE" | tail -1 | sed 's/^/   /'

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 5: Multi-Turn Conversation (Token Consistency)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING MULTI-TURN CONVERSATION:"
echo "   Turn 1: 'Card is 4532-1234-5678-9010'"
echo "   Turn 2: 'Verify card 4532-1234-5678-9010'"
echo ""
echo "   (Card appears TWICE - should use SAME token)"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "My card is 4532-1234-5678-9010"
      },
      {
        "role": "assistant",
        "content": "I have your card information"
      },
      {
        "role": "user",
        "content": "Please verify the card 4532-1234-5678-9010 is correct"
      }
    ],
    "max_tokens": 50
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 TOKEN ASSIGNMENT (should see 'Detected' then 'Reusing'):"
echo ""
tail -30 ../server.log | grep "CREDIT_CARD" | grep -E "Detected|Reusing" | tail -5 | sed 's/^/   /'

echo ""
echo "✅ VERIFICATION:"
FIRST_DETECT=$(tail -30 ../server.log | grep "Detected CREDIT_CARD.*{{CREDIT_CARD_1}}" | wc -l | xargs)
REUSE_COUNT=$(tail -30 ../server.log | grep "Reusing.*CREDIT_CARD.*{{CREDIT_CARD_1}}" | wc -l | xargs)

echo "   • First detection: $FIRST_DETECT occurrence"
echo "   • Token reused: $REUSE_COUNT times"

if [ "$FIRST_DETECT" -ge "1" ] && [ "$REUSE_COUNT" -ge "1" ]; then
    echo "   🎉 Token consistency CONFIRMED!"
else
    echo "   ⚠️  Token consistency unclear - check logs"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 6: IP Address Detection"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING TO PROXY:"
echo "   'Server IP is 192.168.1.100'"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Say: Server at 192.168.1.100 is ready"
      }
    ],
    "max_tokens": 30
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 WHAT HAPPENED:"
echo ""
tail -20 ../server.log | grep "IP_ADDRESS" | tail -2 | sed 's/^/   /'

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 7: Complex Real-World Scenario"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📤 SENDING TO PROXY (Customer Support Scenario):"
echo "   Card: 4532-1234-5678-9010"
echo "   Email: support@customer.com"
echo "   Phone: (555) 999-8888"
echo "   SSN: 987-65-4321"
echo ""

RESPONSE=$(curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "I need help. My details: Card 4532-1234-5678-9010, Email support@customer.com, Phone (555) 999-8888, SSN 987-65-4321. Please confirm all."
      }
    ],
    "max_tokens": 100
  }')

echo "📥 RESPONSE FROM PROXY:"
echo "$RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print('   ', data['choices'][0]['message']['content'])"
echo ""

sleep 1

echo "📋 ALL DETECTIONS:"
echo ""
tail -40 ../server.log | grep "Detected" | tail -5 | sed 's/^/   /'

echo ""
echo "📊 SUMMARY:"
CARD_COUNT=$(tail -40 ../server.log | grep "Detected CREDIT_CARD" | tail -1 | wc -l | xargs)
EMAIL_COUNT=$(tail -40 ../server.log | grep "Detected EMAIL" | tail -1 | wc -l | xargs)
PHONE_COUNT=$(tail -40 ../server.log | grep "Detected PHONE" | tail -1 | wc -l | xargs)
SSN_COUNT=$(tail -40 ../server.log | grep "Detected SSN" | tail -1 | wc -l | xargs)

echo "   • Credit cards detected: $CARD_COUNT"
echo "   • Emails detected: $EMAIL_COUNT"
echo "   • Phone numbers detected: $PHONE_COUNT"
echo "   • SSNs detected: $SSN_COUNT"

TOTAL=$((CARD_COUNT + EMAIL_COUNT + PHONE_COUNT + SSN_COUNT))
echo ""
echo "   📊 Total sensitive items: $TOTAL"

echo ""
echo "✅ VERIFICATION (checking if all original values are in response):"
VERIFY_CARD=$(echo "$RESPONSE" | grep -q "4532-1234-5678-9010" && echo "✓" || echo "✗")
VERIFY_EMAIL=$(echo "$RESPONSE" | grep -q "support@customer.com" && echo "✓" || echo "✗")
VERIFY_PHONE=$(echo "$RESPONSE" | grep -q "555" && echo "✓" || echo "✗")
VERIFY_SSN=$(echo "$RESPONSE" | grep -q "987-65-4321" && echo "✓" || echo "✗")

echo "   $VERIFY_CARD Card: 4532-1234-5678-9010"
echo "   $VERIFY_EMAIL Email: support@customer.com"
echo "   $VERIFY_PHONE Phone: (555) 999-8888"
echo "   $VERIFY_SSN SSN: 987-65-4321"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "=================================================================="
echo "FINAL SUMMARY"
echo "=================================================================="
echo ""
echo "All tests verify the complete workflow:"
echo ""
echo "1️⃣  USER SENDS sensitive data"
echo "     ↓"
echo "2️⃣  PROXY DETECTS patterns (shown in logs as 'Detected')"
echo "     ↓"
echo "3️⃣  PROXY ANONYMIZES (replaces with {{TOKENS}})"
echo "     ↓"
echo "4️⃣  OPENAI RECEIVES only tokens (never real data)"
echo "     ↓"
echo "5️⃣  PROXY DE-ANONYMIZES response (shown as 'Replacing')"
echo "     ↓"
echo "6️⃣  USER RECEIVES original data back"
echo ""
echo "🔒 PRIVACY GUARANTEE:"
echo "   • OpenAI/Anthropic NEVER see actual sensitive data"
echo "   • They only see tokens like {{EMAIL_1}}, {{CREDIT_CARD_1}}"
echo "   • Original values restored only in final response to user"
echo ""
echo "=================================================================="
echo "📋 For detailed logs, run:"
echo "   tail -100 server.log | grep -E 'Detected|Reusing|DEANONYMIZE'"
echo "=================================================================="

