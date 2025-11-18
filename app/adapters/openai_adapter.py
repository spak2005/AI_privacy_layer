import httpx
import logging
from typing import Dict, Any
from app.config import OPENAI_BASE_URL

logger = logging.getLogger(__name__)


async def forward_to_openai(request_body: Dict[str, Any], api_key: str) -> Dict[str, Any]:
    """
    Forward request to OpenAI API.
    
    Args:
        request_body: The request body from the user
        api_key: User's OpenAI API key from X-Target-API-Key header
        
    Returns:
        OpenAI API response as dict
    """
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    
    logger.info(f"[PROXY] Forwarding request to OpenAI API")
    
    async with httpx.AsyncClient(timeout=60.0) as client:
        response = await client.post(
            OPENAI_BASE_URL,
            json=request_body,
            headers=headers
        )
        
        response.raise_for_status()
        return response.json()

