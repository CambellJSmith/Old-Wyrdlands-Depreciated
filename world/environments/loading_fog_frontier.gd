extends Node
class_name LoadingFogFrontier
# A radial visibility frontier follows complete terrain and decoration coverage.
const SAMPLE_INTERVAL: float = 0.12
const START_END: float = 32.0
const MAX_END: float = 640.0
const EDGE_RESERVE: float = 32.0
const RECEDE_SECONDS: float = 1.8
const RETURN_SECONDS: float = 0.18
const REVEAL_GRACE_SECONDS: float = 0.7

var _terrain: InfiniteTerrain
var _decorations: WorldDecorationStreamer
var _player: Node3D
var _camera: Camera3D
var _environment: Environment
var _baseline: Dictionary = {}
var _elapsed: float = SAMPLE_INTERVAL
var _target_end: float = START_END
var _safe_end: float = START_END
var _end: float = START_END
var _last_point := Vector2(INF, INF)
var _suspended: bool = false
var _clock: float = 0.0
var _decoration_arrivals: Dictionary[Vector2i, Dictionary] = {}

func initialize(terrain: InfiniteTerrain, decorations: WorldDecorationStreamer, player: Node3D, camera: Camera3D, environment: Environment) -> void:
    _terrain = terrain
    _decorations = decorations
    _player = player
    _camera = camera
    _environment = environment
    for property: String in ["fog_enabled", "fog_mode", "fog_density", "fog_depth_begin", "fog_depth_end", "fog_depth_curve"]:
        _baseline[property] = environment.get(property)
    _end = minf(START_END, _render_limit() * 0.5)
    _apply()

func _exit_tree() -> void:
    _restore()

func _restore() -> void:
    if _environment == null: return
    for property: String in _baseline: _environment.set(property, _baseline[property])

static func coverage_radius(point: Vector2, loaded: Dictionary, limit: float) -> float:
    var size: float = TerrainConfiguration.CHUNK_SIZE
    var first := Vector2i(((point - Vector2.ONE * limit) / size).floor())
    var last := Vector2i(((point + Vector2.ONE * limit) / size).floor())
    var radius: float = limit
    for z: int in range(first.y, last.y + 1):
        for x: int in range(first.x, last.x + 1):
            var cell := Vector2i(x, z)
            if loaded.has(cell): continue
            var minimum := Vector2(cell) * size
            var closest := point.clamp(minimum, minimum + Vector2.ONE * size)
            radius = minf(radius, point.distance_to(closest))
    return radius

func _render_limit() -> float:
    return minf(MAX_END, _camera.far * 0.84)

func _sample() -> void:
    var absolute: Vector3 = _terrain.local_to_world_position(_player.global_position)
    var point := Vector2(absolute.x, absolute.z)
    if not is_finite(_last_point.x) or point.distance_to(_last_point) > TerrainConfiguration.CHUNK_SIZE * 0.5:
        _end = minf(START_END, _render_limit() * 0.5)
    _last_point = point
    var ready: Dictionary = {}
    # Allow the existing dither reveal to finish before fog exposes a new batch.
    for cell: Vector2i in _decorations._chunks:
        var chunk: WorldDecorationChunk = _decorations._chunks[cell]
        if not is_instance_valid(chunk) or chunk.is_queued_for_deletion(): continue
        if not _decoration_arrivals.has(cell) or _decoration_arrivals[cell].node.get_ref() != chunk:
            _decoration_arrivals[cell] = {"node": weakref(chunk), "at": _clock}
        if _clock - float(_decoration_arrivals[cell].at) >= REVEAL_GRACE_SECONDS: ready[cell] = true
    for cell: Vector2i in _decoration_arrivals.keys():
        if not _decorations._chunks.has(cell): _decoration_arrivals.erase(cell)
    var ground: Dictionary = {}
    for cell: Vector2i in _terrain._chunks:
        var chunk: TerrainChunk = _terrain._chunks[cell]
        if is_instance_valid(chunk) and not chunk.is_queued_for_deletion(): ground[cell] = true
    var limit: float = _render_limit()
    var minimum: float = minf(START_END, limit * 0.5)
    var coverage: float = minf(coverage_radius(point, ground, limit + EDGE_RESERVE), coverage_radius(point, ready, limit + EDGE_RESERVE))
    _safe_end = clampf(coverage, minimum, limit)
    _target_end = clampf(coverage - EDGE_RESERVE, minimum, limit)

func _process(delta: float) -> void:
    if _environment == null or not is_instance_valid(_terrain) or not is_instance_valid(_camera) or not is_instance_valid(_player) or not is_instance_valid(_decorations): return
    # Buildings suspend the exterior; dungeons provide their own camera environment.
    var exterior: bool = _terrain.can_process() and _terrain.is_visible_in_tree() and (_camera.environment == null or _camera.environment == _environment)
    if not exterior:
        if not _suspended: _restore()
        _suspended = true
        return
    if _suspended:
        _suspended = false
        _last_point = Vector2(INF, INF)
        _elapsed = SAMPLE_INTERVAL
    _clock += delta
    _elapsed += delta
    if _elapsed >= SAMPLE_INTERVAL:
        _elapsed = 0.0
        _sample()
    var duration: float = RECEDE_SECONDS if _target_end > _end else RETURN_SECONDS
    _end = lerpf(_end, _target_end, 1.0 - exp(-delta / duration))
    # Teleports, sudden unloading and reduced camera range must not expose a seam
    # while the slower atmospheric transition catches up.
    _end = minf(_end, minf(_safe_end, _render_limit()))
    _apply()

func _apply() -> void:
    if _environment == null: return
    var progress: float = clampf((_end - START_END) / (MAX_END - START_END), 0.0, 1.0)
    _environment.fog_enabled = true
    _environment.fog_mode = Environment.FOG_MODE_DEPTH
    _environment.fog_density = 1.0
    _environment.fog_depth_begin = _end * lerpf(0.15, 0.50, progress)
    _environment.fog_depth_end = _end
    _environment.fog_depth_curve = lerpf(0.65, 1.35, progress)
