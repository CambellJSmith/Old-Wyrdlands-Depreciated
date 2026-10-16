extends RefCounted
class_name ChunkSurfaceSnapshot
# Exact lattice heights are shared; off-grid requests retain procedural precision.
var snapshots: Dictionary = {}
var _height_sampler := SeamlessTerrainHeightSampler.new()
var _water_sampler := SeamlessTerrainWaterLevelSampler.new()
var _heights: Dictionary[Vector2, float] = {}
var reused: int = 0
static func grid_height(point: Vector2, data: Dictionary) -> float:
    if data.is_empty(): return NAN
    var lattice: Vector2 = (point - Vector2(data.origin)) / float(data.spacing)
    if lattice != lattice.round(): return NAN
    var index := Vector2i(lattice)
    var width: int = data.width
    if index.x < 0 or index.y < 0 or index.x >= width or index.y >= width: return NAN
    return data.heights[index.y * width + index.x]
func height_at(point: Vector2) -> float:
    if _heights.has(point): return _heights[point]
    var cell := Vector2i((point / TerrainConfiguration.CHUNK_SIZE).floor())
    for offset: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
        var value: float = grid_height(point, snapshots.get(cell + offset, {}))
        if not is_nan(value):
            reused += 1
            _heights[point] = value
            return value
    var value: float = _height_sampler.sample_height(point.x, point.y)
    _heights[point] = value
    return value
func water_at(point: Vector2) -> float:
    var cell := Vector2i((point / TerrainConfiguration.CHUNK_SIZE).floor())
    var data: Dictionary = snapshots.get(cell, {})
    if data.has("water_levels"):
        var key := Vector2i((point / float(data.water_spacing)).floor())
        if data.water_levels.has(key): return data.water_levels[key]
    return _water_sampler.sample_water_level(point.x, point.y)
func ground_at(point: Vector2) -> float:
    var spacing: float = TerrainConfiguration.CHUNK_SIZE / (TerrainConfiguration.CHUNK_RESOLUTION - 1)
    var corner: Vector2 = (point / spacing).floor() * spacing
    var fraction: Vector2 = (point - corner) / spacing
    var a := height_at(corner)
    var b := height_at(corner + Vector2(spacing, 0))
    var c := height_at(corner + Vector2(0, spacing))
    if fraction.x + fraction.y <= 1.0: return a + (b - a) * fraction.x + (c - a) * fraction.y
    var d := height_at(corner + Vector2.ONE * spacing)
    return d + (c - d) * (1.0 - fraction.x) + (b - d) * (1.0 - fraction.y)
