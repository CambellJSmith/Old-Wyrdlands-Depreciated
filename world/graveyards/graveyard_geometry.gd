extends RefCounted # Builds grave plots as one matte low-poly scenery batch.
class_name GraveyardGeometry # Encapsulates tombstone silhouettes and disturbed dirt geometry.

const DIRT: Color = Color(0.29, 0.18, 0.10) # Colours freshly disturbed grave soil.
const STONE: Color = Color(0.49, 0.50, 0.45) # Colours weathered cemetery markers.
var _stream: SurfaceTool # Accumulates a single cemetery mesh.
var _sampler: GraveyardSampler # Grounds every dirt edge on actual rendered terrain.
var _origin: Vector2 # Retains the cemetery's absolute horizontal origin.
var _base_height: float # Converts sampled ground into scenery-local elevation.
var _yaw: float # Rotates the entire layout without rotating terrain grounding.
var _rng: RandomNumberGenerator # Supplies reproducible soil and stone variation.

func build(sampler: GraveyardSampler, definition: Dictionary) -> Node3D: # Creates a complete cemetery with solid headstones and grave mounds.
    _sampler = sampler # Captures exact ground queries.
    _origin = definition["position"] # Captures the stable POI position.
    _base_height = sampler.ground_height(_origin) # Establishes the floating-origin root elevation.
    _yaw = definition["yaw"] # Captures layout orientation.
    _rng = RandomNumberGenerator.new() # Creates a private appearance sequence.
    _rng.seed = definition["seed"] # Recreates matching scenery after unloading.
    _stream = SurfaceTool.new() # Creates one batched procedural surface.
    _stream.begin(Mesh.PRIMITIVE_TRIANGLES) # Uses explicit triangle normals and clockwise winding.
    var opened_count: int = 0 # Tracks the unique starting rupture.
    var plots: Array[Dictionary] = GraveyardLayout.plots(definition) # Reads every stable plot.
    for plot: Dictionary in plots: # Builds complete dirt-and-marker grave plots.
        var centre: Vector2 = plot["offset"] # Retains the local plot centre.
        if plot["open"]: # Leaves the terrain-cut starting grave empty.
            opened_count += 1 # Records the unique opened plot.
            _blast_earth() # Throws asymmetrical earth outward around the opening.
        else: # Builds ordinary closed dirt graves.
            _mound(centre, Vector2(0.66, 1.35), _rng.randf_range(0.15, 0.25), DIRT) # Makes a raised elongated patch of freshly worked soil.
        _headstone(centre + Vector2(0.0, -1.75), int(plot["style"]), bool(plot["open"])) # Places the marker at the head of its own grave.
    GraveyardWallGeometry.append_to(_stream, definition, _point) # Adds grounded grey walls while preserving two unobstructed cemetery entrances.
    var material: StandardMaterial3D = StandardMaterial3D.new() # Shares a matte stone-and-soil surface.
    material.vertex_color_use_as_albedo = true # Reads per-face weathering and earth colours.
    material.roughness = 0.98 # Keeps dirt and old stone visually matte.
    var mesh: ArrayMesh = _stream.commit() # Uploads the entire cemetery as one render batch.
    mesh.surface_set_material(0, material) # Assigns the shared surface material.
    var root: StaticBody3D = StaticBody3D.new() # Owns cemetery scenery and its solid collision.
    root.name = "Awakening Graveyard" if definition.get("starting", false) else "Graveyard" # Uses readable scene and POI names.
    root.set_meta("world_position", Vector3(_origin.x, _base_height, _origin.y)) # Supports floating-origin rebasing and map discovery.
    root.set_meta("poi_title", definition["title"]) # Supplies the cemetery's map label.
    root.set_meta("grave_count", plots.size()) # Exposes complete plot counts for verification.
    root.set_meta("open_grave_count", opened_count) # Exposes the unique rupture count for verification.
    var visual: MeshInstance3D = MeshInstance3D.new() # Displays the combined cemetery geometry.
    visual.name = "Graves Headstones And Walls" # Identifies the complete batched cemetery scenery.
    visual.mesh = mesh # Shares the completed cemetery mesh.
    root.add_child(visual) # Composes the visible scenery beneath its owning body.
    var collision: CollisionShape3D = CollisionShape3D.new() # Holds precise solid marker and mound collision.
    collision.name = "Graveyard Collision" # Identifies the cemetery's physical scenery.
    collision.shape = mesh.create_trimesh_shape() # Matches collision to the actual tombstones and dirt mounds.
    root.add_child(collision) # Couples collision lifetime to the streamed cemetery.
    return root # Leaves root placement to the world streamer.

