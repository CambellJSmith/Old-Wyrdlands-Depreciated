extends Node3D
class_name DenseGroundCoverStreamer

const GRASS_SHADER: Shader = preload("res://world/vegetation/dense_ground_cover.gdshader")

const MAP_SIZE: float = 192.0
const HALF_MAP_SIZE: float = MAP_SIZE * 0.5
const PATCH_SPACING: float = 2.0
# Coarse cells are subsets of the same absolute 2 m lattice, so surviving
# clumps never slide at an LOD seam. Each level holds only the cells whose roots
# can fall inside its distance band (a disc, then two rings) and splits them into
# angular sectors, so frustum culling discards most of the field behind and
# beside the camera. Square grids spent ~45% of their vertices on cells that
# could never draw.
const LEVEL_STRIDES: Array[int] = [1, 2, 4]
const NEAR_BLEND_BAND: Vector2 = Vector2(12.0, 18.0) # Near blades hand over to middle blades.
const FAR_BLEND_BAND: Vector2 = Vector2(28.0, 38.0) # Middle blades hand over to far blades.
const FADE_BAND: Vector2 = Vector2(48.0, 60.0) # Far blades shrink away into terrain shading.
const LEVEL_BAND_STARTS: Array[float] = [-1.0, NEAR_BLEND_BAND.x, FAR_BLEND_BAND.x]
const LEVEL_BAND_ENDS: Array[float] = [NEAR_BLEND_BAND.y, FAR_BLEND_BAND.y, FADE_BAND.y]
const SECTOR_COUNT: int = 8
const REGION_COUNT: int = 24 # LEVEL_STRIDES.size() * SECTOR_COUNT
const ROOT_JITTER_REACH: float = PATCH_SPACING * 0.47 # Diagonal reach of the shader's root jitter.
const TERRAIN_VERTEX_SPACING: float = 8.0
const TERRAIN_MAP_BORDER_CELLS: int = 1
const TERRAIN_MAP_BORDER: float = TERRAIN_VERTEX_SPACING * float(TERRAIN_MAP_BORDER_CELLS)
const TERRAIN_MAP_RESOLUTION: int = 27
const RECENTER_STEP: float = 32.0
const REFRESH_INTERVAL: float = 0.12
# Per level: tufts per clump, blades per tuft, clump radius (m), blade width
# scale and the share of (tallest) blades that are curved. Coarser levels spread
# fewer, wider straight blades over their larger cells so the meadow keeps its
# apparent density with distance.
const LEVEL_TUFT_COUNTS: Array[int] = [14, 10, 7]
const LEVEL_BLADES_PER_TUFT: Array[int] = [4, 4, 3]
const LEVEL_CLUMP_RADII: Array[float] = [1.3, 2.5, 4.8]
const LEVEL_BLADE_WIDTHS: Array[float] = [1.0, 2.0, 3.2]
const LEVEL_CURVED_SHARES: Array[float] = [0.15, 0.0, 0.0]
const PATCH_SPREAD_RADIUS: float = 0.85
const ROOT_EMBED_DEPTH: float = 0.035
const WATER_SHORE_START: float = 3.0
const WATER_SHORE_FULL: float = 14.0
const GRASS_ALTITUDE_FADE_START: float = 1750.0
const GRASS_ALTITUDE_FADE_END: float = 3000.0
const SLOPE_FADE_START: float = 0.22
const SLOPE_FADE_END: float = 0.95

var _settlement_sampler: SettlementSampler
var _camp_sampler: CampSampler
var _terrain: InfiniteTerrain
var _player: Node3D
var _water_sampler: TerrainWaterLevelSampler
var _coverage_noise: FastNoiseLite
var _material: ShaderMaterial
var _terrain_image: Image
var _terrain_texture: ImageTexture
var _regions: Array[MultiMeshInstance3D] = []
var _lod_meshes: Array[ArrayMesh] = []
var _region_levels: Array[int] = []
var _region_materials: Array[ShaderMaterial] = [] # Per region; sectors of one level share their level's material.
var _level_materials: Array[ShaderMaterial] = [] # One material per level, so uniforms are published once per level.
var _region_offset_bounds: Array[Rect2] = [] # Static per-region root bounds, in metres from the level origin.
var _region_origins: Array[Vector2] = []
var _minimum_height: float = -600.0
var _maximum_height: float = 5800.0
var _map_world_centre: Vector2 = Vector2(INF, INF)
var _map_world_origin: Vector2 = Vector2.ZERO
var _terrain_map_world_origin: Vector2 = Vector2.ZERO
var _last_local_world_origin: Vector2 = Vector2(INF, INF)
var _last_clipmap_cell: Vector2 = Vector2(INF, INF) # Skip region work while every nested grid retains its origin.
var _last_player_position: Vector2 = Vector2(INF, INF) # Avoid resending unchanged grass distance uniforms.
var _last_ground_material: ShaderMaterial # Detect replacement terrain materials that need complete grass state.
var _last_ground_texture: ImageTexture # Bind a terrain map only when its resource changes.
var _last_ground_map_origin: Vector2 = Vector2(INF, INF) # Retain the map origin already sent to terrain shading.
var _last_ground_world_origin: Vector2 = Vector2(INF, INF) # Retain the floating origin already sent to terrain shading.
var _last_grass_ready: bool = false # Track whether committed grass coverage can be drawn.
var _render_state_initialized: bool = false # Force the first complete material and visibility synchronization.
var _refresh_elapsed: float = 0.0
var _clipmap_building = false
var _map_building = false
var _requested_centre = Vector2(INF,INF)
var _initialized: bool = false
var _mask_revision := 0
var _applied_mask_revision := -1
var _cached_map_origin: Vector2 = Vector2(INF, INF) # Identifies the committed world grid independently of scene rebasing.
var _cached_heights: PackedFloat32Array = PackedFloat32Array() # Retains terrain samples shared by consecutive carpet positions.
var _cached_water: PackedFloat32Array = PackedFloat32Array() # Retains matching water samples without repeating procedural queries.
var _dirty_mask_areas: Array[Rect2] = [] # Tracks road notifications that affect only part of the committed coverage map.

