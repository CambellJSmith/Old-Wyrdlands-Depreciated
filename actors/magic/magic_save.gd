extends RefCounted # Validate persistent casting state independently from scene objects and workers.
class_name MagicSave # Keep legacy save compatibility and magic state validation in one place.

static func valid(data: Variant) -> bool: # Validate learned spells, selected slots, resources and active effects.
    if not data is Dictionary: return false # Reject incompatible magic containers.
    if data.is_empty(): return true # Accept legacy actor saves that predate magic.
    if not data.get("known") is Array or data.known.size() > SpellCatalogue.ROWS.size(): return false # Bound learned abilities to supported canonical spells.
    var seen: Dictionary[String, bool] = {} # Detect unsupported or repeated learned identities.
    for id: Variant in data.known: # Validate every persisted learned ability.
        if not id is String or seen.has(id) or SpellCatalogue.get_spell(StringName(id)) == null: return false # Reject malformed or unsupported learned spells.
        seen[id] = true # Retain validated ability ownership for slot checks.
    for field: String in ["primary", "self"]: # Validate both independently selected spell slots.
        if not data.get(field) is String: return false # Require stable string spell identities.
        var id: String = data[field] # Read the selected slot identity.
        if id.is_empty(): continue # Permit actors without a spell for this delivery method.
        if not seen.has(id): return false # Require selected spells to actually be learned.
        var delivery: int = SpellDefinition.Delivery.PROJECTILE if field == "primary" else SpellDefinition.Delivery.SELF # Require the appropriate application method for each slot.
        if SpellCatalogue.get_spell(StringName(id)).get_delivery() != delivery: return false # Reject mismatched spell slot delivery.
    var equipped: Variant = data.get("equipped", "") # Accept saves created before magic occupied the attack slot.
    if not equipped is String: return false # Require a stable primitive active spell identity.
    if not equipped.is_empty() and not seen.has(equipped): return false # Reject active magic that the actor has not learned.
    for field: String in ["mana", "cooldown", "regen_delay"]: # Validate detached numeric casting state.
        var value: Variant = data.get(field) # Read the persisted resource or timer.
        if not (value is int or value is float) or not is_finite(float(value)) or value < 0.0: return false # Require finite nonnegative casting state.
    if data.mana > 1000000.0 or data.cooldown > 60.0 or data.regen_delay > 60.0: return false # Bound persisted resource and recovery values.
    return MagicEffectRules.valid(data.get("effects")) # Validate actor-local lasting statuses independently from learned abilities.
