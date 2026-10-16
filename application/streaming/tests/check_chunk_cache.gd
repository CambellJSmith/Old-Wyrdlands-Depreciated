extends SceneTree
class CacheWriter extends RefCounted:
    var value: int
    func _init(number: int): value = number
    func generate() -> int:
        for i: int in range(10): WorldChunkCache.write("concurrent", Vector2i.ZERO, "", {"value": value, "data": PackedFloat64Array([PI, -INF, 123.456789012345])})
        return value
func _initialize() -> void: run.call_deferred()
func run() -> void:
    # An obsolete namespace shares the same global limit as current chunks.
    DirAccess.make_dir_recursive_absolute("user://world_chunks/obsolete")
    var file := FileAccess.open("user://world_chunks/obsolete/old.chunk", FileAccess.WRITE)
    file.store_buffer(PackedByteArray([1]))
    file.close()
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var results: Array = []
    var first := CacheWriter.new(1)
    var second := CacheWriter.new(2)
    assert(scheduler.submit(scheduler, first.generate, func(value): results.append(value)))
    assert(scheduler.submit(scheduler, second.generate, func(value): results.append(value)))
    while results.size() < 2: await process_frame
    var data := WorldChunkCache.read("concurrent", Vector2i.ZERO)
    assert(data.value in [1, 2] and data.data == PackedFloat64Array([PI, -INF, 123.456789012345]))
    var path := WorldChunkCache.path_for("concurrent", Vector2i.ZERO)
    file = FileAccess.open(path, FileAccess.WRITE)
    file.store_buffer(var_to_bytes({"version": -1, "digest": "", "payload": PackedByteArray()}))
    file.close()
    assert(WorldChunkCache.read("concurrent", Vector2i.ZERO).is_empty())
    for i: int in range(WorldChunkCache.LIMIT + 2): WorldChunkCache.write("bound", Vector2i(i, 0), "", {"value": i})
    var count: int = 0
    var bytes: int = 0
    var folder := DirAccess.open("user://world_chunks")
    for namespace_name: String in folder.get_directories():
        var directory: String = "user://world_chunks/" + namespace_name
        for name: String in DirAccess.open(directory).get_files():
            if not name.ends_with(".chunk"): continue
            count += 1
            file = FileAccess.open(directory.path_join(name), FileAccess.READ)
            bytes += file.get_length()
    assert(count <= WorldChunkCache.LIMIT and bytes <= WorldChunkCache.MAX_TOTAL_BYTES)
    for name: String in DirAccess.open(WorldChunkCache.directory("bound")).get_files(): assert(not name.ends_with(".part"))
    scheduler.queue_free()
    await process_frame
    print("PASS concurrent atomic writes, exact binary values, schema rejection and global cache bounds across versions")
    quit()