func _ready() -> void:
	var terrain_node: Node = get_node_or_null("../World/Terrain")
	var player_node: Node = get_node_or_null("../DynamicEntities/Player")
	if terrain_node is InfiniteTerrain:
		_terrain = terrain_node as InfiniteTerrain
		WorldPathNetwork.for_terrain(_terrain).chunk_routes_ready.connect(_on_paths_ready)
		_settlement_sampler = SettlementSampler.for_terrain(_terrain)
		_camp_sampler = CampSampler.for_terrain(_terrain)
	if player_node is Node3D:
		_player = player_node as Node3D

func _process(delta: float) -> void:
	# Timing scopes are inactive until a console recording begins.
	if not RuntimeProfiler.recording:
		_profile__process(delta)
		return
	var _profile_token = RuntimeProfiler.begin("grass.stream")
	_profile__process(delta)
	RuntimeProfiler.end(_profile_token)

func _profile__process(delta: float) -> void:
	if not _initialized:
		_try_initialize()
		return
	if _terrain == null or _player == null:
		return
	# Rebase and follow the player every frame, independently of map generation.
	_update_clipmap(false) # Synchronize only state changed by movement, rebasing or map publication.
	_refresh_elapsed += delta
	if _refresh_elapsed >= REFRESH_INTERVAL:
		_refresh_elapsed = 0.0
		_recenter_if_needed()

func _try_initialize() -> void:
	if _clipmap_building: return
	if _terrain == null or _player == null:
		return
	if _terrain.get_loaded_chunk_count() <= 0 or not _player.is_physics_processing():
		return
	_water_sampler = SeamlessTerrainWaterLevelSampler.new()
	_coverage_noise = _create_noise(1031, 0.0048, 2, 0.48)
	_terrain_image = Image.create_empty(TERRAIN_MAP_RESOLUTION, TERRAIN_MAP_RESOLUTION, false, Image.FORMAT_RGF)
	_terrain_texture = ImageTexture.create_from_image(_terrain_image)
	_material = ShaderMaterial.new()
	_material.shader = GRASS_SHADER
	_material.set_shader_parameter("terrain_map", _terrain_texture)
	_material.set_shader_parameter("patch_spacing", PATCH_SPACING)
	_material.set_shader_parameter("terrain_vertex_spacing", TERRAIN_VERTEX_SPACING)
	_material.set_shader_parameter("root_embed_depth", ROOT_EMBED_DEPTH)
	if GenerationScheduler.instance != null:
		_clipmap_building = true
		_initialize_clipmap_incremental(GenerationScheduler.instance)
		return
	_create_clipmap()
	_recenter_if_needed(true)
	_initialized = true

func _recenter_if_needed(force_refresh: bool = false) -> void:
	var player_world_position: Vector3 = _terrain.local_to_world_position(_player.global_position)
	var snapped_centre: Vector2 = Vector2(
		roundf(player_world_position.x / RECENTER_STEP) * RECENTER_STEP,
		roundf(player_world_position.z / RECENTER_STEP) * RECENTER_STEP
	)
	if not force_refresh and snapped_centre == _requested_centre and _applied_mask_revision == _mask_revision: return
	_requested_centre = snapped_centre
	if GenerationScheduler.instance != null:
		if not _map_building:
			_map_building = true
			_build_map_incremental(GenerationScheduler.instance)
		return
	_apply_map_origin(snapped_centre)
	_refresh_terrain_map()
	_applied_mask_revision = _mask_revision
	_update_clipmap()

func _apply_map_origin(centre: Vector2):
	_map_world_centre = centre
	_map_world_origin = centre-Vector2(HALF_MAP_SIZE,HALF_MAP_SIZE)
	_terrain_map_world_origin = _map_world_origin-Vector2(TERRAIN_MAP_BORDER,TERRAIN_MAP_BORDER)
	_set_shared_parameter("terrain_map_world_origin", _terrain_map_world_origin)

func _build_map_incremental(scheduler: GenerationScheduler):
	scheduler.active_owner = self
	scheduler.active_priority = 1
	while is_inside_tree():
		var centre = _requested_centre
		var revision := _mask_revision
		var origin = centre-Vector2(HALF_MAP_SIZE+TERRAIN_MAP_BORDER,HALF_MAP_SIZE+TERRAIN_MAP_BORDER)
		var result = await _generate_map_incremental(origin,scheduler)
		if result.is_empty():
			if centre != _requested_centre or revision != _mask_revision: continue # Restart cancelled work using the latest request.
			break # Stop when the owner or scheduler closes.
		if centre != _requested_centre or revision != _mask_revision: continue
		if not await scheduler.operation_checkpoint(self): break
		if centre != _requested_centre or revision != _mask_revision: continue # Recheck freshness after the final scheduler yield.
		_apply_map_origin(centre)
		_commit_map_samples(origin, result.heights, result.water) # Publish sample caches only with a complete current map.
		_terrain_image = result.image
		var upload_started: int = Time.get_ticks_usec()
		_terrain_texture.update(_terrain_image)
		scheduler.record_operation(upload_started)
		_applied_mask_revision = revision
		_update_region_bounds(result.minimum,result.maximum)
		_update_clipmap()
		break
	_map_building = false

func _on_paths_ready(cell: Vector2i):
	if not _requested_centre.is_finite(): return
	var map_area := Rect2(_requested_centre-Vector2.ONE*(HALF_MAP_SIZE+TERRAIN_MAP_BORDER),Vector2.ONE*(MAP_SIZE+TERRAIN_MAP_BORDER*2))
	var area := Rect2(Vector2(cell)*WorldPathNetwork.CHUNK_SIZE,Vector2.ONE*WorldPathNetwork.CHUNK_SIZE)
	if map_area.intersects(area.grow(32)):
		if not _dirty_mask_areas.has(area.grow(32)): _dirty_mask_areas.append(area.grow(32)) # Coalesce repeated road notifications for the same neighborhood.
		_mask_revision += 1 # Cancel any generation using an older road snapshot.

