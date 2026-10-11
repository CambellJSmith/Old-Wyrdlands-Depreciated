extends Node3D # Provide a lightweight local navigation frame for simple transition rooms.
class_name NpcAdventureSpace # Match the villager's existing space contract without adding another movement controller.

func is_walkable(_point: Vector2) -> bool: # Let the room's real physics collision decide whether the next companion step is possible.
    return true # Building interiors are enclosed collision spaces rather than procedurally sampled walkability maps.
