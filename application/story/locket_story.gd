extends Node
class_name LocketStory
## Owns the Cambell main quest independently from shared casual dialogue and world generation.

const TOPIC_ID: String = "show_mysterious_locket"
const TOPIC_LABEL: String = "Show The Locket: Do You Know This Symbol?"
const RESIDENT_REPLY: String = "That is a strange amulet. I do not recognise the symbol on your locket. Ask a wizard in town; they may know something of its history."
const WIZARD_REPLY: String = "I recognise that symbol. It belongs to Cambell, a god long forgotten. These days, most people consider Cambell nothing more than an old myth. Yet here you are, carrying the god's mark on your amulet. Old stone temples to Cambell are said to survive in remote parts of the Wyrdlands. If you want answers, find one of those shrines."

var progress: LocketStoryState = LocketStoryState.new()

func begin_conversation(npc: Villager) -> void:
    if _ordinary_resident(npc):
        progress.meet_resident(_identity(npc))

func topic_for(npc: Villager, inventory: PlayerInventory) -> String:
    if not is_instance_valid(npc) or not npc.can_talk() or not _has_locket(inventory):
        return ""
    if _ordinary_resident(npc) and progress.can_ask_resident(_identity(npc)):
        return TOPIC_LABEL
    if _town_wizard(npc) and progress.stage == LocketStoryState.Stage.SEEK_WIZARD:
        return TOPIC_LABEL
    return ""

func ask(npc: Villager, inventory: PlayerInventory) -> String:
    if topic_for(npc, inventory).is_empty():
        return "" # Recheck live state and possession before accepting a stale button.
    if _ordinary_resident(npc) and progress.ask_resident(_identity(npc)):
        return RESIDENT_REPLY
    if _town_wizard(npc) and progress.reveal():
        return WIZARD_REPLY
    return ""

func discover_temple(temple_id: String) -> bool:
    return progress.discover_temple(temple_id) # World discovery reports only a stable shrine identity; story state owns progression.

func snapshot() -> Dictionary:
    return progress.snapshot()

func restore(data: Dictionary) -> void:
    progress.restore(data)

static func _ordinary_resident(npc: Villager) -> bool:
    # Town populations include ordinary human and orc residents; shared human
    # dialogue alone also includes kings, ghosts and wizards, so it is insufficient.
    return is_instance_valid(npc) and npc.can_talk() and npc.role in ["resident", "city_peasant"] and npc.model_index in [0, 1, 2]

static func _town_wizard(npc: Villager) -> bool:
    return is_instance_valid(npc) and npc.role in ["resident", "city_wizard"] and DialogueContext.dialogue_class_for_model(npc.model_index) == "wizard"

static func _identity(npc: Villager) -> String:
    return str(npc.get_social_record().get("npc_id", "")) # Stable across streaming, rooms and save/load; never use an instance ID.

static func _has_locket(inventory: PlayerInventory) -> bool:
    if inventory == null:
        return false
    for index: int in range(inventory.get_stack_count()):
        var stack: InventoryStack = inventory.get_stack_at(index)
        if stack.get_item_id() == StartingInventory.MYSTERIOUS_LOCKET_ID and stack.get_quantity() > 0:
            return true
    return false
