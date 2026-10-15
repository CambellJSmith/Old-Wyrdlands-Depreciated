extends SceneTree
class TerrainFixture extends InfiniteTerrain:
    func _ready(): pass
    func _process(_delta): pass
    func _physics_process(_delta): pass
class DecorationsFixture extends WorldDecorationStreamer:
    func _ready(): pass
    func _process(_delta): pass

func _initialize(): run.call_deferred()
func run() -> void:
    var terrain := TerrainFixture.new()
    var decorations := DecorationsFixture.new()
    var player := Node3D.new()
    var camera := Camera3D.new()
    root.add_child(terrain)
    root.add_child(decorations)
    root.add_child(player)
    player.add_child(camera)
    player.position = Vector3(128, 0, 128)
    camera.far = 768.0
    var environment := Environment.new()
    environment.fog_depth_begin = 96.0
    environment.fog_depth_end = 640.0
    environment.fog_light_color = Color(0.2, 0.4, 0.6)
    var frontier := LoadingFogFrontier.new()
    root.add_child(frontier)
    frontier.initialize(terrain, decorations, player, camera, environment)
    frontier.set_process(false)
    frontier._process(0.1)
    assert(environment.fog_depth_end == frontier.START_END)
    var dense_begin: float = environment.fog_depth_begin
    for z: int in range(-4, 5):
        for x: int in range(-4, 5):
            var cell := Vector2i(x, z)
            var ground := TerrainChunk.new()
            terrain.add_child(ground)
            terrain._chunks[cell] = ground
    frontier._process(1.0)
    assert(environment.fog_depth_end == frontier.START_END, "Ground-only loading exposed missing trees")
    for cell: Vector2i in terrain._chunks:
        var chunk := WorldDecorationChunk.new()
        decorations.add_child(chunk)
        decorations._chunks[cell] = chunk
    frontier._process(0.2)
    assert(environment.fog_depth_end == frontier.START_END, "Fog exposed unfinished dither reveals")
    frontier._process(0.8)
    assert(environment.fog_depth_end > frontier.START_END && environment.fog_depth_end < frontier.MAX_END, "Fog did not recede smoothly")
    frontier._process(10.0)
    assert(environment.fog_depth_end > 600.0 && environment.fog_depth_end <= 640.0)
    assert(environment.fog_depth_begin > dense_begin)
    assert(environment.fog_light_color == Color(0.2, 0.4, 0.6), "Fog overwrote day/night colour")
    var missing: WorldDecorationChunk = decorations._chunks[Vector2i(1, 0)]
    decorations._chunks.erase(Vector2i(1, 0))
    missing.queue_free()
    frontier._process(0.13)
    assert(environment.fog_depth_end <= 128.0, "Fog failed to cover an unloaded edge")
    player.position.x = 300.0
    frontier._process(0.13)
    assert(environment.fog_depth_end == frontier.START_END, "Travel exposed an unloaded current chunk")
    camera.far = 40.0
    frontier._process(0.13)
    assert(environment.fog_depth_end < camera.far, "Fog extended beyond the render distance")
    var local_target: float = frontier._target_end
    var absolute_point: Vector2 = frontier._last_point
    terrain._world_origin_offset = Vector2(4096, -4096)
    player.position -= Vector3(4096, 0, -4096)
    frontier._process(0.13)
    assert(frontier._target_end == local_target && frontier._last_point == absolute_point, "Origin rebase reset the fog frontier")
    var dungeon := Environment.new()
    dungeon.fog_density = 0.123
    camera.environment = dungeon
    frontier._process(0.1)
    assert(environment.fog_depth_end == 640.0 && is_equal_approx(dungeon.fog_density, 0.123))
    camera.environment = null
    terrain.process_mode = Node.PROCESS_MODE_DISABLED
    frontier._process(0.1)
    assert(environment.fog_depth_begin == 96.0, "Building interiors retained loading fog")
    terrain.process_mode = Node.PROCESS_MODE_INHERIT
    frontier._process(0.13)
    assert(environment.fog_depth_end < camera.far)
    var signed: Dictionary = {Vector2i(-1, -1): true}
    assert(frontier.coverage_radius(Vector2(-128, -128), signed, 640.0) == 128.0)
    frontier.free()
    assert(environment.fog_depth_end == 640.0)
    terrain.queue_free()
    decorations.queue_free()
    player.queue_free()
    await process_frame
    print("PASS loading coverage, reveal grace, gradual retreat, unloaded edges, travel, camera range, rebasing, interiors and cleanup")
    quit()
