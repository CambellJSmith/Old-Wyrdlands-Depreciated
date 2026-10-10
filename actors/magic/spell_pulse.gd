extends Node3D # Provide short-lived cast and impact feedback without persistent simulation.
class_name SpellPulse # Separate optional spell feedback from actual effects and collision rules.
var _remaining: float = 0.35 # Retain the visual pulse's disposable lifetime.
@onready var _visual: MeshInstance3D = $Visual # Resolve authored low-poly feedback geometry.

func show_at(point: Vector3, colour: Color) -> void: # Initialize lightweight feedback in the owner's current space.
    global_position = point # Preserve actual cast or contact coordinates.
    _visual.material_override = SpellVisuals.material(colour) # Reuse shared elemental visual resources.

func _process(delta: float) -> void: # Animate only the short-lived feedback object.
    _remaining -= delta # Advance disposable feedback lifetime.
    scale = Vector3.ONE * maxf(_remaining / 0.35, 0.0) # Collapse the pulse smoothly before removal.
    if _remaining <= 0.0: queue_free() # Release the transient geometry after its feedback finishes.
