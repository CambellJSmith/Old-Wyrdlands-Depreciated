extends SceneTree
const Fixtures = preload("res://world/environments/tests/check_loading_fog.gd")
var camera: Camera3D
func _initialize(): run.call_deferred()
func capture() -> Image:
    for frame: int in range(3):
        await process_frame
        await RenderingServer.frame_post_draw
    return root.get_texture().get_image()
func colour_at(image: Image, position: Vector3) -> Color:
    var viewport_size: Vector2 = root.get_visible_rect().size
    var scale: Vector2 = Vector2(image.get_size()) / viewport_size
    var pixel: Vector2i = Vector2i(camera.unproject_position(position) * scale)
    return image.get_pixel(pixel.x, pixel.y)
func run() -> void:
    if DisplayServer.get_name() == "headless":
        quit(1)
        return
    root.size = Vector2i(320, 240)
    var terrain := Fixtures.TerrainFixture.new()
    var decorations := Fixtures.DecorationsFixture.new()
    var player := Node3D.new()
    root.add_child(terrain)
    root.add_child(decorations)
    root.add_child(player)
    camera = Camera3D.new()
    camera.far = 768.0
    player.add_child(camera)
    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_COLOR
    world.environment.background_color = Color(0.4, 0.6, 0.8)
    world.environment.fog_light_color = Color(0.4, 0.6, 0.8)
    world.environment.fog_light_energy = 1.0
    world.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
    root.add_child(world)
    var frontier := LoadingFogFrontier.new()
    root.add_child(frontier)
    frontier.initialize(terrain, decorations, player, camera, world.environment)
    frontier.set_process(false)
    var positions: Array[Vector3] = [Vector3(-1, 0, -4), Vector3(20, 0, -100)]
    for index: int in range(2):
        var visual := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3.ONE * (1.0 if index == 0 else 20.0)
        var material := StandardMaterial3D.new()
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.albedo_color = Color.RED
        mesh.material = material
        visual.mesh = mesh
        visual.position = positions[index]
        root.add_child(visual)
    var dense: Image = await capture()
    var nearby: Color = colour_at(dense, positions[0])
    var hidden: Color = colour_at(dense, positions[1])
    assert(nearby.r > 0.8 && nearby.b < 0.1, "Startup fog hid the immediate playable area")
    assert(hidden.b > 0.4, "Startup fog did not mask distant scenery")
    for z: int in range(-4, 5):
        for x: int in range(-4, 5):
            var cell := Vector2i(x, z)
            var ground := TerrainChunk.new()
            terrain.add_child(ground)
            terrain._chunks[cell] = ground
            var chunk := WorldDecorationChunk.new()
            decorations.add_child(chunk)
            decorations._chunks[cell] = chunk
    frontier._process(0.2)
    frontier._process(1.0)
    frontier._process(10.0)
    var clear: Image = await capture()
    var revealed: Color = colour_at(clear, positions[1])
    assert(revealed.r > 0.8 && revealed.b < 0.1, "Loaded distant scenery stayed obscured")
    decorations._chunks.clear()
    frontier._process(0.2)
    var returned: Image = await capture()
    assert(colour_at(returned, positions[1]).b > 0.4, "Fog failed to return over missing scenery")
    dense.save_png("/tmp/wyrd-fog-dense.png")
    clear.save_png("/tmp/wyrd-fog-clear.png")
    print("PASS rendered close visibility, dense frontier, loaded-world retreat and returning fog")
    quit()
