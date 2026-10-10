extends RefCounted # Own one actor's mutable lasting status separately from shared spell rules.
class_name ActiveMagicEffect # Retain timed potency and weak attacker attribution.
var power: float = 0.0 # Store remaining absorption or effect strength.
var remaining: float = 0.0 # Store simulation time before this status expires.
var next_tick: float = 1.0 # Store time before the next periodic effect pulse.
var source_id: String = "" # Preserve attacker identity through saves without serializing scene objects.
var source: WeakRef # Avoid retaining actors merely because their spells are active.

func get_source() -> Node3D: # Resolve a living scene reference without assuming the original caster still exists.
    return source.get_ref() as Node3D if source != null else null # Allow effects to continue after a caster unloads.

func snapshot() -> Array: # Freeze this status into codec-supported primitives.
    return [power, remaining, next_tick, source_id] # Preserve elapsed status state without retaining runtime references.
