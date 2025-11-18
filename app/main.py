import logging
from fastapi import FastAPI
from app.api.proxy import router as proxy_router
from app.config import ENVIRONMENT, LOG_LEVEL

# Configure logging
logging.basicConfig(
    level=getattr(logging, LOG_LEVEL),
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)

logger = logging.getLogger(__name__)

# Create FastAPI app
app = FastAPI(
    title="AI Privacy Layer Proxy",
    description="Transparent proxy for LLM APIs with data anonymization",
    version="0.1.0"
)

# Include routers
app.include_router(proxy_router)


@app.get("/")
async def root():
    """Health check endpoint"""
    return {
        "status": "ok",
        "service": "AI Privacy Layer Proxy",
        "environment": ENVIRONMENT,
        "version": "0.1.0"
    }


@app.get("/health")
async def health_check():
    """Health check for monitoring"""
    return {"status": "healthy"}


if __name__ == "__main__":
    import uvicorn
    from app.config import PORT
    
    logger.info(f"Starting AI Privacy Layer Proxy on port {PORT}")
    uvicorn.run(app, host="0.0.0.0", port=PORT)

