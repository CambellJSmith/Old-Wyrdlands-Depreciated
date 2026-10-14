extends RefCounted # Builds one large ancient Cambell temple as a compact procedural scenery batch.
class_name CambellTempleGeometry # Encapsulates temple architecture, appearance and collision independently from streaming.

const STONE: Color = Color(0.47, 0.46, 0.42) # Colours the weathered pale-grey temple masonry.
const DARK_STONE: Color = Color(0.27, 0.28, 0.27) # Distinguishes the oldest sanctum and central monument.
const BRONZE: Color = Color(0.48, 0.31, 0.15) # Marks surviving Cambell sigil inlays without dynamic materials.
const ALTAR_STONE: Color = Color(0.36, 0.35, 0.32) # Separates the ritual altar from the surrounding floor.
const PLATFORM_TOP: float = 1.6 # Raises the main court above uneven terrain while the foundation remains buried.
const SANCTUM_TOP: float = 2.35 # Raises the inner temple court above the main processional platform.
var _stream: SurfaceTool # Accumulates the complete temple into one render surface.
var _sampler: CambellTempleSampler # Supplies exact terrain grounding at the monument centre.
var _definition: Dictionary # Retains immutable generated temple identity and orientation.
var _origin: Vector2 # Stores the absolute temple centre for floating-origin metadata.
var _base_height: float # Converts absolute terrain elevation into root-local geometry.
var _yaw: float # Rotates the complete authored temple plan around the world vertical axis.
var _rng: RandomNumberGenerator # Supplies deterministic ruin variation for each temple.

func build(sampler: CambellTempleSampler, definition: Dictionary, boarded: bool = true) -> Node3D: # Creates one complete collidable temple shrine.
    _sampler = sampler # Captures authoritative terrain grounding.
    _definition = definition # Retains stable generated identity and orientation.
    _origin = definition["position"] # Stores the absolute horizontal world position.
    _base_height = sampler.ground_height(_origin) # Grounds the root at the actual rendered terrain centre.
    _yaw = definition["yaw"] # Retains the deterministic temple heading.
    _rng = RandomNumberGenerator.new() # Creates a private appearance random stream.
    _rng.seed = definition["seed"] # Recreates identical weathering after unloading.
    _stream = SurfaceTool.new() # Creates one shared geometry batch.
    _stream.begin(Mesh.PRIMITIVE_TRIANGLES) # Emits explicit solid triangles for scenery and collision.
    _build_foundation() # Adds the buried court, sanctum and processional stairs.
    _build_colonnade() # Adds monumental intact and ruined columns around the inner court.
    _build_sanctum() # Adds the rear shrine wall, altar and Cambell-mark monolith.
    var mesh: ArrayMesh = _stream.commit() # Uploads the entire temple as one mesh resource.
    var material: StandardMaterial3D = StandardMaterial3D.new() # Creates one inexpensive opaque temple material.
    material.vertex_color_use_as_albedo = true # Reads stone and bronze colours from the batched vertices.
    material.roughness = 0.94 # Keeps ancient masonry and oxidised bronze predominantly matte.
    mesh.surface_set_material(0, material) # Assigns one material to the single batched surface.
    var root: StaticBody3D = StaticBody3D.new() # Owns temple rendering and static collision together.
    root.name = "Temple Of Cambell" # Gives the streamed landmark a readable scene-tree name.
    root.set_meta("world_position", Vector3(_origin.x, _base_height, _origin.y)) # Preserves absolute placement across floating-origin shifts.
    root.set_meta("poi_title", String(definition["title"])) # Supplies the exploration map label.
    root.set_meta("temple_id", String(definition["id"])) # Exposes a stable quest identity independent from scene instances.
    root.set_meta("clearing_radius", CambellTempleSampler.CLEARING_RADIUS) # Exposes the actual reserved footprint for discovery checks.
    var visual: MeshInstance3D = MeshInstance3D.new() # Displays the complete batched architecture.
    visual.name = "Ancient Temple Architecture" # Identifies the single temple render batch.
    visual.mesh = mesh # Reuses the geometry uploaded for this temple.
    root.add_child(visual) # Couples visual lifetime to streamed temple ownership.
    var collision: CollisionShape3D = CollisionShape3D.new() # Holds solid temple architecture collision.
    collision.name = "Temple Collision" # Identifies the physical monument surface.
    collision.shape = mesh.create_trimesh_shape() # Matches stairs, floors, columns and shrine stone exactly with one static shape.
    root.add_child(collision) # Couples collision lifetime to the streamed temple.
    _build_boards(root, material, boarded)
    var podium: TemplePodium = TemplePodium.new()
    podium.temple_id = String(definition["id"])
    podium.position = Vector3(0, SANCTUM_TOP, 0)
    root.add_child(podium)
    return root # Leaves floating-origin placement and discovery to the streamer.