func _reposition_after_origin_change() -> void:
	var local_world_origin: Vector3 = _terrain.world_to_local_position(Vector3.ZERO)
	var signature: Vector2 = Vector2(local_world_origin.x, local_world_origin.z)
	if signature.is_equal_approx(_last_local_world_origin):
		return
	_position_regions()

func _position_regions() -> void:
	if _terrain == null or _player == null: return
	var world: Vector3 = _terrain.local_to_world_position(_player.global_position)
	var point: Vector2 = Vector2(world.x, world.z)
	var rebase: Vector2 = -_terrain._world_origin_offset
	var rebased: bool = rebase != _last_local_world_origin
	var clipmap_cell: Vector2 = (point / PATCH_SPACING).floor() # The finest grid also identifies every coarser snap.
	if clipmap_cell == _last_clipmap_cell and not rebased: return # Keep permanent regions untouched between grid crossings.
	_last_clipmap_cell = clipmap_cell # Record the grid used by this complete position update.
	for index: int in range(_regions.size()):
		var level: int = _region_levels[index]
		var stride: int = LEVEL_STRIDES[level]
		var cell_origin: Vector2 = (point / (PATCH_SPACING * stride)).floor() * stride # Every sector of a level shares the cell containing the player.
		if cell_origin == _region_origins[index] and not rebased: continue
		if cell_origin != _region_origins[index]:
			_region_origins[index] = cell_origin
			_region_materials[index].set_shader_parameter("region_cell_origin", cell_origin)
		var local_origin: Vector3 = _terrain.world_to_local_position(Vector3(cell_origin.x * PATCH_SPACING, 0.0, cell_origin.y * PATCH_SPACING))
		_regions[index].global_position = local_origin
	var local_world_origin: Vector3 = _terrain.world_to_local_position(Vector3.ZERO)
	_last_local_world_origin = Vector2(local_world_origin.x, local_world_origin.z)

# Cell offsets (in fine 2 m cells, multiples of the level stride) relative to the
# level's origin cell, grouped by sector. The player may stand anywhere inside the
# origin cell, so a cell is kept if any such position can place its jittered
# root inside the level's band.
static func level_sector_offsets(level: int) -> Array[PackedVector2Array]:
	var stride: int = LEVEL_STRIDES[level]
	var cell_size: float = PATCH_SPACING * float(stride)
	var outer: float = LEVEL_BAND_ENDS[level] + ROOT_JITTER_REACH
	var inner: float = LEVEL_BAND_STARTS[level] - ROOT_JITTER_REACH
	var reach: int = ceili(outer / cell_size) + 1
	var sectors: Array[PackedVector2Array] = []
	for _sector: int in range(SECTOR_COUNT):
		sectors.append(PackedVector2Array())
	for z: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var offset: Vector2 = Vector2(x, z) * float(stride)
			var root: Vector2 = (offset + Vector2(0.5, 0.5)) * PATCH_SPACING
			var nearest: Vector2 = root.clamp(Vector2.ZERO, Vector2.ONE * cell_size)
			var farthest: Vector2 = Vector2(0.0 if root.x > cell_size * 0.5 else cell_size, 0.0 if root.y > cell_size * 0.5 else cell_size)
			if root.distance_to(nearest) > outer or root.distance_to(farthest) < inner: continue
			var direction: Vector2 = root - Vector2.ONE * cell_size * 0.5
			var sector: int = posmod(floori((direction.angle() + PI) / TAU * SECTOR_COUNT), SECTOR_COUNT)
			sectors[sector].append(offset)
	# Draw nearest clumps first. The Compatibility renderer has no depth prepass,
	# so front-to-back order lets early depth testing reject hidden grass pixels.
	for sector: int in range(SECTOR_COUNT):
		var ordered: Array[Vector2] = []
		ordered.assign(Array(sectors[sector]))
		ordered.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
		sectors[sector] = PackedVector2Array(ordered)
	return sectors

static func _instance_buffer(offsets: PackedVector2Array) -> PackedFloat32Array:
	# Godot 4.x row-major 3x4 identity transforms followed by custom data holding
	# each instance's static cell offset. Uploaded once per permanent region.
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(offsets.size() * 16)
	for index: int in range(offsets.size()):
		buffer[index * 16] = 1.0
		buffer[index * 16 + 5] = 1.0
		buffer[index * 16 + 10] = 1.0
		buffer[index * 16 + 12] = offsets[index].x
		buffer[index * 16 + 13] = offsets[index].y
	return buffer

