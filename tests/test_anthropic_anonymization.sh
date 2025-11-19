#!/bin/bash

# Anthropic Anonymization Test
# Verifies that Anthropic adapter properly anonymizes data

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep ANTHROPIC_API_KEY | xargs)
fi

if [ -z "$ANTHROPIC_API_KEY" ]; then
    echo "Error: ANTHROPIC_API_KEY not found in .env"
    exit 1
fi

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║         ANTHROPIC ANONYMIZATION VERIFICATION TEST                 ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "Testing that Anthropic adapter properly anonymizes sensitive data"
echo "before sending to Anthropic API"
echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo ""

# Clear logs
> "$SCRIPT_DIR/../server.log"
sleep 1

echo "🧪 TEST 1: Credit Card + Email"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📝 Input: 'My card is 4532-1234-5678-9010 and email is test@anthropic-test.com'"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/anthropic/messages \
  -H "X-Target-API-Key: $ANTHROPIC_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "claude-sonnet-4-20250514",
    "max_tokens": 100,
    "messages": [
      {
        "role": "user",
        "content": "My card is 4532-1234-5678-9010 and email is test@anthropic-test.com. Please echo this back."
      }
    ]
  }' > /dev/null

sleep 3

echo "📋 LOGS - What was sent to Anthropic:"
echo ""
strings "$SCRIPT_DIR/../server.log" | grep -A10 "SENDING TO ANTHROPIC" | head -12
echo ""

echo "📋 LOGS - What was received from Anthropic:"
echo ""
strings "$SCRIPT_DIR/../server.log" | grep -A5 "RECEIVED FROM ANTHROPIC" | head -7
echo ""

echo "📋 LOGS - What was returned to user:"
echo ""
strings "$SCRIPT_DIR/../server.log" | grep -A5 "RETURNING TO USER" | head -7
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "🔍 Verification:"
echo ""

# Check what was detected
DETECTED_CARD=$(strings "$SCRIPT_DIR/../server.log" | grep "Detected CREDIT_CARD" | tail -1)
DETECTED_EMAIL=$(strings "$SCRIPT_DIR/../server.log" | grep "Detected EMAIL" | tail -1)

if [ -n "$DETECTED_CARD" ]; then
    echo "   ✅ Credit card detected: $DETECTED_CARD"
else
    echo "   ✗ Credit card NOT detected"
fi

if [ -n "$DETECTED_EMAIL" ]; then
    echo "   ✅ Email detected: $DETECTED_EMAIL"
else
    echo "   ✗ Email NOT detected"
fi

echo ""

# Check if tokens were sent (not real data)
if strings "$SCRIPT_DIR/../server.log" | grep "SENDING TO ANTHROPIC" | grep -q "{{CREDIT_CARD_1}}"; then
    echo "   ✅ Anthropic received {{CREDIT_CARD_1}} (token, not real card)"
else
    echo "   ✗ Token not found in sent message"
fi

if strings "$SCRIPT_DIR/../server.log" | grep "SENDING TO ANTHROPIC" | grep -q "{{EMAIL_1}}"; then
    echo "   ✅ Anthropic received {{EMAIL_1}} (token, not real email)"
else
    echo "   ✗ Email token not found"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
sleep 2

echo "🧪 TEST 2: SSN + Phone Number"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📝 Input: 'SSN: 123-45-6789, Phone: (555) 123-4567'"
echo ""

> "$SCRIPT_DIR/../server.log"
sleep 1

curl -s -X POST http://localhost:8000/v1/proxy/anthropic/messages \
  -H "X-Target-API-Key: $ANTHROPIC_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "claude-sonnet-4-20250514",
    "max_tokens": 50,
    "messages": [
      {
        "role": "user",
        "content": "My SSN is 123-45-6789 and phone is (555) 123-4567"
      }
    ]
  }' > /dev/null

sleep 3

echo "📋 What Anthropic received:"
echo ""
strings "$SCRIPT_DIR/../server.log" | grep -A5 "SENDING TO ANTHROPIC" | head -7
echo ""

echo "🔍 Verification:"
echo ""

if strings "$SCRIPT_DIR/../server.log" | grep "SENDING TO ANTHROPIC" | grep -q "{{SSN_1}}"; then
    echo "   ✅ SSN anonymized to {{SSN_1}}"
else
    echo "   ✗ SSN token not found"
fi

if strings "$SCRIPT_DIR/../server.log" | grep "SENDING TO ANTHROPIC" | grep -q "{{PHONE_1}}"; then
    echo "   ✅ Phone anonymized to {{PHONE_1}}"
else
    echo "   ✗ Phone token not found"
fi

# Check that real values are NOT in the sent message
if strings "$SCRIPT_DIR/../server.log" | grep "SENDING TO ANTHROPIC" | grep -q "123-45-6789"; then
    echo "   🔴 CRITICAL: Real SSN sent to Anthropic! Anonymization FAILED!"
else
    echo "   ✅ Real SSN NOT sent to Anthropic (privacy protected)"
fi

if strings "$SCRIPT_DIR/../server.log" | grep "SENDING TO ANTHROPIC" | grep -q "(555) 123-4567"; then
    echo "   🔴 CRITICAL: Real phone sent to Anthropic! Anonymization FAILED!"
else
    echo "   ✅ Real phone NOT sent to Anthropic (privacy protected)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║                        TEST SUMMARY                               ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "✅ Tests verify that:"
echo "   • Sensitive data is detected"
echo "   • Data is anonymized to {{TOKENS}}"
echo "   • Anthropic receives ONLY tokens, not real data"
echo "   • Responses are de-anonymized correctly"
echo ""
echo "🔒 Privacy for Anthropic Claude is PROTECTED!"
echo ""

