extends Node3D
class_name VillagerPopulationStreamer

const LOAD_DISTANCE: float = 420.0
const UNLOAD_DISTANCE: float = 600.0
const MAX_NPCS: int = 72
const RESIDENT_LIMIT: int = 48
const TRAVELLER_LIMIT: int = 48
const TRAFFIC_INTERVAL: int = 180
@onready var _terrain: InfiniteTerrain = $"../Terrain"
@onready var _player: FirstPersonPlayer = $"../../DynamicEntities/Player"
@onready var _settlements: SettlementStreamer = $"../Settlements"
var _sampler: VillagerPopulationSampler
var _groups: Dictionary = {}
var _refreshing = false
var _local_refreshing = false
var _elapsed: float = 1.0

func _ready():
	_sampler = VillagerPopulationSampler.new(_terrain)
	_sampler.set_traffic_wave(int(Time.get_unix_time_from_system())/TRAFFIC_INTERVAL)
func _process(delta: float):
	# Timing scopes are inactive until a console recording begins.
	if not RuntimeProfiler.recording:
		_profile__process(delta)
		return
	var _profile_token = RuntimeProfiler.begin("npcs.population_stream")
	_profile__process(delta)
	RuntimeProfiler.end(_profile_token)

func _profile__process(delta: float):
	if _terrain.get_loaded_chunk_count() == 0 or not _player.is_physics_processing(): return
	_sampler.set_traffic_wave(int(Time.get_unix_time_from_system())/TRAFFIC_INTERVAL)
	var position_world = _terrain.local_to_world_position(_player.global_position)
	var point = Vector2(position_world.x,position_world.z)
	for key in _groups.keys():
		var group: Array = _groups.get(key,[]).filter(func(npc): return is_instance_valid(npc) and npc.is_inside_tree())
		if group.is_empty():
			_groups.erase(key)
			continue
		_groups[key] = group
		for npc: Villager in group:
			npc.set_active(point.distance_to(Vector2(npc.world_position.x,npc.world_position.z)) < LOAD_DISTANCE)
	_elapsed += delta
	if _elapsed > 1.0:
		_elapsed = 0
		if GenerationScheduler.instance == null: _refresh(point)
		else:
			if not _local_refreshing:
				_local_refreshing = true
				_run_local_refresh(point,GenerationScheduler.instance)
			if not _refreshing:
				_refreshing = true
				_run_refresh(point,GenerationScheduler.instance)

func _refresh(point: Vector2):
	for key in _groups.keys():
		_prune_group(key, point) # Release distant ordinary members while preserving only detached party members that still prevent deterministic duplication.
	for cell in _settlements._towns:
		var definition: Dictionary = _settlements._towns[cell].get_meta("definition")
		if point.distance_to(definition.position) < LOAD_DISTANCE:
			_spawn("town:%s"%cell,_sampler.town(definition),point)
	for cell in _settlements._homes:
		var definition = _sampler._settlements.sample_homestead(cell)
		if point.distance_to(definition.position) < LOAD_DISTANCE:
			_spawn("home:%s"%cell,_sampler.home(definition),point)
	var centre = Vector2i(floori(point.x/VillagerPopulationSampler.TRAVEL_CELL),floori(point.y/VillagerPopulationSampler.TRAVEL_CELL))
	for z in range(-2,3):
		for x in range(-2,3):
			var cell = centre+Vector2i(x,z)
			var definitions = _sampler.travellers(cell)
			if not definitions.is_empty(): _spawn("trail:%s"%cell,definitions,point)

