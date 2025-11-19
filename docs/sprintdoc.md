# Sprint 1: Core Proxy & Anonymization
## Implementation Plan

**Sprint Estimated Duration:** 3-4 weeks  
**Goal:** Build a working end-to-end proxy that anonymizes sensitive data before sending to LLM providers and de-anonymizes responses

---

## Sprint Overview

This sprint focuses on building the absolute core functionality of the AI Privacy Layer. By the end of this sprint, you should be able to:

1. Make API calls to your proxy service
2. Have those calls forwarded to OpenAI or Claude
3. Have sensitive data automatically detected and anonymized
4. Receive de-anonymized responses with original data restored

**What We're NOT Building:**
- ❌ Authentication/API keys
- ❌ User management
- ❌ Audit logging
- ❌ Rate limiting
- ❌ Web UI/dashboard
- ❌ Advanced analytics

---

## Sprint Breakdown

### **Phase 1: Basic Proxy & Routing** (Week 1)
**Objective:** Get requests flowing from user → your service → LLM provider → back to user

**What You're Building:**
A simple FastAPI service that accepts requests, forwards them to OpenAI or Claude, and returns the response.

**Success Criteria:**
- ✅ User can call `POST /v1/proxy/openai/chat/completions`
- ✅ Request is forwarded to OpenAI with user's API key
- ✅ Response from OpenAI is returned to user
- ✅ Same functionality works for Claude (`POST /v1/proxy/anthropic/messages`)

**Technical Requirements:**
1. FastAPI application with two endpoints
2. HTTP client to forward requests (use `httpx`)
3. Extract `X-Target-API-Key` header from user's request
4. Forward all request parameters to target LLM
5. Return LLM response unchanged

**Deliverables:**
- [ ] FastAPI project structure set up
- [ ] OpenAI proxy endpoint working
- [ ] Anthropic proxy endpoint working
- [ ] Basic error handling for failed LLM requests
- [ ] Manual test with curl/Postman successful

---

### **Phase 2: Anonymization Layer + Pattern Configuration** (Week 2-3)
**Objective:** Detect sensitive data in requests and replace with tokens before sending to LLM

**What You're Building:**
1. A pattern configuration system (JSON file)
2. Pattern detection engine (regex + optional NLP)
3. Token generation system
4. Text replacement logic

**Success Criteria:**
- ✅ Load patterns from `patterns.json` file
- ✅ Detect credit cards, emails, SSNs in request text
- ✅ Replace detected data with tokens like `{{EMAIL_1}}`, `{{CREDIT_CARD_1}}`
- ✅ Anonymized request is sent to LLM (LLM never sees real data)
- ✅ Can add new patterns to JSON file and they work immediately

**Technical Requirements:**

**2.1 Pattern Configuration (patterns.json)**
```json
{
  "patterns": [
    {
      "name": "credit_card",
      "type": "regex",
      "pattern": "\\b\\d{4}[-\\s]?\\d{4}[-\\s]?\\d{4}[-\\s]?\\d{4}\\b",
      "enabled": true
    },
    {
      "name": "ssn",
      "type": "regex",
      "pattern": "\\b\\d{3}-\\d{2}-\\d{4}\\b",
      "enabled": true
    },
    {
      "name": "email",
      "type": "regex",
      "pattern": "\\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Z|a-z]{2,}\\b",
      "enabled": true
    }
  ]
}
```

**2.2 Anonymization Engine**
- Load patterns on service startup
- Scan request message content for matches
- Generate unique tokens per detected entity
- Replace sensitive data with tokens
- Preserve context (non-sensitive text stays unchanged)

**2.3 Token Format**
- Use consistent format: `{{ENTITY_TYPE_INDEX}}`
- Examples: `{{CREDIT_CARD_1}}`, `{{EMAIL_1}}`, `{{SSN_1}}`
- Index increments per entity type within a request

**Deliverables:**
- [ ] `patterns.json` configuration file created
- [ ] Pattern loader module (reads JSON on startup)
- [ ] Regex-based detection engine
- [ ] Token generator (creates `{{TYPE_INDEX}}` tokens)
- [ ] Text replacement logic
- [ ] Integration with proxy endpoints
- [ ] Test: Send request with credit card, verify LLM receives `{{CREDIT_CARD_1}}`

---

### **Phase 3: Conversation-Scoped Token Consistency** (Week 3-4)
**Objective:** Ensure consistent token assignment across multi-turn conversations

**What You're Building:**
1. Conversation history scanning for sensitive data
2. Consistent token assignment (same value → same token)
3. Stateless processing (no external dependencies)

