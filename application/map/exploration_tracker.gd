extends Node # Record terrain visible from the player's actual exterior position.
class_name ExplorationTracker # Compose exploration with the active game rather than global state.

const INVALID_CHUNK: Vector2i = Vector2i(2147483647, 2147483647) # Force the first exterior update to build the broad visibility queue.
const REVEAL_CHUNKS_PER_FRAME: int = 4 # Bound procedural map sampling while revealing the full terrain render footprint.

var record: ExplorationRecord = ExplorationRecord.new() # Own persistent observations and independently supplied destinations.
var player_point: Vector2 = Vector2.ZERO # Retain the last valid exterior position for the map arrow.
var heading: float = 0.0 # Retain exterior player facing independently from temporary interior transforms.
var exterior_active: bool = false # Let the interface identify interior views without recording phantom terrain.
var _last_cell: Vector2i = Vector2i(2147483647, 2147483647) # Avoid resampling unchanged fine player footprints.
var _last_reveal_chunk: Vector2i = INVALID_CHUNK # Rebuild broad visibility only after the player crosses a terrain-streaming boundary.
var _reveal_queue: Array[Vector2i] = [] # Hold unseen terrain chunks in the same near-to-far square-ring order as rendering.
var _reveal_queue_index: int = 0 # Advance through the reveal queue without repeatedly shifting the array.
var _elapsed: float = 0.0 # Bound fine observation refresh and streamed landmark checks.
@onready var _terrain: InfiniteTerrain = $"../World/Terrain" # Resolve authoritative terrain and floating-origin conversion.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolve the actual player being tracked.

func _ready() -> void: # Restore exploration after game startup has read its save.
    _restore.call_deferred() # Wait for the parent ready callback to populate startup state.

func _restore() -> void: # Apply only saved exploration knowledge.
    var save: SaveSystem = get_node("../SaveSystem") # Read the composed persistence service.
    var data: Dictionary = save.startup.get("exploration", {}) # Read only the persisted exploration component.
    record.restore(data) # Leave legacy saves unexplored rather than guessing prior journeys.
    var position: Vector3 = data.get("last_position", Vector3.ZERO) # Retain exterior map coordinates when loading inside an isolated space.
    player_point = Vector2(position.x, position.z) # Restore the last real exterior footprint without marking it visited.
    heading = float(data.get("heading", 0.0)) # Restore exterior facing without using interior orientation.
    _last_reveal_chunk = INVALID_CHUNK # Re-evaluate current render-distance visibility after the restored player becomes active.
    _reveal_queue.clear() # Discard any stale runtime-only reveal work.
    _reveal_queue_index = 0 # Restart broad reveal scheduling from the current streamed terrain centre.

func _physics_process(delta: float) -> void: # Observe the rendered exterior neighbourhood plus the player's precise travelled footprint.
    var save: SaveSystem = get_node("../SaveSystem") # Read loading readiness before recording anything.
    var cities: CityTravel = get_node_or_null("../CityTravel") # Identify isolated city spaces.
    exterior_active = save.ready_to_save and _player.is_physics_processing() and (cities == null or cities.active == null) and get_node("../BuildingInteriors").get("_active_room") == null and get_node("../DungeonSystem").get("_active_dungeon") == null # Exclude startup, transitions and unrelated interior coordinates.
    if not exterior_active: return # Preserve the last exterior arrow without revealing interior coordinates.
    var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Use absolute coordinates across floating-origin rebases.
    player_point = Vector2(world.x, world.z) # Retain the observed world footprint.
    heading = _player.rotation.y # Match existing compass north and player facing.
    var terrain_chunk: Vector2i = Vector2i(floori(player_point.x / TerrainConfiguration.CHUNK_SIZE), floori(player_point.y / TerrainConfiguration.CHUNK_SIZE)) # Match the terrain streamer's authoritative chunk centre.
    if terrain_chunk != _last_reveal_chunk: # Detect movement into a new render-distance footprint.
        _last_reveal_chunk = terrain_chunk # Store the new visibility centre before scheduling broad samples.
        _rebuild_reveal_queue(terrain_chunk) # Reveal exactly the chunks selected by the terrain visual radius.
    _process_reveal_queue() # Spread broad terrain sampling across frames so a kilometre-scale reveal does not cause a single-frame spike.
    var cell: Vector2i = ExplorationRecord.cell_at(player_point) # Retain precise travelled detail independently from broad visibility.
    _elapsed += delta # Allow delayed road geometry and landmarks to update while standing still.
    if cell == _last_cell and _elapsed < 1.0: return # Avoid fine terrain queries for unchanged footprints on ordinary frames.
    _last_cell = cell # Remember the actual occupied footprint without joining movement endpoints.
    _elapsed = 0.0 # Restart bounded stationary refresh work.
    record.record_visit(player_point, _terrain_colour(player_point, true)) # Preserve high-resolution detail and already generated roads beneath the player.
    _discover_landmarks() # Discover only landmarks whose own precise footprints have been visited.

