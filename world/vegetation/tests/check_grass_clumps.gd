extends SceneTree

const GAME: PackedScene = preload("res://application/game/game.tscn")

func _initialize() -> void: run.call_deferred()

func check_grid(grass: DenseGroundCoverStreamer, point: Vector2) -> void:
    # Every potentially visible world cell must occur once in its level,
    # including at negative coordinates and immediately before a coarse snap.
    for level: int in range(3):
        var cells: Dictionary[Vector2i, bool] = {}
        var stride: int = DenseGroundCoverStreamer.LEVEL_STRIDES[level]
        var width: int = DenseGroundCoverStreamer.REGION_GRID_SIZES[level]
        for quadrant: int in range(4):
            var index: int = level * 4 + quadrant
            var material: ShaderMaterial = grass._region_materials[index]
            assert(material.get_shader_parameter("region_grid_width") == width)
            assert(material.get_shader_parameter("region_stride") == stride)
            assert(material.get_shader_parameter("clipmap_level") == level)
            var origin: Vector2i = Vector2i(material.get_shader_parameter("region_cell_origin"))
            for z: int in range(width):
                for x: int in range(width):
                    var cell: Vector2i = origin + Vector2i(x, z) * stride
                    assert(not cells.has(cell), "Clipmap quadrants overlap")
                    cells[cell] = true
        var radius: float = [24.0, 44.0, 70.0][level]
        for z: int in range(floori((point.y - radius - 2) / 2), ceili((point.y + radius + 2) / 2)):
            for x: int in range(floori((point.x - radius - 2) / 2), ceili((point.x + radius + 2) / 2)):
                if x % stride != 0 or z % stride != 0: continue
                var root_point: Vector2 = (Vector2(x, z) + Vector2.ONE * 0.5) * 2.0
                if root_point.distance_to(point) <= radius + 0.92:
                    assert(cells.has(Vector2i(x, z)), "A visible clipmap cell fell outside the recycled grid")

func run() -> void:
    assert(GAME != null)
    var terrain: InfiniteTerrain = InfiniteTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    terrain.set_physics_process(false)
    var player: Node3D = Node3D.new()
    root.add_child(player)
    var grass: DenseGroundCoverStreamer = DenseGroundCoverStreamer.new()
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
    grass._create_clipmap()
    grass._apply_map_origin(Vector2.ZERO)
    grass._update_region_bounds(0, 0)
    grass._update_clipmap()
    assert(grass.get_grass_statistics().instances == 0, "Unprepared terrain became visible")
    assert(grass._tuft_texture == null, "Default startup unnecessarily built the optional atlas")
    grass._applied_mask_revision = 0
    grass._update_clipmap()
    assert(grass._regions.size() == 12)
    var blades: Dictionary = grass.get_grass_statistics()
    assert(blades.regions == 12 and blades.instances == 1860 and blades.triangles == 43992)
    var identities: Array[int] = []
    var buffers: Array[PackedFloat32Array] = []
    for region: MultiMeshInstance3D in grass._regions:
        identities.append(region.multimesh.get_instance_id())
        buffers.append(region.multimesh.buffer)
        assert(not region.multimesh.use_custom_data)
    for point: Vector2 in [Vector2.ZERO, Vector2(7.99, 7.99), Vector2(8.01, 8.01), Vector2(-0.01, -0.01), Vector2(-32.01, 31.99), Vector2(4096, -4096)]:
        player.position = Vector3(point.x, 0, point.y)
        grass._update_clipmap()
        check_grid(grass, point)
        for index: int in range(12):
            assert(grass._regions[index].multimesh.get_instance_id() == identities[index])
            assert(grass._regions[index].multimesh.buffer == buffers[index], "Movement rewrote an instance buffer")
    player.position = Vector3.ZERO
    grass._update_clipmap()
    assert(grass.set_grass_style("tufts"))
    var tufts: Dictionary = grass.get_grass_statistics()
    assert(tufts.instances == blades.instances and tufts.triangles == 16416)
    for index: int in range(12):
        assert(grass._regions[index].multimesh.buffer == buffers[index])
        assert(grass._region_materials[index].get_shader_parameter("terrain_map") == grass._terrain_texture)
        assert(grass._regions[index].multimesh.mesh == grass._tuft_meshes[index / 4])
    assert(not grass.set_grass_style("invalid"))
    var atlas: Image = grass._tuft_texture.get_image()
    var occupied: int = 0
    for y: int in range(atlas.get_height()):
        for x: int in range(atlas.get_width()):
            if atlas.get_pixel(x, y).a > 0: occupied += 1
    assert(occupied > 0 and occupied < atlas.get_width() * atlas.get_height() and atlas.has_mipmaps())
    var before: Vector3 = grass._regions[0].position
    var cell_before: Vector2 = grass._region_origins[0]
    terrain._world_origin_offset = Vector2(256, -256)
    player.position -= Vector3(256, 0, -256)
    grass._reposition_after_origin_change()
    assert(grass._regions[0].position == before - Vector3(256, 0, -256))
    assert(grass._region_origins[0] == cell_before)
    assert(grass.set_grass_style("blades"))
    grass.free()
    player.free()
    terrain.free()
    print("PASS permanent GPU clipmap resources, complete signed grids, unchanged movement buffers, rebasing, style geometry and atlas")
    quit()
