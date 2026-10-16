extends RefCounted # Adds grounded grey masonry without allocating another cemetery mesh or body.
class_name GraveyardWallGeometry # Encapsulates perimeter masonry independently from grave and headstone geometry.

const STONE: Color = Color(0.43, 0.44, 0.46) # Colours neutral weathered grey stone.
const BLOCK_LENGTH: float = 1.10 # Keeps repeated masonry blocks readable at human scale.
const COURSE_HEIGHT: float = 0.45 # Separates the wall into staggered stone courses.
const JOINT_WIDTH: float = 0.018 # Creates shallow visual seams between neighboring stones.
var _stream: SurfaceTool # Appends stone faces to the cemetery's existing batch.
var _ground: Callable # Resolves rotated, terrain-grounded cemetery-local points.
var _rng: RandomNumberGenerator # Produces stable wall weathering independent of grave appearance.
var _yaw: float # Matches face normals to the cemetery's world rotation.

static func append_to(stream: SurfaceTool, definition: Dictionary, ground: Callable) -> void: # Adds solid perimeter masonry to the owning cemetery renderer and collider.
    var builder: GraveyardWallGeometry = GraveyardWallGeometry.new() # Creates private temporary wall-building state.
    builder._stream = stream # Shares the existing cemetery triangle batch.
    builder._ground = ground # Shares exact terrain grounding without owning the placement service.
    builder._yaw = float(definition["yaw"]) # Matches the rotated cemetery layout.
    builder._rng = RandomNumberGenerator.new() # Creates an independent stone appearance sequence.
    builder._rng.seed = hash("graveyard-wall:%s" % definition["seed"]) # Preserves all existing grave and blast-debris random consumption.
    for segment: Dictionary in GraveyardLayout.wall_segments(definition): # Builds only solid runs outside both entrance openings.
        builder._run(segment["start"], segment["end"]) # Fits complete stone runs to the real perimeter footprint.

func _run(start: Vector2, end: Vector2) -> void: # Clips staggered courses to wall endpoints so stones never intrude into entrances.
    var length: float = start.distance_to(end) # Resolves the current wall run's length.
    var direction: Vector2 = (end - start) / length # Resolves masonry placement along the run.
    for course: int in range(4): # Adds ordinary stone courses followed by a low coping course.
        var bottom: float = float(course) * COURSE_HEIGHT # Resolves the current course base.
        var top: float = minf(bottom + COURSE_HEIGHT - JOINT_WIDTH, GraveyardLayout.WALL_HEIGHT) # Caps the wall at its shared layout height.
        if course == 0: bottom = -0.22 # Buries the lowest stones beneath uneven terrain.
        var distance: float = -BLOCK_LENGTH * 0.5 if course % 2 else 0.0 # Staggers joints between neighboring courses.
        while distance < length: # Advances through every stone in the current run.
            var first: float = maxf(0.0, distance) # Clips the first partial stone to the wall's endpoint.
            var last: float = minf(length, distance + BLOCK_LENGTH - JOINT_WIDTH) # Clips the last partial stone without crossing into an opening.
            if last > first: # Rejects an empty clipped stone.
                _block(start + direction * first, start + direction * last, bottom, top, STONE.lightened(_rng.randf_range(-0.07, 0.08))) # Adds terrain-seated stone with restrained grey variation.
            distance += BLOCK_LENGTH # Advances to the next stable masonry joint.

func _block(start: Vector2, end: Vector2, bottom: float, top: float, colour: Color) -> void: # Emits a closed solid stone block with independently grounded corners.
    var direction: Vector2 = (end - start).normalized() # Resolves the current stone's length direction.
    var side: Vector2 = Vector2(-direction.y, direction.x) * GraveyardLayout.WALL_THICKNESS * 0.5 # Resolves the wall's half-thickness.
    var a: Vector2 = start - side # Resolves the first near-side footprint corner.
    var b: Vector2 = end - side # Resolves the second near-side footprint corner.
    var c: Vector2 = end + side # Resolves the second far-side footprint corner.
    var d: Vector2 = start + side # Resolves the first far-side footprint corner.
    var lower_a: Vector3 = _ground.call(a, bottom) # Seats the first bottom corner against rendered terrain.
    var lower_b: Vector3 = _ground.call(b, bottom) # Seats the second bottom corner against rendered terrain.
    var lower_c: Vector3 = _ground.call(c, bottom) # Seats the third bottom corner against rendered terrain.
    var lower_d: Vector3 = _ground.call(d, bottom) # Seats the fourth bottom corner against rendered terrain.
    var upper_a: Vector3 = _ground.call(a, top) # Resolves the corresponding upper stone corner.
    var upper_b: Vector3 = _ground.call(b, top) # Resolves the corresponding upper stone corner.
    var upper_c: Vector3 = _ground.call(c, top) # Resolves the corresponding upper stone corner.
    var upper_d: Vector3 = _ground.call(d, top) # Resolves the corresponding upper stone corner.
    var along: Vector3 = Vector3(direction.x, 0.0, direction.y).rotated(Vector3.UP, _yaw) # Resolves the stone's actual world-facing direction.
    var across: Vector3 = Vector3(side.x, 0.0, side.y).normalized().rotated(Vector3.UP, _yaw) # Resolves the stone's actual outward side direction.
    _quad(lower_a, lower_b, upper_b, upper_a, colour, -across) # Closes the near side of the wall stone.
    _quad(lower_d, upper_d, upper_c, lower_c, colour.darkened(0.04), across) # Closes the far side of the wall stone.
    _quad(lower_a, upper_a, upper_d, lower_d, colour.darkened(0.08), -along) # Closes the stone's first end.
    _quad(lower_b, lower_c, upper_c, upper_b, colour.darkened(0.08), along) # Closes the stone's other end.
    _quad(upper_a, upper_b, upper_c, upper_d, colour.lightened(0.08), Vector3.UP) # Closes the visible stone top.
    _quad(lower_a, lower_d, lower_c, lower_b, colour, Vector3.DOWN) # Closes the buried stone underside.

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, outward: Vector3) -> void: # Triangulates one closed stone face.
    _triangle(a, b, c, colour, outward) # Adds the face's first triangle.
    _triangle(a, c, d, colour, outward) # Adds its remaining triangle.