func _rebuild_reveal_queue(centre: Vector2i) -> void: # Mirror the terrain streamer's square-ring visual footprint using its shared radius constant.
    _reveal_queue.clear() # Discard obsolete work after crossing a streaming boundary.
    _reveal_queue_index = 0 # Restart deterministic near-to-far processing around the new centre.
    for ring: int in range(TerrainConfiguration.VISUAL_RADIUS + 1): # Match InfiniteTerrain's complete visible chunk rings exactly.
        for offset_z: int in range(-ring, ring + 1): # Visit each row crossing this square ring.
            for offset_x: int in range(-ring, ring + 1): # Visit each column crossing this square ring.
                if maxi(absi(offset_x), absi(offset_z)) != ring: continue # Skip coordinates inside the current ring perimeter.
                var chunk: Vector2i = centre + Vector2i(offset_x, offset_z) # Resolve the absolute terrain chunk selected by rendering.
                if not record.is_chunk_revealed(chunk): _reveal_queue.append(chunk) # Queue only geography that has never been fully exposed on the map.

func _process_reveal_queue() -> void: # Advance bounded broad-map work independently from fine player-footprint sampling.
    var processed: int = 0 # Count terrain chunks completed during this physics tick.
    while processed < REVEAL_CHUNKS_PER_FRAME and _reveal_queue_index < _reveal_queue.size(): # Respect the per-frame sampling budget.
        var chunk: Vector2i = _reveal_queue[_reveal_queue_index] # Read the next near-to-far visible terrain chunk.
        _reveal_queue_index += 1 # Advance without shifting the queue allocation.
        if record.is_chunk_revealed(chunk): continue # Skip a chunk completed by an earlier overlapping visibility pass.
        _reveal_chunk(chunk) # Sample and persist this visible terrain section.
        processed += 1 # Count only chunks that required actual completion work.
    if _reveal_queue_index >= _reveal_queue.size(): # Detect completion of the current render footprint.
        _reveal_queue.clear() # Release the finished queue allocation.
        _reveal_queue_index = 0 # Keep the idle state compact and deterministic.

func _reveal_chunk(chunk: Vector2i) -> void: # Sample one rendered terrain chunk into the coarse persistent map layer.
    var samples_per_axis: int = maxi(1, ceili(TerrainConfiguration.CHUNK_SIZE / ExplorationRecord.REVEAL_CELL_SIZE)) # Derive density from shared world and map dimensions rather than a duplicated chunk count.
    var sample_step: float = TerrainConfiguration.CHUNK_SIZE / float(samples_per_axis) # Cover the complete chunk uniformly even if dimensions later change.
    var origin: Vector2 = Vector2(chunk) * TerrainConfiguration.CHUNK_SIZE # Resolve the chunk's stable absolute world origin.
    for sample_z: int in range(samples_per_axis): # Visit each coarse map row inside the visible chunk.
        for sample_x: int in range(samples_per_axis): # Visit each coarse map column inside the visible chunk.
            var point: Vector2 = origin + Vector2((float(sample_x) + 0.5) * sample_step, (float(sample_z) + 0.5) * sample_step) # Sample cell centres to avoid boundary ownership ambiguity.
            if record.has_revealed(point): continue # Reuse overlapping or partially saved broad samples without another terrain query.
            record.record_reveal(point, _terrain_colour(point, false)) # Store terrain and biome appearance without forcing ungenerated road knowledge.
    record.mark_chunk_revealed(chunk) # Persist completion only after every coarse sample for this rendered chunk is available.

func _terrain_colour(point: Vector2, include_roads: bool) -> Color: # Derive a map pixel from authoritative ground, water and optional generated-road data.
    if _terrain.has_water_at(point): return Color(0.27, 0.48, 0.59) # Mark water wherever the rendered terrain query reports a clipped water surface.
    var height: float = _terrain.get_height_at(point) # Sample authoritative relief at the requested visible position.
    var colour: Color = Color(0.54, 0.60, 0.41).lerp(Color(0.77, 0.73, 0.66), clampf(height / 2200.0, 0.0, 1.0)) # Shade visible ground by elevation.
    var biome: Dictionary = BiomeProfile.region_at(point) # Read the region containing this visible terrain sample.
    if biome.kind == BiomeProfile.Kind.ICE_FLATS: colour = colour.lerp(Color(0.85, 0.89, 0.86), BiomeProfile.weight(point, biome)) # Identify visible icy ground.
    if biome.kind == BiomeProfile.Kind.VOLCANIC_ISLANDS: colour = colour.lerp(Color(0.36, 0.32, 0.30), BiomeProfile.weight(point, biome)) # Identify visible volcanic ground.
    if not include_roads: return colour # Broad render-distance visibility must not start or assume road generation outside existing precise observations.
    var network: WorldPathNetwork = WorldPathNetwork.for_terrain(_terrain) # Reuse completed world road plans without starting generation.
    var chunk: Vector2i = Vector2i(floori(point.x / TerrainConfiguration.CHUNK_SIZE), floori(point.y / TerrainConfiguration.CHUNK_SIZE)) # Restrict road inspection to the occupied chunk.
    for road: Dictionary in network.cached_routes_in_chunk(chunk): # Inspect only existing route geometry.
        if SettlementSampler._segment_distance(point, road.points[0], road.points[1]) <= float(road.core): return Color(0.72, 0.57, 0.35) # Colour only the precisely visited part of an actual road.
    return colour # Preserve the observed ground shade when no road occupies this footprint.

