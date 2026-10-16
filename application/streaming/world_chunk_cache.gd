extends RefCounted
class_name WorldChunkCache
# Disposable, versioned plain-data cache. Never deserialize objects or game saves.
const VERSION: int = 3
const LIMIT: int = 1024
const MAX_TOTAL_BYTES: int = 268435456
const MAX_FILE_BYTES: int = 8388608
const SOURCES: Array[String] = [
    "world/terrain/terrain_height_sampler.gd",
    "world/terrain/seamless_terrain_height_sampler.gd",
    "world/terrain/terrain_mesh_builder.gd",
    "world/terrain/seamless_terrain_water_mesh_builder.gd",
    "world/terrain/seamless_terrain_water_level_sampler.gd",
    "world/terrain/water_body_plan.gd",
    "world/terrain/terrain_water_profile.gd",
    "world/biomes/biome_profile.gd",
    "world/decorations/world_decoration_sampler.gd",
    "world/decorations/world_decoration_mesh_library.gd",
    "world/trees/tree_geometry.gd",
    "application/streaming/decoration_reservation_index.gd",
    "application/streaming/decoration_generation_job.gd",
    "application/streaming/terrain_generation_job.gd",
    "application/streaming/chunk_surface_snapshot.gd",
    "application/streaming/reservation_candidate_filter.gd",
    "world/terrain/terrain_configuration.gd",
    "world/camps/camp_sampler.gd",
    "world/graveyards/graveyard_sampler.gd",
    "world/graveyards/graveyard_layout.gd",
    "world/graveyards/starting_grave_terrain.gd",
    "world/cambell_temples/cambell_temple_sampler.gd",
    "world/cambell_temples/cambell_temple_streamer.gd",
    "world/terrain/terrain_path_sampler.gd",
    "world/wayshrines/wayshrine_sampler.gd",
    "world/settlements/settlement_sampler.gd",
    "world/settlements/city_geometry.gd",
    "world/houses/house_recipe.gd",
    "world/houses/wizard_tower/wizard_tower_placement.gd",
]
static var _mutex := Mutex.new()
static var _identity_mutex := Mutex.new()
static var _fingerprints: Dictionary[String, String] = {}
static var _cache_entries: int = -1
static var _cache_bytes: int = 0
static func digest(bytes: PackedByteArray) -> String:
    var hash := HashingContext.new()
    hash.start(HashingContext.HASH_SHA256)
    hash.update(bytes)
    return hash.finish().hex_encode()
static func sources_for(kind: String) -> Array[String]:
    var terrain: Array[String] = []
    var reservations: Array[String] = []
    for source: String in SOURCES:
        if source.begins_with("world/terrain/") or source in ["world/biomes/biome_profile.gd", "world/graveyards/graveyard_layout.gd", "world/graveyards/starting_grave_terrain.gd", "application/streaming/terrain_generation_job.gd"]: terrain.append(source)
        elif source not in ["world/decorations/world_decoration_mesh_library.gd", "world/trees/tree_geometry.gd", "world/decorations/world_decoration_sampler.gd", "application/streaming/decoration_generation_job.gd", "application/streaming/chunk_surface_snapshot.gd"]: reservations.append(source)
    if kind == "terrain": return terrain
    terrain.append_array(reservations)
    if kind in ["flora", "flora_reservations"]:
        terrain.append_array(["application/streaming/flora_scatter_sampler.gd", "application/streaming/flora_generation_job.gd", "world/vegetation/ground_flora_streamer.gd"])
    if kind not in ["reservations", "flora_reservations"]:
        terrain.append_array(["world/decorations/world_decoration_sampler.gd", "application/streaming/decoration_generation_job.gd", "application/streaming/chunk_surface_snapshot.gd"])
    return terrain
static func fingerprint_for(kind: String, hashes: Dictionary = {}) -> String:
    var identity: String = "%s:%s:%s:%s" % [VERSION, kind, TerrainHeightSampler.WORLD_SEED, Engine.get_version_info().string]
    for source: String in sources_for(kind):
        var path: String = "res://" + source
        identity += String(hashes[source]) if hashes.has(source) else FileAccess.get_sha256(path) if FileAccess.file_exists(path) else source
    if kind not in ["terrain", "reservations", "flora_reservations"]:
        identity += str(TreeGeometry.Species) + str(TreeGeometry.VARIANT_COUNT) + str(WorldDecorationMeshLibrary.BOULDER_VARIANT_COUNT)
    return identity.sha256_text().substr(0, 24)