func _prune_group(key: Variant, point: Vector2) -> void: # Preserve detached companions without pinning their entire original population group in memory.
	var group: Array = _groups.get(key,[]).filter(func(npc): return is_instance_valid(npc) and npc.is_inside_tree()) # Drop already released actor references first.
	if group.is_empty(): # Remove empty deterministic groups immediately.
		_groups.erase(key) # Let future nearby sampling recreate the population normally.
		return # Avoid scanning an empty group.
	var companions: Array[Villager] = [] # Retain only recruited members when their original ordinary group is no longer nearby.
	var ordinary_nearby: bool = false # Preserve original whole-group streaming semantics among non-party NPCs.
	for npc: Villager in group: # Inspect the filtered live group once.
		if npc.is_adventuring_with_player(): # Detached companions must remain registered to prevent duplicate deterministic spawning.
			companions.append(npc) # Keep the lightweight live reference independently from ordinary population distance.
		elif point.distance_to(Vector2(npc.world_position.x,npc.world_position.z)) < UNLOAD_DISTANCE: # Any nearby ordinary member keeps the ordinary formation resident.
			ordinary_nearby = true # Match the streamer's previous group-cohesion behavior.
	if ordinary_nearby: # Keep every live ordinary member while any ordinary group member remains nearby.
		_groups[key] = group # Preserve formation and route relationships exactly as before recruitment support.
		return # No actor disposal is required.
	for npc: Villager in group: # Release only ordinary members when their source group is genuinely distant.
		if npc.is_adventuring_with_player(): # Never free the detached active party member.
			continue # Its reference remains in the compact companions array.
		if npc.get_parent() == self: # Remove only actors still owned by this streamer.
			remove_child(npc) # Preserve the previous explicit detach behavior before deferred release.
		npc.queue_free() # Release distant ordinary population state.
	if companions.is_empty(): # Remove the deterministic group when no active companion needs duplicate suppression.
		_groups.erase(key) # Allow future sampling to recreate the group on return.
	else: # Keep only the minimal active party references.
		_groups[key] = companions # Avoid retaining unrelated distant NPCs for the lifetime of a companion.

func _villager_children() -> Array[Villager]:
	var villagers: Array[Villager] = []
	for child in get_children():
		if child is Villager: villagers.append(child as Villager)
	for group: Array in _groups.values(): # Include recruited actors reparented under DynamicEntities so their deterministic definition is never duplicated.
		for npc in group:
			if is_instance_valid(npc) and npc is Villager and not villagers.has(npc): villagers.append(npc as Villager)
	for npc: Node in get_tree().get_nodes_in_group("bounty_return_giver"): # Include recovered original issuers in ordinary population identity and budget checks.
		if npc is Villager and not npc.is_queued_for_deletion() and not villagers.has(npc): villagers.append(npc as Villager) # Keep deterministic streaming from duplicating the same bounty source.
	return villagers

func _spawn(key: String, definitions: Array[Dictionary], point: Vector2):
	if definitions.is_empty(): return
	var group: Array[Villager] = []
	group.assign(_groups.get(key,[]).filter(func(npc): return is_instance_valid(npc) and npc.is_inside_tree()))
	for definition in definitions:
		var villagers: Array[Villager] = _villager_children()
		var exists := false
		for existing in villagers:
			if existing.get_meta("spawn_seed",0) == definition.seed: exists = true; break
		if exists: continue
		if villagers.size() >= MAX_NPCS: break
		var role_count := 0
		for existing in villagers:
			if (existing.role=="traveller") == (definition.role=="traveller"): role_count+=1
		if role_count >= (TRAVELLER_LIMIT if definition.role=="traveller" else RESIDENT_LIMIT): continue
		var start: Vector2 = definition.route[definition.start%definition.route.size()]
		var record: Dictionary = LootSession.records.get("npc:%s:%d:%d"%[definition.role,definition.model,definition.seed],{})
		var saved: Dictionary = record.get("journey",{})
		if saved.get("key","") == definition.get("journey",{}).get("key","missing") and saved.get("position") is Vector3:
			start = Vector2(saved.position.x,saved.position.z)
		if point.distance_to(start) > LOAD_DISTANCE: continue
		if _player.is_physics_processing():
			var current := _terrain.local_to_world_position(_player.global_position)
			if Vector2(current.x,current.z).distance_to(start)>LOAD_DISTANCE: continue
		var npc = Villager.new()
		npc.name = "Knight_%d"%definition.seed if definition.model == 9 else "Wizard_%d"%definition.seed if definition.model == 7 else ["Pilgrim","Weaver","Orc"][definition.model]+"_%d"%definition.seed
		npc.set_meta("spawn_seed",definition.seed)
		npc.set_meta("leader_seed",definition.get("leader_seed",definition.seed))
		npc.configure(_terrain,definition)
		add_child(npc)
		group.append(npc)
	group.assign(group.filter(func(npc): return is_instance_valid(npc) and npc.is_inside_tree()))
	if not group.is_empty():
		_groups[key] = group
		_link_party(group)

