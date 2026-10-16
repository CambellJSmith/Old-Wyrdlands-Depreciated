extends SceneTree # Check safe reward placement and persistent cave chest behaviour.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve integrated equipment and actor dependencies before isolated cave checks.

func _initialize() -> void: # Wait for normal project autoload initialization.
    run.call_deferred() # Exercise both detached planning and active cave composition.

func run() -> void: # Validate varied layouts before testing real chest lifetimes.
    assert(GAME != null) # Require normal game composition dependencies to compile.
    var counts: Dictionary = {} # Check that seeded cave reward counts actually vary.
    for seed_value: int in range(100): # Exercise different chamber and branch arrangements.
        var layout: DungeonLayout = DungeonLayoutGenerator.new().generate(seed_value) # Use the production connected cave generator.
        var occupied: Dictionary = {} # Reserve a deterministic subset of cells as simulated patrol lanes.
        for index: int in range(0, layout.get_floor_cell_count(), 7): # Distribute exclusions throughout the generated cave.
            occupied[layout.get_floor_cell_at(index)] = true # Keep selected patrol cells unavailable to rewards.
        var planned: Array[Transform3D] = CaveLootPlanner.plan(layout, seed_value, occupied) # Use production seeded candidate selection.
        assert(planned.size() >= 1 and planned.size() <= 4) # Require a bounded reward set in ordinary generated caves.
        counts[planned.size()] = true # Record observed variation across layouts.
        assert(planned == CaveLootPlanner.plan(layout, seed_value, occupied)) # Preserve placements and orientations on repeated visits.
        var cells: Array[Vector2i] = [] # Track selected logical cells for spacing checks.
        for placement: Transform3D in planned: # Inspect every actual accepted placement.
            var cell: Vector2i = Vector2i(floori(placement.origin.x / DungeonGeometryBuilder.CELL_SIZE + float(layout.width) * 0.5), floori(placement.origin.z / DungeonGeometryBuilder.CELL_SIZE + float(layout.height) * 0.5)) # Recover the logical cell containing the chest.
            assert(layout.is_walkable(cell) and not occupied.has(cell)) # Keep chests on connected floor outside reserved patrols.
            assert(Vector2(cell - layout.door_a_cell).length() >= CaveLootPlanner.ENTRANCE_CLEARANCE and Vector2(cell - layout.door_b_cell).length() >= CaveLootPlanner.ENTRANCE_CLEARANCE) # Preserve both arrival areas.
            for previous: Vector2i in cells: # Compare against the bounded earlier reward set.
                assert(Vector2(cell - previous).length() >= CaveLootPlanner.CHEST_SEPARATION) # Keep rewards spread through the cave.
            cells.append(cell) # Retain the accepted coordinate for subsequent comparisons.
            for x: float in [-0.61, 0.61]: # Inspect horizontal collision footprint edges.
                for z: float in [-0.38, 0.38]: # Inspect depth collision footprint edges.
                    var corner: Vector3 = placement * Vector3(x, 0.0, z) # Resolve each rotated footprint corner.
                    var corner_cell: Vector2i = Vector2i(floori(corner.x / DungeonGeometryBuilder.CELL_SIZE + float(layout.width) * 0.5), floori(corner.z / DungeonGeometryBuilder.CELL_SIZE + float(layout.height) * 0.5)) # Resolve its containing logical floor cell.
                    assert(corner_cell == cell) # Keep the entire chest clear of neighbouring walls and passages.
    assert(counts.size() == 4) # Exercise every authored reward count across varied caves.
    LootSession.records.clear() # Start persistent reward checks without earlier gameplay records.
    var cave: StableWallProceduralDungeonWorld = StableWallProceduralDungeonWorld.new() # Exercise the actual height-mapped cave implementation.
    root.add_child(cave) # Activate ordinary loot and physics ownership.
    cave.build(91, 374, Vector2i(-2, 3)) # Compose real cave architecture, patrols and rewards.
    _check_cave_style(cave)
    var chests: Array[LootChest] = _chests(cave) # Collect the integrated reward nodes.
    assert(not chests.is_empty()) # Verify the production build path actually installs rewards.
    var keys: Array[String] = [] # Retain stable reward identities across cave destruction.
    var placements: Array[Transform3D] = [] # Retain supported transforms across cave reconstruction.
    var inventories: Array[LootStorage] = [] # Retain changed persistent storage independent of scene nodes.
    for chest: LootChest in chests: # Inspect integrated searchable reward containers.
        keys.append(chest.loot_key) # Retain complete region and pair identity.
        placements.append(chest.transform) # Retain exact supported position and orientation.
        inventories.append(chest.get_loot_inventory()) # Retain the actual search-menu storage interface.
        assert(chest.get_loot_inventory().get_stack_count() > 0) # Require seeded loot rather than decorative empty boxes.
        for x: float in [-0.61, 0.61]: # Inspect grounded footprint corners.
            for z: float in [-0.38, 0.38]: # Inspect grounded depth corners.
                var corner: Vector3 = chest.transform * Vector3(x, 0.0, z) # Resolve each chest base corner in cave coordinates.
                assert(corner.y >= cave.get_floor_height(Vector2(corner.x, corner.z))) # Prevent the rigid chest from clipping through the sloping floor.
    await physics_frame # Register the composed reward colliders with the physics world.
    await process_frame # Finish pending cave collision and actor setup.
    var target: LootChest = chests[0] # Verify a real cave chest is reachable by the interaction ray.
    var start: Vector3 = target.global_transform * Vector3(0.0, 0.35, -1.5) # Look toward the chest latch from its clear open side.
    var end: Vector3 = target.global_transform * Vector3(0.0, 0.35, 0.0) # Aim through the chest's searchable solid collision.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, end, 1) # Use the ordinary world collision layer exposed to loot interaction.
    var hit: Dictionary = target.get_world_3d().direct_space_state.intersect_ray(query) # Resolve the actual physics target rather than a decorative mesh.
    assert(not hit.is_empty() and hit.collider == target) # Require cave rewards to expose their existing searchable loot collider.
    while inventories[0].get_stack_count() > 0: # Empty one chest through the real storage removal API.
        var stack: InventoryStack = inventories[0].get_stack_at(0) # Resolve the next remaining loot stack.
        inventories[0].remove_item(stack.get_item_id(), stack.get_quantity()) # Persist the complete withdrawal before unloading the cave.
    cave.free() # Simulate exiting and unloading the disposable interior.
    cave = StableWallProceduralDungeonWorld.new() # Create a fresh scene for the same persistent cave.
    root.add_child(cave) # Activate reconstructed rewards through ordinary ready callbacks.
    cave.build(91, 374, Vector2i(-2, 3)) # Reconstruct the same cave from immutable identity.
    chests = _chests(cave) # Inspect its newly created reward scene nodes.
    assert(chests.size() == keys.size()) # Preserve the reward count across cave visits.
    for index: int in range(chests.size()): # Compare each reconstructed reward to its previous state.
        assert(chests[index].loot_key == keys[index] and chests[index].transform == placements[index]) # Preserve identity and supported placement across unloading.
        assert(chests[index].get_loot_inventory() == inventories[index]) # Reuse changed storage instead of rerolling reward contents.
    assert(chests[0].get_loot_inventory().get_stack_count() == 0) # Keep an emptied chest empty after returning.
    var identity: String = cave.get_content_identity() # Snapshot the tested cave's persistent content identity.
    cave.free() # Release the reconstructed cave and its NPCs.
    var other: ProceduralDungeonWorld = ProceduralDungeonWorld.new() # Exercise flat-floor compatibility and distinct paired cave identity.
    root.add_child(other) # Activate flat cave ownership.
    other.build(92, 374, Vector2i(-2, 3)) # Generate the same topology under another cave pair.
    assert(other.get_content_identity() != identity and _chests(other)[0].loot_key not in keys) # Prevent separate caves from sharing reward inventories.
    other.free() # Release the alternative cave.
    LootSession.records.clear() # Leave no regression rewards in the current session.
    print("PASS cave chest counts, deterministic placement, patrol and entrance clearance, footprint grounding, loot interaction storage, empty-chest revisit and separate cave identities") # Report verified behaviour without rendered appearance claims.
    quit() # Finish the bounded regression.

