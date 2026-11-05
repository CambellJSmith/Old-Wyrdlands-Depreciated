extends SceneTree # Compare production shader pixels against a supplied pre-change shader.

class TerrainFixture extends InfiniteTerrain: # Supply coordinate conversion without world generation.
    func _ready() -> void: # Initialize only the terrain material used by grass.
        _mesh_builder = TerrainMeshBuilder.new(TerrainHeightSampler.new(), null, null) # Keep this rendered test independent of procedural loading.
    func _process(_delta: float) -> void: pass # Avoid unrelated terrain streaming.

var _grass: DenseGroundCoverStreamer # Own the actual production clipmap and geometry.
var _camera: Camera3D # Observe identical geometry under both shaders.
var _terrain: TerrainFixture # Supply floating-origin conversion.
var _player: Node3D # Control clipmap placement and distance transitions.
var _comparisons: int = 0 # Count completed visual comparisons.

func _initialize() -> void: run.call_deferred() # Begin after scene ownership is available.

func _capture(shader: Shader) -> Image: # Render a supplied shader on the unchanged production regions.
    for material: ShaderMaterial in _grass._region_materials: # Replace only shader code while retaining uniform values.
        material.shader = shader # Compare the same placement, mesh, coverage and wind inputs.
    for frame: int in range(3): # Allow shader changes to reach the renderer.
        await process_frame # Advance scene and render submission.
        await RenderingServer.frame_post_draw # Wait for completed viewport output.
    return root.get_texture().get_image() # Read the actual rendered image.

func _shader(code: String, style: String, time: float) -> Shader: # Freeze wind identically for an honest image comparison.
    var shader: Shader = Shader.new() # Compile a dedicated comparison variant.
    shader.code = ("#define TEXTURED_TUFTS\n" if style == "tufts" else "") + code.replace("TIME", str(time)) # Preserve production logic while removing elapsed-time differences.
    return shader # Return the comparable shader resource.

func _compare(reference: Image, candidate: Image, label: String, expect_grass: bool) -> void: # Detect both visual regressions and accidentally empty renders.
    var error: float = 0.0 # Accumulate actual colour differences across the full image.
    var occupied: int = 0 # Confirm visible reference geometry where expected.
    for y: int in range(reference.get_height()): # Compare every viewport row.
        for x: int in range(reference.get_width()): # Compare every pixel, including blade edges.
            var before: Color = reference.get_pixel(x, y) # Read the original shader output.
            var after: Color = candidate.get_pixel(x, y) # Read the optimized shader output.
            error += absf(before.r - after.r) + absf(before.g - after.g) + absf(before.b - after.b) # Measure full-image RGB error without masking differences.
            if before.r + before.g + before.b > 0.03: occupied += 1 # Count visible grass against the black background.
    assert(error < 1.0, "%s changed rendered grass: summed RGB error %f" % [label, error]) # Allow only subpixel floating-point rounding across the complete image.
    assert(occupied > 25 if expect_grass else occupied == 0, "%s did not exercise expected visibility" % label) # Reject empty comparisons that could conceal a broken shader.
    _comparisons += 1 # Record a validated case.
    print("GRASS_SHADER_PARITY ", label, " rgb_error=", error, " occupied=", occupied) # Report the measured image comparison.

