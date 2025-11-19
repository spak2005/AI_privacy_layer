import re
import logging
from typing import Dict, Tuple, List
from app.anonymization.pattern_loader import get_pattern_loader

logger = logging.getLogger(__name__)


class Tokenizer:
    """
    Detects sensitive data and replaces with tokens.
    Generates mappings from tokens to original values.
    """
    
    def __init__(self):
        self.pattern_loader = get_pattern_loader()
        self.token_counters: Dict[str, int] = {}
    
    def anonymize(self, text: str, existing_mappings: Dict[str, str] = None) -> Tuple[str, Dict[str, str]]:
        """
        Anonymize sensitive data in text.
        
        Args:
            text: Original text containing sensitive data
            existing_mappings: Optional dict of value→token mappings to reuse
            
        Returns:
            (anonymized_text, token_mappings)
            - anonymized_text: Text with sensitive data replaced by tokens
            - token_mappings: Dict mapping tokens to original values
        """
        if not text:
            return text, {}
        
        # Use existing mappings to maintain consistency
        if existing_mappings is None:
            existing_mappings = {}
        
        # Reverse mapping: value → token for quick lookup
        value_to_token = {v: k for k, v in existing_mappings.items()}
        
        anonymized_text = text
        token_mappings = {}
        
        # Process each pattern
        patterns = self.pattern_loader.get_patterns()
        
        for pattern_config in patterns:
            pattern_type = pattern_config['type']
            regex_pattern = pattern_config['regex']
            pattern_name = pattern_config['name']
            
            # Find all matches for this pattern
            matches = re.finditer(regex_pattern, anonymized_text)
            
            # Store matches to avoid regex modification during iteration
            match_list = [(m.group(), m.start(), m.end()) for m in matches]
            
            if match_list:
                logger.info(f"[ANONYMIZE] Found {len(match_list)} {pattern_name} matches")
            
            # Replace each match with a token (reverse order to maintain positions)
            for original_value, start, end in reversed(match_list):
                # Check if we've seen this value before
                if original_value in value_to_token:
                    # Reuse existing token
                    token = value_to_token[original_value]
                    logger.debug(f"[ANONYMIZE] Reusing token for {pattern_type}: {original_value} → {token}")
                else:
                    # Generate new token
                    token = self._generate_token(pattern_type)
                    value_to_token[original_value] = token
                    logger.debug(f"[ANONYMIZE] Detected {pattern_type}: {original_value} → {token}")
                
                token_mappings[token] = original_value
                
                # Replace in text
                anonymized_text = anonymized_text[:start] + token + anonymized_text[end:]
        
        if token_mappings:
            logger.info(f"[ANONYMIZE] Anonymized {len(token_mappings)} sensitive values")
        else:
            logger.debug(f"[ANONYMIZE] No sensitive data detected")
        
        return anonymized_text, token_mappings
    
    def anonymize_conversation(self, messages: List[Dict]) -> Tuple[List[Dict], Dict[str, str]]:
        """
        Anonymize entire conversation with consistent token assignment.
        Same sensitive value always gets same token within the conversation.
        
        Args:
            messages: List of conversation messages with 'role' and 'content'
            
        Returns:
            (anonymized_messages, all_token_mappings)
            - anonymized_messages: Messages with anonymized content
            - all_token_mappings: Combined token→value mappings for entire conversation
        """
        # Reset token counters for this conversation
        self.token_counters = {}
        
        all_token_mappings = {}
        anonymized_messages = []
        
        for message in messages:
            if 'content' not in message or not isinstance(message['content'], str):
                # Keep non-text messages as-is
                anonymized_messages.append(message)
                continue
            
            content = message['content']
            role = message.get('role', 'user')
            
            # Only anonymize user messages (assistant messages may already contain tokens)
            if role == 'user':
                # Anonymize using existing mappings to ensure consistency
                anonymized_content, new_mappings = self.anonymize(content, all_token_mappings)
                all_token_mappings.update(new_mappings)
            else:
                # Assistant message - keep as-is (may contain tokens from previous exchanges)
                anonymized_content = content
            
            anonymized_messages.append({
                **message,
                'content': anonymized_content
            })
        
        logger.info(f"[ANONYMIZE] Processed {len(messages)} messages, {len(all_token_mappings)} unique tokens")
        
        return anonymized_messages, all_token_mappings
    
    def _generate_token(self, pattern_type: str) -> str:
        """
        Generate a unique token for a pattern type.
        Format: {{PATTERN_TYPE_INDEX}}
        
        Examples: {{EMAIL_1}}, {{CREDIT_CARD_2}}
        """
        # Increment counter for this pattern type
        if pattern_type not in self.token_counters:
            self.token_counters[pattern_type] = 0
        
        self.token_counters[pattern_type] += 1
        index = self.token_counters[pattern_type]
        
        token = f"{{{{{pattern_type}_{index}}}}}"
        return token
    
    def deanonymize(self, text: str, token_mappings: Dict[str, str]) -> str:
        """
        Replace tokens in text with original values.
        
        Args:
            text: Text containing tokens
            token_mappings: Dict mapping tokens to original values
            
        Returns:
            Text with tokens replaced by original values
        """
        if not text or not token_mappings:
            return text
        
        deanonymized_text = text
        
        # Replace each token with its original value
        for token, original_value in token_mappings.items():
            if token in deanonymized_text:
                logger.debug(f"[DEANONYMIZE] Replacing {token} → {original_value}")
                deanonymized_text = deanonymized_text.replace(token, original_value)
        
        logger.info(f"[DEANONYMIZE] Restored {len(token_mappings)} values")
        
        return deanonymized_text


# Create singleton instance
_tokenizer = None


def get_tokenizer() -> Tokenizer:
    """Get or create the singleton Tokenizer instance"""
    global _tokenizer
    if _tokenizer is None:
        _tokenizer = Tokenizer()
    return _tokenizer

