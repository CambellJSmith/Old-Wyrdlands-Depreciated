extends RefCounted # Defines scene-independent save envelope constraints.
class_name SaveFormat # Keeps title-screen validation independent from gameplay scripts and models.

const VERSION: int = 1 # Identifies the existing supported save envelope.
const MAX_FILE_BYTES: int = 32 * 1024 * 1024 # Bounds file parsing before allocating save data.

static func is_safe_slot(slot: String) -> bool: # Rejects traversal and unrelated file destinations.
    return slot in ["current", "quick"] or (slot.begins_with("manual_") and slot.is_valid_identifier() and slot.length() <= 80) # Accepts only supported generated save identities.