func _point(offset: Vector2, elevation: float = 0.0) -> Vector3: # Grounds a rotated layout point against authoritative terrain triangles.
    var horizontal: Vector2 = offset.rotated(-_yaw) # Matches Godot's horizontal rotation around the vertical axis.
    return Vector3(horizontal.x, _sampler.ground_height(_origin + horizontal) - _base_height + elevation, horizontal.y) # Keeps dirt and markers touching the actual terrain.

func _triangle(a: Vector3, b: Vector3, c: Vector3, colour: Color, outward: Vector3) -> void: # Emits one outward-facing clockwise triangle.
    var normal: Vector3 = -(b - a).cross(c - a).normalized() # Computes the front-face normal used by Godot.
    var corners: PackedVector3Array = PackedVector3Array([a, b, c]) # Retains the triangle's vertex order.
    if normal.dot(outward) < 0.0: # Corrects a triangle that faces into the scenery.
        corners = PackedVector3Array([a, c, b]) # Reverses winding while keeping the same geometry.
        normal = -normal # Corrects the shading normal with the winding.
    for vertex: Vector3 in corners: # Emits all triangle corners with aligned appearance data.
        _stream.set_normal(normal) # Uses readable faceted low-poly lighting.
        _stream.set_color(colour) # Applies the current stone or earth colour.
        _stream.add_vertex(vertex) # Appends the complete corner to the shared batch.

func _mound(centre: Vector2, radius: Vector2, height: float, colour: Color) -> void: # Builds an uneven dome with all perimeter vertices seated on the ground.
    var ring: PackedVector3Array = PackedVector3Array() # Retains the grounded mound perimeter.
    for index: int in range(12): # Samples a compact irregular mound outline.
        var angle: float = TAU * float(index) / 12.0 # Distributes soil around the footprint.
        var scale: float = _rng.randf_range(0.87, 1.10) # Avoids identical mechanical soil edges.
        ring.append(_point(centre + Vector2(cos(angle) * radius.x, sin(angle) * radius.y) * scale, 0.025)) # Seats each soil edge on rendered terrain.
    var top: Vector3 = _point(centre, height) # Raises the mound above its grounded perimeter.
    for index: int in range(ring.size()): # Connects each perimeter edge to the raised mound crest.
        _triangle(ring[index], ring[(index + 1) % ring.size()], top, colour.lightened(_rng.randf_range(0.0, 0.10)), Vector3.UP) # Gives the earth uneven natural face shading.

func _blast_earth() -> void: # Sprays loose earth outward around the empty starting grave.
    for index: int in range(18): # Places separated ejected clumps around the opening.
        var angle: float = TAU * float(index) / 18.0 + _rng.randf_range(-0.09, 0.09) # Breaks regular radial spacing.
        var direction: Vector2 = Vector2(cos(angle), sin(angle)) # Points each clump away from the opened grave.
        var rim_distance: float = minf(0.98 / maxf(absf(direction.x), 0.001), 1.60 / maxf(absf(direction.y), 0.001)) # Resolves the rectangular opening's edge in this direction.
        var centre: Vector2 = direction * (rim_distance + _rng.randf_range(0.35, 1.10)) # Throws earth clear of the actual empty pit.
        if centre.distance_to(GraveyardLayout.START_SPAWN) < 0.95: continue # Keeps the initial player capsule and aisle clear.
        var radius: float = _rng.randf_range(0.20, 0.43) # Varies the size of ejected earth clumps.
        _mound(centre, Vector2(radius, radius * _rng.randf_range(0.75, 1.35)), _rng.randf_range(0.16, 0.46), DIRT.lightened(0.04)) # Creates distinct burst-like mounds with grounded edges.
    for side: int in [-1, 1]: # Adds heavier upheaval along both long grave edges.
        for index: int in range(3): # Breaks the rim into irregular raised soil piles.
            _mound(Vector2(float(side) * 1.25, float(index - 1) * 0.95), Vector2(0.32, 0.47), _rng.randf_range(0.23, 0.45), DIRT) # Suggests soil blasted outward from below.