func run() -> void: # Exercise terrain contact, wind, masking, transitions and floating origins.
    var reference_path: String = "" # Require an independently supplied historical shader.
    for argument: String in OS.get_cmdline_user_args(): # Read the explicit reference path.
        if argument.begins_with("--reference-shader="): reference_path = argument.trim_prefix("--reference-shader=") # Select the user-provided pre-change shader.
    if DisplayServer.get_name() == "headless" or not FileAccess.file_exists(reference_path): # Avoid false validation without a renderer or independent reference.
        push_error("Requires A Rendered Display And --reference-shader=<Previous Shader Path>") # Explain the required reproducible test setup.
        quit(1) # Fail explicitly when validation cannot run.
        return # Stop before constructing incomplete fixtures.
    var reference_code: String = FileAccess.get_file_as_string(reference_path) # Load the original shader unchanged.
    var candidate_code: String = DenseGroundCoverStreamer.GRASS_SHADER.code # Compare the actual optimized production shader.
    root.size = Vector2i(480, 320) # Keep rendered comparisons practical under software rendering.
    RenderingServer.set_default_clear_color(Color.BLACK) # Make missing geometry and silhouettes easy to detect.
    var environment: WorldEnvironment = WorldEnvironment.new() # Provide stable deterministic ambient lighting.
    environment.environment = Environment.new() # Own the comparison environment.
    environment.environment.background_mode = Environment.BG_COLOR # Keep the background independent of sky rendering.
    environment.environment.background_color = Color.BLACK # Isolate grass pixels.
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR # Use constant ambient illumination.
    environment.environment.ambient_light_color = Color.WHITE # Preserve visible grass colour differences.
    environment.environment.ambient_light_energy = 1.0 # Illuminate both blade faces consistently.
    root.add_child(environment) # Activate the fixture lighting.
    _terrain = TerrainFixture.new() # Provide production world-origin conversions.
    root.add_child(_terrain) # Initialize the terrain material.
    _terrain.set_physics_process(false) # Keep world rebasing under explicit test control.
    _player = Node3D.new() # Control the absolute grass center.
    root.add_child(_player) # Enable global transforms.
    _camera = Camera3D.new() # Render oblique views that show root contact and blade shapes.
    root.add_child(_camera) # Activate scene camera ownership.
    _camera.current = true # Select the comparison camera.
    _grass = DenseGroundCoverStreamer.new() # Use production clipmap composition.
    root.add_child(_grass) # Own permanent render regions normally.
    _grass.set_process(false) # Keep procedural map generation outside the shader comparison.
    _grass._terrain = _terrain # Bind the controlled terrain provider.
    _grass._player = _player # Bind the controlled detail center.
    _grass._material = ShaderMaterial.new() # Prepare production material configuration.
    _grass._material.shader = DenseGroundCoverStreamer.GRASS_SHADER # Begin with the normal shader interface.
    _grass._terrain_image = Image.create_empty(27, 27, false, Image.FORMAT_RGF) # Match production height and coverage precision.
    _grass._terrain_texture = ImageTexture.create_from_image(_grass._terrain_image) # Retain one map resource throughout the test.
    _grass._material.set_shader_parameter("terrain_map", _grass._terrain_texture) # Share the same map with all grass regions.
    _grass._create_clipmap() # Create the actual geometry and permanent buffers.
    _grass._applied_mask_revision = 0 # Enable committed coverage rendering.
    for style: String in ["blades", "tufts"]: # Preserve both supported material pipelines.
        _grass.set_grass_style(style) # Select the original production mesh for this style.
        for case_index: int in range(8): # Cover signed grids, slopes, transition ranges, rebasing, masks and travel.
            var point: Vector2 = Vector2(-34.25, 30.5) if case_index % 2 else Vector2(2.25, 1.5) # Exercise both positive and negative absolute cells.
            var rebase: Vector2 = Vector2(4096, -4096) if case_index == 5 else Vector2.ZERO # Exercise large local translations independently of world identity.
            _terrain._world_origin_offset = rebase # Apply the controlled floating origin.
            _player.position = Vector3(point.x - rebase.x, 0, point.y - rebase.y) # Preserve the requested absolute player position.
            _grass._apply_map_origin((point / 32.0).round() * 32.0) # Align the coverage texture exactly as production does.
            var minimum: float = INF # Calculate correct culling bounds for this terrain surface.
            var maximum: float = -INF # Retain the highest sampled terrain height.
            for z: int in range(27): # Fill every production-format map row.
                for x: int in range(27): # Fill each authoritative terrain vertex.
                    var position: Vector2 = _grass._terrain_map_world_origin + Vector2(x, z) * 8.0 # Match the exact rendered terrain lattice.
                    var relative: Vector2 = position - point # Center the controlled slope around the view.
                    var height: float = 0.0 if case_index == 0 else sin(relative.x * 0.09) * 2.0 + cos(relative.y * 0.06) * 1.0 # Exercise nonplanar triangles without changing geometry resolution.
                    var coverage: float = 1.0 if case_index < 4 else smoothstep(-16.0, 16.0, relative.x) # Exercise partial coverage and density thresholds.
                    if case_index == 6: coverage = 0.0 # Exercise fully cleared terrain.
                    _grass._terrain_image.set_pixel(x, z, Color(height, coverage, 0)) # Store the exact shared height and mask inputs.
                    minimum = minf(minimum, height) # Expand the lower culling bound.
                    maximum = maxf(maximum, height) # Expand the upper culling bound.
            _grass._terrain_texture.update(_grass._terrain_image) # Publish the complete controlled map once.
            _grass._update_region_bounds(minimum, maximum) # Keep all tested geometry inside correct bounds.
            _grass._update_clipmap() # Position the permanent regions and preserve production fade uniforms.
            var camera_distance: float = 32.0 if case_index == 2 else (54.0 if case_index == 3 else 10.0) # Inspect near geometry and both coarse detail levels.
            _camera.position = _player.position + Vector3(0, 6, camera_distance) # View terrain contact and wind obliquely.
            _camera.look_at(_player.position, Vector3.UP) # Keep comparison framing identical.
            if case_index == 7: # Test stale-map rejection after a teleport.
                _player.position.x += 1024 # Move the detail center beyond the committed coverage.
                _camera.position.x += 1024 # Follow the same destination.
                _grass._update_clipmap() # Recycle regions while deliberately retaining the old map.
            var frozen_time: float = 0.0 if case_index % 2 else 2.75 # Exercise different wind phases reproducibly.
            var before: Image = await _capture(_shader(reference_code, style, frozen_time)) # Render the unmodified reference on the production meshes.
            var after: Image = await _capture(_shader(candidate_code, style, frozen_time)) # Render the optimized code with identical inputs.
            _compare(before, after, "%s/%d" % [style, case_index], case_index < 6) # Enforce visual parity and expected visibility.
    _grass.free() # Release production rendering resources.
    _camera.free() # Release the fixture camera.
    _player.free() # Release the detail reference.
    _terrain.free() # Release the terrain material.
    environment.free() # Release fixture lighting.
    print("PASS ", _comparisons, " rendered grass shader comparisons against the supplied original") # Report completed visual regression coverage.
    quit() # Finish successful validation.
