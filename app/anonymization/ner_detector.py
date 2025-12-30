import logging
from typing import List, Tuple, Set

logger = logging.getLogger(__name__)

# Lazy load spaCy to avoid import errors if not installed
_nlp = None
_spacy_available = None


def _check_spacy_available() -> bool:
    """Check if spaCy and the English model are available."""
    global _spacy_available
    if _spacy_available is not None:
        return _spacy_available
    
    try:
        import spacy
        spacy.load("en_core_web_sm")
        _spacy_available = True
        logger.info("[NER] spaCy and en_core_web_sm model are available")
    except ImportError:
        logger.warning("[NER] spaCy not installed. Run: pip install spacy")
        _spacy_available = False
    except OSError:
        logger.warning("[NER] spaCy model not found. Run: python -m spacy download en_core_web_sm")
        _spacy_available = False
    
    return _spacy_available


def get_nlp():
    """Get or create the singleton spaCy NLP instance."""
    global _nlp
    
    if not _check_spacy_available():
        return None
    
    if _nlp is None:
        import spacy
        logger.info("[NER] Loading spaCy model (one-time startup cost)...")
        _nlp = spacy.load("en_core_web_sm")
        logger.info("[NER] spaCy model loaded successfully")
    
    return _nlp


class NERDetector:
    """
    Named Entity Recognition detector using spaCy.
    Detects entities like PERSON, ORG, GPE (locations), etc.
    """
    
    # Entity types we want to anonymize
    # Map spaCy labels to our token types
    ENTITY_TYPE_MAP = {
        "PERSON": "PERSON",      # People's names
        "ORG": "ORG",            # Organizations/companies
        "GPE": "LOCATION",       # Geopolitical entities (countries, cities)
        "LOC": "LOCATION",       # Non-GPE locations
    }
    
    def __init__(self):
        self.nlp = get_nlp()
        self.enabled = self.nlp is not None
        
        if self.enabled:
            logger.info(f"[NER] NER detector initialized with entity types: {list(self.ENTITY_TYPE_MAP.keys())}")
        else:
            logger.warning("[NER] NER detector disabled (spaCy not available)")
    
    def detect_entities(self, text: str) -> List[Tuple[str, str, int, int]]:
        """
        Detect named entities in text using spaCy NER.
        
        Args:
            text: The text to analyze
            
        Returns:
            List of tuples: (entity_text, entity_type, start_pos, end_pos)
            Example: [("John Smith", "PERSON", 0, 10), ("Google", "ORG", 20, 26)]
        """
        if not self.enabled or not text:
            return []
        
        doc = self.nlp(text)
        entities = []
        
        for ent in doc.ents:
            # Only include entity types we care about
            if ent.label_ in self.ENTITY_TYPE_MAP:
                entity_type = self.ENTITY_TYPE_MAP[ent.label_]
                entities.append((
                    ent.text,           # The actual text (e.g., "John Smith")
                    entity_type,        # Our mapped type (e.g., "PERSON")
                    ent.start_char,     # Start position in text
                    ent.end_char        # End position in text
                ))
                logger.debug(f"[NER] Detected {entity_type}: '{ent.text}' at [{ent.start_char}:{ent.end_char}]")
        
        if entities:
            logger.info(f"[NER] Found {len(entities)} entities in text")
        
        return entities
    
    def get_detected_types(self) -> Set[str]:
        """Return the set of entity types this detector can find."""
        return set(self.ENTITY_TYPE_MAP.values())


# Singleton instance
_ner_detector = None


def get_ner_detector() -> NERDetector:
    """Get or create the singleton NERDetector instance."""
    global _ner_detector
    if _ner_detector is None:
        _ner_detector = NERDetector()
    return _ner_detector