func _build_foundation() -> void: # Builds a broad buried platform that remains solid across modest terrain variation.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.45, 0.0)), Vector3(54.0, 4.1, 42.0), _stone(0.02)) # Buries the main plinth deeply enough to avoid exposed floating edges.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.98, 0.0)), Vector3(36.0, 0.75, 32.0), _stone(0.05)) # Raises the inner sanctum court above the processional platform.
    for step: int in range(3):
        var rise: float = float(step + 1) * 0.25
        _box(Transform3D(Basis.IDENTITY, Vector3(0, PLATFORM_TOP + rise * 0.5, 18.4 - step * 0.8)), Vector3(8.0, rise, 0.9), _stone(0.05))
    for tier: int in range(8): # Builds a broad eight-step southern approach from terrain to the raised court.
        var progress: float = float(tier) / 7.0 # Normalizes the current stair height across the approach.
        var height: float = 0.25 + progress * (PLATFORM_TOP - 0.25) # Rises gently enough for normal character traversal.
        var depth: float = 2.0 # Gives every tread ample player footing.
        var z: float = 34.0 - float(tier) * depth # Advances the staircase toward the temple platform.
        _box(Transform3D(Basis.IDENTITY, Vector3(0.0, height * 0.5 - 0.45, z)), Vector3(18.0, height + 0.9, depth + 0.08), _stone(0.03 + progress * 0.03)) # Embeds each step into terrain and its neighbouring tread.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, PLATFORM_TOP + 0.22, 20.4)), Vector3(20.0, 0.44, 3.2), DARK_STONE.lightened(0.09)) # Marks the threshold between stair and sacred court.
    for side: int in [-1, 1]: # Adds low processional parapets without blocking the central approach.
        _box(Transform3D(Basis.IDENTITY, Vector3(float(side) * 24.4, PLATFORM_TOP + 0.8, 0.0)), Vector3(1.4, 1.6, 38.0), _stone(0.0)) # Frames the court with heavy ancient edge masonry.

func _build_colonnade() -> void: # Surrounds the raised sanctum with large columns and partial surviving lintels.
    var positions: Array[Vector2] = [] # Collects a deterministic rectangular colonnade plan.
    for z: float in [-12.0, -4.0, 4.0, 12.0]: # Places four columns down each long side.
        positions.append(Vector2(-15.0, z)) # Adds the western colonnade column.
        positions.append(Vector2(15.0, z)) # Adds the eastern colonnade column.
    for x: float in [-9.0, -3.0, 3.0, 9.0]: # Adds rear columns while preserving the broad front stair axis.
        positions.append(Vector2(x, -12.0)) # Reinforces the shrine end of the temple.
    for index: int in range(positions.size()): # Builds each monumental column with deterministic ruin variation.
        var intact: bool = index in [0, 1, 4, 5, 8, 9] or _rng.randf() > 0.38 # Retains a readable temple silhouette while allowing broken columns.
        var height: float = _rng.randf_range(9.8, 11.4) if intact else _rng.randf_range(4.0, 7.8) # Varies damage without changing footprint or collision ownership.
        _column(positions[index], height, 0.86, _stone(_rng.randf_range(0.0, 0.09))) # Builds an octagonal fluted-looking stone support.
    _box(Transform3D(Basis.IDENTITY, Vector3(-15.0, 12.65, -4.0)), Vector3(1.9, 1.1, 17.0), _stone(0.08)) # Leaves one tall surviving western lintel run.
    _box(Transform3D(Basis.IDENTITY, Vector3(15.0, 12.65, 4.0)), Vector3(1.9, 1.1, 17.0), _stone(0.07)) # Leaves a staggered eastern lintel to make the ruin asymmetrical.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, 12.65, -12.0)), Vector3(19.0, 1.1, 1.9), _stone(0.06)) # Crowns the shrine end with a surviving monumental beam.

