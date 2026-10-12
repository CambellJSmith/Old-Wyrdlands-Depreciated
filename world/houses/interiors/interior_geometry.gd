extends RefCounted # Batch static interior surfaces while retaining simple physical collision.
class_name InteriorGeometry # Share native geometry construction between room shells, stairs and furnishings.
var _root: Node3D # Retain the currently composed interior owner.
var _body: StaticBody3D # Own all noninteractive room collision in one static body.
var _vertices: PackedVector3Array = PackedVector3Array() # Accumulate visible vertices for a single opaque mesh.
var _normals: PackedVector3Array = PackedVector3Array() # Retain correctly transformed surface normals.
var _colours: PackedColorArray = PackedColorArray() # Store authored surface colours per vertex.
var _indices: PackedInt32Array = PackedInt32Array() # Retain indexed native primitive topology.
var _features: Array[Dictionary] = [] # Record semantic furniture and structural bounds for verification.
static var _cube: BoxMesh # Share unit box source geometry across interior builds.
static var _material: StandardMaterial3D # Share the opaque vertex-colour material across interiors.

func _init(root: Node3D) -> void: # Bind static construction to one disposable room scene.
    _root = root # Retain local coordinate ownership.
    _body = StaticBody3D.new() # Compose one static physics owner for the generated room.
    _body.name = "Interior Collision" # Identify physical room structure clearly.
    root.add_child(_body) # Tie all shapes to the room lifecycle.
    if _cube == null: # Allocate a reusable unit cube only on first construction.
        _cube = BoxMesh.new() # Retain native primitive topology.
        _cube.size = Vector3.ONE # Match the transform dimensions used by furniture and room boxes.
    if _material == null: # Allocate the shared opaque material only on first use.
        _material = StandardMaterial3D.new() # Use native static shading for all opaque furniture.
        _material.vertex_color_use_as_albedo = true # Retain individual furniture colours inside one mesh.
        _material.roughness = 0.9 # Match matte exterior architecture.

func box(title: String, position: Vector3, size: Vector3, colour: Color, solid: bool = false) -> void: # Add a coloured box with optional matching collision.
    var transform: Transform3D = Transform3D(Basis.IDENTITY.scaled(size), position) # Fit the shared unit cube to the requested dimensions.
    append_mesh(_cube, transform, colour) # Bake the visual into the room's opaque geometry buffer.
    _features.append({"name": title, "bounds": AABB(position - size * 0.5, size), "solid": solid}) # Retain semantic object bounds without hundreds of scene nodes.
    if solid: collider_box(title, position, size) # Keep collision ownership separate from batched rendering.

func proxy(title: String, position: Vector3, size: Vector3) -> void: # Retain solid furniture clearance while its visible geometry uses detailed legs and surfaces.
    _features.append({"name": title, "bounds": AABB(position - size * 0.5, size), "solid": true}) # Record the same semantic physical footprint used by circulation tests.
    collider_box(title, position, size) # Keep a simple solid collision envelope independently from decorative geometry.

func add_component(node: Node3D) -> void: # Attach interactive objects, glass and bounded room lighting to the interior owner.
    _root.add_child(node) # Preserve local room coordinates and disposal ownership.

func get_feature_bounds(title: String) -> Array[AABB]: # Expose detached placement anchors for furnishings already composed in this room.
    var bounds: Array[AABB] = [] # Return only value-type bounds instead of mutable construction records.
    for feature: Dictionary in _features: # Inspect the bounded semantic room inventory.
        if String(feature.name) == title: bounds.append(feature.bounds) # Retain matching placement surfaces without exposing internal buffers.
    return bounds # Keep decorative placement inside existing furniture envelopes.

func collider_box(title: String, position: Vector3, size: Vector3) -> void: # Add physical glass or structural collision without an opaque visual.
    var shape: BoxShape3D = BoxShape3D.new() # Use a cheap native primitive collider.
    shape.size = size # Match the intended solid footprint.
    var collider: CollisionShape3D = CollisionShape3D.new() # Compose collision beneath shared static ownership.
    collider.name = title # Identify the physical object.
    collider.shape = shape # Retain the primitive resource.
    collider.position = position # Align collision with room-local geometry.
    _body.add_child(collider) # Retain the same physical space as the batched mesh.

func hull(title: String, points: PackedVector3Array) -> void: # Add a smooth walkable stair collision hull.
    var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new() # Use a bounded convex wedge for each stair flight.
    shape.points = points # Retain the actual ramp vertices.
    var collider: CollisionShape3D = CollisionShape3D.new() # Compose the walkable ramp shape.
    collider.name = title # Identify the stair flight in physics inspection.
    collider.shape = shape # Assign the native convex resource.
    _body.add_child(collider) # Keep the ramp in room-local coordinates.

func append_mesh(mesh: Mesh, transform: Transform3D, colour: Color) -> void: # Bake native primitive surfaces into the shared vertex buffers.
    var normal_basis: Basis = transform.basis.inverse().transposed() # Preserve normals under nonuniform furniture scaling.
    for surface: int in range(mesh.get_surface_count()): # Support ordinary native meshes with indexed or unindexed triangles.
        var arrays: Array = mesh.surface_get_arrays(surface) # Read the source primitive buffers.
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] # Read source vertex positions.
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] # Read source normals.
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array() # Support unindexed primitive surfaces.
        var offset: int = _vertices.size() # Retain the destination vertex base for index rebasing.
        for index: int in range(vertices.size()): # Copy each source vertex once.
            _vertices.append(transform * vertices[index]) # Bake furniture transforms into room coordinates.
            _normals.append((normal_basis * normals[index]).normalized()) # Keep hard edges and correct lighting.
            _colours.append(colour) # Preserve each object's authored colour.
        if indices.is_empty(): # Supply sequential triangle indices when the source is unindexed.
            for index: int in range(vertices.size()): _indices.append(offset + index) # Reference the copied source vertices.
        else: # Preserve native primitive indexing when available.
            for index: int in indices: _indices.append(offset + index) # Rebase every index into the room buffer.

func finish() -> void: # Upload the complete static interior as one coloured mesh.
    var arrays: Array = [] # Prepare the standard native mesh array slots.
    arrays.resize(Mesh.ARRAY_MAX) # Match Godot's mesh array contract.
    arrays[Mesh.ARRAY_VERTEX] = _vertices # Supply batched positions.
    arrays[Mesh.ARRAY_NORMAL] = _normals # Supply corrected normals.
    arrays[Mesh.ARRAY_COLOR] = _colours # Supply per-object colours.
    arrays[Mesh.ARRAY_INDEX] = _indices # Supply indexed triangle topology.
    var mesh: ArrayMesh = ArrayMesh.new() # Compose one static opaque room mesh.
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays) # Upload bounded construction buffers.
    mesh.surface_set_material(0, _material) # Reuse the shared native opaque material.
    var node: MeshInstance3D = MeshInstance3D.new() # Own the final visible room geometry.
    node.name = "Interior Geometry" # Keep the static draw batch recognizable.
    node.mesh = mesh # Retain the uploaded room surface.
    _root.add_child(node) # Tie visible geometry to the room lifecycle.
    _root.set_meta("interior_features", _features) # Expose semantic layout observations for tests and inspection.
