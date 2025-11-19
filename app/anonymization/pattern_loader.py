import json
import logging
from pathlib import Path
from typing import List, Dict, Any

logger = logging.getLogger(__name__)


class PatternLoader:
    """Loads and manages sensitivity patterns from patterns.json"""
    
    def __init__(self, patterns_file: str = "patterns.json"):
        self.patterns_file = patterns_file
        self.patterns: List[Dict[str, Any]] = []
        self._load_patterns()
    
    def _load_patterns(self):
        """Load patterns from JSON file"""
        try:
            # Try loading from project root
            patterns_path = Path(self.patterns_file)
            if not patterns_path.exists():
                # Try relative to this file
                patterns_path = Path(__file__).parent.parent.parent / self.patterns_file
            
            logger.info(f"[PATTERN_LOADER] Loading patterns from: {patterns_path}")
            
            with open(patterns_path, 'r') as f:
                data = json.load(f)
                self.patterns = data.get('patterns', [])
            
            logger.info(f"[PATTERN_LOADER] Loaded {len(self.patterns)} patterns")
            
            # Log loaded patterns
            for pattern in self.patterns:
                logger.debug(f"[PATTERN_LOADER] Pattern: {pattern['name']} ({pattern['type']})")
                
        except FileNotFoundError:
            logger.error(f"[PATTERN_LOADER] patterns.json not found at {patterns_path}")
            raise
        except json.JSONDecodeError as e:
            logger.error(f"[PATTERN_LOADER] Invalid JSON in patterns.json: {e}")
            raise
    
    def get_patterns(self) -> List[Dict[str, Any]]:
        """Return all loaded patterns"""
        return self.patterns
    
    def get_pattern_by_type(self, pattern_type: str) -> Dict[str, Any]:
        """Get a specific pattern by type"""
        for pattern in self.patterns:
            if pattern['type'] == pattern_type:
                return pattern
        return None


# Singleton instance
_pattern_loader = None


def get_pattern_loader() -> PatternLoader:
    """Get or create the singleton PatternLoader instance"""
    global _pattern_loader
    if _pattern_loader is None:
        _pattern_loader = PatternLoader()
    return _pattern_loader

