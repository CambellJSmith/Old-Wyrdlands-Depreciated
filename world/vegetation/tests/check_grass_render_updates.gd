extends SceneTree # Check production rendering state across stationary frames and world changes.

class TerrainFixture extends InfiniteTerrain: # Isolate grass synchronization from terrain streaming.
    func _ready() -> void: # Prepare the same terrain material consumed by grass.
        _mesh_builder = TerrainMeshBuilder.new(TerrainHeightSampler.new(), null, null) # Avoid unrelated path planning in this fixture.
    func _process(_delta: float) -> void: pass # Keep terrain generation outside the rendering-state check.

class CountedGrass extends DenseGroundCoverStreamer: # Count actual shared uniform publications.
    var player_publications: int = 0 # Record updates sent to every grass material.
    func _set_shared_parameter(parameter: StringName, value: Variant) -> void: # Observe the production material publication path.
        if parameter == &"player_world_position": player_publications += 1 # Count distance-uniform updates separately from map publication.
        super._set_shared_parameter(parameter, value) # Preserve all real material writes.

func _initialize() -> void: run.call_deferred() # Wait until fixture nodes can enter the tree.

func run() -> void: # Verify omitted work never leaves stale shader or visibility state.
    var terrain: TerrainFixture = TerrainFixture.new() # Provide authoritative world-coordinate conversions.
    root.add_child(terrain) # Initialize the shared terrain material.
    terrain.set_physics_process(false) # Avoid requiring a gameplay player.
    var player: Node3D = Node3D.new() # Supply a movable player reference.
    root.add_child(player) # Enable global transforms.
    var grass: CountedGrass = CountedGrass.new() # Exercise the production streamer and materials.
    root.add_child(grass) # Enable ordinary region ownership.
    grass.set_process(false) # Drive frame updates deterministically.
    grass._terrain = terrain # Connect the fixture terrain.
    grass._player = player # Connect the fixture player.
    grass._material = ShaderMaterial.new() # Prepare the shared shader template.
    grass._material.shader = DenseGroundCoverStreamer.GRASS_SHADER # Use the actual production shader.
    grass._terrain_image = Image.create_empty(27, 27, false, Image.FORMAT_RGF) # Supply production-format coverage.
    grass._terrain_image.fill(Color(0, 1, 0)) # Keep the fixture fully covered.
    grass._terrain_texture = ImageTexture.create_from_image(grass._terrain_image) # Exercise resource identity tracking.
    grass._material.set_shader_parameter("terrain_map", grass._terrain_texture) # Bind the coverage used by all regions.
    grass._create_clipmap() # Allocate the real permanent region resources.
    grass._apply_map_origin(Vector2.ZERO) # Publish an initial map location.
    grass._applied_mask_revision = 0 # Mark the fixture coverage as ready.
    grass._update_clipmap(false) # Perform the first required synchronization.
    var initial_publications: int = grass.player_publications # Retain the initialized uniform count.
    var initial_region_origin: Vector2 = grass._region_origins[0] # Track the current finest grid.
    var initial_buffer: PackedFloat32Array = grass._regions[0].multimesh.buffer # Keep a copy of permanent instance data.
    for frame: int in range(120): # Exercise repeated standing frames.
        grass._update_clipmap(false) # Run the same path used by normal frame processing.
    player.position.y += 1.0 # Exercise jumping without horizontal movement.
    grass._update_clipmap(false) # Keep horizontal distance uniforms unchanged.
    assert(grass.player_publications == initial_publications, "Stationary grass resent its player uniforms") # Verify real publications were eliminated.
    player.position.x += 0.25 # Move within the current finest grid cell.
    grass._update_clipmap(false) # Refresh smooth distance fades without snapping geometry.
    assert(grass.player_publications == initial_publications + 1) # Preserve continuous player tracking.
    assert(grass._region_origins[0] == initial_region_origin) # Avoid moving roots before a grid crossing.
    assert(grass._region_materials[0].get_shader_parameter("player_world_position") == Vector2(0.25, 0)) # Verify the actual shader uniform.
    player.position.x = -8.25 # Cross negative finest and coarse grid boundaries.
    grass._update_clipmap(false) # Update all affected levels.
    assert(grass._region_origins[0] != initial_region_origin) # Ensure cached grid state does not suppress real snaps.
    assert(grass._regions[0].multimesh.buffer == initial_buffer) # Preserve permanent instance buffers.
    var before_rebase: Vector3 = grass._regions[0].position # Retain the current local region position.
    var world_point: Vector2 = Vector2(player.position.x, player.position.z) # Retain absolute distance coordinates.
    var publication_count: int = grass.player_publications # Distinguish rebasing from actual player travel.
    terrain._world_origin_offset = Vector2(4096, -4096) # Simulate a floating-origin shift.
    player.position -= Vector3(4096, 0, -4096) # Keep the player's absolute position fixed.
    grass._update_clipmap(false) # Move local regions and terrain uniforms together.
    assert(grass.player_publications == publication_count) # Avoid treating a rebase as world travel.
    assert(grass._regions[0].position == before_rebase - Vector3(4096, 0, -4096)) # Preserve exact world-anchored roots.
    assert(terrain._mesh_builder._terrain_material.get_shader_parameter("grass_world_origin") == terrain._world_origin_offset) # Keep distant terrain detail anchored after rebasing.
    terrain._mesh_builder._terrain_material = ShaderMaterial.new() # Simulate a replacement terrain material.
    terrain._mesh_builder._terrain_material.shader = TerrainMeshBuilder.TERRAIN_SURFACE_SHADER # Use the actual terrain shading interface.
    grass._update_clipmap(false) # Initialize the replacement despite unchanged player coordinates.
    assert(terrain._mesh_builder._terrain_material.get_shader_parameter("grass_player_position") == world_point) # Restore player uniforms on replacement.
    assert(terrain._mesh_builder._terrain_material.get_shader_parameter("grass_map") == grass._terrain_texture) # Restore coverage on replacement.
    grass._apply_map_origin(Vector2(32, -32)) # Publish a completed map at a new absolute origin.
    grass._update_clipmap(false) # Update terrain detail without requiring player movement.
    assert(terrain._mesh_builder._terrain_material.get_shader_parameter("grass_map_origin") == grass._terrain_map_world_origin) # Preserve map publication while stationary.
    grass._terrain_texture = ImageTexture.create_from_image(grass._terrain_image) # Simulate replacement texture storage.
    grass._update_clipmap(false) # Bind the replacement terrain coverage resource.
    assert(terrain._mesh_builder._terrain_material.get_shader_parameter("grass_map") == grass._terrain_texture) # Verify resource identity invalidation.
    grass._applied_mask_revision = -1 # Simulate coverage becoming unavailable.
    grass._update_clipmap(false) # Synchronize visibility and terrain detail readiness.
    assert(grass.get_grass_statistics().regions == 0) # Hide every unprepared region.
    assert(terrain._mesh_builder._terrain_material.get_shader_parameter("grass_detail_enabled") == false) # Disable terrain grass detail with coverage.
    grass._applied_mask_revision = 1 # Publish usable coverage again.
    grass._update_clipmap(false) # Restore all permanent regions.
    assert(grass.get_grass_statistics().regions == DenseGroundCoverStreamer.REGION_COUNT) # Retain the original visible region count.
    assert(grass.set_grass_style("tufts") and grass.set_grass_style("blades")) # Keep comparison styles compatible with state caching.
    assert(grass._region_materials[0].get_shader_parameter("player_world_position") == world_point) # Preserve uniforms across shader changes.
    grass.free() # Release the fixture's rendering resources.
    player.free() # Release player transforms.
    terrain.free() # Release terrain resources.
    print("PASS grass state reuse, subcell movement, negative snaps, rebasing, material/texture replacement, map publication, readiness and style switches") # Report observed rendering-state parity.
    quit() # Finish the regression.
