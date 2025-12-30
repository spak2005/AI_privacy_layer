# 🚀 Quick Demo - 30 Second Overview

## The Problem
```
❌ WITHOUT Privacy Layer:
   You → "My card is 4532-1234-5678-9010"
        ↓
   OpenAI → "My card is 4532-1234-5678-9010"
        ⚠️  Your sensitive data is exposed!
```

## The Solution
```
✅ WITH Privacy Layer:
   You → "My card is 4532-1234-5678-9010"
        ↓
   Privacy Layer → Detects & Anonymizes
        ↓
   OpenAI → "My card is {{CREDIT_CARD_1}}"
        ✅ Your data is protected!
        ↓
   Privacy Layer → De-anonymizes response
        ↓
   You → "My card is 4532-1234-5678-9010"
        ✅ Original data restored!
```

## What It Protects
- 💳 Credit Cards: `4532-1234-5678-9010` → `{{CREDIT_CARD_1}}`
- 📧 Emails: `user@example.com` → `{{EMAIL_1}}`
- 🔐 SSNs: `123-45-6789` → `{{SSN_1}}`
- 📞 Phone: `(555) 123-4567` → `{{PHONE_1}}`
- 🌐 IP Addresses: `192.168.1.1` → `{{IP_ADDRESS_1}}`

## Integration
**One line change:**
```python
# Before
openai.api_base = "https://api.openai.com/v1"

# After
openai.api_base = "http://your-proxy.com/v1/proxy/openai"
```

**That's it! Privacy protection is automatic.**

## Key Benefits
✅ **Zero Code Changes** - Just change the endpoint  
✅ **Automatic Detection** - Works out of the box  
✅ **Transparent** - Get original data back  
✅ **Production Ready** - Stateless, scalable  
✅ **Multi-Provider** - OpenAI, Anthropic, and more
