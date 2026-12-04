extends RefCounted # Connect physical spell tomes to permanent learned abilities.
class_name SpellLearning # Share atomic tome learning between inventory and spellbook interfaces.

static func learn_tome(caster: MagicCaster, inventory: PlayerInventory, item: StringName) -> bool: # Consume one owned tome only when its supported spell is newly learned.
    var id: StringName = SpellCatalogue.spell_from_tome(item) # Resolve only real functional spell books.
    if caster == null or inventory == null or id.is_empty() or caster.knows(id): return false # Leave unsupported and already learned books untouched.
    for index: int in range(inventory.get_stack_count()): # Check actual item ownership without allocating a filtered list.
        var stack: InventoryStack = inventory.get_stack_at(index) # Read the authoritative owned inventory stack.
        if stack.get_item_id() == item and stack.get_quantity() > 0: # Require a physical owned copy before granting ability knowledge.
            if inventory.remove_item(item, 1) != 1: return false # Stop without granting a free ability if stock cannot be consumed.
            var learned: bool = caster.learn(id) # Grant the validated ability through the shared learned spell rules.
            if learned and caster.get_actor() is FirstPersonPlayer: OddityHaptics.pattern([[0.2, 0.0, 0.1], [0.35, 0.1, 0.1], [0.55, 0.2, 0.12], [0.8, 0.45, 0.22]], -1, true)
            return learned
    return false # Leave ability ownership unchanged when no tome is owned.
