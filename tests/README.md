# Test Scripts

This directory contains test scripts for the AI Privacy Layer proxy service.

## Available Tests

### 1. General Proxy Tests (`test_proxy.sh`)
Basic tests for the proxy endpoints without requiring real API keys.

```bash
./tests/test_proxy.sh
```

### 2. OpenAI Test (`test_openai.sh`)
Test the OpenAI GPT-4 proxy endpoint with a real API key.

```bash
export OPENAI_API_KEY='sk-your-openai-key'
./tests/test_openai.sh
```

### 3. Anthropic Test (`test_anthropic.sh`)
Test the Anthropic Claude Sonnet 4 proxy endpoint with a real API key.

```bash
export ANTHROPIC_API_KEY='sk-ant-your-anthropic-key'
./tests/test_anthropic.sh
```

## Manual Testing

You can also test manually with curl:

**OpenAI:**
```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "messages": [{"role": "user", "content": "Hello!"}],
    "max_tokens": 50
  }'
```

**Anthropic:**
```bash
curl -X POST http://localhost:8000/v1/proxy/anthropic/messages \
  -H "X-Target-API-Key: YOUR_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "claude-sonnet-4-20250514",
    "max_tokens": 100,
    "messages": [{"role": "user", "content": "Hello!"}]
  }'
```

## What to Expect

**Successful Response:**
- Status 200
- JSON response from the LLM provider
- Server logs showing request flow

**Common Errors:**
- Missing API key: `{"detail": "Missing X-Target-API-Key header..."}`
- Invalid API key: Error from the LLM provider
- Server permission issues: `{"detail": "Internal server error: [Errno 1] Operation not permitted"}`
  - Solution: Restart server with `python3 -m uvicorn app.main:app --port 8000`

