import httpx
import logging
from typing import Dict, Any, Tuple
from app.config import ANTHROPIC_BASE_URL
from app.anonymization.tokenizer import get_tokenizer

logger = logging.getLogger(__name__)


async def forward_to_anthropic(request_body: Dict[str, Any], api_key: str) -> Tuple[Dict[str, Any], Dict[str, str]]:
    """
    Forward request to Anthropic API with conversation-scoped anonymization.
    
    Args:
        request_body: The request body from the user
        api_key: User's Anthropic API key from X-Target-API-Key header
        
    Returns:
        (response_dict, token_mappings)
        - response_dict: Anthropic API response
        - token_mappings: Mappings from tokens to original values
    """
    tokenizer = get_tokenizer()
    
    # Anonymize entire conversation at once for consistent token assignment
    anonymized_body = request_body.copy()
    all_token_mappings = {}
    
    if 'messages' in request_body:
        # Use conversation-scoped anonymization for consistency
        anonymized_messages, all_token_mappings = tokenizer.anonymize_conversation(
            request_body['messages']
        )
        anonymized_body['messages'] = anonymized_messages
    
    headers = {
        "x-api-key": api_key,
        "anthropic-version": "2023-06-01",
        "Content-Type": "application/json"
    }
    
    logger.info(f"[PROXY] Forwarding anonymized request to Anthropic API")
    
    # DEBUG: Log what we're sending to Anthropic (anonymized)
    if 'messages' in anonymized_body and anonymized_body['messages']:
        last_message = anonymized_body['messages'][-1]
        logger.warning(f"[DEBUG] 📤 SENDING TO ANTHROPIC (anonymized): {last_message.get('content', '')}")
    
    async with httpx.AsyncClient(timeout=60.0) as client:
        response = await client.post(
            ANTHROPIC_BASE_URL,
            json=anonymized_body,
            headers=headers
        )
        
        response.raise_for_status()
        response_data = response.json()
    
    # DEBUG: Log what we received from Anthropic (before de-anonymization)
    if 'content' in response_data and response_data['content']:
        anthropic_response = response_data['content'][0].get('text', '')
        logger.warning(f"[DEBUG] 📥 RECEIVED FROM ANTHROPIC (with tokens): {anthropic_response}")
    
    # De-anonymize the response
    if 'content' in response_data:
        for content_block in response_data['content']:
            if content_block.get('type') == 'text' and 'text' in content_block:
                original_response = content_block['text']
                deanonymized_response = tokenizer.deanonymize(original_response, all_token_mappings)
                content_block['text'] = deanonymized_response
                
                # DEBUG: Log what we're returning to user (de-anonymized)
                logger.warning(f"[DEBUG] 📨 RETURNING TO USER (de-anonymized): {deanonymized_response}")
    
    return response_data, all_token_mappings