func _headstone(centre: Vector2, style: int, disturbed: bool) -> void: # Builds a classic marker silhouette above the head of its grave.
    var outline: PackedVector2Array = PackedVector2Array() # Holds the marker's complete front-face profile.
    match style: # Selects varied familiar grave-marker shapes.
        0: # Builds a classic rounded tombstone.
            outline.append(Vector2(-0.48, 0.0)) # Starts the rounded slab at its lower left.
            outline.append(Vector2(0.48, 0.0)) # Continues along the slab's grounded base.
            for index: int in range(9): # Approximates the rounded crown with readable stone facets.
                var angle: float = PI * float(index) / 8.0 # Sweeps the crown from right to left.
                outline.append(Vector2(cos(angle) * 0.48, 0.78 + sin(angle) * 0.42)) # Joins the straight sides through the curved top.
        1: # Builds a traditional freestanding cross.
            outline = PackedVector2Array([Vector2(-0.14, 0.0), Vector2(0.14, 0.0), Vector2(0.14, 0.73), Vector2(0.55, 0.73), Vector2(0.55, 1.00), Vector2(0.14, 1.00), Vector2(0.14, 1.48), Vector2(-0.14, 1.48), Vector2(-0.14, 1.00), Vector2(-0.55, 1.00), Vector2(-0.55, 0.73), Vector2(-0.14, 0.73)]) # Keeps both cross arms distinct and human-sized.
        2: # Builds a pointed gothic tombstone.
            outline = PackedVector2Array([Vector2(-0.46, 0.0), Vector2(0.46, 0.0), Vector2(0.46, 0.90), Vector2(0.0, 1.34), Vector2(-0.46, 0.90)]) # Forms a broad slab with a peaked crown.
        3: # Builds a stepped rectangular tombstone.
            outline = PackedVector2Array([Vector2(-0.50, 0.0), Vector2(0.50, 0.0), Vector2(0.50, 0.92), Vector2(0.30, 0.92), Vector2(0.30, 1.18), Vector2(-0.30, 1.18), Vector2(-0.30, 0.92), Vector2(-0.50, 0.92)]) # Forms a traditional shouldered monument.
        _: # Builds a narrow obelisk-shaped grave marker.
            outline = PackedVector2Array([Vector2(-0.31, 0.0), Vector2(0.31, 0.0), Vector2(0.19, 1.38), Vector2(0.0, 1.63), Vector2(-0.19, 1.38)]) # Tapers stone upward to a pointed monument.
    var colour: Color = STONE.darkened(_rng.randf_range(0.0, 0.20)) # Varies weathering across the cemetery.
    var base: Vector3 = _point(centre, 0.02) # Seats the marker directly on terrain at its grave's head.
    var rotation: Basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, 0.15 if disturbed else _rng.randf_range(-0.035, 0.035)) # Gives the ruptured grave a visibly disturbed but intact headstone.
    var faces: PackedInt32Array = Geometry2D.triangulate_polygon(outline) # Triangulates both convex slabs and concave cross silhouettes.
    for offset: int in range(0, faces.size(), 3): # Emits matching front and back stone faces.
        for sign_value: int in [-1, 1]: # Closes both sides of the extruded marker.
            var vertices: PackedVector3Array = PackedVector3Array() # Collects the current face corners.
            for corner: int in range(3): # Converts each profile vertex into a solid stone corner.
                var point: Vector2 = outline[faces[offset + corner]] # Reads the triangulated profile coordinate.
                vertices.append(base + rotation * Vector3(point.x, point.y, float(sign_value) * 0.14)) # Extrudes the silhouette around its grounded base.
            _triangle(vertices[0], vertices[1], vertices[2], colour, rotation * Vector3(0.0, 0.0, float(sign_value))) # Faces the stone outward on both sides.
    for index: int in range(outline.size()): # Closes every side of the stone extrusion.
        var a: Vector2 = outline[index] # Reads the current profile edge start.
        var b: Vector2 = outline[(index + 1) % outline.size()] # Reads the current profile edge end.
        var normal: Vector3 = rotation * Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() # Faces each stone side away from the profile.
        var front_a: Vector3 = base + rotation * Vector3(a.x, a.y, 0.14) # Resolves the first front edge corner.
        var front_b: Vector3 = base + rotation * Vector3(b.x, b.y, 0.14) # Resolves the second front edge corner.
        var back_a: Vector3 = base + rotation * Vector3(a.x, a.y, -0.14) # Resolves the first back edge corner.
        var back_b: Vector3 = base + rotation * Vector3(b.x, b.y, -0.14) # Resolves the second back edge corner.
        _triangle(front_a, front_b, back_a, colour.darkened(0.08), normal) # Closes the first half of the current solid stone side.
        _triangle(front_b, back_b, back_a, colour.darkened(0.08), normal) # Closes the remaining half of the stone side.

