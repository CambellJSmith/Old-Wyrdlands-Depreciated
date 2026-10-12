extends RefCounted # Give shallow single-storey side wings a real bed without blocking their connected entrance.
class_name HouseInteriorCompactBed # Keep sideways bedroom furniture separate from ordinary domestic layouts.

static func build(geometry: InteriorGeometry, rect: Rect2, y: float, blanket: Color) -> void: # Place a sideways bed against the back of a shallow sleeping wing.
    var position: Vector3 = Vector3(rect.get_center().x, y, rect.end.y - 0.52) # Preserve a clear strip between the annex entrance and the mattress.
    geometry.box("Bed Frame", position + Vector3.UP * 0.26, Vector3(1.9, 0.5, 0.85), Color("584130"), true) # Supply a real physical sleeping footprint along the wing's wider axis.
    geometry.box("Mattress", position + Vector3.UP * 0.55, Vector3(1.82, 0.16, 0.79), Color("d6c7a7")) # Keep the mattress inside its timber frame.
    geometry.box("Bed Blanket", position + Vector3(-0.12, 0.65, 0.0), Vector3(1.4, 0.06, 0.77), blanket) # Preserve the household's existing textile identity.
    geometry.box("Pillow", position + Vector3(0.65, 0.68, 0.0), Vector3(0.38, 0.12, 0.6), Color("ede1c9")) # Mark the actual pillow end used by the sleeping pose.
    geometry.box("Bed Headboard", position + Vector3(0.96, 0.68, 0.0), Vector3(0.08, 0.85, 0.89), Color("634a35")) # Give the sideways bed a recognizable head end.
