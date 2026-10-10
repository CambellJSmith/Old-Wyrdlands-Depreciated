extends RefCounted # Define lasting statuses independently from spell delivery.
class_name MagicEffectRules # Validate persistent effect identities and display names.
const TITLES: Dictionary[StringName, String] = {&"burn": "Burning", &"poison": "Poisoned", &"frost": "Slowed", &"silence": "Silenced", &"regrowth": "Regrowth", &"ward": "Ward", &"stone_skin": "Stone Skin", &"haste": "Haste", &"focus": "Focus", &"root": "Rooted", &"weakness": "Weakened", &"vulnerability": "Vulnerable", &"empower": "Empowered", &"leech": "Life Drain"} # Keep effect UI readable without runtime title generation.
const HARMFUL: Array[StringName] = [&"burn", &"poison", &"frost", &"silence", &"root", &"weakness", &"vulnerability", &"leech"] # Centralize statuses removed by cleansing.

static func valid(data: Variant) -> bool: # Validate detached effect state before loading or installing a save.
    if not data is Dictionary or data.size() > TITLES.size(): return false # Bound persistent status collections to supported kinds.
    for id: Variant in data: # Validate every persisted effect independently.
        var row: Variant = data[id] # Read the compact potency, duration, tick and source tuple.
        if not id is String or not TITLES.has(StringName(id)) or not row is Array or row.size() != 4: return false # Require a supported effect schema.
        for index: int in range(3): # Validate finite numeric status state.
            if not (row[index] is float or row[index] is int) or not is_finite(float(row[index])): return false # Reject nonnumeric or nonfinite effect state.
        if row[0] <= 0.0 or row[0] > 1000.0 or row[1] <= 0.0 or row[1] > 60.0 or row[2] < 0.0 or row[2] > 1.0 or not row[3] is String: return false # Bound potency, duration, next tick and source identity.
        if StringName(id) in [&"stone_skin", &"frost", &"weakness", &"vulnerability", &"empower"] and row[0] > 0.9: return false # Prevent invalid resistance or movement fractions.
        if StringName(id) == &"haste" and row[0] > 2.0: return false # Preserve bounded movement enhancement.
    return true # Accept only supported finite lasting statuses.
