@tool
extends RefCounted # Build a bounded set of native primitives for the tower's distinct silhouette.
class_name WizardTowerRoof # Keep wizard roof decoration independent from generic wall generation.
static var _materials: Dictionary[StringName, StandardMaterial3D] = {} # Share flat opaque materials across streamed towers.

static func add_to(root: Node3D, body: StaticBody3D, origin: Vector3, width: float, depth: float) -> void: # Add a pointed roof, copper bands and an arcane entrance marker.
    var rise: float = maxf(width, depth) * 0.85 # Make the wizard spire visibly taller than an ordinary roof.
    var cone: CylinderMesh = CylinderMesh.new() # Use a low-poly tapered primitive with native triangle topology.
    cone.top_radius = 0.0 # Form the pointed spire apex.
    cone.bottom_radius = width * 0.5 + 0.38 # Keep the roof overhang inside the existing house bounds.
    cone.height = rise # Match the roof's visible vertical extent.
    cone.radial_segments = 12 # Keep the silhouette readable with bounded geometry.
    cone.rings = 1 # Avoid unnecessary subdivisions on a straight tapered roof.
    var scale_value: Vector3 = Vector3(1.0, 1.0, (depth + 0.76) / (width + 0.76)) # Fit rectangular validated plots without expanding their reserved footprint.
    var roof: MeshInstance3D = _mesh(root, "Wizard Spire", cone, origin + Vector3.UP * rise * 0.5, &"slate", scale_value) # Add the characteristic violet roof.
    if body != null: # Preserve the caller's collision-enabled or visual-only build mode.
        var collider: CollisionShape3D = CollisionShape3D.new() # Give the solid roof an exact native convex hull.
        collider.shape = cone.create_convex_shape() # Reuse the visible cone vertices for roof collision.
        collider.transform = roof.transform # Align collision with the elliptical roof's position and scale.
        body.add_child(collider) # Retain shared static collision ownership used by streaming.
    for fraction: float in [0.04, 0.42, 0.78]: # Place a few broad copper bands along the spire.
        var band: CylinderMesh = CylinderMesh.new() # Use thin rings with the same bounded radial detail.
        band.top_radius = cone.bottom_radius * (1.0 - fraction) + 0.035 # Follow the roof taper with a small visible trim offset.
        band.bottom_radius = band.top_radius # Keep each ornamental band level.
        band.height = 0.08 # Make trim readable without excessive geometry.
        band.radial_segments = 12 # Match the spire's facets.
        _mesh(root, "Copper Spire Band", band, origin + Vector3.UP * rise * fraction, &"copper", scale_value) # Place opaque trim that remains compatible with city batching.
    var finial: SphereMesh = SphereMesh.new() # Crown the tower with a small faceted crystal.
    finial.radius = 0.22 # Keep the ornament proportional to the roof.
    finial.height = 0.44 # Preserve the crystal's spherical scale.
    finial.radial_segments = 8 # Bound decorative triangle work.
    finial.rings = 4 # Keep the crystal visibly faceted.
    _mesh(root, "Arcane Finial", finial, origin + Vector3.UP * (rise + 0.18), &"crystal") # Make the apex recognizably magical without adding dynamic lights.
    var sigil: TorusMesh = TorusMesh.new() # Mark the tower entrance with a copper arcane circle.
    sigil.inner_radius = 0.30 # Leave the centre of the circular entrance ornament open.
    sigil.outer_radius = 0.40 # Keep the marker proportional to an ordinary doorway.
    sigil.rings = 12 # Bound the ornament's circular detail.
    sigil.ring_segments = 6 # Keep the tube low-poly.
    var marker: MeshInstance3D = _mesh(root, "Arcane Door Sigil", sigil, Vector3(0.0, 3.15, -depth * 0.5 - 0.12), &"copper") # Place the marker above the existing front entrance.
    marker.rotation.x = PI * 0.5 # Face the circular marker toward the entrance approach.
    _mesh(root, "Sigil Crystal", finial, marker.position, &"crystal", Vector3.ONE * 0.6) # Give the entrance marker a blue focal point.
    var bounds: AABB = root.get_meta("wizard_roof_bounds", AABB()) # Read the aggregate roof and decoration extent.
    bounds = bounds.merge(marker.transform * sigil.get_aabb()) # Include the marker's final rotated geometry.
    root.set_meta("wizard_roof_bounds", bounds) # Preserve complete bounds for both procedural build paths.

static func _mesh(root: Node3D, title: String, mesh: Mesh, position: Vector3, material_id: StringName, scale_value: Vector3 = Vector3.ONE) -> MeshInstance3D: # Add one static primitive and expand its aggregate bounds.
    var node: MeshInstance3D = MeshInstance3D.new() # Keep decorative geometry in the existing static scene hierarchy.
    node.name = title # Name generated components clearly for editor inspection.
    node.mesh = mesh # Retain native primitive resources for batching and collision reuse.
    node.material_override = _material(material_id) # Share immutable opaque surface materials.
    node.position = position # Place the component in building-local coordinates.
    node.scale = scale_value # Fit rectangular plots without scaling the parent building.
    root.add_child(node) # Compose decoration with the streamed house lifecycle.
    var bounds: AABB = node.transform * mesh.get_aabb() # Account for the component's local transform.
    if root.has_meta("wizard_roof_bounds"): bounds = bounds.merge(root.get_meta("wizard_roof_bounds")) # Accumulate every roof component's extent.
    root.set_meta("wizard_roof_bounds", bounds) # Expose bounds to the generic mesh finalization step.
    return node # Permit the caller to align collision or adjust orientation.

static func _material(id: StringName) -> StandardMaterial3D: # Cache simple flat surfaces instead of allocating them for each tower.
    if not _materials.has(id): # Create each shared material only on first use.
        var material: StandardMaterial3D = StandardMaterial3D.new() # Use ordinary opaque shading compatible with city static batching.
        material.albedo_color = Color("41355e") if id == &"slate" else Color("b48749") if id == &"copper" else Color("62a9c4") # Distinguish violet slate, copper trim and blue crystal.
        material.roughness = 0.8 # Keep the low-poly surfaces consistent with surrounding architecture.
        _materials[id] = material # Retain the reusable surface for later streamed towers.
    return _materials[id] # Return the canonical shared material.
