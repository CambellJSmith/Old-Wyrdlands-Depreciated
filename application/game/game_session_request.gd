extends RefCounted # Carries one deliberate title-screen transition without loading gameplay resources.
class_name GameSessionRequest # Separates lightweight title intent from the world save owner.

static var folder: String = "" # Supplies the selected playthrough destination.
static var slot: String = "" # Supplies the exact saved point to restore.
static var new_game: bool = false # Distinguishes deliberate new startup from automatic legacy resume.

static func clear() -> void: # Consumes or rejects the staged transition as one operation.
    folder = "" # Releases the staged save destination.
    slot = "" # Releases the staged saved-point identity.
    new_game = false # Releases deliberate new-game intent.