func build_incremental(sampler: GraveyardSampler, definition: Dictionary, scheduler: GenerationScheduler) -> Node3D: # Creates a complete cemetery with solid headstones and grave mounds.
    _sampler = sampler # Captures exact ground queries.
    _origin = definition["position"] # Captures the stable POI position.
    _base_height = sampler.ground_height(_origin) # Establishes the floating-origin root elevation.
    _yaw = definition["yaw"] # Captures layout orientation.
    _rng = RandomNumberGenerator.new() # Creates a private appearance sequence.
    _rng.seed = definition["seed"] # Recreates matching scenery after unloading.
    _stream = SurfaceTool.new() # Creates one batched procedural surface.
    _stream.begin(Mesh.PRIMITIVE_TRIANGLES) # Uses explicit triangle normals and clockwise winding.
    var opened_count: int = 0 # Tracks the unique starting rupture.
    var plots: Array[Dictionary] = GraveyardLayout.plots(definition) # Reads every stable plot.
    for plot: Dictionary in plots: # Builds complete dirt-and-marker grave plots.
        if not await scheduler.checkpoint(): return null
        var centre: Vector2 = plot["offset"] # Retains the local plot centre.
        if plot["open"]: # Leaves the terrain-cut starting grave empty.
            opened_count += 1 # Records the unique opened plot.
            _blast_earth() # Throws asymmetrical earth outward around the opening.
        else: # Builds ordinary closed dirt graves.
            _mound(centre, Vector2(0.66, 1.35), _rng.randf_range(0.15, 0.25), DIRT) # Makes a raised elongated patch of freshly worked soil.
        _headstone(centre + Vector2(0.0, -1.75), int(plot["style"]), bool(plot["open"])) # Places the marker at the head of its own grave.
    if not await GraveyardWallGeometry.append_incremental(_stream, definition, _point, scheduler): return null # Adds grounded grey walls while preserving two unobstructed cemetery entrances.
    var material: StandardMaterial3D = StandardMaterial3D.new() # Shares a matte stone-and-soil surface.
    material.vertex_color_use_as_albedo = true # Reads per-face weathering and earth colours.
    material.roughness = 0.98 # Keeps dirt and old stone visually matte.
    if not await scheduler.operation_checkpoint(): return null
    var started: int = Time.get_ticks_usec()
    var arrays: Array = _stream.commit_to_arrays()
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    scheduler.record_operation(started) # Uploads the entire cemetery as one render batch.
    mesh.surface_set_material(0, material) # Assigns the shared surface material.
    var root: StaticBody3D = StaticBody3D.new() # Owns cemetery scenery and its solid collision.
    root.name = "Awakening Graveyard" if definition.get("starting", false) else "Graveyard" # Uses readable scene and POI names.
    root.set_meta("world_position", Vector3(_origin.x, _base_height, _origin.y)) # Supports floating-origin rebasing and map discovery.
    root.set_meta("poi_title", definition["title"]) # Supplies the cemetery's map label.
    root.set_meta("grave_count", plots.size()) # Exposes complete plot counts for verification.
    root.set_meta("open_grave_count", opened_count) # Exposes the unique rupture count for verification.
    var visual: MeshInstance3D = MeshInstance3D.new() # Displays the combined cemetery geometry.
    visual.name = "Graves Headstones And Walls" # Identifies the complete batched cemetery scenery.
    visual.mesh = mesh # Shares the completed cemetery mesh.
    root.add_child(visual) # Composes the visible scenery beneath its owning body.
    var collision: CollisionShape3D = CollisionShape3D.new() # Holds precise solid marker and mound collision.
    collision.name = "Graveyard Collision" # Identifies the cemetery's physical scenery.
    root.add_child(collision)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var faces := PackedVector3Array()
    faces.resize(vertices.size())
    for i: int in range(vertices.size()):
        if i % 256 == 0 and not await scheduler.checkpoint():
            root.free()
            return null
        faces[i] = vertices[i].snappedf(TerrainGenerationJob.COLLISION_VERTEX_STEP)
    if not await scheduler.operation_checkpoint():
        root.free()
        return null
    started = Time.get_ticks_usec()
    var shape := ConcavePolygonShape3D.new()
    shape.set_faces(faces)
    collision.shape = shape
    scheduler.record_operation(started) # Matches collision to the actual tombstones and dirt mounds.
    return root # Leaves root placement to the world streamer.