**Success Criteria:**
- ✅ Same sensitive value gets same token within a conversation
- ✅ Multi-turn conversations work correctly
- ✅ Token mappings maintained in-memory during request
- ✅ De-anonymization uses same mappings
- ✅ User receives response with real data restored

**Technical Requirements:**

**3.1 Conversation Scanning**
When a request contains multiple messages (conversation history):
1. Scan all user messages in order
2. Build a value→token mapping dictionary
3. Reuse tokens for repeated values
4. Process stateless (no persistence between requests)

**3.2 Token Consistency Implementation**
```python
# Example: Scan conversation for consistent tokenization
def anonymize_conversation(messages):
    seen_values = {}  # Track: value → token
    token_counters = {}
    
    for message in messages:
        if message['role'] == 'user':
            # Detect sensitive data
            for value in detect_patterns(message['content']):
                if value in seen_values:
                    # Reuse existing token
                    token = seen_values[value]
                else:
                    # Create new token
                    token = generate_token(type, counters)
                    seen_values[value] = token
                
                # Replace in text
                message['content'] = message['content'].replace(value, token)
    
    return messages, seen_values
```

**3.3 De-anonymization Flow**
1. LLM returns response with tokens
2. Use same token mappings from request processing (in-memory)
3. Find all tokens in response text (regex: `{{[A-Z_]+_\d+}}`)
4. Replace each token with original value from mappings
5. Return de-anonymized response to user
6. Discard mappings (stateless)

**3.4 Multi-Turn Example**
```
Request 1: "My card is 4532-1234-5678-9010"
→ Creates: {{CREDIT_CARD_1}}

Request 2 (with history):
  Message 1: "My card is 4532-1234-5678-9010"  ← Reuse {{CREDIT_CARD_1}}
  Message 2: "Got your card {{CREDIT_CARD_1}}"
  Message 3: "Verify card 4532-1234-5678-9010" ← Reuse {{CREDIT_CARD_1}}
  
All instances use same token!
```

**Deliverables:**
- [ ] Conversation scanning function
- [ ] Token reuse logic (value→token mapping)
- [ ] Update anonymization to use conversation-scoped approach
- [ ] De-anonymization using in-memory mappings
- [ ] Integration with OpenAI adapter
- [ ] Integration with Anthropic adapter
- [ ] Test: Multi-turn conversation with same value
- [ ] Test: Multiple sensitive values in conversation
- [ ] Test: Verify token consistency across messages

---

## Complete Request Flow (After Sprint 1)

```
┌─────────────────────────────────────────────────────────────┐
│ 1. USER SENDS REQUEST                                       │
│                                                             │
│ POST http://localhost:8000/v1/proxy/openai/chat/completions│
│ Headers: X-Target-API-Key: sk-xxx                          │
│ Body: {                                                     │
│   "model": "gpt-4",                                        │
│   "messages": [{                                           │
│     "role": "user",                                        │
│     "content": "Check card 4532-1234-5678-9010"           │
│   }]                                                        │
│ }                                                           │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ 2. YOUR SERVICE: ANONYMIZATION                              │
│                                                             │
│ • Generate session_id: req_1234567890_abc                  │
│ • Load patterns from patterns.json                         │
│ • Detect: "4532-1234-5678-9010" matches credit_card pattern│
│ • Generate token: {{CREDIT_CARD_1}}                        │
│ • Replace in text: "Check card {{CREDIT_CARD_1}}"         │
│ • Build in-memory mapping:                                 │
│   {"{{CREDIT_CARD_1}}": "4532-1234-5678-9010"}            │
│ • Keep mappings for de-anonymization                       │
│ • No external storage (stateless)                          │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ 3. FORWARD TO OPENAI                                        │
│                                                             │
│ POST https://api.openai.com/v1/chat/completions            │
│ Headers: Authorization: Bearer sk-xxx                       │
│ Body: {                                                     │
│   "model": "gpt-4",                                        │
│   "messages": [{                                           │
│     "role": "user",                                        │
│     "content": "Check card {{CREDIT_CARD_1}}"             │
│   }]                                                        │
│ }                                                           │
│                                                             │
│ NOTE: OpenAI never sees "4532-1234-5678-9010"             │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ 4. OPENAI RESPONDS                                          │
│                                                             │
│ Response: {                                                 │
│   "choices": [{                                            │
│     "message": {                                           │
│       "content": "Card {{CREDIT_CARD_1}} appears valid..." │
│     }                                                       │
│   }]                                                        │
│ }                                                           │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ 5. YOUR SERVICE: DE-ANONYMIZATION                           │
│                                                             │
│ • Use in-memory mappings from request processing           │
│ • Find token: {{CREDIT_CARD_1}}                            │
│ • Replace with: "4532-1234-5678-9010"                      │
│ • Return modified response to user                         │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ 6. USER RECEIVES DE-ANONYMIZED RESPONSE                     │
│                                                             │
│ Response: {                                                 │
│   "choices": [{                                            │
│     "message": {                                           │
│       "content": "Card 4532-1234-5678-9010 appears valid..."│
│     }                                                       │
│   }]                                                        │
│ }                                                           │
│                                                             │
│ SUCCESS: User gets full response with original data!       │
└─────────────────────────────────────────────────────────────┘
```

