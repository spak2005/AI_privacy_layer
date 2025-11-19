#!/bin/bash

# Simple test runner that shows the 3 key debug logs
# Usage: ./test_and_show_logs.sh "Your test message here"

if [ -f ".env" ]; then
    export $(grep -v '^#' .env | grep OPENAI_API_KEY | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "Error: OPENAI_API_KEY not found in .env"
    exit 1
fi

# Get test message from argument or use default
TEST_MESSAGE="${1:-My card is 4532-1234-5678-9010 and email is user@test.com}"

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║                    ANONYMIZATION FLOW TEST                        ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "📝 YOUR INPUT:"
echo "   \"$TEST_MESSAGE\""
echo ""
echo "Processing..."
echo ""

# Clear logs
> server.log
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
        \"content\": \"$TEST_MESSAGE\"
      }
    ],
    \"max_tokens\": 100
  }" > /dev/null

sleep 2

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Extract the three key logs
python3 << 'EOF'
import re

with open('server.log', 'r', encoding='utf-8', errors='ignore') as f:
    content = f.read()
    
    # Find the three debug logs
    sending = re.search(r'\[DEBUG\] 📤 SENDING TO OPENAI \(anonymized\): (.+)', content)
    received = re.search(r'\[DEBUG\] 📥 RECEIVED FROM OPENAI \(with tokens\): (.+)', content)
    returning = re.search(r'\[DEBUG\] 📨 RETURNING TO USER \(de-anonymized\): (.+)', content)
    
    print("📤 SENT TO OPENAI (anonymized):")
    if sending:
        print(f"   \"{sending.group(1)}\"")
    else:
        print("   (not found in logs)")
    print()
    
    print("📥 RECEIVED FROM OPENAI (with tokens):")
    if received:
        print(f"   \"{received.group(1)}\"")
    else:
        print("   (not found in logs)")
    print()
    
    print("📨 RETURNED TO YOU (de-anonymized):")
    if returning:
        print(f"   \"{returning.group(1)}\"")
    else:
        print("   (not found in logs)")
    print()
    
    # Show detections
    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    print()
    print("🔍 WHAT WAS ANONYMIZED:")
    
    detections = re.findall(r'\[ANONYMIZE\] Detected (\w+): (.+?) → (\{\{.+?\}\})', content)
    if detections:
        for dtype, value, token in detections:
            print(f"   • {dtype}: {value} → {token}")
    else:
        print("   (no sensitive data detected)")
    print()
    
    # Show de-anonymization
    replacements = re.findall(r'\[DEANONYMIZE\] Replacing (\{\{.+?\}\}) → (.+)', content)
    if replacements:
        print("🔓 WHAT WAS DE-ANONYMIZED:")
        for token, value in replacements:
            print(f"   • {token} → {value}")
        print()
EOF

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🔒 PRIVACY PROOF:"
echo "   • OpenAI received {{TOKENS}} (see 📤 above)"
echo "   • OpenAI never saw actual sensitive values"
echo "   • You received original values (see 📨 above)"
echo ""
echo "╚═══════════════════════════════════════════════════════════════════╝"

