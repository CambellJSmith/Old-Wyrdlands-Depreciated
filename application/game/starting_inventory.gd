extends Node # Grants the player only the mysterious locket after game composition is ready.
class_name StartingInventory # Exposes starting-inventory composition as a dedicated game service.

const MYSTERIOUS_LOCKET_ID: StringName = &"mysterious_locket" # Stores the stable identifier for the starting miscellaneous item.
const MYSTERIOUS_LOCKET_NAME: String = "Mysterious Locket" # Stores the user-facing locket name shown in the inventory.
const MYSTERIOUS_LOCKET_WEIGHT: float = 0.10 # Stores the physical carrying weight of one locket.
const MYSTERIOUS_LOCKET_QUANTITY: int = 1 # Grants exactly one locket at game start.

@onready var _inventory: PlayerInventory = $"../DynamicEntities/Player/PlayerInventory" # Resolves the authoritative player inventory owned by the active game scene.

func _ready() -> void: # Defers starting-item grants until the composed player scene has completed its own initialization.
    _grant_starting_items.call_deferred() # Schedules deterministic inventory grants after the current ready pass.

func _grant_starting_items() -> void: # Adds only the mysterious locket to a new player inventory.
    if not get_parent().get_node("SaveSystem").startup.is_empty(): return # Preserve the inventory restored from an existing save.
    if _inventory == null: # Detects a broken game composition without the required player inventory.
        push_error("Unable to grant starting inventory: PlayerInventory was not found.") # Reports the missing dependency for development diagnostics.
        return # Stops before attempting item grants against a missing model.

    if not _inventory.try_add_item(MYSTERIOUS_LOCKET_ID, MYSTERIOUS_LOCKET_NAME, MYSTERIOUS_LOCKET_WEIGHT, MYSTERIOUS_LOCKET_QUANTITY, InventoryCategory.Type.MISC): # Adds the locket to the Misc tab using the shared category model.
        push_error("Unable to grant starting item: Mysterious Locket.") # Reports any capacity or definition failure during the locket grant.