func _build_sanctum() -> void: # Builds the inner altar and unmistakable Cambell monument at the rear of the temple.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, 5.4, -15.4)), Vector3(36.0, 6.1, 2.4), DARK_STONE.lightened(0.08)) # Forms a heavy rear shrine wall behind the altar.
    for side: int in [-1, 1]:
        _box(Transform3D(Basis.IDENTITY, Vector3(float(side) * 17.0, SANCTUM_TOP + 3.1, -1.5)), Vector3(2.0, 6.2, 31.0), DARK_STONE.lightened(0.1))
        _box(Transform3D(Basis.IDENTITY, Vector3(float(side) * 10.25, SANCTUM_TOP + 3.5, 14.4)), Vector3(15.5, 7.0, 2.0), _stone(0.06))
    _box(Transform3D(Basis.IDENTITY, Vector3(0, SANCTUM_TOP + 6.1, 14.4)), Vector3(5.0, 1.8, 2.0), _stone(0.1))
    for side: int in [-1, 1]: # Retain the old broken inner wall returns.
        _box(Transform3D(Basis.IDENTITY, Vector3(float(side) * 14.0, 4.2, -10.0)), Vector3(2.0, 3.7 + _rng.randf_range(0.0, 2.4), 10.0), DARK_STONE.lightened(0.10)) # Suggests a roofless ruined inner chamber.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, SANCTUM_TOP + 0.65, -5.8)), Vector3(9.0, 1.3, 6.5), ALTAR_STONE) # Raises a broad ritual altar before the god monument.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, SANCTUM_TOP + 1.55, -7.0)), Vector3(5.8, 0.5, 2.0), BRONZE.darkened(0.12)) # Adds a surviving bronze offering plate as part of the static mesh.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, 7.0, -13.7)), Vector3(5.6, 9.3, 1.0), DARK_STONE) # Creates the tall central Cambell monolith against the shrine wall.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, 11.85, -13.65)), Vector3(7.2, 0.65, 1.18), _stone(0.10)) # Caps the monument with a broad weathered crown stone.
    _append_cambell_mark() # Adds a raised bronze three-stroke mark visible from the temple approach.
    for side: int in [-1, 1]: # Adds flanking votive stones to broaden the central composition.
        _box(Transform3D(Basis.IDENTITY, Vector3(float(side) * 5.4, 4.6, -12.8)), Vector3(2.2, 4.5, 2.2), _stone(0.04)) # Creates two square devotional pillars.
        _box(Transform3D(Basis.IDENTITY, Vector3(float(side) * 5.4, 7.0, -12.8)), Vector3(2.8, 0.45, 2.8), BRONZE.darkened(0.18)) # Gives each votive pillar a small oxidised cap.

static func set_boarded(root: Node3D, boarded: bool) -> void:
    var boards: StaticBody3D = root.get_node("Royal Door Boards") as StaticBody3D
    boards.visible = boarded
    (boards.get_node("Boards Collision") as CollisionShape3D).set_deferred("disabled", not boarded)

func _build_boards(root: Node3D, material: StandardMaterial3D, boarded: bool) -> void:
    _stream = SurfaceTool.new()
    _stream.begin(Mesh.PRIMITIVE_TRIANGLES)
    for row: int in range(8):
        var colour: Color = Color(0.32, 0.18, 0.08).lightened(float(row % 3) * 0.035)
        _box(Transform3D(Basis.IDENTITY, Vector3(0, SANCTUM_TOP + 0.32 + row * 0.64, 15.5)), Vector3(5.6, 0.62, 0.24), colour)
        for side: int in [-1, 1]:
            _box(Transform3D(Basis.IDENTITY, Vector3(side * 2.25, SANCTUM_TOP + 0.32 + row * 0.64, 15.65)), Vector3(0.09, 0.09, 0.08), Color(0.14, 0.14, 0.13))
    for side: int in [-1, 1]:
        _box(Transform3D(Basis(Vector3.BACK, deg_to_rad(side * 40.0)), Vector3(0, SANCTUM_TOP + 2.6, 15.72)), Vector3(6.4, 0.32, 0.2), Color(0.24, 0.12, 0.05))
    var mesh: ArrayMesh = _stream.commit()
    mesh.surface_set_material(0, material)
    var boards: StaticBody3D = StaticBody3D.new()
    boards.name = "Royal Door Boards"
    boards.visible = boarded
    var visual: MeshInstance3D = MeshInstance3D.new()
    visual.mesh = mesh
    boards.add_child(visual)
    var collision: CollisionShape3D = CollisionShape3D.new()
    collision.name = "Boards Collision"
    var shape: BoxShape3D = BoxShape3D.new()
    shape.size = Vector3(5.6, 5.2, 0.5)
    collision.shape = shape
    collision.position = Vector3(0, SANCTUM_TOP + 2.6, 15.6)
    collision.disabled = not boarded
    boards.add_child(collision)
    root.add_child(boards)

