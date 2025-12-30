#!/bin/bash

# Quick check to ensure everything is ready for demo

echo "🔍 Checking Demo Readiness..."
echo ""

ERRORS=0

# Check 1: Server running
echo -n "1. Server running on port 8000... "
if curl -s http://localhost:8000/health > /dev/null 2>&1; then
    echo "✅"
else
    echo "❌"
    echo "   → Start with: python3 -m uvicorn app.main:app --port 8000"
    ERRORS=$((ERRORS + 1))
fi

# Check 2: API Key configured
echo -n "2. OpenAI API key configured... "
if [ -f ".env" ]; then
    if grep -q "OPENAI_API_KEY=" .env && ! grep -q "OPENAI_API_KEY=$" .env; then
        echo "✅"
    else
        echo "❌"
        echo "   → Add OPENAI_API_KEY=sk-your-key to .env file"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo "❌"
    echo "   → Create .env file with OPENAI_API_KEY=sk-your-key"
    ERRORS=$((ERRORS + 1))
fi

# Check 3: Demo script exists
echo -n "3. Demo script exists... "
if [ -f "demo.sh" ]; then
    if [ -x "demo.sh" ]; then
        echo "✅"
    else
        echo "⚠️  (not executable)"
        echo "   → Run: chmod +x demo.sh"
    fi
else
    echo "❌"
    ERRORS=$((ERRORS + 1))
fi

# Check 4: Patterns file exists
echo -n "4. Patterns configuration exists... "
if [ -f "patterns.json" ]; then
    if python3 -c "import json; json.load(open('patterns.json'))" > /dev/null 2>&1; then
        echo "✅"
    else
        echo "❌ (invalid JSON)"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo "❌"
    ERRORS=$((ERRORS + 1))
fi

echo ""

if [ $ERRORS -eq 0 ]; then
    echo "✅ All checks passed! Ready for demo."
    echo ""
    echo "Run the demo with:"
    echo "  ./demo.sh"
    echo ""
else
    echo "❌ $ERRORS issue(s) found. Please fix before demo."
    echo ""
    exit 1
fi