func _add_region(level: int, sector: int, offsets: PackedVector2Array) -> void:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _lod_meshes[level]
	multimesh.instance_count = offsets.size()
	multimesh.buffer = _instance_buffer(offsets)
	var region: MultiMeshInstance3D = MultiMeshInstance3D.new()
	region.name = "GrassClipmap_%d_%d" % [level, sector]
	region.multimesh = multimesh
	region.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ordinary material uniforms also work with Compatibility rendering.
	while _level_materials.size() <= level:
		var material: ShaderMaterial = _material.duplicate() as ShaderMaterial
		material.set_shader_parameter("region_stride", LEVEL_STRIDES[_level_materials.size()])
		material.set_shader_parameter("clipmap_level", _level_materials.size())
		material.set_shader_parameter("level_band", Vector2(LEVEL_BAND_STARTS[_level_materials.size()], LEVEL_BAND_ENDS[_level_materials.size()]))
		material.set_shader_parameter("near_blend_band", NEAR_BLEND_BAND)
		material.set_shader_parameter("far_blend_band", FAR_BLEND_BAND)
		material.set_shader_parameter("fade_band", FADE_BAND)
		# Opaque draws are grouped by material, not depth. Draw near grass first,
		# then coarser levels, all ahead of the terrain they cover.
		material.render_priority = LEVEL_STRIDES.size() - _level_materials.size()
		_level_materials.append(material)
	region.material_override = _level_materials[level]
	region.visible = false
	add_child(region)
	var bounds: Rect2 = Rect2()
	for index: int in range(offsets.size()):
		var cell: Rect2 = Rect2(offsets[index] * PATCH_SPACING, Vector2.ONE * PATCH_SPACING)
		bounds = cell if index == 0 else bounds.merge(cell)
	_regions.append(region)
	_region_levels.append(level)
	_region_materials.append(_level_materials[level])
	_region_origins.append(Vector2(INF, INF))
	_region_offset_bounds.append(bounds)
	_last_clipmap_cell = Vector2(INF, INF) # Position newly added regions even when the player has stayed still.
	_render_state_initialized = false # Publish current uniforms and visibility to newly added materials.

func _create_clipmap() -> void:
	_prepare_clump_meshes()
	for level: int in range(LEVEL_STRIDES.size()):
		var sectors: Array[PackedVector2Array] = level_sector_offsets(level)
		for sector: int in range(SECTOR_COUNT):
			_add_region(level, sector, sectors[sector])
	_update_region_bounds(_minimum_height, _maximum_height)

func _set_shared_parameter(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)
	for material: ShaderMaterial in _level_materials:
		material.set_shader_parameter(parameter, value)

func _update_clipmap(force_refresh: bool = true) -> void: # Preserve explicit refreshes while allowing the frame loop to skip unchanged state.
	if not RuntimeProfiler.recording: # Avoid profiler scopes outside a recording.
		_profile__update_clipmap(force_refresh) # Synchronize the requested rendering state.
		return # Finish the unprofiled update.
	var token: int = RuntimeProfiler.begin("grass.clipmap") # Attribute grass synchronization to the existing profiler scope.
	_profile__update_clipmap(force_refresh) # Synchronize the same state while recording.
	RuntimeProfiler.end(token) # Finish the measured update.

func _profile__update_clipmap(force_refresh: bool = true) -> void: # Publish only changed uniforms during normal frame processing.
	_position_regions() # Recycle region origins only when their grid or floating origin changes.
	var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Resolve authoritative world coordinates after a rebase.
	var point: Vector2 = Vector2(world.x, world.z) # Compare horizontal player movement independently of jumps.
	var player_changed: bool = force_refresh or not _render_state_initialized or point != _last_player_position # Keep distance fades current without redundant writes.
	if player_changed: # Update all grass materials only when their distance origin changes.
		_set_shared_parameter("player_world_position", point) # Preserve the same distance fades and clipmap transitions.
	var ground_material: ShaderMaterial = _terrain._mesh_builder._terrain_material # Resolve the currently active terrain material.
	var material_changed: bool = force_refresh or not _render_state_initialized or ground_material != _last_ground_material # Initialize replacement terrain materials completely.
	if material_changed or player_changed: # Keep distant terrain detail centered on the same player.
		ground_material.set_shader_parameter("grass_player_position", point) # Publish the authoritative player position.
	if material_changed or _terrain._world_origin_offset != _last_ground_world_origin: # Update absolute terrain coordinates after rebasing.
		ground_material.set_shader_parameter("grass_world_origin", _terrain._world_origin_offset) # Preserve world-anchored terrain detail.
	if material_changed or _terrain_map_world_origin != _last_ground_map_origin: # Move terrain coverage only when a complete map is published.
		ground_material.set_shader_parameter("grass_map_origin", _terrain_map_world_origin) # Match the committed grass map origin.
	if material_changed or _terrain_texture != _last_ground_texture: # Reuse in-place texture uploads without rebinding the resource.
		ground_material.set_shader_parameter("grass_map", _terrain_texture) # Bind the current coverage texture.
	var ready: bool = _applied_mask_revision >= 0 # Draw only committed coverage as before.
	if material_changed or ready != _last_grass_ready: # Synchronize readiness only at initialization or a state change.
		ground_material.set_shader_parameter("grass_detail_enabled", ready) # Match distant terrain detail to map readiness.
	if force_refresh or not _render_state_initialized or ready != _last_grass_ready: # Avoid resending unchanged visibility to every region.
		for region: MultiMeshInstance3D in _regions: # Update the permanent regions together.
			region.visible = ready # Preserve the existing visibility rule.
	_last_player_position = point # Retain the position sent to grass and terrain materials.
	_last_ground_material = ground_material # Detect subsequent terrain material replacement.
	_last_ground_world_origin = _terrain._world_origin_offset # Retain the committed floating origin.
	_last_ground_map_origin = _terrain_map_world_origin # Retain the committed coverage origin.
	_last_ground_texture = _terrain_texture # Retain the currently bound texture identity.
	_last_grass_ready = ready # Retain the synchronized visibility state.
	_render_state_initialized = true # Allow later frames to skip unchanged rendering state.

func _refresh_terrain_map() -> void:
	# Timing scopes are inactive until a console recording begins.
	if not RuntimeProfiler.recording:
		_profile__refresh_terrain_map()
		return
	var _profile_token = RuntimeProfiler.begin("grass.terrain_map")
	_profile__refresh_terrain_map()
	RuntimeProfiler.end(_profile_token)