func snapshot() -> Dictionary: # Freeze map observations together with the last legitimate exterior arrow.
    var data: Dictionary = record.snapshot() # Detach mutable observations and destinations for saving.
    data["last_position"] = Vector3(player_point.x, 0.0, player_point.y) # Preserve exterior coordinates across saves made in interiors.
    data["heading"] = heading # Preserve exterior player facing independently from interior transforms.
    return data # Supply primitive compatible exploration state to the save service.

func add_marker(id: String, title: String, point: Vector2, kind: String = "hint") -> bool: # Allow dialogue, quests or events to supply destination icons without revealing terrain.
    return record.add_marker(id, title, point, kind) # Delegate marker storage without terrain sampling.

func _discover_landmarks() -> void: # Inspect streamed locations without procedurally searching for unknown landmarks.
    for shrine: Dictionary in WayshrineRegistry.activated.values(): # Read only explicitly activated wayshrines.
        var world: Vector3 = shrine.position # Use the actual activated landmark's stable absolute coordinate.
        record.add_marker("wayshrine:%s" % shrine.id, shrine.title, Vector2(world.x, world.z), "wayshrine") # Preserve activated destination knowledge without revealing additional geography.
    _discover_cells(get_node("../EnemyCamps"), "_cells", "camp") # Record precisely visited camp centres.
    _discover_cells(get_node("../World/Graveyards"), "_cells", "graveyard") # Records streamed cemeteries as persistent discovered POIs.
    _discover_cells(get_node("../World/Settlements"), "_towns", "town") # Record precisely visited settlement centres.
    _discover_cells(get_node("../World/Settlements"), "_homes", "home") # Record precisely visited homestead centres.
    var entrances: Node = get_node_or_null("../DynamicEntities/DungeonEntrances") # Read already streamed cave entrances.
    if entrances != null: # Avoid generating entrance content solely for mapping.
        for root: Node in entrances.get_children(): # Inspect existing paired entrance roots.
            for door: Node in root.get_children(): # Find actual cave door geometry.
                if door is DungeonDoor: # Restrict discovery to real entrance nodes.
                    var world: Vector3 = _terrain.local_to_world_position((door as Node3D).global_position) # Convert actual entrance coordinates through rebasing.
                    _discover("cave:%s" % Vector2(world.x, world.z), "Cave", Vector2(world.x, world.z), "cave") # Require a precise visit to the entrance's footprint.

func _discover_cells(owner: Node, property: String, kind: String) -> void: # Reuse streamed landmark definitions without a procedural regional search.
    var cells: Dictionary = owner.get(property) # Read the streamer's already existing collection.
    for key: Variant in cells: # Visit only currently streamed location roots.
        var root: Node3D = cells[key] as Node3D # Resolve actual streamed geometry.
        if not is_instance_valid(root) or not root.has_meta("world_position"): continue # Skip pending generation and roots without location metadata.
        var world: Vector3 = root.get_meta("world_position") # Read stable absolute landmark coordinates.
        var title: String = kind.capitalize() # Produce a readable default marker label.
        var marker_kind: String = kind # Preserve the marker's actual location type.
        if root.has_meta("definition"): # Inspect existing settlement definitions for authored city names.
            var definition: Dictionary = root.get_meta("definition") # Read immutable generated facts.
            if CityGeometry.is_city(definition): # Give actual cities their existing canonical names.
                title = CityGeometry.city_name(definition.seed) # Match dialogue and city entry labels.
                marker_kind = "city" # Select the city marker glyph.
        if kind == "graveyard": # Discovers a cemetery when the player actually enters its reserved footprint.
            title = String(root.get_meta("poi_title", "Graveyard")) # Preserves the special starting cemetery's POI name.
            if player_point.distance_to(Vector2(world.x, world.z)) < GraveyardLayout.CLEARING_RADIUS: record.add_marker("graveyard:%s" % key, title, Vector2(world.x, world.z), kind) # Persists graveyard discovery through the existing exploration save.
        _discover("%s:%s" % [kind, key], title, Vector2(world.x, world.z), marker_kind) # Require precise exploration of the landmark's footprint.

func _discover(id: String, title: String, point: Vector2, kind: String) -> void: # Separate landmark discovery from nearby terrain visibility.
    if record.has_visited(point): record.add_marker(id, title, point, kind) # Add only an icon after exact visitation without expanding the revealed area.
