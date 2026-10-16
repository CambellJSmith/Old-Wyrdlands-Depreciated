extends RefCounted
class_name DecorationGenerationJob
var cell: Vector2i
var surfaces: Dictionary
var reservation_data: Array[Dictionary]
var reservation_key: String
var cache_hit: bool = false
var reused_heights: int = 0
var generation_us: int = 0
func _init(coordinate: Vector2i, snapshots: Dictionary, reservations: DecorationReservationIndex):
    cell = coordinate
    surfaces = snapshots.duplicate()
    reservation_data = reservations.records.duplicate(true)
    reservation_key = reservations.cache_key
static func valid_rows(rows: Variant) -> bool:
    if not rows is Array: return false
    for row in rows:
        if not row is Dictionary or not row.get("kind") is int or not row.get("variant") is int or not row.get("transform") is Transform3D: return false
        if row.kind < 0 or row.kind > 1 or row.variant < 0 or row.variant >= (TreeGeometry.VARIANT_COUNT if row.kind == 0 else WorldDecorationMeshLibrary.BOULDER_VARIANT_COUNT): return false
        if not row.transform.origin.is_finite() or not row.transform.basis.x.is_finite() or not row.transform.basis.y.is_finite() or not row.transform.basis.z.is_finite(): return false
    return true
func generate() -> Array:
    var started: int = Time.get_ticks_usec()
    var signature := WorldChunkCache.digest(var_to_bytes(reservation_data))
    var cached := WorldChunkCache.read("decorations", cell, signature)
    if valid_rows(cached.get("placements")):
        cache_hit = true
        generation_us = Time.get_ticks_usec() - started
        return cached.placements
    var surface := ChunkSurfaceSnapshot.new()
    surface.snapshots = surfaces
    var index := DecorationReservationIndex.new()
    index.records = reservation_data
    index.build()
    var sampler := WorldDecorationSampler.new()
    sampler.defer_path_filtering()
    sampler.height_query = surface.height_at
    sampler.ground_query = surface.ground_at
    sampler.water_query = surface.water_at
    sampler.exclusion_query = index.excluded
    var placements: Array[WorldDecorationPlacement] = sampler.sample_chunk(cell, WorldDecorationMeshLibrary.BOULDER_VARIANT_COUNT)
    var rows: Array = []
    for placement: WorldDecorationPlacement in placements: rows.append({"kind": placement.kind, "variant": placement.variant, "transform": placement.transform})
    reused_heights = surface.reused
    WorldChunkCache.write("decorations", cell, signature, {"placements": rows})
    WorldChunkCache.write("reservations", cell, reservation_key, {"records": reservation_data})
    generation_us = Time.get_ticks_usec() - started
    return rows
static func unpack(rows: Array) -> Array[WorldDecorationPlacement]:
    var result: Array[WorldDecorationPlacement] = []
    for row: Dictionary in rows: result.append(WorldDecorationPlacement.new(row.kind, row.variant, row.transform))
    return result