func _profile__refresh_terrain_map() -> void:
	var image: Image = Image.create_empty(TERRAIN_MAP_RESOLUTION, TERRAIN_MAP_RESOLUTION, false, Image.FORMAT_RGF) # Stage synchronous updates without modifying reusable pixels.
	var sample_count: int = TERRAIN_MAP_RESOLUTION * TERRAIN_MAP_RESOLUTION
	var heights: PackedFloat32Array = PackedFloat32Array()
	var water_levels: PackedFloat32Array = PackedFloat32Array()
	heights.resize(sample_count)
	water_levels.resize(sample_count)
	var water_cache: Dictionary[Vector2i, float] = {}
	var minimum_height: float = INF
	var maximum_height: float = -INF

	for sample_z: int in range(TERRAIN_MAP_RESOLUTION):
		var world_z: float = _terrain_map_world_origin.y + float(sample_z) * TERRAIN_VERTEX_SPACING
		for sample_x: int in range(TERRAIN_MAP_RESOLUTION):
			var world_x: float = _terrain_map_world_origin.x + float(sample_x) * TERRAIN_VERTEX_SPACING
			var index: int = sample_z * TERRAIN_MAP_RESOLUTION + sample_x
			var position: Vector2 = Vector2(world_x, world_z)
			var cached_index: int = _cached_sample_index(position) # Locate overlap in the last committed world grid.
			var height: float = _cached_heights[cached_index] if cached_index >= 0 else _terrain.get_height_at(position) # Sample only newly exposed terrain.
			var water_level: float = _cached_water[cached_index] if cached_index >= 0 else _sample_water_level_cached(position, water_cache) # Reuse water from the same world position.
			heights[index] = height
			water_levels[index] = water_level
			minimum_height = minf(minimum_height, height)
			maximum_height = maxf(maximum_height, height)

	for sample_z: int in range(TERRAIN_MAP_RESOLUTION):
		var previous_z: int = maxi(sample_z - 1, 0)
		var next_z: int = mini(sample_z + 1, TERRAIN_MAP_RESOLUTION - 1)
		for sample_x: int in range(TERRAIN_MAP_RESOLUTION):
			var position: Vector2 = _terrain_map_world_origin + Vector2(sample_x, sample_z) * TERRAIN_VERTEX_SPACING # Identify this coverage sample in absolute space.
			var cached_index: int = _cached_sample_index(position) # Find the matching committed pixel.
			if _can_reuse_coverage(Vector2i(sample_x, sample_z), position, cached_index): # Preserve coverage only when its slope stencil and roads remain unchanged.
				image.set_pixel(sample_x, sample_z, _terrain_image.get_pixel(cached_index % TERRAIN_MAP_RESOLUTION, floori(float(cached_index) / TERRAIN_MAP_RESOLUTION))) # Copy unchanged coverage without biome or clearing queries.
				continue # Skip expensive unchanged coverage work.
			var previous_x: int = maxi(sample_x - 1, 0)
			var next_x: int = mini(sample_x + 1, TERRAIN_MAP_RESOLUTION - 1)
			var index: int = sample_z * TERRAIN_MAP_RESOLUTION + sample_x
			var left_height: float = heights[sample_z * TERRAIN_MAP_RESOLUTION + previous_x]
			var right_height: float = heights[sample_z * TERRAIN_MAP_RESOLUTION + next_x]
			var back_height: float = heights[previous_z * TERRAIN_MAP_RESOLUTION + sample_x]
			var forward_height: float = heights[next_z * TERRAIN_MAP_RESOLUTION + sample_x]
			var x_distance: float = maxf(float(next_x - previous_x) * TERRAIN_VERTEX_SPACING, TERRAIN_VERTEX_SPACING)
			var z_distance: float = maxf(float(next_z - previous_z) * TERRAIN_VERTEX_SPACING, TERRAIN_VERTEX_SPACING)
			var x_grade: float = absf(right_height - left_height) / x_distance
			var z_grade: float = absf(forward_height - back_height) / z_distance
			var terrain_grade: float = maxf(x_grade, z_grade)
			var slope_weight: float = 1.0 - smoothstep(SLOPE_FADE_START, SLOPE_FADE_END, terrain_grade)

			var height: float = heights[index]
			var water_clearance: float = height - water_levels[index]
			var shore_weight: float = smoothstep(WATER_SHORE_START, WATER_SHORE_FULL, water_clearance)
			var altitude_weight: float = 1.0 - smoothstep(GRASS_ALTITUDE_FADE_START, GRASS_ALTITUDE_FADE_END, height)
			var world_position: Vector2 = Vector2(
				_terrain_map_world_origin.x + float(sample_x) * TERRAIN_VERTEX_SPACING,
				_terrain_map_world_origin.y + float(sample_z) * TERRAIN_VERTEX_SPACING
			)
			var regional_density: float = lerpf(0.90, 1.0, _sample_noise(_coverage_noise, world_position))
			var path_suppression: float = TerrainPathSampler.get_grass_suppression(world_position,_terrain)
			var coverage: float = clampf(shore_weight * slope_weight * altitude_weight * regional_density * (1.0 - path_suppression), 0.0, 1.0)
			coverage *= BiomeProfile.vegetation_weight(world_position)
			if GraveyardSampler.for_terrain(_terrain).is_clearing(world_position, PATCH_SPREAD_RADIUS) or _camp_sampler.is_clearing(world_position) or _settlement_sampler.is_clearing(world_position,PATCH_SPREAD_RADIUS+TERRAIN_VERTEX_SPACING*.5) or WayshrineSampler.for_terrain(_terrain).is_clearing(world_position,PATCH_SPREAD_RADIUS):
				coverage = 0.0
			image.set_pixel(sample_x, sample_z, Color(height, coverage, 0.0, 1.0))

	_commit_map_samples(_terrain_map_world_origin, heights, water_levels) # Retain the completed synchronous terrain grid.
	_terrain_image = image # Publish the complete staged coverage map.
	_terrain_texture.update(_terrain_image)
	_update_region_bounds(minimum_height, maximum_height)

