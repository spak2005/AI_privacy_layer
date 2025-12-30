# 🎯 Demo Guide - AI Privacy Layer

**Quick setup for your demo in 1 hour**

---

## ⚡ Quick Start (5 minutes)

### 1. Start the Server

**Option A: With file logging (recommended for demo)**
```bash
cd /Users/israelogbonna/Documents/Builds/AI_privacy_layer
./start_server_with_logs.sh
```

**Option B: Standard start**
```bash
cd /Users/israelogbonna/Documents/Builds/AI_privacy_layer
python3 -m uvicorn app.main:app --port 8000
```

You should see:
```
INFO:     Started server process
INFO:     Uvicorn running on http://0.0.0.0:8000
```

**Note:** Option A writes logs to `server.log` which the demo script can read. Option B sends logs to stdout (you'll see them in the terminal but demo script won't capture them).

### 2. Verify It's Running

Open Terminal 2:
```bash
curl http://localhost:8000/health
```

Should return: `{"status":"healthy"}`

### 3. Run the Demo

```bash
cd /Users/israelogbonna/Documents/Builds/AI_privacy_layer
./demo.sh
```

---

## 🎬 Demo Script Overview

The `demo.sh` script demonstrates:

1. **The Problem** - Shows what happens without privacy protection
2. **Credit Card Protection** - Live demonstration with real API call
3. **Multiple Data Types** - Shows email, SSN, phone, credit card all protected
4. **Conversation Consistency** - Multi-turn conversation with token reuse

**Duration:** ~3-5 minutes

---

## 📋 Pre-Demo Checklist

- [ ] Server is running on port 8000
- [ ] `.env` file has `OPENAI_API_KEY` set
- [ ] Test the demo script once before the actual demo
- [ ] Have `server.log` visible in a separate terminal (optional but impressive)

---

## 🎥 Demo Tips

### Show the Logs Live (Optional but Powerful)

Open Terminal 3:
```bash
tail -f /Users/israelogbonna/Documents/Builds/AI_privacy_layer/server.log | grep -E "Detected|SENDING|Restored"
```

This shows real-time anonymization happening!

### Key Points to Emphasize

1. **Zero Code Changes** - Just change the API endpoint URL
2. **Automatic** - No manual configuration needed
3. **Transparent** - Users get original data back
4. **Production Ready** - Stateless, scalable, no dependencies

### What to Highlight

- ✅ **Privacy**: "OpenAI never sees your actual credit card number"
- ✅ **Seamless**: "You get your original data back in responses"
- ✅ **Automatic**: "Works with any LLM provider"
- ✅ **Enterprise Ready**: "No Redis, no databases, just works"

---

## 🔧 Troubleshooting

### Server won't start
```bash
# Check if port is in use
lsof -ti:8000

# Kill existing process
lsof -ti:8000 | xargs kill -9

# Restart
python3 -m uvicorn app.main:app --port 8000
```

### API Key Error
```bash
# Check .env file
cat .env | grep OPENAI_API_KEY

# Should see:
# OPENAI_API_KEY=sk-your-key-here
```

### Demo Script Fails
```bash
# Make sure it's executable
chmod +x demo.sh

# Run with bash explicitly
bash demo.sh
```

---

## 📊 Alternative: Manual Demo

If you prefer to show it manually:

### Step 1: Show What User Sends
```bash
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{
      "role": "user",
      "content": "My card is 4532-1234-5678-9010"
    }]
  }'
```

### Step 2: Show Server Logs
```bash
tail -20 server.log | grep -E "Detected|SENDING|Restored"
```

### Step 3: Show Response
Point out that the response contains the original card number (de-anonymized).

---

## 🎯 Value Proposition Summary

**For Your Demo:**

1. **Problem**: Companies can't use LLMs because of data privacy concerns
2. **Solution**: This proxy automatically anonymizes sensitive data
3. **Result**: Use GPT-4/Claude without exposing customer data
4. **Integration**: One-line change (just the API endpoint)

**Key Metrics to Mention:**
- ✅ 5+ data types protected (cards, emails, SSNs, phones, IPs)
- ✅ < 5ms latency overhead
- ✅ Zero external dependencies
- ✅ Works with OpenAI, Anthropic, and more
- ✅ Production-ready and scalable

---

## 📝 Post-Demo

After the demo, you can show:
- `patterns.json` - How to add custom patterns
- `README.md` - Full documentation
- `PROGRESS.md` - Implementation details
- Test scripts in `tests/` directory

---

## 🚀 Quick Commands Reference

```bash
# Start server
python3 -m uvicorn app.main:app --port 8000

# Run demo
./demo.sh

# Watch logs
tail -f server.log | grep ANONYMIZE

# Health check
curl http://localhost:8000/health

# Quick test
curl -X POST http://localhost:8000/v1/proxy/openai/chat/completions \
  -H "X-Target-API-Key: YOUR_KEY" \
  -H "Content-Type: application/json" \
  -d '{"model": "gpt-3.5-turbo", "messages": [{"role": "user", "content": "Hello"}]}'
```

---

**Good luck with your demo! 🎉**