func _chests(cave: ProceduralDungeonWorld) -> Array[LootChest]: # Inspect the composed reward nodes through their existing public type.
    var result: Array[LootChest] = [] # Retain strongly typed searchable containers.
    for child: Node in cave.get_children(): # Inspect the active cave's direct owned content.
        if child is LootChest: # Select reward containers without including architecture or NPCs.
            result.append(child as LootChest) # Retain the typed reward node.
    return result # Return only integrated loot chests.

func _check_cave_style(cave: StableWallProceduralDungeonWorld) -> void:
    var layout := cave.get_layout()
    var field := cave._height_field
    var architecture := cave.get_node("GeneratedArchitecture") as MeshInstance3D
    assert(architecture.mesh.get_surface_count() == 1) # Rock detail remains batched with the existing cave mesh.
    var repeated := DungeonHeightFieldMeshBuilder.new().build_visual_mesh(layout, field, cave._dungeon_seed)
    var first: Array = architecture.mesh.surface_get_arrays(0)
    var second: Array = repeated.surface_get_arrays(0)
    assert(first[Mesh.ARRAY_VERTEX] == second[Mesh.ARRAY_VERTEX])
    assert(first[Mesh.ARRAY_COLOR] == second[Mesh.ARRAY_COLOR])
    var vaulted := 0
    for z: int in range(field.vertex_depth):
        for x: int in range(field.vertex_width):
            var floor_height := field.get_floor_height(x, z)
            var ceiling := field.get_ceiling_height(x, z)
            assert(ceiling - floor_height >= DungeonHeightField.MINIMUM_HEADROOM - 0.001)
            if ceiling - floor_height > 5.0: vaulted += 1
    assert(vaulted > 0)
    var light_count := 0
    for node: Node in cave.get_children():
        if node is OmniLight3D: light_count += 1
        if String(node.name).begins_with("GeneratedLantern_"):
            assert(node.has_node("Tether") and node.has_node("Flame"))
            var tether := node.get_node("Tether") as MeshInstance3D
            var ceiling := field.sample_ceiling(node.position.x, node.position.z, DungeonGeometryBuilder.CELL_SIZE)
            assert(absf(node.position.y + tether.position.y + tether.mesh.height * 0.5 - ceiling) < 0.01)
    assert(light_count == ProceduralDungeonWorld.GENERATED_LIGHT_COUNT)
    var collision := cave.get_node("GeneratedCollision") as StaticBody3D
    assert(collision.get_node("FloorHeightMapCollision").shape is HeightMapShape3D)
    var ceiling_shape := collision.get_node("CeilingCollision").shape as ConcavePolygonShape3D
    assert(ceiling_shape.get_faces().size() > layout.get_floor_cell_count() * 6) # Overhead formations have real collision.
    var builder := DungeonHeightFieldMeshBuilder.new()
    var a := Vector3(-2, 0, -2)
    var b := Vector3(2, 0, -2)
    var c := Vector3(2, 5, -2)
    var d := Vector3(-2, 5, -2)
    for u: float in [0.0, 0.5, 1.0]:
        for height: float in [0.0, 0.23, 0.58, 0.82, 1.0]:
            var point := builder._wall_point(a, b, c, d, u, height, Vector3.FORWARD)
            assert(point.z <= -2.0 + 0.0001) # Facets cannot enter the walkable corridor.
    print("PASS cave style: deterministic batched rock, vaulted headroom, supported lanterns, bounded lights, shared overhead collision and clear corridors")
