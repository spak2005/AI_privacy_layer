import httpx
import logging
from typing import Dict, Any, Tuple
from app.config import OPENAI_BASE_URL
from app.anonymization.tokenizer import get_tokenizer

logger = logging.getLogger(__name__)


async def forward_to_openai(request_body: Dict[str, Any], api_key: str) -> Tuple[Dict[str, Any], Dict[str, str]]:
    """
    Forward request to OpenAI API with conversation-scoped anonymization.
    
    Args:
        request_body: The request body from the user
        api_key: User's OpenAI API key from X-Target-API-Key header
        
    Returns:
        (response_dict, token_mappings)
        - response_dict: OpenAI API response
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
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    
    logger.info(f"[PROXY] Forwarding anonymized request to OpenAI API")
    
    # DEBUG: Log what we're sending to OpenAI (anonymized)
    if 'messages' in anonymized_body and anonymized_body['messages']:
        last_message = anonymized_body['messages'][-1]
        logger.warning(f"[DEBUG] 📤 SENDING TO OPENAI (anonymized): {last_message.get('content', '')}")
    
    async with httpx.AsyncClient(timeout=60.0) as client:
        response = await client.post(
            OPENAI_BASE_URL,
            json=anonymized_body,
            headers=headers
        )
        
        response.raise_for_status()
        response_data = response.json()
    
    # DEBUG: Log what we received from OpenAI (before de-anonymization)
    if 'choices' in response_data and response_data['choices']:
        openai_response = response_data['choices'][0].get('message', {}).get('content', '')
        logger.warning(f"[DEBUG] 📥 RECEIVED FROM OPENAI (with tokens): {openai_response}")
    
    # De-anonymize the response
    if 'choices' in response_data:
        for choice in response_data['choices']:
            if 'message' in choice and 'content' in choice['message']:
                original_response = choice['message']['content']
                deanonymized_response = tokenizer.deanonymize(original_response, all_token_mappings)
                choice['message']['content'] = deanonymized_response
                
                # DEBUG: Log what we're returning to user (de-anonymized)
                logger.warning(f"[DEBUG] 📨 RETURNING TO USER (de-anonymized): {deanonymized_response}")
    
    return response_data, all_token_mappings