---

## Development Checklist

### Week 1: Proxy & Routing
- [ ] Initialize FastAPI project
- [ ] Create `main.py` with basic app setup
- [ ] Install dependencies: `fastapi`, `uvicorn`, `httpx`, `python-dotenv`
- [ ] Create `.env` file for configuration
- [ ] Implement OpenAI proxy endpoint
- [ ] Test OpenAI endpoint with curl
- [ ] Implement Anthropic proxy endpoint
- [ ] Test Anthropic endpoint with curl
- [ ] Add error handling for LLM failures
- [ ] Document API usage in README

### Week 2: Anonymization
- [ ] Create `patterns.json` with 3-5 common patterns
- [ ] Create `config.py` to load patterns on startup
- [ ] Create `core/pattern_matcher.py` for regex detection
- [ ] Create `core/token_manager.py` for token generation
- [ ] Create `core/anonymization.py` to orchestrate detection + replacement
- [ ] Test pattern detection with unit tests
- [ ] Integrate anonymization into proxy endpoints
- [ ] Test with curl: verify LLM receives anonymized data
- [ ] Add logging to see what's being detected

### Week 3: Conversation-Scoped Token Consistency
- [ ] Update tokenizer with `anonymize_conversation()` method
- [ ] Implement value→token mapping dictionary
- [ ] Add token reuse logic for repeated values
- [ ] Update OpenAI adapter to use conversation-scoped anonymization
- [ ] Update Anthropic adapter to use conversation-scoped anonymization  
- [ ] Test single message (should still work)
- [ ] Test multi-turn conversation with same value
- [ ] Test multi-turn conversation with multiple values
- [ ] Verify logs show "Reusing token" for repeated values
- [ ] Test de-anonymization works correctly

### Week 4: Testing & Polish
- [ ] Write unit tests for anonymization
- [ ] Write unit tests for de-anonymization
- [ ] Write integration test for full flow
- [ ] Test edge cases (no PII, multiple entities, etc.)
- [ ] Test error scenarios (LLM error, malformed data, etc.)
- [ ] Clean up code and add comments
- [ ] Update README with setup instructions
- [ ] Create sample test script for users

---

## Testing Strategy

### Manual Testing (During Development)

**Test 1: Basic Proxy (No Anonymization)**
```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_OPENAI_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "messages": [{"role": "user", "content": "Hello!"}]
  }'

# Expected: Get response from OpenAI
```

**Test 2: Anonymization Working**
```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_OPENAI_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "messages": [{
      "role": "user", 
      "content": "Check email john@example.com and card 4532-1234-5678-9010"
    }]
  }'

# Expected: 
# - Check logs to see "john@example.com" → {{EMAIL_1}}
# - Check logs to see "4532-1234-5678-9010" → {{CREDIT_CARD_1}}
# - Response contains original email and card number
```

**Test 3: Multiple Entities**
```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_OPENAI_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "messages": [{
      "role": "user",
      "content": "User alice@bank.com (SSN: 123-45-6789) used card 4532-1234-5678-9010. Another user bob@bank.com used card 5555-5555-5555-4444."
    }]
  }'

# Expected:
# - 2 emails detected: {{EMAIL_1}}, {{EMAIL_2}}
# - 1 SSN detected: {{SSN_1}}
# - 2 cards detected: {{CREDIT_CARD_1}}, {{CREDIT_CARD_2}}
# - Response has all original values restored
```

**Test 4: Conversation Token Consistency**
```bash
# Make a request with conversation history containing repeated values
# Expected: Same value always gets same token
# Check logs for "Reusing token" messages
```

### Automated Testing (Week 4)

**Unit Tests:**
```python
# test_anonymization.py
def test_credit_card_detection():
    text = "Card number is 4532-1234-5678-9010"
    result = anonymize(text)
    assert "{{CREDIT_CARD_1}}" in result
    assert "4532-1234-5678-9010" not in result

def test_multiple_emails():
    text = "Contact alice@example.com or bob@example.com"
    result = anonymize(text)
    assert "{{EMAIL_1}}" in result
    assert "{{EMAIL_2}}" in result

# test_deanonymization.py
def test_token_replacement():
    text = "User {{EMAIL_1}} used card {{CREDIT_CARD_1}}"
    mappings = {
        "{{EMAIL_1}}": "john@example.com",
        "{{CREDIT_CARD_1}}": "4532-1234-5678-9010"
    }
    result = deanonymize(text, mappings)
    assert "john@example.com" in result
    assert "4532-1234-5678-9010" in result
    assert "{{EMAIL_1}}" not in result
```

