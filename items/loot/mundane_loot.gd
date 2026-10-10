extends RefCounted # Populate fresh persistent inventories with varied ordinary fantasy belongings.
class_name MundaneLoot # Keep descriptive reward generation separate from saved record ownership.

static func populate(storage: LootStorage, seed_value: int, person: bool) -> void: # Add a bounded selection only when a new loot record is created.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Isolate added goods from existing coin, bread and equipment rolls.
    rng.seed = hash("mundane-loot:%d:%s" % [seed_value, person]) # Reconstruct varied belongings from the persistent record seed.
    var desired: int = rng.randi_range(2, 4) if person else rng.randi_range(4, 7) # Give containers more varied goods than ordinary NPC pockets.
    var selected: Dictionary[StringName, bool] = {} # Avoid repeating one item across the new reward selections.
    for _attempt: int in range(desired * 8): # Bound duplicate resolution without scanning every item definition.
        if selected.size() >= desired: # Detect the completed initial reward set.
            break # Stop before producing unnecessary stock rolls.
        var definition: FantasyItemDefinition = FantasyItemCatalogue.random_definition(rng) # Pick from the cached frequency-weighted goods pool.
        var id: StringName = definition.get_id() # Retain the stable selected item identity.
        if selected.has(id): # Reject duplicate selections within this record.
            continue # Try another weighted candidate under the fixed attempt budget.
        var quantity: int = rng.randi_range(1, definition.get_maximum_quantity()) # Produce a plausible bounded bundle for its family.
        if storage.try_add_item(id, definition.get_title(), definition.get_weight(), quantity, definition.get_category()): # Respect existing stack metadata and shared inventory rules.
            selected[id] = true # Count only successfully installed initial reward types.
