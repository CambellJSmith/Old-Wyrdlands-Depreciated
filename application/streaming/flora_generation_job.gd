extends RefCounted
class_name FloraGenerationJob
var cell: Vector2i
var surfaces: Dictionary
var records: Array[Dictionary]
var reservation_key: String
var cache_hit: bool = false
func _init(coordinate: Vector2i, snapshots: Dictionary, index: DecorationReservationIndex):
    cell = coordinate
    surfaces = snapshots.duplicate()
    records = index.records.duplicate(true)
    reservation_key = index.cache_key
func generate() -> Dictionary:
    var signature := WorldChunkCache.digest(var_to_bytes(records))
    var cached := WorldChunkCache.read("flora", cell, signature)
    if valid_batches(cached.get("batches")):
        cache_hit = true
        return cached.batches
    var sampler := FloraScatterSampler.new()
    sampler.surface = ChunkSurfaceSnapshot.new()
    sampler.surface.snapshots = surfaces
    sampler.reservations = DecorationReservationIndex.new()
    sampler.reservations.records = records
    sampler.reservations.build()
    var result := sampler.sample(cell)
    WorldChunkCache.write("flora", cell, signature, {"batches": result})
    WorldChunkCache.write("flora_reservations", cell, reservation_key, {"records": records})
    return result
static func valid_batches(value: Variant) -> bool:
    if not value is Dictionary or value.size() != 4: return false
    for species: int in range(1, 5):
        var batch = value.get(species)
        if not batch is Array or batch.size() != 3: return false
        if not batch[0] is Array or not batch[1] is Array or not batch[2] is Array: return false
        if batch[0].size() != batch[1].size() or batch[0].size() != batch[2].size(): return false
        for i: int in range(batch[0].size()):
            if not batch[0][i] is Transform3D or not batch[1][i] is Color or not (batch[2][i] is float or batch[2][i] is int): return false
            var transform: Transform3D = batch[0][i]
            if not transform.origin.is_finite() or not transform.basis.x.is_finite() or not transform.basis.y.is_finite() or not transform.basis.z.is_finite() or not is_finite(batch[2][i]): return false
    return true
