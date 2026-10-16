extends RefCounted
class_name TerrainGenerationJob
const COLLISION_VERTEX_STEP: float = 0.0001
var cell: Vector2i
var routes: Dictionary
var cache_hit: bool = false
var generation_us: int = 0
func _init(coordinate: Vector2i, route_snapshot: Dictionary):
    cell = coordinate
    routes = route_snapshot
static func valid_payload(data: Dictionary) -> bool:
    if not data.get("ground") is Array or data.ground.size() != Mesh.ARRAY_MAX: return false
    if not data.get("water") is Array or not data.get("faces") is PackedVector3Array or not data.get("snapshot") is Dictionary: return false
    var count: int = TerrainConfiguration.CHUNK_RESOLUTION * TerrainConfiguration.CHUNK_RESOLUTION
    var width: int = TerrainConfiguration.CHUNK_RESOLUTION + 2
    return data.ground[Mesh.ARRAY_VERTEX] is PackedVector3Array and data.ground[Mesh.ARRAY_VERTEX].size() >= count and data.snapshot.get("width") == width and data.snapshot.get("heights") is PackedFloat64Array and data.snapshot.heights.size() == width * width
func generate() -> Array:
    var started: int = Time.get_ticks_usec()
    var sampler := SeamlessTerrainHeightSampler.new()
    var terrain := TerrainMeshBuilder.new(sampler, null, null, false)
    var payload := WorldChunkCache.read("terrain", cell)
    if valid_payload(payload): cache_hit = true
    else:
        var ground: Array = terrain.build_chunk_arrays(cell)
        var vertices: PackedVector3Array = ground[Mesh.ARRAY_VERTEX]
        var snapped := PackedVector3Array()
        snapped.resize(vertices.size())
        for index: int in range(vertices.size()): snapped[index] = vertices[index].snappedf(COLLISION_VERTEX_STEP)
        var indices: PackedInt32Array = ground[Mesh.ARRAY_INDEX]
        var faces := PackedVector3Array()
        faces.resize(indices.size())
        for index: int in range(indices.size()): faces[index] = snapped[indices[index]]
        var water := SeamlessTerrainWaterMeshBuilder.new(sampler, SeamlessTerrainWaterLevelSampler.new(), null)
        payload = {"ground": ground, "water": water.build_chunk_arrays(cell, ground), "faces": faces, "snapshot": terrain.height_snapshot}
        WorldChunkCache.write("terrain", cell, "", payload)
    # Roads are a live colour overlay. Never invalidate cached geography for a road.
    var ground: Array = payload.ground.duplicate()
    var has_roads: bool = false
    for sections: Array in routes.values():
        if not sections.is_empty():
            has_roads = true
            break
    if has_roads:
        terrain.path_routes = routes
        var vertices: PackedVector3Array = ground[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = ground[Mesh.ARRAY_NORMAL]
        var colours := PackedColorArray()
        colours.resize(vertices.size())
        var origin := Vector2(cell) * TerrainConfiguration.CHUNK_SIZE
        var water_sampler := SeamlessTerrainWaterLevelSampler.new()
        for index: int in range(vertices.size()):
            var point := origin + Vector2(vertices[index].x, vertices[index].z)
            colours[index] = terrain._get_terrain_colour(vertices[index].y, normals[index], water_sampler.sample_water_level(point.x, point.y), point)
        ground[Mesh.ARRAY_COLOR] = colours
        if Rect2(origin, Vector2.ONE * TerrainConfiguration.CHUNK_SIZE).intersects(GraveyardLayout.OPEN_BOUNDS):
            # Clipped rim colours interpolate the road overlay; pit faces retain soil.
            ground[Mesh.ARRAY_COLOR] = terrain.build_chunk_arrays(cell)[Mesh.ARRAY_COLOR]
    generation_us = Time.get_ticks_usec() - started
    return [ground, payload.water, payload.faces, payload.snapshot]