func _update_region_bounds(minimum_height: float, maximum_height: float) -> void:
	_minimum_height = minimum_height
	_maximum_height = maximum_height
	for index: int in range(_regions.size()):
		var level: int = _region_levels[index]
		# Includes jitter, this level's clump spread, maximum tall-grass growth,
		# wind and player bending. Heights cover the committed map, the only area
		# the shader can draw.
		var bounds: Rect2 = _region_offset_bounds[index].grow(3.0 + LEVEL_CLUMP_RADII[level])
		_regions[index].multimesh.custom_aabb = AABB(Vector3(bounds.position.x, minimum_height - 3.0, bounds.position.y), Vector3(bounds.size.x, maxf(maximum_height - minimum_height + 8.0, 16.0), bounds.size.y))

func _sample_water_level_cached(position: Vector2, cache: Dictionary[Vector2i, float]) -> float:
	var water_cell_size: float = TerrainConfiguration.CHUNK_SIZE / float(TerrainConfiguration.WATER_RESOLUTION - 1)
	var water_cell: Vector2i = Vector2i(floori(position.x / water_cell_size), floori(position.y / water_cell_size))
	if cache.has(water_cell):
		return cache[water_cell]
	var sample_x: float = (float(water_cell.x) + 0.5) * water_cell_size
	var sample_z: float = (float(water_cell.y) + 0.5) * water_cell_size
	var water_level: float = _water_sampler.sample_water_level(sample_x, sample_z)
	cache[water_cell] = water_level
	return water_level

func _create_patch_mesh(level: int = 0) -> ArrayMesh: # Build one level's shared clump geometry.
	return GrassClumpGeometry.blades(_material, LEVEL_TUFT_COUNTS[level], LEVEL_BLADES_PER_TUFT[level], LEVEL_CLUMP_RADII[level], LEVEL_BLADE_WIDTHS[level], LEVEL_CURVED_SHARES[level])

func _sample_noise(noise: FastNoiseLite, position: Vector2) -> float:
	return clampf((noise.get_noise_2d(position.x, position.y) + 1.0) * 0.5, 0.0, 1.0)

func _create_noise(seed_offset: int, frequency: float, octaves: int, gain: float) -> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = TerrainHeightSampler.WORLD_SEED + seed_offset
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = octaves
	noise.fractal_gain = gain
	noise.fractal_lacunarity = 2.0
	return noise

