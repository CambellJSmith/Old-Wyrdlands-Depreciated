extends Node # Record observations from the player's actual exterior position.
class_name ExplorationTracker # Compose exploration with the active game rather than global state.

var record: ExplorationRecord = ExplorationRecord.new() # Own persistent observations and independently supplied destinations.
var player_point: Vector2 = Vector2.ZERO # Retain the last valid exterior position for the map arrow.
var heading: float = 0.0 # Retain exterior player facing independently from temporary interior transforms.
var exterior_active: bool = false # Let the interface identify interior views without recording phantom terrain.
var _last_cell: Vector2i = Vector2i(2147483647, 2147483647) # Avoid resampling unchanged player footprints.
var _elapsed: float = 0.0 # Bound observation refresh and streamed landmark checks.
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

func _physics_process(delta: float) -> void: # Observe footprints without tracing teleport routes or scanning surrounding regions.
    var save: SaveSystem = get_node("../SaveSystem") # Read loading readiness before recording anything.
    var cities: CityTravel = get_node_or_null("../CityTravel") # Identify isolated city spaces.
    exterior_active = save.ready_to_save and _player.is_physics_processing() and (cities == null or cities.active == null) and get_node("../BuildingInteriors").get("_active_room") == null and get_node("../DungeonSystem").get("_active_dungeon") == null # Exclude startup, transitions and unrelated interior coordinates.
    if not exterior_active: return # Preserve the last exterior arrow without revealing interior footprints.
    var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Use absolute coordinates across floating-origin rebases.
    player_point = Vector2(world.x, world.z) # Retain the observed world footprint.
    heading = _player.rotation.y # Match existing compass north and player facing.
    var cell: Vector2i = ExplorationRecord.cell_at(player_point) # Select the occupied cell rather than a sight radius.
    _elapsed += delta # Allow delayed road geometry and landmarks to update while standing still.
    if cell == _last_cell and _elapsed < 1.0: return # Avoid terrain queries for unchanged footprints on ordinary frames.
    _last_cell = cell # Remember the actual occupied footprint without joining movement endpoints.
    _elapsed = 0.0 # Restart bounded stationary refresh work.
    record.record_visit(player_point, _terrain_colour(player_point)) # Query and record only the player's actual occupied position.
    _discover_landmarks() # Discover only landmarks whose own footprints have been visited.

func _terrain_colour(point: Vector2) -> Color: # Derive an observed map pixel from authoritative ground and water data.
    if _terrain.has_water_at(point): return Color(0.27, 0.48, 0.59) # Mark water only where the player actually travelled.
    var height: float = _terrain.get_height_at(point) # Sample local relief without probing surrounding terrain.
    var colour: Color = Color(0.54, 0.60, 0.41).lerp(Color(0.77, 0.73, 0.66), clampf(height / 2200.0, 0.0, 1.0)) # Shade visited ground by elevation.
    var biome: Dictionary = BiomeProfile.region_at(point) # Read the region containing this observed footprint.
    if biome.kind == BiomeProfile.Kind.ICE_FLATS: colour = colour.lerp(Color(0.85, 0.89, 0.86), BiomeProfile.weight(point, biome)) # Identify visited icy ground.
    if biome.kind == BiomeProfile.Kind.VOLCANIC_ISLANDS: colour = colour.lerp(Color(0.36, 0.32, 0.30), BiomeProfile.weight(point, biome)) # Identify visited volcanic ground.
    var network: WorldPathNetwork = WorldPathNetwork.for_terrain(_terrain) # Reuse completed world road plans without starting generation.
    var chunk: Vector2i = Vector2i(floori(point.x / TerrainConfiguration.CHUNK_SIZE), floori(point.y / TerrainConfiguration.CHUNK_SIZE)) # Restrict road inspection to the occupied chunk.
    for road: Dictionary in network.cached_routes_in_chunk(chunk): # Inspect only existing route geometry.
        if SettlementSampler._segment_distance(point, road.points[0], road.points[1]) <= float(road.core): return Color(0.72, 0.57, 0.35) # Colour only the visited part of an actual road.
    return colour # Preserve the observed ground shade when no road occupies this footprint.

func snapshot() -> Dictionary: # Freeze map observations together with the last legitimate exterior arrow.
    var data: Dictionary = record.snapshot() # Detach mutable observations and destinations for saving.
    data["last_position"] = Vector3(player_point.x, 0.0, player_point.y) # Preserve exterior coordinates across saves made in interiors.
    data["heading"] = heading # Preserve exterior player facing independently from interior transforms.
    return data # Supply primitive compatible exploration state to the save service.

func add_marker(id: String, title: String, point: Vector2, kind: String = "hint") -> bool: # Allow dialogue, quests or events to supply destination icons without revealing terrain.
    return record.add_marker(id, title, point, kind) # Delegate marker storage without terrain sampling.

func _discover_landmarks() -> void: # Inspect streamed locations without generating or revealing surrounding geography.
    for shrine: Dictionary in WayshrineRegistry.activated.values(): # Read only explicitly activated wayshrines.
        var world: Vector3 = shrine.position # Use the actual activated landmark's stable absolute coordinate.
        record.add_marker("wayshrine:%s" % shrine.id, shrine.title, Vector2(world.x, world.z), "wayshrine") # Preserve activated destination knowledge without revealing surrounding geography.
    _discover_cells(get_node("../EnemyCamps"), "_cells", "camp") # Record visited camp centres.
    _discover_cells(get_node("../World/Settlements"), "_towns", "town") # Record visited settlement centres.
    _discover_cells(get_node("../World/Settlements"), "_homes", "home") # Record visited homestead centres.
    var entrances: Node = get_node_or_null("../DynamicEntities/DungeonEntrances") # Read already streamed cave entrances.
    if entrances != null: # Avoid generating entrance content solely for mapping.
        for root: Node in entrances.get_children(): # Inspect existing paired entrance roots.
            for door: Node in root.get_children(): # Find actual cave door geometry.
                if door is DungeonDoor: # Restrict discovery to real entrance nodes.
                    var world: Vector3 = _terrain.local_to_world_position((door as Node3D).global_position) # Convert actual entrance coordinates through rebasing.
                    _discover("cave:%s" % Vector2(world.x, world.z), "Cave", Vector2(world.x, world.z), "cave") # Require a visit to the entrance's footprint.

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
        _discover("%s:%s" % [kind, key], title, Vector2(world.x, world.z), marker_kind) # Require exploration of the landmark's footprint.

func _discover(id: String, title: String, point: Vector2, kind: String) -> void: # Separate landmark discovery from nearby visibility.
    if record.has_visited(point): record.add_marker(id, title, point, kind) # Add only an icon without expanding the revealed cells.
