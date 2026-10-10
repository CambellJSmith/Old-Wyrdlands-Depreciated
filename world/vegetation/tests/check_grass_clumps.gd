extends SceneTree # Verify grass geometry budgets, stable style switches and real distance culling.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve normal game dependencies before isolated vegetation checks.

func _initialize() -> void: # Wait for normal autoload initialization.
    run.call_deferred() # Exercise the real grass renderer in a controlled scene.

func run() -> void: # Check both shared styles against the actual streamed tile lifecycle.
    assert(GAME != null) # Require integrated game scripts to compile.
    var terrain: InfiniteTerrain = InfiniteTerrain.new() # Provide production coordinate conversion and terrain material ownership.
    root.add_child(terrain) # Initialize the ordinary terrain resources.
    terrain.set_process(false) # Keep procedural chunk streaming outside this regression.
    terrain.set_physics_process(false) # Keep origin shifts explicitly controlled.
    var player: Node3D = Node3D.new() # Supply a stable near-ground density reference.
    root.add_child(player) # Register the reference participant in the same world.
    var grass: DenseGroundCoverStreamer = DenseGroundCoverStreamer.new() # Use the production rolling grass system.
    root.add_child(grass) # Register the tile owner and scene lifetime.
    grass.set_process(false) # Drive initialization and LOD checks explicitly.
    grass._terrain = terrain # Bind controlled production coordinate conversion.
    grass._player = player # Bind the fixed density reference.
    grass._material = ShaderMaterial.new() # Compose the actual grass material.
    grass._material.shader = DenseGroundCoverStreamer.GRASS_SHADER # Use the opaque shader pipeline.
    grass._terrain_image = Image.create_empty(43, 43, false, Image.FORMAT_RGF) # Match the retained terrain-map contract.
    grass._terrain_image.fill(Color(0.0, 1.0, 0.0, 1.0)) # Supply dry fully covered flat terrain.
    grass._terrain_texture = ImageTexture.create_from_image(grass._terrain_image) # Supply the shader's authoritative texture.
    grass._material.set_shader_parameter("terrain_map", grass._terrain_texture) # Bind the same map used in actual streaming.
    grass._material.set_shader_parameter("carpet_size", DenseGroundCoverStreamer.CARPET_SIZE) # Match placement uniforms to the instance layout.
    grass._material.set_shader_parameter("patch_spacing", DenseGroundCoverStreamer.PATCH_SPACING) # Match the stable world lattice.
    grass._create_tiles() # Build real MultiMesh batches and shared geometry.
    grass._apply_carpet_origin(Vector2.ZERO) # Set the ordinary centered absolute placement.
    grass._reposition_tiles() # Align tile roots with the committed map.
    grass._update_tile_bounds(0.0, 0.0) # Resolve tight sampled height bounds.
    grass._applied_mask_revision = 0 # Mark the controlled map ready for terrain-detail blending.
    grass._update_density_lods() # Apply real submitted instance counts and distance culling.
    assert(grass._tiles.size() == 100) # Keep bounded tile ownership independent of world distance.
    var blades: Dictionary = grass.get_grass_statistics() # Capture actual opaque submitted geometry.
    assert(blades.tiles < 100 and blades.instances > 0) # Cull entire distant batches while retaining nearby grass.
    assert(grass._blade_meshes[0].surface_get_array_index_len(0) / 3 == 36) # Bound detailed opaque clump topology.
    assert(grass._blade_meshes[1].surface_get_array_index_len(0) < grass._blade_meshes[0].surface_get_array_index_len(0)) # Reduce actual middle-distance geometry.
    assert(grass._blade_meshes[2].surface_get_array_index_len(0) < grass._blade_meshes[1].surface_get_array_index_len(0)) # Reduce actual far-distance geometry.
    var tile: MultiMeshInstance3D = grass._tiles[44] # Retain an active interior tile for comparison and rebasing.
    var transform: Transform3D = tile.multimesh.get_instance_transform(0) # Snapshot original clump placement.
    var custom: Color = tile.multimesh.get_instance_custom_data(0) # Snapshot stable absolute map coordinates.
    assert(grass.set_grass_style("tufts")) # Switch through the public comparison API.
    var tufts: Dictionary = grass.get_grass_statistics() # Inspect actual cutout submitted geometry.
    assert(tufts.instances == blades.instances and tufts.tiles == blades.tiles) # Compare styles at identical placement and density.
    assert(tufts.triangles < blades.triangles) # Verify the tuft alternative genuinely submits fewer triangles.
    assert(tile.multimesh.get_instance_transform(0) == transform and tile.multimesh.get_instance_custom_data(0) == custom) # Preserve identical clump placement across style switches.
    assert(grass._material.get_shader_parameter("terrain_map") == grass._terrain_texture) # Preserve the committed terrain map through material pipeline changes.
    assert(not grass.set_grass_style("invalid")) # Reject unsupported styles without rebuilding grass.
    assert(grass.get_grass_statistics().style == "tufts") # Preserve the selected valid mode after rejection.
    var atlas: Image = grass._tuft_texture.get_image() # Inspect the actual shared silhouette data.
    var occupied: int = 0 # Count nonempty texture pixels.
    for y: int in range(atlas.get_height()): # Inspect all atlas rows.
        for x: int in range(atlas.get_width()): # Inspect all blade and empty-space pixels.
            if atlas.get_pixel(x, y).a > 0.0: # Count actual visible blade coverage.
                occupied += 1 # Retain the silhouette occupancy measure.
    assert(occupied > 0 and occupied < atlas.get_width() * atlas.get_height() and atlas.has_mipmaps()) # Require real cutout silhouettes with filtered distance sampling.
    var before: Vector3 = tile.position # Snapshot pre-rebase tile placement.
    terrain._world_origin_offset = Vector2(256.0, -256.0) # Simulate an ordinary floating-origin shift.
    grass._reposition_after_origin_change() # Apply the real origin-change path.
    assert(tile.position == before - Vector3(256.0, 0.0, -256.0)) # Translate grass with the world rather than changing absolute roots.
    assert(tile.multimesh.get_instance_custom_data(0) == custom) # Preserve retained instance metadata after rebasing.
    assert(grass._material.get_shader_parameter("grass_world_origin") == terrain._world_origin_offset) # Restore absolute shader roots from the new local instance transforms.
    assert(grass.set_grass_style("blades")) # Restore the conservative opaque default.
    grass.free() # Release the complete tiled renderer.
    player.free() # Release the controlled density reference.
    terrain.free() # Release terrain material and coordinate state.
    print("PASS tiled grass styles, geometry LOD, distance culling, cutout atlas, identical placement, material map retention and origin rebasing; blade triangles=", blades.triangles, " tuft triangles=", tufts.triangles) # Report actual submitted geometry without claiming GPU speed.
    quit() # Finish the bounded regression.