func _generate_map_incremental(origin: Vector2, scheduler: GenerationScheduler) -> Dictionary:
	var requested_centre: Vector2 = _requested_centre # Capture the request used by all yielded stages.
	var requested_revision: int = _mask_revision # Capture road state before preparing the map.
	var last_point = origin+Vector2.ONE*(TERRAIN_MAP_RESOLUTION-1)*TERRAIN_VERTEX_SPACING
	var shrine_first = Vector2i(floori(origin.x/WayshrineSampler.CELL_SIZE),floori(origin.y/WayshrineSampler.CELL_SIZE))
	var shrine_last = Vector2i(floori(last_point.x/WayshrineSampler.CELL_SIZE),floori(last_point.y/WayshrineSampler.CELL_SIZE))
	for z in range(shrine_first.y,shrine_last.y+1):
		for x in range(shrine_first.x,shrine_last.x+1):
			await WayshrineSampler.for_terrain(_terrain).sample_cell_incremental(Vector2i(x,z),scheduler)
			if requested_centre != _requested_centre or requested_revision != _mask_revision: return {} # Stop obsolete shrine preparation before terrain sampling.
	await GraveyardSampler.for_terrain(_terrain).prepare_area(Rect2(origin, last_point - origin), scheduler) # Budgets cemetery reservations before grass coverage sampling.
	if requested_centre != _requested_centre or requested_revision != _mask_revision: return {} # Discards obsolete coverage after reservation planning yields.
	var image = Image.create_empty(TERRAIN_MAP_RESOLUTION,TERRAIN_MAP_RESOLUTION,false,Image.FORMAT_RGF)
	var sample_count: int = TERRAIN_MAP_RESOLUTION * TERRAIN_MAP_RESOLUTION
	var heights: PackedFloat32Array = PackedFloat32Array()
	var water_levels: PackedFloat32Array = PackedFloat32Array()
	heights.resize(sample_count)
	water_levels.resize(sample_count)
	var water_cache: Dictionary[Vector2i, float] = {}
	var minimum_height: float = INF
	var maximum_height: float = -INF

	for sample_z: int in range(TERRAIN_MAP_RESOLUTION):
		if not await scheduler.checkpoint(self): return {} # Stop work for removed or paused owners.
		if requested_centre != _requested_centre or requested_revision != _mask_revision: return {} # Cancel obsolete work before another sample.
		var world_z: float = origin.y + float(sample_z) * TERRAIN_VERTEX_SPACING
		for sample_x: int in range(TERRAIN_MAP_RESOLUTION):
			var world_x: float = origin.x + float(sample_x) * TERRAIN_VERTEX_SPACING
			var index: int = sample_z * TERRAIN_MAP_RESOLUTION + sample_x
			var position: Vector2 = Vector2(world_x, world_z)
			var cached_index: int = _cached_sample_index(position) # Locate overlap in the last committed world grid.
			if cached_index < 0: # Only new procedural samples need per-sample admission; cached copies remain bounded by the row checkpoint.
				if not await scheduler.checkpoint(self): return {} # Preserve ownership before terrain or water sampling.
				if requested_centre != _requested_centre or requested_revision != _mask_revision: return {} # Cancel requests invalidated during the yield.
			var height: float = _cached_heights[cached_index] if cached_index >= 0 else _terrain.get_height_at(position) # Sample only newly exposed terrain.
			var water_level: float = _cached_water[cached_index] if cached_index >= 0 else _sample_water_level_cached(position, water_cache) # Reuse water from the same world position.
			heights[index] = height
			water_levels[index] = water_level
			minimum_height = minf(minimum_height, height)
			maximum_height = maxf(maximum_height, height)

	for sample_z: int in range(TERRAIN_MAP_RESOLUTION):
		if not await scheduler.checkpoint(self): return {} # Preserve scheduler ownership during sampling.
		if requested_centre != _requested_centre or requested_revision != _mask_revision: return {} # Abandon stale requests before further sampling.
		var previous_z: int = maxi(sample_z - 1, 0)
		var next_z: int = mini(sample_z + 1, TERRAIN_MAP_RESOLUTION - 1)
		for sample_x: int in range(TERRAIN_MAP_RESOLUTION):
			var position: Vector2 = origin + Vector2(sample_x, sample_z) * TERRAIN_VERTEX_SPACING # Identify this coverage sample in absolute space.
			var cached_index: int = _cached_sample_index(position) # Find the matching committed pixel.
			if _can_reuse_coverage(Vector2i(sample_x, sample_z), position, cached_index): # Preserve coverage only when its slope stencil and roads remain unchanged.
				image.set_pixel(sample_x, sample_z, _terrain_image.get_pixel(cached_index % TERRAIN_MAP_RESOLUTION, floori(float(cached_index) / TERRAIN_MAP_RESOLUTION))) # Copy unchanged coverage without biome or clearing queries.
				continue # Skip expensive unchanged coverage work.
			if not await scheduler.checkpoint(self): return {} # Admit only regenerated coverage; retained pixel copies remain bounded by the row checkpoint.
			if requested_centre != _requested_centre or requested_revision != _mask_revision: return {} # Preserve stale cancellation after a coverage yield.
			var previous_x: int = maxi(sample_x - 1, 0)
			var next_x: int = mini(sample_x + 1, TERRAIN_MAP_RESOLUTION - 1)
			var index: int = sample_z * TERRAIN_MAP_RESOLUTION + sample_x
			var left_height: float = heights[sample_z * TERRAIN_MAP_RESOLUTION + previous_x]
			var right_height: float = heights[sample_z * TERRAIN_MAP_RESOLUTION + next_x]
			var back_height: float = heights[previous_z * TERRAIN_MAP_RESOLUTION + sample_x]
			var forward_height: float = heights[next_z * TERRAIN_MAP_RESOLUTION + sample_x]
			var x_distance: float = maxf(float(next_x - previous_x) * TERRAIN_VERTEX_SPACING, TERRAIN_VERTEX_SPACING)
			var z_distance: float = maxf(float(next_z - previous_z) * TERRAIN_VERTEX_SPACING, TERRAIN_VERTEX_SPACING)
			var x_grade: float = absf(right_height - left_height) / x_distance
			var z_grade: float = absf(forward_height - back_height) / z_distance
			var terrain_grade: float = maxf(x_grade, z_grade)
			var slope_weight: float = 1.0 - smoothstep(SLOPE_FADE_START, SLOPE_FADE_END, terrain_grade)

			var height: float = heights[index]
			var water_clearance: float = height - water_levels[index]
			var shore_weight: float = smoothstep(WATER_SHORE_START, WATER_SHORE_FULL, water_clearance)
			var altitude_weight: float = 1.0 - smoothstep(GRASS_ALTITUDE_FADE_START, GRASS_ALTITUDE_FADE_END, height)
			var world_position: Vector2 = Vector2(
				origin.x + float(sample_x) * TERRAIN_VERTEX_SPACING,
				origin.y + float(sample_z) * TERRAIN_VERTEX_SPACING
			)
			var regional_density: float = lerpf(0.90, 1.0, _sample_noise(_coverage_noise, world_position))
			var path_suppression: float = TerrainPathSampler.get_grass_suppression(world_position,_terrain)
			var coverage: float = clampf(shore_weight * slope_weight * altitude_weight * regional_density * (1.0 - path_suppression), 0.0, 1.0)
			coverage *= BiomeProfile.vegetation_weight(world_position)
			if GraveyardSampler.for_terrain(_terrain).is_clearing(world_position, PATCH_SPREAD_RADIUS) or _camp_sampler.is_clearing(world_position) or _settlement_sampler.is_clearing(world_position,PATCH_SPREAD_RADIUS+TERRAIN_VERTEX_SPACING*.5) or WayshrineSampler.for_terrain(_terrain).is_clearing(world_position,PATCH_SPREAD_RADIUS):
				coverage = 0.0
			image.set_pixel(sample_x, sample_z, Color(height, coverage, 0.0, 1.0))

	return {"image":image,"minimum":minimum_height,"maximum":maximum_height,"heights":heights,"water":water_levels}

func _initialize_clipmap_incremental(scheduler: GenerationScheduler) -> void:
	scheduler.active_owner = self
	scheduler.active_priority = 1
	_prepare_clump_meshes()
	for level: int in range(LEVEL_STRIDES.size()):
		var sectors: Array[PackedVector2Array] = level_sector_offsets(level)
		for sector: int in range(SECTOR_COUNT):
			if not await scheduler.operation_checkpoint(self): return
			if not is_inside_tree(): return
			var started: int = Time.get_ticks_usec()
			_add_region(level, sector, sectors[sector])
			scheduler.record_operation(started)
	_update_region_bounds(_minimum_height, _maximum_height)
	_initialized = true
	_clipmap_building = false
	_recenter_if_needed(true)

func _cached_sample_index(position: Vector2) -> int: # Finds a committed sample at the same absolute world position.
	if _cached_heights.is_empty(): return -1 # Reject reuse before the first completed map.
	var coordinate: Vector2 = (position - _cached_map_origin) / TERRAIN_VERTEX_SPACING # Convert absolute position into committed grid space.
	var cell: Vector2i = Vector2i(coordinate.round()) # Resolve an aligned sample coordinate.
	if not coordinate.is_equal_approx(Vector2(cell)): return -1 # Reject unaligned origins rather than reusing neighboring samples.
	if cell.x < 0 or cell.y < 0 or cell.x >= TERRAIN_MAP_RESOLUTION or cell.y >= TERRAIN_MAP_RESOLUTION: return -1 # Restrict reuse to overlap.
	return cell.y * TERRAIN_MAP_RESOLUTION + cell.x # Return the packed committed index.