func _append_cambell_mark() -> void: # Builds a raised abstract W-shaped divine mark on the monolith face.
    var face_z: float = -13.12 # Places bronze slightly proud of the monolith's approach-facing surface.
    var mark_y: float = 7.5 # Centres the divine mark high enough to read across the processional court.
    var left_basis: Basis = Basis(Vector3.BACK, deg_to_rad(-24.0)) # Tilts the first descending mark stroke in the monolith plane.
    var inner_left_basis: Basis = Basis(Vector3.BACK, deg_to_rad(24.0)) # Tilts the second stroke back toward the centre crest.
    var inner_right_basis: Basis = Basis(Vector3.BACK, deg_to_rad(-24.0)) # Mirrors the central descent without adding another material.
    var right_basis: Basis = Basis(Vector3.BACK, deg_to_rad(24.0)) # Completes the broad W-shaped Cambell mark.
    _box(Transform3D(left_basis, Vector3(-1.75, mark_y + 0.15, face_z)), Vector3(0.42, 4.3, 0.22), BRONZE) # Adds the outer-left bronze stroke.
    _box(Transform3D(inner_left_basis, Vector3(-0.58, mark_y - 0.65, face_z)), Vector3(0.42, 3.5, 0.22), BRONZE.lightened(0.05)) # Adds the inner-left bronze stroke.
    _box(Transform3D(inner_right_basis, Vector3(0.58, mark_y - 0.65, face_z)), Vector3(0.42, 3.5, 0.22), BRONZE.lightened(0.05)) # Adds the inner-right bronze stroke.
    _box(Transform3D(right_basis, Vector3(1.75, mark_y + 0.15, face_z)), Vector3(0.42, 4.3, 0.22), BRONZE) # Adds the outer-right bronze stroke.
    _box(Transform3D(Basis.IDENTITY, Vector3(0.0, mark_y + 2.5, face_z)), Vector3(4.8, 0.38, 0.24), BRONZE.darkened(0.08)) # Crowns the strokes with one horizontal divine-sign bar.

func _column(offset: Vector2, height: float, radius: float, colour: Color) -> void: # Builds one faceted monumental column with a base and capital.
    var base_y: float = SANCTUM_TOP # Starts columns on the raised inner court.
    _box(Transform3D(Basis.IDENTITY, Vector3(offset.x, base_y + 0.28, offset.y)), Vector3(2.5, 0.56, 2.5), colour.darkened(0.08)) # Seats the shaft on a broad square base.
    _cylinder(Vector3(offset.x, base_y + 0.56, offset.y), radius, height, 10, colour) # Builds the main stone shaft with a compact decagonal profile.
    if height > 9.0: # Gives only intact tall columns their surviving capitals.
        _box(Transform3D(Basis.IDENTITY, Vector3(offset.x, base_y + height + 0.82, offset.y)), Vector3(2.35, 0.52, 2.35), colour.lightened(0.05)) # Caps the surviving shaft with a readable temple capital.

