extends RefCounted # Furnish wizard studies with bounded native meshes and solid furniture.
class_name WizardTowerInterior # Keep magical room dressing separate from travel and ordinary room construction.
static var _materials: Dictionary[Color, StandardMaterial3D] = {} # Share simple surfaces across rebuilt studies.

static func decorate(room: Node3D, origin: Vector3, parameters: Dictionary) -> void: # Add a study without obstructing the player's central entrance space.
    var study: Node3D = Node3D.new() # Own the room's furniture under one disposable component.
    study.name = "Wizard Study" # Expose the authored room purpose clearly in the scene tree.
    study.position = origin # Match the existing building interior's physical coordinate space.
    room.add_child(study) # Tie all decoration and collision to the interior lifecycle.
    var width: float = float(parameters.get("width", 5.5)) # Fit furniture to the actual generated room.
    var depth: float = float(parameters.get("depth", 5.5)) # Retain a clear centre and southern spawn approach.
    for side: float in [-1.0, 1.0]: # Place compact bookshelves against the side walls.
        var position: Vector3 = Vector3(side * (width * 0.5 - 0.4), 1.0, -depth * 0.18) # Leave the central aisle open for entering and leaving.
        _box(study, "Study Bookshelf", position, Vector3(0.6, 2.0, 1.5), Color("49372e"), true) # Give the bookshelf a solid cabinet footprint.
        for level: int in range(3): # Add a small set of colourful book spines per shelf.
            for book: int in range(4): # Bound static decoration independently from room size.
                var book_position: Vector3 = position + Vector3(-side * 0.32, -0.6 + float(level) * 0.6, -0.48 + float(book) * 0.3) # Face the book spines into the room.
                _box(study, "Spellbook", book_position, Vector3(0.07, 0.34, 0.22), Color("536a91") if book % 2 == 0 else Color("783c52"), false) # Suggest a magical library without external art dependencies.
    var desk_position: Vector3 = Vector3(0.0, 0.75, -depth * 0.5 + 0.85) # Keep the writing desk against the far wall.
    _box(study, "Writing Desk", desk_position, Vector3(minf(width - 1.8, 2.6), 1.4, 0.7), Color("634a36"), true) # Provide a solid desk without blocking the central route.
    _box(study, "Open Grimoire", desk_position + Vector3(-0.35, 0.73, 0.0), Vector3(0.5, 0.05, 0.35), Color("e0d3b0"), false) # Place a readable book-shaped object on the desk surface.
    var crystal: MeshInstance3D = MeshInstance3D.new() # Add a small arcane study focal point.
    var mesh: SphereMesh = SphereMesh.new() # Use a faceted native crystal shape.
    mesh.radius = 0.22 # Keep the crystal proportional to the furniture.
    mesh.height = 0.44 # Preserve the ornament's native proportions.
    mesh.radial_segments = 8 # Bound the decorative mesh density.
    mesh.rings = 4 # Retain a deliberate low-poly appearance.
    crystal.name = "Study Crystal" # Identify the magical desk ornament.
    crystal.mesh = mesh # Retain the native reusable primitive.
    crystal.material_override = _material(Color("62a9c4")) # Reuse the exterior crystal colour without expensive dynamic lights.
    crystal.position = desk_position + Vector3(0.6, 0.94, 0.0) # Rest the crystal on the writing surface.
    study.add_child(crystal) # Compose the ornament with the interior's ownership.

static func _box(root: Node3D, title: String, position: Vector3, size: Vector3, colour: Color, collision: bool) -> void: # Build one piece of study furniture or decoration.
    var node: MeshInstance3D = MeshInstance3D.new() # Add a simple static visual component.
    var mesh: BoxMesh = BoxMesh.new() # Reuse native box geometry for furniture and books.
    mesh.size = size # Match the requested visual footprint.
    node.name = title # Keep generated study objects discoverable.
    node.mesh = mesh # Retain the bounded primitive mesh.
    node.material_override = _material(colour) # Share immutable flat materials.
    node.position = position # Place the piece in study-local coordinates.
    root.add_child(node) # Tie the piece to the study lifecycle.
    if collision: # Keep physical furniture solid while leaving tiny decorations nonblocking.
        var body: StaticBody3D = StaticBody3D.new() # Own collision beneath the matching visual transform.
        var collider: CollisionShape3D = CollisionShape3D.new() # Compose native furniture collision.
        var shape: BoxShape3D = BoxShape3D.new() # Match the furniture's actual solid footprint.
        shape.size = size # Use the same dimensions as the visible object.
        collider.shape = shape # Bind the primitive collision resource.
        body.add_child(collider) # Keep collision under static physics ownership.
        node.add_child(body) # Inherit the furniture's position without duplicating coordinates.

static func _material(colour: Color) -> StandardMaterial3D: # Share opaque room surfaces to reduce repeated allocations.
    if not _materials.has(colour): # Allocate a surface only when a new study colour is used.
        var material: StandardMaterial3D = StandardMaterial3D.new() # Keep shading compatible with ordinary interior geometry.
        material.albedo_color = colour # Apply the authored study palette.
        material.roughness = 0.9 # Match surrounding matte low-poly surfaces.
        _materials[colour] = material # Retain the reusable material for later visits.
    return _materials[colour] # Return the canonical study surface.