func perform_nearby(action: String) -> bool:
	var closest: Villager
	var distance: float = 20.0
	for child: Villager in _villager_children():
		var candidate: float = child.global_position.distance_to(_player.global_position)
		if candidate < distance: closest = child; distance = candidate
	return closest != null and closest.perform_action(action)

func _spawn_incremental(key: String, definitions: Array[Dictionary], point: Vector2, scheduler: GenerationScheduler):
	if definitions.is_empty(): return
	var group: Array[Villager] = []
	group.assign(_groups.get(key,[]).filter(func(npc): return is_instance_valid(npc) and npc.is_inside_tree()))
	for definition in definitions:
		if not await scheduler.checkpoint(): return
		var villagers: Array[Villager] = _villager_children()
		var exists := false
		for existing in villagers:
			if existing.get_meta("spawn_seed",0) == definition.seed: exists = true; break
		if exists: continue
		if villagers.size() >= MAX_NPCS: break
		var role_count := 0
		for existing in villagers:
			if (existing.role=="traveller") == (definition.role=="traveller"): role_count+=1
		if role_count >= (TRAVELLER_LIMIT if definition.role=="traveller" else RESIDENT_LIMIT): continue
		var start: Vector2 = definition.route[definition.start%definition.route.size()]
		var record: Dictionary = LootSession.records.get("npc:%s:%d:%d"%[definition.role,definition.model,definition.seed],{})
		var saved: Dictionary = record.get("journey",{})
		if saved.get("key","") == definition.get("journey",{}).get("key","missing") and saved.get("position") is Vector3:
			start = Vector2(saved.position.x,saved.position.z)
		if point.distance_to(start) > LOAD_DISTANCE: continue
		if _player.is_physics_processing():
			var current := _terrain.local_to_world_position(_player.global_position)
			if Vector2(current.x,current.z).distance_to(start)>LOAD_DISTANCE: continue
		var npc = Villager.new()
		npc.name = "Knight_%d"%definition.seed if definition.model == 9 else "Wizard_%d"%definition.seed if definition.model == 7 else ["Pilgrim","Weaver","Orc"][definition.model]+"_%d"%definition.seed
		npc.set_meta("spawn_seed",definition.seed)
		npc.set_meta("leader_seed",definition.get("leader_seed",definition.seed))
		npc.configure(_terrain,definition)
		add_child(npc)
		group.append(npc)
	group.assign(group.filter(func(npc): return is_instance_valid(npc) and npc.is_inside_tree()))
	if not group.is_empty():
		_groups[key] = group
		_link_party(group)

func _refresh_local_incremental(point: Vector2, scheduler: GenerationScheduler):
	for key in _groups.keys():
		if not await scheduler.checkpoint(): return
		_prune_group(key, point) # Apply the same compact companion retention during scheduled local refreshes.
	for cell in _settlements._towns.keys():
		if not await scheduler.checkpoint(): return
		var town = _settlements._towns.get(cell)
		if not is_instance_valid(town): continue
		var definition: Dictionary = town.get_meta("definition")
		if point.distance_to(definition.position) < LOAD_DISTANCE:
			await _spawn_incremental("town:%s"%cell,await _sampler.town_incremental(definition,scheduler),point,scheduler)
	for cell in _settlements._homes.keys():
		if not await scheduler.checkpoint(): return
		if not is_instance_valid(_settlements._homes.get(cell)): continue
		var definition = _sampler._settlements.sample_homestead(cell)
		if definition.is_empty(): continue
		if point.distance_to(definition.position) < LOAD_DISTANCE:
			await _spawn_incremental("home:%s"%cell,await _sampler.home_incremental(definition,scheduler),point,scheduler)

