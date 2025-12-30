import re
import logging
from typing import Dict, Tuple, List
from concurrent.futures import ThreadPoolExecutor, as_completed
from app.anonymization.pattern_loader import get_pattern_loader
from app.anonymization.ner_detector import get_ner_detector

logger = logging.getLogger(__name__)


class Tokenizer:
    """
    Detects sensitive data using both regex patterns AND NER (spaCy).
    Runs both detection methods in parallel for performance.
    Generates mappings from tokens to original values.
    """
    
    def __init__(self):
        self.pattern_loader = get_pattern_loader()
        self.ner_detector = get_ner_detector()
        self.token_counters: Dict[str, int] = {}
        # Thread pool for parallel execution
        self._executor = ThreadPoolExecutor(max_workers=2)
    
    def _detect_with_regex(self, text: str) -> List[Tuple[str, str, int, int]]:
        """
        Detect sensitive data using regex patterns.
        
        Returns:
            List of tuples: (matched_text, pattern_type, start_pos, end_pos)
        """
        matches = []
        patterns = self.pattern_loader.get_patterns()
        
        for pattern_config in patterns:
            pattern_type = pattern_config['type']
            regex_pattern = pattern_config['regex']
            
            for match in re.finditer(regex_pattern, text):
                matches.append((
                    match.group(),      # The matched text
                    pattern_type,       # Pattern type (e.g., "CREDIT_CARD")
                    match.start(),      # Start position
                    match.end()         # End position
                ))
        
        return matches
    
    def _detect_with_ner(self, text: str) -> List[Tuple[str, str, int, int]]:
        """
        Detect named entities using spaCy NER.
        
        Returns:
            List of tuples: (entity_text, entity_type, start_pos, end_pos)
        """
        return self.ner_detector.detect_entities(text)
    
    def _detect_all_parallel(self, text: str) -> List[Tuple[str, str, int, int]]:
        """
        Run regex and NER detection in parallel, then merge results.
        Handles overlapping detections by preferring more specific matches.
        
        Returns:
            Combined list of all detections, sorted by position (descending for replacement)
        """
        # Submit both detection tasks to run in parallel
        future_regex = self._executor.submit(self._detect_with_regex, text)
        future_ner = self._executor.submit(self._detect_with_ner, text)
        
        # Collect results
        regex_matches = []
        ner_matches = []
        
        for future in as_completed([future_regex, future_ner]):
            if future == future_regex:
                regex_matches = future.result()
                if regex_matches:
                    logger.debug(f"[PARALLEL] Regex found {len(regex_matches)} matches")
            else:
                ner_matches = future.result()
                if ner_matches:
                    logger.debug(f"[PARALLEL] NER found {len(ner_matches)} matches")
        
        # Merge and deduplicate results
        all_matches = self._merge_detections(regex_matches, ner_matches)
        
        # Sort by start position (descending) for safe replacement
        all_matches.sort(key=lambda x: x[2], reverse=True)
        
        return all_matches
    
    def _merge_detections(
        self, 
        regex_matches: List[Tuple[str, str, int, int]], 
        ner_matches: List[Tuple[str, str, int, int]]
    ) -> List[Tuple[str, str, int, int]]:
        """
        Merge regex and NER detections, handling overlaps.
        
        Priority rules:
        1. Regex matches take priority (more precise for structured data)
        2. NER matches are added if they don't overlap with regex
        """
        if not regex_matches:
            return ner_matches
        if not ner_matches:
            return regex_matches
        
        # Start with all regex matches
        merged = list(regex_matches)
        
        # Add NER matches that don't overlap with regex matches
        for ner_match in ner_matches:
            ner_text, ner_type, ner_start, ner_end = ner_match
            
            # Check for overlap with any regex match
            overlaps = False
            for regex_match in regex_matches:
                _, _, regex_start, regex_end = regex_match
                
                # Check if ranges overlap
                if not (ner_end <= regex_start or ner_start >= regex_end):
                    overlaps = True
                    logger.debug(
                        f"[MERGE] NER '{ner_text}' overlaps with regex match, skipping"
                    )
                    break
            
            if not overlaps:
                merged.append(ner_match)
                logger.debug(f"[MERGE] Added NER match: '{ner_text}' ({ner_type})")
        
        return merged
    
    def anonymize(self, text: str, existing_mappings: Dict[str, str] = None) -> Tuple[str, Dict[str, str]]:
        """
        Anonymize sensitive data in text using both regex AND NER in parallel.
        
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
        
        # Run regex and NER detection in parallel
        all_matches = self._detect_all_parallel(text)
        
        if all_matches:
            logger.info(f"[ANONYMIZE] Found {len(all_matches)} total matches (regex + NER)")
        
        # Replace each match with a token (already sorted in reverse order)
        for original_value, pattern_type, start, end in all_matches:
            # Check if we've seen this value before
            if original_value in value_to_token:
                # Reuse existing token
                token = value_to_token[original_value]
                logger.debug(f"[ANONYMIZE] Reusing token for {pattern_type}: {original_value} → {token}")
            else:
                # Generate new token
                token = self._generate_token(pattern_type)
                value_to_token[original_value] = token
                logger.info(f"[ANONYMIZE] Detected {pattern_type}: {original_value} → {token}")
            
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
        Uses parallel regex + NER detection.
        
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
        
        Examples: {{EMAIL_1}}, {{CREDIT_CARD_2}}, {{PERSON_1}}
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
