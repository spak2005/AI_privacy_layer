#!/bin/bash

# Test script for NER (Named Entity Recognition) functionality
# Tests that person names, organizations, and locations are detected

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
    export $(grep -v '^#' "$SCRIPT_DIR/../.env" | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found"
    exit 1
fi

echo "========================================="
echo "Testing NER (Named Entity Recognition)"
echo "========================================="
echo ""
echo "This test verifies that spaCy NER detects:"
echo "  - Person names (PERSON)"
echo "  - Organizations (ORG)"
echo "  - Locations (LOCATION)"
echo ""
echo "========================================="
echo ""

# Test 1: Person names
echo "🧑 Test 1: Person Name Detection"
echo "----------------------------------------------"
echo "Sending: 'John Smith sent an email to Sarah Johnson'"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "John Smith sent an email to Sarah Johnson about the meeting tomorrow."
      }
    ],
    "max_tokens": 50
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('Response:', data['choices'][0]['message']['content'][:100] + '...' if len(data['choices'][0]['message']['content']) > 100 else data['choices'][0]['message']['content'])" 2>/dev/null || echo "Request failed"

echo ""
echo "📋 Check logs for PERSON detection:"
tail -20 "$SCRIPT_DIR/../server.log" | grep -E "PERSON|NER" | tail -5
echo ""
echo "----------------------------------------------"
sleep 2

# Test 2: Mixed - Person + Organization + Location
echo ""
echo "🏢 Test 2: Person + Organization + Location"
echo "----------------------------------------------"
echo "Sending: 'Elon Musk works at Tesla in California'"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Elon Musk works at Tesla in California. He founded SpaceX too."
      }
    ],
    "max_tokens": 50
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('Response:', data['choices'][0]['message']['content'][:100] + '...')" 2>/dev/null || echo "Request failed"

echo ""
echo "📋 Check logs for entity detection:"
tail -30 "$SCRIPT_DIR/../server.log" | grep -E "PERSON|ORG|LOCATION|NER" | tail -8
echo ""
echo "----------------------------------------------"
sleep 2

# Test 3: NER + Regex combined
echo ""
echo "🔀 Test 3: NER + Regex Combined (Name + Email + Credit Card)"
echo "----------------------------------------------"
echo "Sending: Person name + email + credit card in same message"
echo ""

curl -s -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "Michael Johnson called. His email is michael@example.com and his card is 4532-1234-5678-9010."
      }
    ],
    "max_tokens": 80
  }' | python3 -c "import sys, json; data = json.load(sys.stdin); print('Response:', data['choices'][0]['message']['content'])" 2>/dev/null || echo "Request failed"

echo ""
echo "📋 Check logs for parallel detection:"
tail -40 "$SCRIPT_DIR/../server.log" | grep -E "PERSON|EMAIL|CREDIT_CARD|PARALLEL|NER" | tail -10
echo ""
echo "----------------------------------------------"

echo ""
echo "========================================="
echo "✅ NER Tests Complete!"
echo "========================================="
echo ""
echo "Expected tokens:"
echo "  - {{PERSON_1}}, {{PERSON_2}} for names"
echo "  - {{ORG_1}} for organizations"
echo "  - {{LOCATION_1}} for places"
echo "  - {{EMAIL_1}}, {{CREDIT_CARD_1}} for regex patterns"
echo ""
echo "The regex and NER run in PARALLEL for performance!"