func _triangle(a: Vector3, b: Vector3, c: Vector3, colour: Color, outward: Vector3) -> void: # Emits outward clockwise masonry faces for matching rendering and physics.
    var normal: Vector3 = -(b - a).cross(c - a).normalized() # Reads Godot's clockwise front-face normal.
    var corners: PackedVector3Array = PackedVector3Array([a, b, c]) # Retains the requested face geometry.
    if normal.dot(outward) < 0.0: # Detects inward-facing masonry.
        corners = PackedVector3Array([a, c, b]) # Corrects the triangle's winding.
        normal = -normal # Corrects the stone's lighting normal.
    for corner: Vector3 in corners: # Emits every fully described stone corner.
        _stream.set_normal(normal) # Uses crisp matte stone-face shading.
        _stream.set_color(colour) # Applies the stable grey masonry colour.
        _stream.add_vertex(corner) # Appends the face to the existing cemetery batch.

static func append_incremental(stream: SurfaceTool, definition: Dictionary, ground: Callable, scheduler: GenerationScheduler) -> bool: # Adds solid perimeter masonry to the owning cemetery renderer and collider.
    var builder: GraveyardWallGeometry = GraveyardWallGeometry.new() # Creates private temporary wall-building state.
    builder._stream = stream # Shares the existing cemetery triangle batch.
    builder._ground = ground # Shares exact terrain grounding without owning the placement service.
    builder._yaw = float(definition["yaw"]) # Matches the rotated cemetery layout.
    builder._rng = RandomNumberGenerator.new() # Creates an independent stone appearance sequence.
    builder._rng.seed = hash("graveyard-wall:%s" % definition["seed"]) # Preserves all existing grave and blast-debris random consumption.
    for segment: Dictionary in GraveyardLayout.wall_segments(definition): # Builds only solid runs outside both entrance openings.
        if not await builder._run_incremental(segment["start"], segment["end"], scheduler): return false # Fits complete stone runs to the real perimeter footprint.

    return true

func _run_incremental(start: Vector2, end: Vector2, scheduler: GenerationScheduler) -> bool: # Clips staggered courses to wall endpoints so stones never intrude into entrances.
    var length: float = start.distance_to(end) # Resolves the current wall run's length.
    var direction: Vector2 = (end - start) / length # Resolves masonry placement along the run.
    for course: int in range(4): # Adds ordinary stone courses followed by a low coping course.
        var bottom: float = float(course) * COURSE_HEIGHT # Resolves the current course base.
        var top: float = minf(bottom + COURSE_HEIGHT - JOINT_WIDTH, GraveyardLayout.WALL_HEIGHT) # Caps the wall at its shared layout height.
        if course == 0: bottom = -0.22 # Buries the lowest stones beneath uneven terrain.
        var distance: float = -BLOCK_LENGTH * 0.5 if course % 2 else 0.0 # Staggers joints between neighboring courses.
        while distance < length: # Advances through every stone in the current run.
            if not await scheduler.checkpoint(): return false
            var first: float = maxf(0.0, distance) # Clips the first partial stone to the wall's endpoint.
            var last: float = minf(length, distance + BLOCK_LENGTH - JOINT_WIDTH) # Clips the last partial stone without crossing into an opening.
            if last > first: # Rejects an empty clipped stone.
                _block(start + direction * first, start + direction * last, bottom, top, STONE.lightened(_rng.randf_range(-0.07, 0.08))) # Adds terrain-seated stone with restrained grey variation.
            distance += BLOCK_LENGTH # Advances to the next stable masonry joint.

    return true
