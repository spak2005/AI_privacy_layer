import httpx
import logging
from typing import Dict, Any
from app.config import ANTHROPIC_BASE_URL

logger = logging.getLogger(__name__)


async def forward_to_anthropic(request_body: Dict[str, Any], api_key: str) -> Dict[str, Any]:
    """
    Forward request to Anthropic API.
    
    Args:
        request_body: The request body from the user
        api_key: User's Anthropic API key from X-Target-API-Key header
        
    Returns:
        Anthropic API response as dict
    """
    headers = {
        "x-api-key": api_key,
        "anthropic-version": "2023-06-01",
        "Content-Type": "application/json"
    }
    
    logger.info(f"[PROXY] Forwarding request to Anthropic API")
    
    async with httpx.AsyncClient(timeout=60.0) as client:
        response = await client.post(
            ANTHROPIC_BASE_URL,
            json=request_body,
            headers=headers
        )
        
        response.raise_for_status()
        return response.json()

