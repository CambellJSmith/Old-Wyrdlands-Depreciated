extends RefCounted # Cache lightweight spell materials instead of allocating one for every cast.
class_name SpellVisuals # Keep shared visual resources independent from gameplay delivery.
static var _materials: Dictionary[int, StandardMaterial3D] = {} # Retain one material per authored spell colour.

static func material(colour: Color) -> StandardMaterial3D: # Reuse a low-cost emissive material without shadow or lighting work.
    var key: int = int(colour.to_rgba32()) # Derive stable identity from the authored visual colour.
    if not _materials.has(key): # Allocate a visual material only for a new spell colour.
        var material: StandardMaterial3D = StandardMaterial3D.new() # Create a shared immutable visual resource.
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # Avoid per-spell lighting calculations.
        material.albedo_color = colour # Preserve the readable elemental identity.
        material.emission_enabled = true # Keep magic visible under ordinary world lighting.
        material.emission = colour # Reuse the same colour for emissive feedback.
        _materials[key] = material # Retain the material for future casts of the same visual identity.
    return _materials[key] # Share resource instances between active spells.