func _can_reuse_coverage(cell: Vector2i, position: Vector2, cached_index: int) -> bool: # Reuses coverage only when the complete derivative stencil still matches.
	if cached_index < 0: return false # Generate newly exposed coverage normally.
	var previous: Vector2i = Vector2i(cached_index % TERRAIN_MAP_RESOLUTION, floori(float(cached_index) / TERRAIN_MAP_RESOLUTION)) # Recover the committed coverage coordinate.
	if (cell.x == 0) != (previous.x == 0) or (cell.x == TERRAIN_MAP_RESOLUTION - 1) != (previous.x == TERRAIN_MAP_RESOLUTION - 1): return false # Refresh changed horizontal edge derivatives.
	if (cell.y == 0) != (previous.y == 0) or (cell.y == TERRAIN_MAP_RESOLUTION - 1) != (previous.y == TERRAIN_MAP_RESOLUTION - 1): return false # Refresh changed vertical edge derivatives.
	for area: Rect2 in _dirty_mask_areas: # Check coalesced road dirt against this absolute sample.
		if area.has_point(position): return false # Refresh only coverage affected by road publication.
	return true # Preserve the existing terrain and vegetation result.

func _commit_map_samples(origin: Vector2, heights: PackedFloat32Array, water: PackedFloat32Array) -> void: # Publishes complete sample state alongside its coverage image.
	_cached_map_origin = origin # Bind reused samples to their absolute world origin.
	_cached_heights = heights # Retain the completed terrain grid.
	_cached_water = water # Retain the matching water grid.
	_dirty_mask_areas.clear() # Consume notifications only after a complete current map is installed.

var _grass_style: String = "blades" # Start with opaque geometry until target-hardware comparison supports a different default.
var _blade_meshes: Array[ArrayMesh] = [] # Retain shared opaque geometry for instant style comparisons.
var _tuft_meshes: Array[ArrayMesh] = [] # Retain shared cutout geometry without regenerating terrain or transforms.
var _tuft_shader: Shader # Retain the separately compiled cutout shader variant.
var _tuft_texture: ImageTexture # Retain the shared silhouette texture across comparison switches.

func _prepare_clump_meshes() -> void:
	if _blade_meshes.is_empty():
		for level: int in range(LEVEL_STRIDES.size()):
			_blade_meshes.append(_create_patch_mesh(level))
	# The optional comparison atlas is not part of normal startup.
	if _grass_style == "tufts" and _tuft_meshes.is_empty():
		_tuft_meshes = [GrassClumpGeometry.tufts(_material, 3), GrassClumpGeometry.tufts(_material, 2), GrassClumpGeometry.tufts(_material, 1)]
		_tuft_shader = Shader.new()
		_tuft_shader.code = "#define TEXTURED_TUFTS\n" + GRASS_SHADER.code
		_tuft_texture = GrassTuftAtlas.create_texture()
	_lod_meshes = _tuft_meshes if _grass_style == "tufts" else _blade_meshes
	_material.shader = _tuft_shader if _grass_style == "tufts" else GRASS_SHADER
	for material: ShaderMaterial in _level_materials:
		material.shader = _material.shader
	_set_shared_parameter("grass_atlas", _tuft_texture)

func set_grass_style(style: String) -> bool: # Switch comparison styles while preserving terrain, masks and instance placement.
	if style not in ["blades", "tufts"]: # Accept only implemented grass alternatives.
		return false # Leave the existing style unchanged for invalid input.
	_grass_style = style # Retain the chosen mode before or after initialization.
	if _material != null and not _blade_meshes.is_empty(): # Switch only when shared geometry is ready.
		_prepare_clump_meshes() # Reuse cached material variants and geometry.
		for index: int in range(_regions.size()):
			_regions[index].multimesh.mesh = _lod_meshes[_region_levels[index]]
		_update_clipmap() # Update the selected style immediately.
	return true # Confirm the requested comparison mode.

func get_grass_statistics() -> Dictionary:
	# Submitted counts precede both frustum culling and shader rejection.
	var instances: int = 0
	var triangles: int = 0
	var regions: int = 0
	for region: MultiMeshInstance3D in _regions:
		if not region.visible: continue
		regions += 1
		var count: int = region.multimesh.instance_count
		instances += count
		triangles += count * ((region.multimesh.mesh as ArrayMesh).surface_get_array_index_len(0) / 3)
	return {"style": _grass_style, "regions": regions, "levels": LEVEL_STRIDES.size(), "instances": instances, "triangles": triangles}

static func tall_grass_growth(point: Vector2) -> float:
	return smoothstep(0.35, 0.75, sin(point.x * 0.07) * sin(point.y * 0.065))

func has_tall_grass_at(local_point: Vector3) -> bool:
	if not _initialized or _terrain_image == null or not visible: return false
	var world: Vector3 = _terrain.local_to_world_position(local_point)
	var point: Vector2 = Vector2(world.x, world.z)
	if tall_grass_growth(point) < 0.7: return false
	var uv: Vector2 = (point - _terrain_map_world_origin) / TERRAIN_VERTEX_SPACING
	var cell: Vector2i = Vector2i(uv.floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= _terrain_image.get_width() - 1 or cell.y >= _terrain_image.get_height() - 1: return false
	# Only grant cover where the committed visible coverage map actually contains dense grass.
	var coverage: float = minf(minf(_terrain_image.get_pixelv(cell).g, _terrain_image.get_pixelv(cell + Vector2i(1, 0)).g), minf(_terrain_image.get_pixelv(cell + Vector2i(0, 1)).g, _terrain_image.get_pixelv(cell + Vector2i(1, 1)).g))
	var ground: float = _terrain_image.get_pixelv(cell).r
	return coverage >= 0.55 and absf(world.y - ground) < 2.0
