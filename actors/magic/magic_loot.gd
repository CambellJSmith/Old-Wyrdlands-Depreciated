extends RefCounted # Add functional spell books only to newly created persistent loot records.
class_name MagicLoot # Keep magical item generation separate from caster state and ordinary fantasy goods.

static func populate(storage: LootStorage, seed_value: int, person: bool) -> void: # Roll bounded spell book rewards without changing existing loot random sequences.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Isolate spell book rewards from other loot rolls.
    rng.seed = hash("magic-loot:%d:%s" % [seed_value, person]) # Retain deterministic reward identity across equivalent new records.
    if rng.randf() > (0.10 if person else 0.35): return # Keep functional tomes uncommon among ordinary belongings.
    var ids: Array[StringName] = SpellCatalogue.get_ids() # Resolve the supported learnable ability collection.
    var id: StringName = ids[rng.randi_range(0, ids.size() - 1)] # Pick one supported magical book reward.
    var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Reuse canonical naming rather than inventing inconsistent book titles.
    storage.try_add_item(SpellCatalogue.tome_id(id), "Spell Tome: " + spell.get_title(), 0.45, 1, InventoryCategory.Type.BOOKS) # Add a physical learnable book to the shared Books category.
