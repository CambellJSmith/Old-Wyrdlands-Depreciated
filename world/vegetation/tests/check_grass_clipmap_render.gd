extends SceneTree
# Run with a real renderer (a virtual display with Mesa also works).
# Pixel comparisons exercise the production shader, not a CPU reimplementation.

class TerrainFixture extends InfiniteTerrain:
    func _ready() -> void:
        _mesh_builder = TerrainMeshBuilder.new(TerrainHeightSampler.new(), StandardMaterial3D.new(), self)
    func _process(_delta: float) -> void: pass

var grass: DenseGroundCoverStreamer
var camera: Camera3D
var player: Node3D
var terrain: TerrainFixture

func _initialize() -> void: run.call_deferred()

func capture() -> Image:
    for _frame: int in range(3):
        await process_frame
        await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func occupied(image: Image) -> int:
    var count: int = 0
    for y: int in range(image.get_height()):
        for x: int in range(image.get_width()):
            var pixel: Color = image.get_pixel(x, y)
            if pixel.r + pixel.g + pixel.b > 0.03: count += 1
    return count

func assert_same_pixels(first: Image, next: Image, message: String) -> void:
    # Snapping changes MODEL_MATRIX arithmetic. Allow less than one full pixel
    # of total RGB rounding error over the entire image, not spatial movement.
    var error: float = 0.0
    for y: int in range(first.get_height()):
        for x: int in range(first.get_width()):
            var a: Color = first.get_pixel(x, y)
            var b: Color = next.get_pixel(x, y)
            error += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
    assert(error < 1.0, "%s (summed RGB error %f)" % [message, error])

func run() -> void:
    if DisplayServer.get_name() == "headless":
        push_error("This shader regression requires a rendered display")
        quit(1)
        return
    root.size = Vector2i(320, 320)
    RenderingServer.set_default_clear_color(Color.BLACK)
    var environment: WorldEnvironment = WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.background_mode = Environment.BG_COLOR
    environment.environment.background_color = Color.BLACK
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color.WHITE
    environment.environment.ambient_light_energy = 1.0
    root.add_child(environment)
    terrain = TerrainFixture.new()
    root.add_child(terrain)
    terrain.set_physics_process(false)
    player = Node3D.new()
    root.add_child(player)
    camera = Camera3D.new()
    root.add_child(camera)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 12.0
    camera.position = Vector3(0, 15, 0)
    camera.look_at(Vector3.ZERO, Vector3.FORWARD)
    camera.current = true
    grass = DenseGroundCoverStreamer.new()
    root.add_child(grass)
    grass.set_process(false)
    grass._terrain = terrain
    grass._player = player
    grass._material = ShaderMaterial.new()
    grass._material.shader = DenseGroundCoverStreamer.GRASS_SHADER
    var resolution: int = DenseGroundCoverStreamer.TERRAIN_MAP_RESOLUTION
    grass._terrain_image = Image.create_empty(resolution, resolution, false, Image.FORMAT_RGF)
    grass._terrain_image.fill(Color(0, 1, 0))
    grass._terrain_texture = ImageTexture.create_from_image(grass._terrain_image)
    grass._material.set_shader_parameter("terrain_map", grass._terrain_texture)
    grass._material.set_shader_parameter("wind_strength", 0.0)
    grass._material.set_shader_parameter("interaction_strength", 0.0) # Keep player bending out of pixel-stability comparisons.
    grass._create_clipmap()
    grass._apply_map_origin(Vector2.ZERO)
    grass._update_region_bounds(0, 0)
    grass._applied_mask_revision = 0
    grass._update_clipmap()
    var first: Image = await capture()
    assert(occupied(first) > 100, "Grass shader produced no visible geometry")
    for point: Vector3 in [Vector3(2.1, 0, 2.1), Vector3(-2.1, 0, -2.1), Vector3.ZERO]:
        player.position = point
        grass._update_clipmap()
        var moved: Image = await capture()
        assert_same_pixels(first, moved, "World roots changed when clipmap slots recycled")
    # Keep the camera fixed and isolate near geometry: the transition must retain
    # partial coverage rather than switching the entire field in one step.
    var near_coverage: Array[int] = []
    for distance_from_view: float in [0.0, 20.0, 36.0]:
        grass._set_shared_parameter("player_world_position", Vector2(distance_from_view, 0))
        for index: int in range(grass._regions.size()):
            grass._regions[index].visible = grass._region_levels[index] == 0
        near_coverage.append(occupied(await capture()))
    assert(near_coverage[0] > near_coverage[1] && near_coverage[1] > 0, "Near grass did not fade through partial coverage")
    assert(near_coverage[2] == 0, "Near grass persisted beyond its transition")
    grass._update_clipmap()
    # Floating-origin translation must leave every rendered root unchanged.
    terrain._world_origin_offset = Vector2(4096, -4096)
    player.position -= Vector3(4096, 0, -4096)
    camera.position -= Vector3(4096, 0, -4096)
    grass._update_clipmap()
    var rebased: Image = await capture()
    assert_same_pixels(first, rebased, "Rebase changed rendered grass")
    # Shader height reconstruction must move the entire field with the map.
    grass._terrain_image.fill(Color(5, 1, 0))
    grass._terrain_texture.update(grass._terrain_image)
    grass._update_region_bounds(5, 5)
    camera.position.y += 5
    var raised: Image = await capture()
    assert_same_pixels(first, raised, "Grass did not follow terrain-map heights")
    for distance: float in [-54.0, -30.0, 30.0, 54.0]:
        camera.position.x += distance
        assert(occupied(await capture()) > 5, "A middle/far clipmap ring was missing")
        camera.position.x -= distance
    # View the vertical cutout cards obliquely instead of edge-on from above.
    camera.position.z += 10.0
    camera.look_at(Vector3(player.position.x, 5.0, player.position.z), Vector3.UP)
    grass.set_grass_style("tufts")
    assert(occupied(await capture()) > 100, "Tuft shader failed after a material switch")
    # Clearing/road masks must remove geometry in both material pipelines.
    grass._terrain_image.fill(Color(5, 0, 0))
    grass._terrain_texture.update(grass._terrain_image)
    assert(occupied(await capture()) == 0, "Masked tufts remained visible")
    grass.set_grass_style("blades")
    assert(occupied(await capture()) == 0, "Masked blades remained visible")
    grass._terrain_image.fill(Color(5, 1, 0))
    grass._terrain_texture.update(grass._terrain_image)
    player.position.x += 1024
    camera.position.x += 1024
    grass._update_clipmap()
    assert(occupied(await capture()) == 0, "Teleport extruded the stale texture edge")
    grass._apply_map_origin(Vector2(1024, 0))
    grass._update_clipmap()
    assert(occupied(await capture()) > 100, "Grass did not recover when the travel map arrived")
    for arg: String in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):
            (await capture()).save_png(arg.trim_prefix("--capture="))
    print("PASS rendered clipmap recycling, signed movement, rebase, terrain heights, both styles, zero coverage and teleport recovery")
    grass.free()
    terrain.free()
    player.free()
    camera.free()
    environment.free()
    quit()
