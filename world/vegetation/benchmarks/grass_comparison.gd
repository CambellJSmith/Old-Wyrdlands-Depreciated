extends Node3D # Compare both production grass styles under identical rendered workloads.

class BenchmarkTerrain extends InfiniteTerrain: # Provide a dry controlled field without procedural world generation.
    func _ready() -> void: # Initialize only the terrain material and coordinate dependencies used by grass.
        _mesh_builder = TerrainMeshBuilder.new(TerrainHeightSampler.new(), StandardMaterial3D.new(), self) # Supply the normal terrain-detail material owner.
    func _process(_delta: float) -> void: # Keep the benchmark independent of terrain streaming.
        pass # Avoid introducing unrelated generation work into renderer timings.

const WARMUP_SECONDS: float = 3.0 # Exclude first-use shader compilation and transition frames from samples.
const SAMPLE_SECONDS: float = 5.0 # Retain a steady rendered sample window for each workload.
const STYLES: Array[String] = ["off", "blades", "tufts"] # Compare a ground baseline with both actual grass implementations.
const VIEWS: Array[String] = ["standing", "grazing", "moving"] # Include ordinary, overdraw-heavy and moving viewpoints.

@onready var _camera: Camera3D = $Camera # Use the scene-authored first-person field view.
@onready var _status: Label = $Interface/Margins/Status # Display benchmark progress through an authored native control.
var _terrain: BenchmarkTerrain # Provide controlled world-to-local conversion.
var _player: Node3D # Supply the moving detail reference used by the production grass renderer.
var _grass: DenseGroundCoverStreamer # Own the real rolling renderer and style geometry.
var _lod_elapsed: float = 0.0 # Match production detail refresh cadence during moving workloads.
var _phase: int = 0 # Track the current view and style combination.
var _elapsed: float = 0.0 # Resolve warmup and steady-state sample periods.
var _cpu: Array[float] = [] # Retain whole-viewport render CPU samples for the current workload.
var _gpu: Array[float] = [] # Retain GPU samples only when the renderer actually reports them.
var _results: Array[Dictionary] = [] # Retain independently labelled complete workload measurements.

func _ready() -> void: # Compose a deterministic grass-only performance comparison.
    if DisplayServer.get_name() == "headless": # Prevent dummy rendering from producing misleading timing results.
        print("Grass Comparison Requires A Rendered Display; No GPU Results Were Measured.") # Explain why headless execution cannot compare visual performance.
        get_tree().quit() # Finish rather than presenting a fake benchmark result.
        return # Avoid unnecessary renderer allocation without a display.
    _terrain = BenchmarkTerrain.new() # Create the controlled coordinate and material provider.
    add_child(_terrain) # Initialize its normal terrain material dependency.
    _terrain.set_physics_process(false) # Keep the world origin fixed throughout each comparison.
    _player = Node3D.new() # Create the detail reference without gameplay or collision overhead.
    add_child(_player) # Register its global transform in the same scene.
    _grass = DenseGroundCoverStreamer.new() # Use the actual production tile, shader and LOD implementation.
    add_child(_grass) # Register its normal render ownership.
    _grass.set_process(false) # Keep procedural generation outside the controlled rendered comparison.
    _grass._terrain = _terrain # Bind stable absolute coordinate conversion.
    _grass._player = _player # Bind the controlled detail reference.
    _grass._material = ShaderMaterial.new() # Compose the shared grass material.
    _grass._material.shader = DenseGroundCoverStreamer.GRASS_SHADER # Begin with the production opaque variant.
    _grass._terrain_image = Image.create_empty(43, 43, false, Image.FORMAT_RGF) # Match the retained production height-map dimensions.
    _grass._terrain_image.fill(Color(0.0, 1.0, 0.0, 1.0)) # Provide a fully covered dry flat field for repeatable stress testing.
    _grass._terrain_texture = ImageTexture.create_from_image(_grass._terrain_image) # Upload the controlled authoritative map once.
    _grass._material.set_shader_parameter("terrain_map", _grass._terrain_texture) # Share the same grounding and coverage data between styles.
    _grass._material.set_shader_parameter("carpet_size", DenseGroundCoverStreamer.CARPET_SIZE) # Match absolute map coordinates to instance placement.
    _grass._material.set_shader_parameter("patch_spacing", DenseGroundCoverStreamer.PATCH_SPACING) # Match shader hashing to the actual clump lattice.
    _grass._create_tiles() # Allocate the same real production tile layout once.
    _grass._apply_carpet_origin(Vector2.ZERO) # Place the full field around the camera reference.
    _grass._reposition_tiles() # Commit the actual tile transforms.
    _grass._update_tile_bounds(0.0, 0.0) # Supply tight flat-ground culling bounds.
    _grass._applied_mask_revision = 0 # Mark the complete controlled map ready.
    RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true) # Enable actual renderer timing samples.
    _start_phase() # Begin the baseline workload and warmup period.

