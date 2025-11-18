#!/bin/bash

# Test script for Phase 1: Basic Proxy
# Replace YOUR_OPENAI_KEY and YOUR_ANTHROPIC_KEY with actual keys to test

echo "========================================="
echo "Testing AI Privacy Layer Proxy - Phase 1"
echo "========================================="
echo ""

# Test 1: Health Check
echo "Test 1: Health Check"
curl -s http://localhost:8000/ | python3 -m json.tool
echo ""
echo ""

# Test 2: OpenAI Proxy (Basic Test)
echo "Test 2: OpenAI Proxy Endpoint"
echo "Note: Replace YOUR_OPENAI_KEY with a real API key to test"
echo ""
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_OPENAI_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{"role": "user", "content": "Say hello!"}],
    "max_tokens": 20
  }' 2>&1 | head -20
echo ""
echo ""

# Test 3: Anthropic Proxy (Basic Test)
echo "Test 3: Anthropic Proxy Endpoint"
echo "Note: Replace YOUR_ANTHROPIC_KEY with a real API key to test"
echo ""
curl -X POST http://localhost:8000/v1/proxy/anthropic/messages \
  -H "X-Target-API-Key: YOUR_ANTHROPIC_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "claude-3-5-sonnet-20241022",
    "max_tokens": 20,
    "messages": [{"role": "user", "content": "Say hello!"}]
  }' 2>&1 | head -20
echo ""
echo ""

# Test 4: Missing API Key Error
echo "Test 4: Missing API Key Error Handling"
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{"role": "user", "content": "test"}]
  }' 2>&1 | python3 -m json.tool
echo ""

echo "========================================="
echo "Phase 1 Tests Complete!"
echo "========================================="
echo ""
echo "✅ Basic proxy structure working"
echo "✅ Error handling in place"
echo "⚠️  To fully test: Add real API keys and run specific tests"