func _refresh_incremental(point: Vector2, scheduler: GenerationScheduler):
	var centre = Vector2i(floori(point.x/VillagerPopulationSampler.TRAVEL_CELL),floori(point.y/VillagerPopulationSampler.TRAVEL_CELL))
	for z in range(-2,3):
		if not await scheduler.checkpoint(): return
		for x in range(-2,3):
			if not await scheduler.checkpoint(): return
			var cell = centre+Vector2i(x,z)
			var definitions = await _sampler.travellers_incremental(cell,scheduler)
			if not definitions.is_empty(): await _spawn_incremental("trail:%s"%cell,definitions,point,scheduler)

func _run_local_refresh(point: Vector2, scheduler: GenerationScheduler):
	scheduler.active_owner = self
	scheduler.active_priority = 1
	await _refresh_local_incremental(point,scheduler)
	_local_refreshing = false

func _run_refresh(point: Vector2, scheduler: GenerationScheduler):
	scheduler.active_owner = self
	scheduler.active_priority = 3
	await _refresh_incremental(point,scheduler)
	_refreshing = false

func _link_party(group: Array[Villager]) -> void:
	var leaders: Dictionary = {}
	for npc in group:
		if not npc.is_adventuring_with_player(): leaders[npc.get_meta("spawn_seed")] = npc # Detached companions cannot remain formation leaders for ordinary NPCs left at their original route.
	for npc in group:
		var leader = leaders.get(npc.get_meta("leader_seed"))
		if is_instance_valid(leader) and leader != npc and not npc.is_adventuring_with_player(): npc.follow_leader = weakref(leader) # Never restore generated formation leadership over a recruited player's party follower.

func prepare_household(exterior: Node3D, key: String) -> void: # Admit an existing deterministic household before outdoor population callbacks are suspended.
	for node: Node in get_tree().get_nodes_in_group("npc"): # Avoid re-sampling a household already present in the live population.
		if node is Villager and node.home_routine != null and String(node.home_routine.home.key) == key: return # Preserve the same resident rather than admitting a duplicate.
	var source: Dictionary = {} # Retain the household's existing sampler definition.
	var group: String = "" # Retain original population streaming ownership.
	var definitions: Array[Dictionary] = [] # Retain only this household's existing deterministic inhabitants.
	var parent: Node = exterior.get_parent() # Resolve ordinary town ownership when present.
	if parent != null and parent.has_meta("definition"): # Locate the ordinary settlement containing this exterior.
		source = parent.get_meta("definition") # Reuse the actual accepted settlement definition.
		var cell: Vector2i = Vector2i(floori(source.position.x / SettlementSampler.TOWN_CELL_SIZE), floori(source.position.y / SettlementSampler.TOWN_CELL_SIZE)) # Match the streamer's deterministic town key.
		group = "town:%s" % cell # Preserve existing whole-population duplicate suppression.
		definitions = _sampler.town(source) # Reuse the same authored resident identities and home assignments.
	elif exterior.has_meta("world_position"): # Resolve an isolated homestead's deterministic sampler cell.
		var point: Vector3 = exterior.get_meta("world_position") # Read its retained absolute placement.
		var cell: Vector2i = Vector2i(floori(point.x / SettlementSampler.HOMESTEAD_CELL_SIZE), floori(point.z / SettlementSampler.HOMESTEAD_CELL_SIZE)) # Match the actual homestead streaming cell.
		source = _sampler._settlements.sample_homestead(cell) # Reuse the accepted isolated-house definition.
		if source.is_empty(): return # Leave rejected or preview-only buildings uninhabited.
		group = "home:%s" % cell # Preserve original household population ownership.
		definitions = _sampler.home(source) # Reuse the existing deterministic homesteader identity.
	var selected: Array[Dictionary] = [] # Admit only owners of the house being entered.
	for definition: Dictionary in definitions: # Inspect the bounded existing population descriptors.
		if String(definition.get("home", {}).get("key", "")) == key: selected.append(definition) # Keep visitors and unrelated residents outside this household.
	if selected.is_empty(): return # Keep empty or unsupported households unchanged.
	var point: Vector3 = _terrain.local_to_world_position(_player.global_position) # Resolve the player's exterior position before interior teleportation.
	_spawn(group, selected, Vector2(point.x, point.z)) # Admit through the normal cap, identity and persistence checks.