---

## Success Metrics

By the end of Sprint 1, you should be able to:

**Functional Requirements:**
- ✅ Proxy requests to OpenAI and Claude
- ✅ Detect 3+ types of sensitive data (email, credit card, SSN)
- ✅ Anonymize data before sending to LLM
- ✅ Maintain token consistency across conversations
- ✅ De-anonymize LLM responses
- ✅ Handle multiple entities in a single request
- ✅ Stateless processing (no external dependencies)

**Technical Requirements:**
- ✅ Clean, modular code structure
- ✅ Basic error handling
- ✅ Unit tests for core functions
- ✅ Integration test for full flow
- ✅ README with setup instructions

**Performance:**
- ✅ Anonymization adds < 200ms latency
- ✅ Pattern detection accuracy > 95%
- ✅ No crashes or data loss

---

## Key Files to Create

```
privacy-llm-proxy/
├── app/
│   ├── main.py                    # FastAPI app + proxy endpoints
│   ├── config.py                  # Load patterns.json
│   │
│   ├── api/
│   │   └── proxy.py              # Proxy route handlers
│   │
│   ├── core/
│   │   ├── anonymization.py      # Main anonymization logic
│   │   ├── deanonymization.py    # De-anonymization logic
│   │   ├── token_manager.py      # Token generation
│   │   └── pattern_matcher.py    # Pattern detection
│   │
│   ├── adapters/
│   │   ├── openai_adapter.py     # OpenAI API client
│   │   └── anthropic_adapter.py  # Anthropic API client
│   │
│   └── db/                        # (Optional for audit logs)
│       └── postgres.py           # PostgreSQL connection
│
├── tests/
│   ├── test_anonymization.py
│   ├── test_deanonymization.py
│   └── test_proxy.py
│
├── patterns.json                  # Pattern configuration
├── .env                          # Environment variables
├── requirements.txt              # Dependencies
└── README.md                     # Setup instructions
```

---

## Dependencies

```txt
# requirements.txt
fastapi==0.104.1
uvicorn==0.24.0
httpx==0.25.2
python-dotenv==1.0.0
pydantic==2.5.0
pytest==7.4.3          # For testing
```

---

## Environment Variables

```bash
# .env
# Service
PORT=8000
ENVIRONMENT=development
LOG_LEVEL=DEBUG

# No Redis needed for MVP - stateless processing
REDIS_PASSWORD=
REDIS_DB=0
TOKEN_TTL=3600
```

---

## Common Pitfalls to Avoid

1. **Don't over-engineer**: Keep it simple, no fancy abstractions yet
2. **Test incrementally**: Test each phase before moving to the next
3. **Use print/logging liberally**: You need to see what's being detected
4. **Start with one LLM**: Get OpenAI working perfectly before adding Claude
5. **Don't worry about performance yet**: Focus on correctness first
6. **Keep patterns simple**: Start with 3-5 patterns, add more later
7. **Handle errors gracefully**: LLM APIs can fail, handle malformed data

---

## Sprint Review Questions

At the end of Sprint 1, ask yourself:

1. Can I make a request with sensitive data and get a de-anonymized response?
2. Does the LLM actually receive anonymized data (verify in logs)?
3. Do repeated values get consistent tokens within conversations?
4. Can I add a new pattern to patterns.json and have it work immediately?
5. Does the system handle errors gracefully (LLM down, malformed requests)?
6. Are my tests passing?
7. Could someone else set this up using my README?

If you answer "yes" to all of these, Sprint 1 is complete! 🎉

---

## Next Steps After Sprint 1

**Sprint 2 would focus on:**
- Adding more LLM providers (Cohere, Gemini, etc.)
- Advanced pattern types (phone numbers, addresses, etc.)
- Better error messages and logging
- Performance optimization
- API key authentication (if needed)
- Simple web UI for testing

**But don't think about Sprint 2 yet!** Focus on getting Sprint 1 working perfectly first.

---

## Getting Help

**When you get stuck:**
1. Check the design doc for architecture reference
2. Look at similar open-source projects for inspiration
3. Test each component in isolation before integrating
4. Use print statements to debug what's happening
5. Start with the simplest case and add complexity gradually

**Remember:** The goal is a working prototype, not production-ready code. Focus on proving the concept works end-to-end.

Good luck! 🚀