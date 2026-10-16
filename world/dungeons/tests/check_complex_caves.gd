extends SceneTree
const GAME = preload("res://application/game/game.tscn")
func _initialize(): run.call_deferred()

func run() -> void:
    var winding := 0
    for seed_value: int in range(50):
        var layout := DungeonLayoutGenerator.new().generate(seed_value)
        var repeated := DungeonLayoutGenerator.new().generate(seed_value)
        assert(layout._cells == repeated._cells and layout.pools == repeated.pools)
        assert(layout.width == 49 and layout.height == 37)
        assert(layout.pools.size() >= 1 and layout.pools.size() <= 3)
        var visited: Dictionary[Vector2i, bool] = {layout.door_a_cell: true}
        var queue: Array[Vector2i] = [layout.door_a_cell]
        var cursor := 0
        while cursor < queue.size():
            var cell := queue[cursor]
            cursor += 1
            for direction: Vector2i in DungeonLayoutGenerator.DIRECTIONS:
                var next := cell + direction
                if layout.is_walkable(next) and not visited.has(next):
                    visited[next] = true
                    queue.append(next)
        assert(visited.size() == layout.get_floor_cell_count() and visited.has(layout.door_b_cell))
        var direct := absi(layout.door_a_cell.x - layout.door_b_cell.x) + absi(layout.door_a_cell.y - layout.door_b_cell.y)
        if layout.dry_route.size() > direct * 1.5: winding += 1
        var dead_ends := 0
        var junctions := 0
        var chamber_cells := 0
        for cell: Vector2i in visited:
            var count := 0
            for direction: Vector2i in DungeonLayoutGenerator.DIRECTIONS:
                if layout.is_walkable(cell + direction): count += 1
            if count == 1: dead_ends += 1
            if count == 3: junctions += 1
            if count == 4: chamber_cells += 1
        assert(dead_ends >= 6 and junctions >= 12 and chamber_cells >= 30)
        var field := DungeonHeightField.new()
        field.generate(layout, seed_value)
        for cell: Vector2i in layout.dry_route:
            var point := DungeonGeometryBuilder.get_cell_center(layout, cell)
            assert(not CaveFloodWater.sample(layout, field, Vector2(point.x, point.z)).present)
        for pool: Dictionary in layout.pools:
            var centre := DungeonGeometryBuilder.get_cell_center(layout, pool.cell)
            var water := CaveFloodWater.sample(layout, field, Vector2(centre.x, centre.z))
            assert(water.present and float(water.surface_height) - field.sample_floor(centre.x, centre.z, 4.0) > 1.3)
            var radius: int = int(pool.radius) + 1
            for z: int in range(-radius, radius + 1):
                for x: int in range(-radius, radius + 1):
                    var cell: Vector2i = pool.cell + Vector2i(x, z)
                    if not layout.is_walkable(cell): continue
                    var a := field.get_floor_height(cell.x, cell.y)
                    var b := field.get_floor_height(cell.x, cell.y + 1)
                    var c := field.get_floor_height(cell.x + 1, cell.y + 1)
                    var d := field.get_floor_height(cell.x + 1, cell.y)
                    assert(Vector2(c - b, b - a).length() / 4.0 < tan(deg_to_rad(43.0)))
                    assert(Vector2(d - a, c - d).length() / 4.0 < tan(deg_to_rad(43.0)))
        var mesh := CaveFloodWater.build(layout, field)
        assert(mesh.get_surface_count() == 1)
        var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for index: int in range(0, vertices.size(), 3):
            var a := vertices[index]
            var b := vertices[index + 1]
            var c := vertices[index + 2]
            assert(is_equal_approx(a.y, b.y) and is_equal_approx(a.y, c.y))
            var middle := (a + b + c) / 3.0
            assert(CaveFloodWater.sample(layout, field, Vector2(middle.x, middle.z)).present)
    assert(winding >= 40)
    var legacy := DungeonLayoutGenerator.new().generate(374, 1)
    assert(legacy.width == 31 and legacy.height == 25 and legacy.pools.is_empty())
    var cave := StableWallProceduralDungeonWorld.new()
    cave.position = Vector3(200, -1024, 100)
    root.add_child(cave)
    cave.build(91, 374, Vector2i(-2, 3))
    assert(cave.has_node("CaveWater"))
    var player := load("res://actors/player/first_person_player.tscn").instantiate() as FirstPersonPlayer
    root.add_child(player)
    player.set_physics_process(false)
    player.initialize_interior_water(cave)
    var pool: Dictionary = cave._layout.pools[0]
    var point := DungeonGeometryBuilder.get_cell_center(cave._layout, pool.cell)
    player.global_position = cave.to_global(Vector3(point.x, cave.get_floor_height(Vector2(point.x, point.z)) + 0.1, point.z))
    player._update_water_state()
    assert(player.is_swimming() and player._current_water_level < -1024.0)
    player._apply_swim_movement(0.1)
    assert(player.velocity.is_finite() and player.velocity.y > 0.0)
    var water := player.get_water_sample_at(player.global_position)
    assert(water.present and is_equal_approx(water.surface_height, cave.global_position.y + pool.level))
    var terrain := InfiniteTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    terrain.set_physics_process(false)
    var underwater := UnderwaterView.new()
    root.add_child(underwater)
    underwater.set_process(false)
    underwater.initialize(player, terrain)
    var camera := player.get_view_camera()
    var camera_position := camera.position
    camera.global_position.y = float(water.surface_height) - 0.2
    underwater._process(0.1)
    assert(underwater._is_underwater and underwater._overlay.visible)
    camera.global_position.y = float(water.surface_height) + 0.2
    underwater._process(0.1)
    assert(not underwater._is_underwater and not underwater._overlay.visible)
    camera.position = camera_position
    underwater.free()
    terrain.free()
    player.global_position = cave.get_height_mapped_spawn_position(DungeonPairDefinition.Endpoint.A, 1.85, 0.12)
    player._update_water_state()
    assert(not player.is_swimming())
    player.initialize_environment(null)
    assert(player._interior_water == null)
    player.free()
    cave.free()
    print("PASS 50 seeded complex caves: winding connected routes, forks, chambers, swimmable pools, dry exits, clipped water parity, legacy topology, translated-pocket buoyancy and underwater transitions")
    quit()