func _start_phase() -> void: # Reset a workload without rebuilding placement or terrain maps.
    _elapsed = 0.0 # Restart camera motion and shader warmup for a comparable workload.
    _cpu.clear() # Release the preceding workload's timing samples.
    _gpu.clear() # Release the preceding workload's available GPU timings.
    var style: String = STYLES[_phase % STYLES.size()] # Resolve the current grass alternative.
    _grass.visible = style != "off" # Keep the baseline free of grass draw submissions.
    if style != "off": # Select a real shared rendering alternative.
        _grass.set_grass_style(style) # Reuse identical masks and instance transforms.
    _status.text = "Grass Comparison\n%s / %s\nWarming Up, Then Measuring. Results Print To The Terminal.\nWhole-Scene Timings; Compare Repeated Runs On Your Target GPU." % [VIEWS[_phase / STYLES.size()].capitalize(), style.capitalize()] # Explain the active rendered workload and measurement scope.

func _process(delta: float) -> void: # Run the same camera workload for each grass alternative.
    if _grass == null: # Handle the explicit headless exit before resources exist.
        return # Avoid sampling an absent rendered scene.
    _elapsed += delta # Advance the shared warmup and measurement clock.
    var view: String = VIEWS[_phase / STYLES.size()] # Resolve the current camera workload.
    _camera.position = Vector3(sin(_elapsed * 0.8) * 12.0 if view == "moving" else 0.0, 0.25 if view == "grazing" else 1.7, 0.0) # Exercise horizontal overdraw and normal first-person movement at matching positions.
    _camera.rotation.x = -0.015 if view == "grazing" else -0.1 # Retain repeatable camera angles across styles.
    _player.position = _camera.position # Keep the production detail reference aligned with the current viewpoint.
    _lod_elapsed += delta # Accumulate the production detail refresh interval.
    if _lod_elapsed >= 0.12: # Match the normal periodic LOD refresh instead of charging every frame.
        _lod_elapsed = 0.0 # Begin the next bounded refresh interval.
        _grass._update_density_lods() # Apply real distance-based geometry and instance reductions.
    if _elapsed >= WARMUP_SECONDS: # Exclude initial pipeline compilation and setup frames.
        var viewport: RID = get_viewport().get_viewport_rid() # Resolve the measured scene viewport.
        _cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport)) # Record the renderer's CPU contribution for this workload.
        var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(viewport) # Read actual GPU measurement when supported.
        if gpu > 0.0: # Reject unavailable or unsupported timing values.
            _gpu.append(gpu) # Retain only genuine measured GPU samples.
    if _elapsed < WARMUP_SECONDS + SAMPLE_SECONDS: # Keep collecting the current steady workload.
        return # Avoid switching before its sample period ends.
    var statistics: Dictionary = _grass.get_grass_statistics() # Capture actual submitted grass geometry for this workload.
    var result: Dictionary = {"view": view, "style": STYLES[_phase % STYLES.size()], "render_cpu_ms": _mean(_cpu), "render_gpu_ms": _mean(_gpu) if not _gpu.is_empty() else null, "samples": _cpu.size(), "grass": statistics if STYLES[_phase % STYLES.size()] != "off" else {"tiles": 0, "instances": 0, "triangles": 0}} # Keep timing scope, unsupported GPU values and geometry explicit.
    _results.append(result) # Retain the completed independently labelled comparison.
    print("GRASS_COMPARISON ", JSON.stringify(result)) # Emit reproducible structured measurements for external comparison.
    _phase += 1 # Advance to the next grass or camera workload.
    if _phase == STYLES.size() * VIEWS.size(): # Finish after every style has run through every view.
        print("Grass Comparison Complete; Repeat Runs Before Choosing A Default.") # Avoid treating a single run as definitive target-hardware evidence.
        get_tree().quit() # Close the standalone comparison after collecting all workloads.
        return # Avoid starting a nonexistent phase.
    _start_phase() # Warm up and measure the next identical workload.

func _mean(samples: Array[float]) -> float: # Summarize measured renderer timings without substituting FPS estimates.
    var total: float = 0.0 # Accumulate the supplied independent timing samples.
    for value: float in samples: # Visit only the current workload's retained samples.
        total += value # Accumulate actual measured render time.
    return total / float(samples.size()) if not samples.is_empty() else 0.0 # Report a bounded arithmetic mean for available measurements.
