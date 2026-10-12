extends RefCounted # Build reusable small domestic props inside existing furniture footprints.
class_name HouseInteriorProps # Keep native vessel and botanical geometry separate from room layouts.

static var _vessel: CylinderMesh # Reuse a bounded tapered vessel primitive across rooms.
static var _disk: CylinderMesh # Reuse a shallow round surface for rims, liquid and lids.

static func vessel(geometry: InteriorGeometry, position: Vector3, radius: float, height: float, colour: Color, sealed: bool = false) -> void: # Rest a rounded vessel on the supplied surface.
    if _vessel == null: # Allocate the shared pottery shape on first construction.
        _vessel = CylinderMesh.new() # Retain a low-poly native vessel body.
        _vessel.top_radius = 1.0 # Match the caller's requested opening radius through scaling.
        _vessel.bottom_radius = 0.7 # Give pottery a visibly tapered foot.
        _vessel.height = 1.0 # Match the caller's requested body height through scaling.
        _vessel.radial_segments = 10 # Bound small prop triangle cost.
        _disk = CylinderMesh.new() # Retain one reusable round top surface.
        _disk.top_radius = 1.0 # Match the caller's requested cap footprint through scaling.
        _disk.bottom_radius = 1.0 # Keep round caps straight-sided.
        _disk.height = 1.0 # Match thin lid and opening surfaces through scaling.
        _disk.radial_segments = 10 # Match the vessel's low-poly outline.
    geometry.append_mesh(_vessel, Transform3D(Basis.IDENTITY.scaled(Vector3(radius, height, radius)), position + Vector3.UP * height * 0.5), colour) # Bake pottery into the existing room draw batch.
    var cap_radius: float = radius * (0.85 if sealed else 0.78) # Keep the opening or lid inside the vessel rim.
    geometry.append_mesh(_disk, Transform3D(Basis.IDENTITY.scaled(Vector3(cap_radius, 0.012, cap_radius)), position + Vector3.UP * (height + 0.006)), Color("a98c5f") if sealed else Color("302e2a")) # Distinguish sealed jars from open cups without transparency.

static func herbs(geometry: InteriorGeometry, position: Vector3, colour: Color) -> void: # Place a compact dried-herb bundle on a pantry surface.
    for index: int in range(3): # Keep botanical detail readable and bounded.
        var offset: Vector3 = Vector3(float(index - 1) * 0.055, 0.0, float(index % 2) * 0.025) # Spread individual stems inside a compact bundle.
        geometry.box("Herb Stem", position + offset + Vector3.UP * 0.12, Vector3(0.012, 0.24, 0.012), Color("827553")) # Retain slender stems above the supporting surface.
        for side: float in [-1.0, 1.0]: geometry.box("Dried Herb Leaf", position + offset + Vector3(side * 0.025, 0.17, 0.0), Vector3(0.065, 0.1, 0.025), colour) # Give the stems a recognizable leafy silhouette.
    geometry.box("Herb Binding", position + Vector3(0.0, 0.07, 0.015), Vector3(0.16, 0.035, 0.04), Color("b39b72")) # Tie the bundle together with a visible band.
