import logging
from fastapi import APIRouter, Header, HTTPException, Request
from typing import Optional
import httpx

from app.adapters.openai_adapter import forward_to_openai
from app.adapters.anthropic_adapter import forward_to_anthropic

logger = logging.getLogger(__name__)
router = APIRouter()


@router.post("/v1/proxy/openai/chat/completions")
async def proxy_openai(
    request: Request,
    x_target_api_key: Optional[str] = Header(None, alias="X-Target-API-Key")
):
    """
    Proxy endpoint for OpenAI chat completions.
    Forwards requests to OpenAI API with user's API key.
    """
    if not x_target_api_key:
        raise HTTPException(
            status_code=400,
            detail="Missing X-Target-API-Key header. Please provide your OpenAI API key."
        )
    
    try:
        request_body = await request.json()
        logger.info(f"[PROXY] Received OpenAI request for model: {request_body.get('model', 'unknown')}")
        
        response, token_mappings = await forward_to_openai(request_body, x_target_api_key)
        
        logger.info(f"[PROXY] Successfully received response from OpenAI (anonymized {len(token_mappings)} values)")
        return response
        
    except httpx.HTTPStatusError as e:
        logger.error(f"[PROXY] OpenAI API error: {e.response.status_code} - {e.response.text}")
        raise HTTPException(
            status_code=e.response.status_code,
            detail=f"OpenAI API error: {e.response.text}"
        )
    except httpx.RequestError as e:
        logger.error(f"[PROXY] Failed to connect to OpenAI API: {str(e)}")
        raise HTTPException(
            status_code=503,
            detail=f"Failed to connect to OpenAI API. Is the API reachable? Error: {str(e)}"
        )
    except Exception as e:
        logger.error(f"[PROXY] Unexpected error: {str(e)}")
        raise HTTPException(
            status_code=500,
            detail=f"Internal server error: {str(e)}"
        )


@router.post("/v1/proxy/anthropic/messages")
async def proxy_anthropic(
    request: Request,
    x_target_api_key: Optional[str] = Header(None, alias="X-Target-API-Key")
):
    """
    Proxy endpoint for Anthropic messages.
    Forwards requests to Anthropic API with user's API key.
    """
    if not x_target_api_key:
        raise HTTPException(
            status_code=400,
            detail="Missing X-Target-API-Key header. Please provide your Anthropic API key."
        )
    
    try:
        request_body = await request.json()
        logger.info(f"[PROXY] Received Anthropic request for model: {request_body.get('model', 'unknown')}")
        
        response, token_mappings = await forward_to_anthropic(request_body, x_target_api_key)
        
        logger.info(f"[PROXY] Successfully received response from Anthropic (anonymized {len(token_mappings)} values)")
        return response
        
    except httpx.HTTPStatusError as e:
        logger.error(f"[PROXY] Anthropic API error: {e.response.status_code} - {e.response.text}")
        raise HTTPException(
            status_code=e.response.status_code,
            detail=f"Anthropic API error: {e.response.text}"
        )
    except httpx.RequestError as e:
        logger.error(f"[PROXY] Failed to connect to Anthropic API: {str(e)}")
        raise HTTPException(
            status_code=503,
            detail=f"Failed to connect to Anthropic API. Is the API reachable? Error: {str(e)}"
        )
    except Exception as e:
        logger.error(f"[PROXY] Unexpected error: {str(e)}")
        raise HTTPException(
            status_code=500,
            detail=f"Internal server error: {str(e)}"
        )

