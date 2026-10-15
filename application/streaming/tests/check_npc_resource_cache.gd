extends SceneTree
func _initialize(): run.call_deferred()
func run() -> void:
    load("res://application/game/game.tscn")
    var cache := NpcResourceCache.new()
    root.add_child(cache)
    var deadline: int = Time.get_ticks_msec() + 15000
    while not cache._models.has(6) and Time.get_ticks_msec() < deadline: await process_frame
    assert(cache._models.has(6), "Common NPC assets failed to warm asynchronously")
    var model: PackedScene = cache.model_scene(6)
    var library: AnimationLibrary = cache.animation_library(6)
    assert(cache.model_scene(6) == model && cache.animation_library(6) == library)
    for index: int in range(7): cache._remember(index, model, library)
    assert(cache._models.size() == NpcResourceCache.MODEL_LIMIT)
    assert(cache._libraries.size() == NpcResourceCache.MODEL_LIMIT)
    assert(not cache._models.has(0), "Old model resources escaped the cache bound")
    cache.model_scene(3)
    cache._remember(7, model, library)
    assert(cache._models.has(3) && not cache._models.has(4), "Recently reused model was evicted before older resources")
    cache.free()
    assert(NpcResourceCache.instance == null)
    print("PASS threaded NPC warmup, model/library identity reuse, bounded eviction and teardown")
    quit()
