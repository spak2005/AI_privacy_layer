# AI Privacy Layer - MVP

A transparent proxy service that anonymizes sensitive data before sending to LLM providers (OpenAI, Claude) and de-anonymizes responses.

## Current Status: Phase 1 - Basic Proxy ✅

The proxy can forward requests to OpenAI and Anthropic without modification.

## Setup

### 1. Install Dependencies

```bash
pip install -r requirements.txt
```

### 2. Configure Environment

Copy `.env` and add your configuration (defaults should work for local development).

### 3. Run the Service

```bash
python -m app.main
```

Or with uvicorn:

```bash
uvicorn app.main:app --reload --port 8000
```

The service will start at `http://localhost:8000`

## Testing Phase 1

You can use the provided test script or test manually:

### Automated Tests

The test scripts automatically load API keys from your `.env` file:

```bash
# Test with OpenAI GPT-4
./tests/test_openai.sh

# Test with Anthropic Claude Sonnet 4
./tests/test_anthropic.sh

# Run general proxy tests (no API keys needed)
./tests/test_proxy.sh
```

**Note:** Make sure your API keys are in `.env`:
```
OPENAI_API_KEY=sk-your-key
ANTHROPIC_API_KEY=sk-ant-your-key
```

### Manual Tests

**Test OpenAI Proxy:**

```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_OPENAI_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{"role": "user", "content": "Hello!"}]
  }'
```

**Test Anthropic Proxy:**

```bash
curl -X POST http://localhost:8000/v1/proxy/anthropic/messages \
  -H "X-Target-API-Key: YOUR_ANTHROPIC_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "claude-3-5-sonnet-20241022",
    "max_tokens": 1024,
    "messages": [{"role": "user", "content": "Hello!"}]
  }'
```

**Test Error Handling (missing API key):**

```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{"role": "user", "content": "test"}]
  }'
# Expected: {"detail": "Missing X-Target-API-Key header..."}
```

## API Endpoints

- `GET /` - Health check
- `GET /health` - Health status
- `POST /v1/proxy/openai/chat/completions` - OpenAI chat completions proxy
- `POST /v1/proxy/anthropic/messages` - Anthropic messages proxy

## Next Steps

- **Phase 2**: Add anonymization layer (patterns.json, detection, tokenization)
- **Phase 3**: Add Redis token mapping and de-anonymization

## Architecture

```
User → Proxy Service → LLM Provider (OpenAI/Claude)
     ← Proxy Service ←
```

## Requirements

- Python 3.11+
- Redis (for Phase 3)