static func directory(kind: String = "terrain") -> String:
    _identity_mutex.lock()
    if not _fingerprints.has(kind): _fingerprints[kind] = fingerprint_for(kind)
    var result: String = "user://world_chunks/" + _fingerprints[kind] + "/"
    _identity_mutex.unlock()
    return result
static func path_for(kind: String, cell: Vector2i, signature: String = "") -> String:
    return directory(kind) + ("%s:%s:%s" % [kind, cell, signature]).sha256_text() + ".chunk"
static func read(kind: String, cell: Vector2i, signature: String = "") -> Dictionary:
    var path := path_for(kind, cell, signature)
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null or file.get_length() > MAX_FILE_BYTES: return {}
    var packet = bytes_to_var(file.get_buffer(file.get_length()))
    if not packet is Dictionary or packet.get("version") != VERSION or not packet.get("payload") is PackedByteArray: return {}
    var bytes: PackedByteArray = packet.payload
    if packet.get("digest") != digest(bytes): return {}
    var payload = bytes_to_var(bytes)
    return payload if payload is Dictionary else {}
static func write(kind: String, cell: Vector2i, signature: String, payload: Dictionary) -> void:
    var path := path_for(kind, cell, signature)
    var bytes := var_to_bytes(payload)
    if bytes.size() > MAX_FILE_BYTES - 256: return
    var packet := var_to_bytes({"version": VERSION, "digest": digest(bytes), "payload": bytes})
    _mutex.lock()
    var previous := FileAccess.open(path, FileAccess.READ)
    var old_size: int = previous.get_length() if previous != null else 0
    if previous != null: previous.close()
    DirAccess.make_dir_recursive_absolute(path.get_base_dir())
    var file := FileAccess.open(path + ".part", FileAccess.WRITE)
    if file != null:
        file.store_buffer(packet)
        file.close()
        if DirAccess.rename_absolute(path + ".part", path) == OK: _prune(packet.size() - old_size, old_size == 0)
    _mutex.unlock()
static func _prune(byte_delta: int = 0, created: bool = false) -> void:
    # Track this process's atomic writes; scan only once or when eviction is needed.
    if _cache_entries >= 0:
        _cache_entries += int(created)
        _cache_bytes += byte_delta
        if _cache_entries <= LIMIT and _cache_bytes <= MAX_TOTAL_BYTES: return
    # Bound all source-version namespaces together, including obsolete versions.
    var root := DirAccess.open("user://world_chunks")
    if root == null: return
    var entries: Array = []
    var total: int = 0
    for namespace_name: String in root.get_directories():
        var namespace_path := "user://world_chunks/" + namespace_name
        var folder := DirAccess.open(namespace_path)
        if folder == null: continue
        for name: String in folder.get_files():
            if not name.ends_with(".chunk"): continue
            var file_path := namespace_path.path_join(name)
            var cached := FileAccess.open(file_path, FileAccess.READ)
            if cached == null: continue
            var size: int = cached.get_length()
            cached.close()
            total += size
            entries.append({"path": file_path, "size": size, "modified": FileAccess.get_modified_time(file_path)})
    _cache_entries = entries.size()
    _cache_bytes = total
    if entries.size() <= LIMIT and total <= MAX_TOTAL_BYTES: return
    entries.sort_custom(func(a: Dictionary, b: Dictionary): return a.modified < b.modified)
    var remaining: int = entries.size()
    # Reclaim a little headroom to amortize filesystem scans during long journeys.
    var target_entries: int = LIMIT - 64 if remaining > LIMIT else LIMIT
    var target_bytes: int = MAX_TOTAL_BYTES - 16777216 if total > MAX_TOTAL_BYTES else MAX_TOTAL_BYTES
    for entry: Dictionary in entries:
        if remaining <= target_entries and total <= target_bytes: break
        if DirAccess.remove_absolute(entry.path) == OK:
            total -= int(entry.size)
            remaining -= 1
    _cache_entries = remaining
    _cache_bytes = total