func _cylinder(base: Vector3, radius: float, height: float, segments: int, colour: Color) -> void: # Emits a closed low-poly vertical cylinder into the shared mesh.
    var bottom_centre: Vector3 = base # Retains the shaft's lower centre.
    var top_centre: Vector3 = base + Vector3.UP * height # Retains the shaft's upper centre.
    for index: int in range(segments): # Builds each faceted shaft segment.
        var angle_a: float = TAU * float(index) / float(segments) # Resolves the current radial edge.
        var angle_b: float = TAU * float(index + 1) / float(segments) # Resolves the next radial edge.
        var radial_a: Vector3 = Vector3(cos(angle_a) * radius, 0.0, sin(angle_a) * radius) # Creates the first rim direction.
        var radial_b: Vector3 = Vector3(cos(angle_b) * radius, 0.0, sin(angle_b) * radius) # Creates the second rim direction.
        var bottom_a: Vector3 = bottom_centre + radial_a # Resolves the first lower rim vertex.
        var bottom_b: Vector3 = bottom_centre + radial_b # Resolves the second lower rim vertex.
        var top_a: Vector3 = top_centre + radial_a # Resolves the first upper rim vertex.
        var top_b: Vector3 = top_centre + radial_b # Resolves the second upper rim vertex.
        var outward: Vector3 = (radial_a + radial_b).normalized() # Faces the shaft segment away from its axis.
        _quad(bottom_a, bottom_b, top_b, top_a, colour, outward) # Closes the current vertical shaft face.
        _triangle(top_centre, top_a, top_b, colour.lightened(0.05), Vector3.UP) # Closes the upper face for broken columns and capitals.
        _triangle(bottom_centre, bottom_b, bottom_a, colour.darkened(0.08), Vector3.DOWN) # Closes the buried lower shaft face.

func _box(transform: Transform3D, size: Vector3, colour: Color) -> void: # Emits one arbitrarily oriented solid rectangular stone block.
    var half: Vector3 = size * 0.5 # Converts dimensions into local corner offsets.
    var local: Array[Vector3] = [Vector3(-half.x, -half.y, -half.z), Vector3(half.x, -half.y, -half.z), Vector3(half.x, half.y, -half.z), Vector3(-half.x, half.y, -half.z), Vector3(-half.x, -half.y, half.z), Vector3(half.x, -half.y, half.z), Vector3(half.x, half.y, half.z), Vector3(-half.x, half.y, half.z)] # Defines the eight solid box corners.
    var point: Array[Vector3] = [] # Stores transformed corners in temple-local coordinates.
    for corner: Vector3 in local: point.append(transform * corner) # Applies the requested position and orientation to every corner.
    _quad(point[1], point[5], point[6], point[2], colour, transform.basis * Vector3.RIGHT) # Emits the positive-X face.
    _quad(point[4], point[0], point[3], point[7], colour.darkened(0.04), transform.basis * Vector3.LEFT) # Emits the negative-X face.
    _quad(point[3], point[2], point[6], point[7], colour.lightened(0.04), transform.basis * Vector3.UP) # Emits the upper face.
    _quad(point[0], point[4], point[5], point[1], colour.darkened(0.10), transform.basis * Vector3.DOWN) # Emits the lower face.
    _quad(point[4], point[7], point[6], point[5], colour.darkened(0.02), transform.basis * Vector3.BACK) # Emits the positive-Z face.
    _quad(point[0], point[1], point[2], point[3], colour, transform.basis * Vector3.FORWARD) # Emits the negative-Z face.

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, outward: Vector3) -> void: # Splits one planar solid face into two consistently oriented triangles.
    _triangle(a, b, c, colour, outward) # Emits the first half of the quad.
    _triangle(a, c, d, colour, outward) # Emits the second half of the quad.

func _triangle(a: Vector3, b: Vector3, c: Vector3, colour: Color, outward: Vector3) -> void: # Emits one clockwise Godot triangle with an explicit outward normal.
    var normal: Vector3 = -(b - a).cross(c - a).normalized() # Computes the normal matching Godot's clockwise front-face convention.
    var corners: PackedVector3Array = PackedVector3Array([a, b, c]) # Retains the requested triangle order.
    if normal.dot(outward) < 0.0: # Detects an inward-facing triangle.
        corners = PackedVector3Array([a, c, b]) # Reverses winding while preserving geometry.
        normal = -normal # Keeps the shading normal aligned with the corrected face.
    for vertex: Vector3 in corners: # Emits every complete vertex into the shared surface.
        _stream.set_normal(normal) # Uses crisp faceted architectural lighting.
        _stream.set_color(colour) # Applies per-face weathered stone or bronze colour.
        _stream.add_vertex(vertex) # Appends the final triangle corner.

func _stone(lighten: float) -> Color: # Produces bounded deterministic masonry variation without additional materials.
    return STONE.lightened(clampf(lighten + _rng.randf_range(-0.025, 0.025), 0.0, 0.16)) # Keeps temple stone coherent while avoiding perfectly uniform faces.
