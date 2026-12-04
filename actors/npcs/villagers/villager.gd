extends CharacterBody3D
class_name Villager

const MODEL_PATHS = ["res://actors/npcs/villagers/models/humble_pilgrim.glb","res://actors/npcs/villagers/models/village_weaver.glb","res://actors/npcs/villagers/models/orc.glb","res://actors/npcs/villagers/models/demon.glb","res://actors/npcs/villagers/models/ghost.glb","res://actors/npcs/villagers/models/zombie.glb","res://actors/npcs/villagers/models/fish_man.glb","res://actors/npcs/villagers/models/wizard.glb","res://actors/npcs/villagers/models/werewolf.glb","res://actors/npcs/villagers/models/knight.glb","res://actors/npcs/villagers/models/vampire.glb","res://actors/npcs/villagers/models/king.glb","res://actors/npcs/villagers/models/shadow_person.glb"]
const LIBRARY_PATHS = ["res://actors/npcs/villagers/animations/humble_pilgrim.res","res://actors/npcs/villagers/animations/village_weaver.res","res://actors/npcs/villagers/animations/orc.res","res://actors/npcs/villagers/animations/demon.res","res://actors/npcs/villagers/animations/ghost.res","res://actors/npcs/villagers/animations/zombie.res","res://actors/npcs/villagers/animations/fish_man.res","res://actors/npcs/villagers/animations/wizard.res","res://actors/npcs/villagers/animations/werewolf.res","res://actors/npcs/villagers/animations/knight.res","res://actors/npcs/villagers/animations/vampire.res","res://actors/npcs/villagers/animations/king.res","res://actors/npcs/villagers/animations/shadow_person.res"]
const CLIPS = {"idle":"Idle_Loop","walk":"Walk_Loop","run":"Jog_Fwd_Loop","punch":"Punch_Jab","kick":"Kick","weapon_slash":"WeaponSlash","weapon_chop":"WeaponChop","weapon_stab":"WeaponStab"}
const ADVENTURE_FOLLOW_STOP_DISTANCE: float = 2.5 # Leave comfortable space behind the player instead of crowding their collision body.
const ADVENTURE_CATCHUP_DISTANCE: float = 6.0 # Switch to sprint-capable pursuit before the player can outrun a companion.
const ADVENTURE_SPEED_MARGIN: float = 1.5 # Let followers close distance instead of exactly matching the player's current movement speed.
var _loot_record: Dictionary = {}
var home_definition: Dictionary = {} # Retain detached ownership facts supplied by the population sampler.
var home_routine: NpcHouseholdRoutine # Compose daily home life independently from combat and ordinary route movement.
const SPECIES = ["human","human","orc","demon","ghost","zombie","fish_man","wizard","werewolf","knight","vampire","human","shadow_person"]
const DIALOGUE_SPECIES: Array[String] = ["human", "orc", "ghost", "shadow_person"] # Define peaceful species that can enter the shared conversation system.
var affection: AffectionState = AffectionState.new()
var _damage_source: Node3D
var equipment: NpcEquipment
var combat: NpcCombat
var adventure: NpcAdventureCompanion # Compose persistent player-party behaviour independently from ordinary patrol state.
var _was_in_combat: bool = false
var _combat_path: Array[Vector2] = []
var _combat_path_timer: float = 0.0
var magic: MagicCaster # Compose the same spell and lasting effect rules used by the player.
var health: DamageableHealth
var _corpse_collider: CollisionShape3D
var _dialogue_owner: WeakRef # Keep conversation ownership from retaining UI nodes.
var world_position: Vector3
var route: Array[Vector2] = []
var role: String = "traveller"
var model_index: int = 0
var _peasant_model: int = 0
var _werewolf_carrier := false
var _vampire_carrier := false
var _night_model: int = 8
const WEREWOLF_MODEL := 8
const VAMPIRE_MODEL := 10
var _dungeon: ProceduralDungeonWorld
var _space: Node3D
var _terrain: InfiniteTerrain
var _sampler: SettlementSampler
var _rng = RandomNumberGenerator.new()
var _visual: Node3D
var _ragdoll: RagdollCorpse # Owns the connected physical corpse while the actor retains persistent gameplay state.
var _animation: AnimationPlayer
var _rig: Skeleton3D
var _feet: Array[int] = []
var _state: String = "idle"
var _wait: float = 2.0
var _waypoint: int = 0
var _blocked: float = 0.0
var _action_remaining: float = 0.0
var _advance_after_wait: bool = true
var _travel_direction: int = 1
var follow_leader: WeakRef
var ferry_route: FerryCrossing
var ferry_riding: FerryCrossing
var follow_gap := 4.5
var encounter_kind := ""
var _travel_trail: Array[Vector2] = []
var _route_sampler: VillagerPopulationSampler
var journey: Dictionary = {}
var _visit_remaining := 0.0
var _update_cadence: NpcUpdateCadence = NpcUpdateCadence.new() # Own animation and patrol timing without changing streaming ownership.
var _update_player: Node3D # Cache the active player for distance sampling.
var _local_avoidance: NpcLocalAvoidance = NpcLocalAvoidance.new()

func configure(terrain: InfiniteTerrain, definition: Dictionary) -> void:
    _loot_record = LootSession.get_record("npc:%s:%d:%d"%[definition.role,definition.model,definition.seed],definition.seed,true)
    home_definition = definition.get("home", {}).duplicate(true) # Retain the generated home without changing NPC save identity.
    _terrain = terrain
    _sampler = SettlementSampler.for_terrain(terrain)
    _route_sampler = VillagerPopulationSampler.new(terrain)
    model_index = definition.model
    _peasant_model = model_index
    _werewolf_carrier = definition.role == "traveller" and model_index in [0,1] and werewolf_seed(definition.seed)
    _vampire_carrier = definition.role == "traveller" and model_index in [0,1] and vampire_seed(definition.seed)
    _night_model = VAMPIRE_MODEL if _vampire_carrier else WEREWOLF_MODEL
    affection = LootSession.get_affection(_loot_record,SPECIES[model_index])
    role = definition.role
    route.assign(definition.route)
    journey = definition.get("journey",{})
    _travel_direction = int(definition.get("travel_direction",1))
    _rng.seed = definition.seed
    _waypoint = int(definition.get("start",0))%route.size()
    var point: Vector2 = route[_waypoint].lerp(route[(_waypoint+1)%route.size()],float(definition.get("start_fraction",0)))
    follow_gap = float(definition.get("follow_gap",4.5))
    encounter_kind = definition.get("encounter","")
    _travel_trail = [point]
    world_position = Vector3(point.x,_ground_height(point)+.04,point.y)
    if _loot_record.health.is_dead(): world_position = _loot_record.get("position",world_position)
    position = terrain.world_to_local_position(world_position)
    _wait = _rng.randf_range(.2,1.5)
    if not journey.is_empty() and not _loot_record.health.is_dead():
        var saved: Dictionary = _loot_record.get("journey",{})
        if saved.get("key","") == journey.key and saved.get("position") is Vector3:
            world_position = saved.position
            position = terrain.world_to_local_position(world_position)
            _waypoint = clampi(int(saved.get("waypoint",0)),0,route.size()-1)
            _travel_direction = int(saved.get("direction",1))
            _visit_remaining = float(saved.get("visit",0))
        _advance_after_wait = false

func persist_journey() -> void:
    if journey.is_empty() or _loot_record.is_empty(): return
    var saved_position := world_position
    var saved_waypoint := _waypoint
    if is_instance_valid(ferry_riding):
        saved_position = ferry_riding.save_position(self)
        var departure := ferry_riding.side
        saved_waypoint = int(journey.get("land_indexes",[0,0])[departure])
    _loot_record["journey"] = {"key":journey.key,"position":saved_position,"waypoint":saved_waypoint,"direction":_travel_direction,"visit":_visit_remaining}

func _advance_route() -> void:
    if journey.is_empty():
        _waypoint = posmod(_waypoint+_travel_direction,route.size())
    else:
        _waypoint = clampi(_waypoint+_travel_direction,0,route.size()-1)

func ferry_arrived(end: int) -> void:
    if journey.is_empty():
        _waypoint = 2 if end==1 else 0
    else:
        _waypoint = int(journey.land_indexes[end])
        # Continue towards the settlement on the bank where we disembarked.
        _travel_direction = 1 if end==1 else -1
        _travel_trail.clear()
        persist_journey()
    _wait = 1.0
    _advance_after_wait = false

func configure_space(space: Node3D, definition: Dictionary) -> void:
    home_definition = definition.get("home", {}).duplicate(true) # Retain city-local household ownership.
    _space = space
    model_index = definition.model
    _peasant_model = model_index
    role = definition.role
    _loot_record = LootSession.get_record("npc:%s:%d:%d"%[role,model_index,definition.seed],definition.seed,true)
    affection = LootSession.get_affection(_loot_record,SPECIES[model_index])
    route.assign(definition.route)
    _rng.seed = definition.seed
    _waypoint = int(definition.get("start",0))%route.size()
    var start_point := route[_waypoint].lerp(route[(_waypoint+1)%route.size()],_rng.randf_range(.05,.25))
    world_position = Vector3(start_point.x,.04,start_point.y)
    if _loot_record.health.is_dead(): world_position = _loot_record.get("position",world_position)
    position = world_position
    _wait = _rng.randf_range(.2,1.5)

    if not _loot_record.health.is_dead() and _loot_record.get("city_position") is Vector3:
        var saved: Vector3 = _loot_record.city_position
        if saved.is_finite() and space.is_walkable(Vector2(saved.x,saved.z)):
            world_position = saved
            position = saved
            _waypoint = posmod(int(_loot_record.get("city_waypoint",_waypoint)),route.size())

func configure_cave(dungeon: ProceduralDungeonWorld, definition: Dictionary):
    _dungeon = dungeon
    model_index = definition.model
    role = "cave"
    route.assign(definition.route)
    _rng.seed = definition.seed
    _loot_record = LootSession.get_record("cave:%s:%s:%d:%d"%[dungeon._region_coordinate,dungeon._pair_id,model_index,definition.seed],definition.seed,true)
    affection = LootSession.get_affection(_loot_record,SPECIES[model_index])
    world_position = Vector3(route[0].x,_ground_height(route[0])+.04,route[0].y)
    if _loot_record.health.is_dead(): world_position = _loot_record.get("position",world_position)
    position = world_position

func _to_local(point: Vector3) -> Vector3:
    if _space != null: return _space.to_global(point)
    return _terrain.world_to_local_position(point) if _dungeon == null else _dungeon.to_global(point)
func _to_world(point: Vector3) -> Vector3:
    if _space != null: return _space.to_local(point)
    return _terrain.local_to_world_position(point) if _dungeon == null else _dungeon.to_local(point)
func _ground_height(point: Vector2) -> float:
    if home_routine != null and home_routine.is_materialized(): return home_routine.room_floor_height(point, world_position.y) # Keep household combat grounded on the actual indoor storey.
    if is_instance_valid(ferry_route):
        var height = ferry_route.deck_height(point)
        if height!=null: return height
    if _space != null: return 0.0
    if _dungeon is ReadableProceduralDungeonWorld:
        return _dungeon._height_field.sample_floor(point.x,point.y,DungeonGeometryBuilder.CELL_SIZE)
    return 0.0 if _dungeon != null else _route_sampler._paths.walking_height(point)

func _ready() -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__ready()
        return
    var _profile_token = RuntimeProfiler.begin("npcs.instantiate")
    _profile__ready()
    RuntimeProfiler.end(_profile_token)

func _profile__ready() -> void:
    add_to_group("npc")
    NearbyActorIndex.invalidate() # Include newly spawned actors in subsequent perception queries.
    _update_cadence.configure(get_instance_id()) # Spread distant update phases across the population.
    _update_player = get_tree().get_first_node_in_group("player") as Node3D # Resolve the player once when available.
    if _terrain != null: # Reposition overworld actors even while their own processing is disabled.
        _terrain.origin_shifted.connect(_synchronize_world_position) # Update actor coordinates after an actual origin shift.
    health = DamageableHealth.new()
    health.name = "Health"
    health.bind_state(_loot_record.health)
    health.died.connect(_on_death)
    health.health_changed.connect(_on_health_changed)
    add_child(health)
    magic = MagicCaster.new() # Compose shared magic after authoritative persistent health is ready.
    magic.name = "MagicCaster" # Match shared spell impact and NPC decision component lookup.
    add_child(magic) # Restore actor magic through existing loot-record persistence.
    combat = _create_combat() # Let specialized encounters compose targeting while retaining the same actor behavior.
    combat.name = "Combat"
    add_child(combat)
    combat.configure(self,affection,_loot_record.health)
    adventure = NpcAdventureCompanion.new() # Compose party membership, protection and corpse looting as a dedicated behaviour.
    adventure.name = "AdventureCompanion" # Provide a stable scene-tree identity for debugging and inspection.
    add_child(adventure) # Keep the behaviour lifetime tied to this persistent actor instance.
    adventure.configure(self, _loot_record) # Restore saved membership through the existing NPC record.
    collision_layer = 4
    collision_mask = 1|4
    floor_snap_length = .4
    floor_max_angle = deg_to_rad(42)
    var collider = CollisionShape3D.new()
    _corpse_collider = collider
    var shape = CapsuleShape3D.new()
    shape.radius = .24
    shape.height = 1.65
    collider.shape = shape
    collider.position.y = .825
    add_child(collider)
    var model_scene: PackedScene = NpcResourceCache.instance.model_scene(model_index) if NpcResourceCache.instance != null else load(MODEL_PATHS[model_index])
    _visual = model_scene.instantiate()
    _visual.name = "Visual"
    add_child(_visual)
    _animation = _visual.find_child("AnimationPlayer",true,false)
    if _animation == null:
        _animation = AnimationPlayer.new()
        _animation.name = "AnimationPlayer"
        _visual.add_child(_animation)
    _rig = _visual.find_children("*","Skeleton3D",true,false)[0]
    var animation_library: AnimationLibrary = NpcResourceCache.instance.animation_library(model_index) if NpcResourceCache.instance != null else load(LIBRARY_PATHS[model_index])
    _animation.add_animation_library("Quaternius", animation_library)
    _animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    _animation.playback_default_blend_time = .18
    var mapper = preload("res://actors/npcs/villagers/authoring/rig_map.gd")
    for semantic in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase"]:
        var bone = mapper.find_target_bone(_rig,semantic)
        if bone >= 0: _feet.append(bone)
    _prepare_mesh(_visual)
    _play("idle")
    _animation.advance(0)
    _ground_feet()
    equipment = NpcEquipment.new()
    equipment.name = "Equipment"
    add_child(equipment)
    equipment.configure(self,_rig,_loot_record.inventory)
    if _loot_record.health.is_dead():
        if (_werewolf_carrier or _vampire_carrier) and _loot_record.get(_night_form_key(),false): _replace_form(_night_model)
        _show_corpse()
    else: _update_werewolf_form()
    set_household_home(home_definition) # Restore logical home occupancy only after health, model and collision exist.

func _process(delta: float) -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__process(delta)
        return
    var _profile_token = RuntimeProfiler.begin("npcs.animation")
    _profile__process(delta)
    RuntimeProfiler.end(_profile_token)

func _profile__process(delta: float) -> void:
    _update_werewolf_form() # Keep explicit time changes immediately visible independently of pose cadence.
    equipment.sync_inventory() # Apply inventory revisions immediately, including looted corpse weapons.
    delta = _update_cadence.animation_step(delta, combat.active or _action_remaining > 0.0 or (adventure != null and adventure.is_active())) # Keep active companions visually responsive while retaining distant throttling for ordinary NPCs.
    if delta <= 0.0: # Keep the preceding pose between scheduled evaluations.
        return # Avoid bone and equipment updates on skipped frames.
    if _loot_record.health.is_dead():
        if is_instance_valid(_ragdoll): # Keep loot reach and streaming anchored to the moving corpse.
            global_position = _ragdoll.get_body_position() # Follow the simulated pelvis without moving its sibling visual container.
            world_position = _to_world(global_position) # Preserve the corpse's current absolute position.
            _loot_record["position"] = world_position # Persist corpse movement with a string key supported by the save codec.
            if home_routine != null: home_routine.persist() # Keep household corpse coordinates tagged to their original home.
        equipment.update_pose()
        return
    if home_routine != null: home_routine.pose.before_animation(self) # Remove preceding household joint offsets before advancing imported animation.
    _animation.advance(delta)
    _ground_feet()
    if home_routine != null: home_routine.pose.apply(self, delta) # Apply reversible sleeping, seated and working presentation after ordinary pose evaluation.
    equipment.update_pose()

static func werewolf_seed(seed_value: int) -> bool:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("werewolf:%d" % seed_value)
    return rng.randi_range(0,49) == 0

static func vampire_seed(seed_value: int) -> bool:
    # A separate outcome in the same lottery makes both forms exactly 1/50,
    # without assigning two transformations to one peasant.
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("werewolf:%d" % seed_value)
    return rng.randi_range(0,49) == 1

func _night_form_key() -> String:
    return "vampire_form" if _vampire_carrier else "werewolf_form"

func _update_werewolf_form() -> void:
    if not (_werewolf_carrier or _vampire_carrier) or health.is_dead(): return
    var clock := get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    if clock == null: return
    var hour := clock.get_time_of_day_hours()
    var night := DayNightCycle.is_night_hour(hour)
    var form_key := _night_form_key()
    if night:
        if not _loot_record.get(form_key,false):
            _loot_record["day_affection"] = affection.get_score()
            _loot_record[form_key] = true
        affection.set_score(0.0)
        if model_index != _night_model: _replace_form(_night_model)
    else:
        if _loot_record.get(form_key,false):
            affection.set_score(float(_loot_record.get("day_affection",100.0)))
            _loot_record[form_key] = false
        if model_index == _night_model: _replace_form(_peasant_model)

func _replace_form(next_model: int) -> void:
    combat.cancel()
    _was_in_combat = false
    _action_remaining = 0.0
    _animation.stop()
    remove_child(_visual)
    _visual.queue_free()
    model_index = next_model
    var model_path: String = "res://actors/npcs/villagers/models/vampire.glb" if next_model == VAMPIRE_MODEL else MODEL_PATHS[next_model]
    var animation_path: String = "res://actors/npcs/villagers/animations/vampire.res" if next_model == VAMPIRE_MODEL else LIBRARY_PATHS[next_model]
    _visual = load(model_path).instantiate()
    _visual.name = "Visual"
    add_child(_visual)
    _animation = _visual.find_child("AnimationPlayer",true,false)
    if _animation == null:
        _animation = AnimationPlayer.new()
        _animation.name = "AnimationPlayer"
        _visual.add_child(_animation)
    _rig = _visual.find_children("*","Skeleton3D",true,false)[0]
    _animation.add_animation_library("Quaternius",load(animation_path))
    _animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    _animation.playback_default_blend_time = .18
    _feet.clear()
    var mapper = preload("res://actors/npcs/villagers/authoring/rig_map.gd")
    for semantic in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase"]:
        var bone = mapper.find_target_bone(_rig,semantic)
        if bone >= 0: _feet.append(bone)
    _prepare_mesh(_visual)
    _play("idle")
    _animation.advance(0)
    _ground_feet()
    equipment.configure(self,_rig,_loot_record.inventory)

func _ground_feet() -> void:
    var lowest: float = INF
    for bone in _feet:
        lowest = minf(lowest,(_rig.transform*_rig.get_bone_global_pose(bone)).origin.y)
    if is_finite(lowest): _visual.position.y = .04-lowest

func _physics_process(delta: float) -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__physics_process(delta)
        return
    var _profile_token = RuntimeProfiler.begin("npcs.physics")
    _profile__physics_process(delta)
    RuntimeProfiler.end(_profile_token)

func _profile__physics_process(delta: float) -> void:
    if _loot_record.health.is_dead(): return
    if is_instance_valid(ferry_riding):
        velocity = Vector3.ZERO
        _play("idle")
        return
    if (_terrain == null and _dungeon == null and _space == null) or route.size() < 2: return
    _synchronize_world_position() # Restore explicit world-position changes without repeating identical transform writes.
    if _update_cadence.distance_check_due(delta): # Reassess proximity at a bounded rate.
        if not is_instance_valid(_update_player): # Support actors spawned before the player exists.
            _update_player = get_tree().get_first_node_in_group("player") as Node3D # Refresh the cached player reference.
        _update_cadence.distance_squared = global_position.distance_squared_to(_update_player.global_position) if is_instance_valid(_update_player) else 0.0 # Retain full updates when no player can be resolved.
    var adventuring: bool = adventure != null and adventure.is_active() # Resolve party state once for this movement update.
    delta = _update_cadence.physics_step(delta, combat.needs_immediate_update() or _action_remaining > 0.0 or is_instance_valid(ferry_route) or (adventure != null and adventure.needs_immediate_update())) # Keep companions, fights, actions and ferry boarding on the ordinary physics cadence.
    if delta <= 0.0: # Defer distant patrol and terrain work between updates.
        return # Preserve the current route state until the next scheduled update.
    if adventure != null: # Maintain persistent party state before selecting combat and movement behaviour.
        adventure.tick(delta) # Refresh protection and bounded corpse looting without a second physics callback.
        adventuring = adventure.is_active() # Respect death or hostility-driven party exits immediately.
    var fighting = combat.tick(delta)
    if _was_in_combat and not fighting:
        _action_remaining = 0
        _wait = 1
        _play("idle")
        _combat_path.clear()
    _was_in_combat = fighting
    if _dialogue_owner != null and _dialogue_owner.get_ref() != null and not fighting: # Hold a conversing NPC in place while combat still updates.
        velocity = Vector3.ZERO # Stop route motion for the conversation.
        if home_routine != null: home_routine.interrupt() # Wake or stand before ordinary conversation ownership takes over.
        _play("idle") # Keep the speaker visibly at rest.
        return # Preserve the route waypoint until the conversation ends.
    var investigating: bool = not fighting and not adventuring and combat.awareness.search_remaining > 0.0
    if home_routine != null and home_routine.tick(delta, fighting or adventuring or investigating): return # Let peaceful household movement own actual room floors while combat and party following retain priority.
    if _visit_remaining > 0 and not fighting and not adventuring:
        _visit_remaining = maxf(0,_visit_remaining-delta)
        velocity = Vector3.ZERO
        _play("idle")
        return
    var boarding_side := -1
    if not adventuring and is_instance_valid(ferry_route): # Party followers ignore authored ferry-route boarding while following the player.
        if journey.is_empty() and _waypoint in [1,3]: boarding_side = 0 if _waypoint==1 else 1
        elif not journey.is_empty(): boarding_side = int(journey.get("ferry_stops",{}).get(_waypoint,-1))
    if not fighting and not adventuring and boarding_side >= 0:
        var dock: Dictionary = ferry_route.definition.docks[boarding_side]
        if Vector2(world_position.x,world_position.z).distance_to(dock.tip)<1:
            ferry_route.request(self,boarding_side)
            velocity = Vector3.ZERO
            _play("idle")
            return
    var previous_heading := rotation.y
    if fighting:
        _fight_movement(delta)
    elif investigating:
        _investigate_movement(delta)
    elif adventuring:
        _adventure_movement(delta) # Follow the player directly while peaceful, yielding immediately to combat above.
    elif _action_remaining > 0:
        _action_remaining -= delta
        velocity.x = 0
        velocity.z = 0
        if _action_remaining <= 0:
            _play("idle")
            _wait = _rng.randf_range(1,3)
            _advance_after_wait = false
    elif _wait > 0:
        _wait -= delta
        velocity.x = 0
        velocity.z = 0
        _play("idle")
        if _wait <= 0:
            if _advance_after_wait: _advance_route()
            _advance_after_wait = true
            _state = "run" if role in ["traveller","knight_patrol","city_knight"] and _rng.randf() < (.1 if encounter_kind == "explorers" else .45) else "walk"
    else:
        var point = Vector2(world_position.x,world_position.z)
        var target = route[_waypoint]
        var leader: Villager = follow_leader.get_ref() if follow_leader != null else null
        var following := is_instance_valid(leader) and not leader.health.is_dead() and not leader.is_in_combat() and leader.is_physics_processing() and leader._travel_direction == _travel_direction
        if following:
            target = leader.trail_target(follow_gap,point)
            _waypoint = leader._waypoint
            _state = "run" if leader._state == "run" and leader._wait <= 0 else "walk"
        var direction = (target-point).normalized()
        var speed: float = 3.6 if _state == "run" else 1.65
        if following and point.distance_to(target)>4: speed *= 1.2
        speed *= magic.get_effects().movement_multiplier() # Apply temporary movement effects to actual patrol travel.
        var next = point+direction*speed*delta
        if point.distance_to(target) < .65:
            velocity.x = 0
            velocity.z = 0
            if following:
                _wait = .12
                _advance_after_wait = false
            else: _wait = _rng.randf_range(.4,1.8) if role not in ["traveller","knight_patrol","city_knight"] else _rng.randf_range(.15,.7)
            if not following and encounter_kind == "explorers": _wait = _rng.randf_range(.8,2.2)
            if not journey.is_empty() and ((_waypoint==route.size()-1 and _travel_direction==1) or (_waypoint==0 and _travel_direction==-1)):
                # Visit the settlement before departing on the checked return road.
                _visit_remaining = _rng.randf_range(25,60)
                _travel_direction *= -1
                _advance_after_wait = true
                persist_journey()
        elif not _walkable(next):
            _wait = 1.5
            _advance_after_wait = false
            velocity.x = 0
            velocity.z = 0
            if journey.is_empty():
                _travel_direction *= -1
                _advance_route()
        else:
            velocity.x = direction.x*speed
            velocity.z = direction.y*speed
            rotation.y = lerp_angle(rotation.y,atan2(direction.x,direction.y),minf(1,delta*6))
            _play(_state)

    if not fighting and not _update_cadence.uses_distant_movement():
        var steered := avoid_nearby_actors(Vector2(velocity.x,velocity.z),delta)
        velocity.x = steered.x
        velocity.z = steered.y
        if steered.length_squared() > 0.01:
            rotation.y = lerp_angle(previous_heading,atan2(steered.x,steered.y),minf(1.0,delta*8.0))
        elif _wait <= 0.0 and _action_remaining <= 0.0: _play("idle")
    velocity.y = 0.0 if is_on_floor() else maxf(velocity.y-24*delta,-20)
    var before = global_position
    if _update_cadence.uses_distant_movement() and not fighting and not adventuring and not is_instance_valid(ferry_route): # Use checked route travel only for remote non-party actors.
        global_position += Vector3(velocity.x, 0.0, velocity.z) * delta # Preserve patrol speed without invoking movement collision for distant steps.
    else: # Retain collision-backed movement during nearby interactions, party following and combat.
        move_and_slide() # Resolve close movement against active world collision.
    var actual = _to_world(global_position)
    var point = Vector2(actual.x,actual.z)
    var ground = _ground_height(point)
    # Sampled ground also supports routes at the edge of the collision stream.
    if (_update_cadence.uses_distant_movement() and not fighting and not adventuring) or actual.y < ground-.10 or actual.y > ground+1.0:
        actual.y = ground+.04
        velocity.y = 0
    world_position = actual
    if role == "traveller":
        var trail_point := Vector2(actual.x,actual.z)
        if _travel_trail.is_empty() or trail_point.distance_to(_travel_trail.back()) >= .5:
            _travel_trail.append(trail_point)
            if _travel_trail.size()>128: _travel_trail.pop_front()
    _synchronize_world_position() # Write the final transform only when sampled grounding corrected it.
    if Vector2(velocity.x,velocity.z).length() > .1 and global_position.distance_to(before) < delta*.12:
        _blocked += delta
        if _blocked > 1.3:
            if adventuring: # Let direct player-following choose a fresh detour next frame instead of mutating the NPC's authored route.
                _blocked = 0.0 # Restart obstruction timing without adding patrol wait state.
            else:
                _wait = 2
                _advance_after_wait = false
                if journey.is_empty():
                    _travel_direction *= -1
                    _advance_route()
                _blocked = 0
    else: _blocked = 0

func avoid_nearby_actors(desired: Vector2, delta: float, allowed: Callable = Callable()) -> Vector2:
    var token := RuntimeProfiler.begin("npcs.avoidance")
    var result := _local_avoidance.steer(self,desired,delta,_walkable if not allowed.is_valid() else allowed)
    RuntimeProfiler.end(token)
    return result

func _adventure_movement(delta: float) -> void: # Follow the player with collision-backed movement while ordinary combat remains authoritative.
    var party_player: FirstPersonPlayer = adventure.get_player() if adventure != null else null # Resolve the saved party leader through the companion component.
    if not is_instance_valid(party_player): # Hold safely during scene setup or player replacement.
        velocity.x = 0.0 # Stop stale horizontal movement while no leader is available.
        velocity.z = 0.0 # Keep vertical grounding independent from party resolution.
        _play("idle") # Show a stable waiting pose.
        return # Retry leader resolution on the next active update.
    var player_world: Vector3 = _to_world(party_player.global_position) # Convert the player's live scene position into this actor's authoritative world frame.
    var point: Vector2 = Vector2(world_position.x, world_position.z) # Follow on the traversable horizontal plane.
    var target: Vector2 = Vector2(player_world.x, player_world.z) # Preserve the player's actual current location instead of rewriting the NPC's patrol route.
    var distance: float = point.distance_to(target) # Resolve spacing once for stop and catch-up decisions.
    if distance <= ADVENTURE_FOLLOW_STOP_DISTANCE: # Avoid crowding or orbiting the player at close range.
        velocity.x = 0.0 # Stop forward party movement while retaining vertical physics.
        velocity.z = 0.0 # Stop lateral party movement while retaining vertical physics.
        _play("idle") # Settle beside the player until spacing opens again.
        return # Leave combat and looting free to resume independently.
    var direct: Vector2 = (target - point).normalized() # Resolve the shortest horizontal direction to the leader.
    var player_speed: float = Vector2(party_player.velocity.x, party_player.velocity.z).length() # Match actual walking or sprinting pace without reading player input.
    var speed: float = maxf(FirstPersonPlayer.WALK_SPEED, player_speed + ADVENTURE_SPEED_MARGIN) # Close distance instead of merely preserving it.
    if distance > ADVENTURE_CATCHUP_DISTANCE: # Recover promptly after sprinting, obstacles or short interaction delays.
        speed = maxf(speed, FirstPersonPlayer.SPRINT_SPEED + ADVENTURE_SPEED_MARGIN) # Allow bounded catch-up above the player's normal sprint pace.
    speed *= magic.get_effects().movement_multiplier() # Preserve the same temporary movement effects used by patrol and combat movement.
    var direction: Vector2 = Vector2.ZERO # Retain the first locally walkable pursuit direction.
    for turn: float in [0.0, 0.55, -0.55, 1.1, -1.1]: # Reuse a small bounded detour fan instead of pathfinding every frame.
        var candidate: Vector2 = direct.rotated(turn) # Test direct travel before progressively wider avoidance angles.
        if _walkable(point + candidate * maxf(0.6, speed * delta)): # Require the next movement sample to remain on traversable ground.
            direction = candidate # Select the first inexpensive valid detour.
            break # Avoid additional terrain queries once a direction is usable.
    if direction.is_zero_approx(): # Hold position when no immediate safe step exists.
        velocity.x = 0.0 # Avoid pushing continuously into blocked terrain.
        velocity.z = 0.0 # Keep the actor stable until the next detour sample.
        _play("idle") # Show the blocked companion waiting rather than foot sliding.
        return # Retry against the player's updated position on the next frame.
    velocity.x = direction.x * speed # Apply the chosen party-following speed through ordinary collision movement.
    velocity.z = direction.y * speed # Keep both horizontal axes under the same movement and magic rules.
    rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.y), minf(1.0, delta * 8.0)) # Face movement quickly enough for responsive following.
    _play("run") # Use the existing locomotion clip for active adventure travel.

func _walkable(point: Vector2) -> bool:
    if is_instance_valid(ferry_route) and ferry_route.deck_height(point)!=null:
        return absf(float(ferry_route.deck_height(point))-world_position.y)<.55
    if _space != null: return _space.is_walkable(point)
    if _dungeon != null:
        var cell = Vector2i(floori(point.x/DungeonGeometryBuilder.CELL_SIZE+_dungeon._layout.width*.5),floori(point.y/DungeonGeometryBuilder.CELL_SIZE+_dungeon._layout.height*.5))
        return _dungeon._layout.is_walkable(cell) and absf(_ground_height(point)-world_position.y) < .55
    if (_terrain.has_water_at(point) and _route_sampler._paths.bridge_height(point) == null) or BiomeProfile.is_lava(point) or _route_sampler.is_obstructed(point, role in ["camper", "radiant_challenger"]): return false # Allow campers and radiant challengers to use reserved camp clearings.
    var height = _ground_height(point)
    return absf(height-world_position.y) < .55

func perform_action(action: String) -> bool:
    if _loot_record.health.is_dead(): return false
    if _action_remaining > 0: return false
    var weapon = get_equipped_weapon()
    if weapon != null:
        if action != equipment.get_attack_action(): return false
    elif action not in ["punch","kick"]: return false
    _play(action)
    _action_remaining = _animation.get_animation("Quaternius/"+CLIPS[action]).length
    return true

func _play(state: String) -> void:
    var name = "Quaternius/"+String(CLIPS[state])
    if _animation.current_animation != name: _animation.play(name,.18)

func _synchronize_world_position() -> void: # Keep absolute actor state aligned after explicit moves and origin shifts.
    var expected: Vector3 = _to_local(world_position) # Resolve the current local position from authoritative world state.
    if not global_position.is_equal_approx(expected): # Avoid sending an unchanged transform through the scene and physics servers.
        if is_instance_valid(_ragdoll): # Rebase the independent physical bodies alongside the retained actor.
            _ragdoll.shift_origin(expected - global_position) # Preserve the corpse pose across floating-origin changes.
        global_position = expected # Apply only an actual position correction.

func set_active(active: bool) -> void:
    if not active and adventure != null and adventure.is_active(): # Keep recruited companions simulated even when ordinary population distance would throttle them.
        active = true # Preserve party following, protection and looting until explicit dismissal or death.
    if is_processing() == active and is_physics_processing() == active: # Avoid repeating processing and collision changes every streamer frame.
        if home_routine != null: home_routine.apply_visibility() # Preserve indoor occupancy even when streaming activation is unchanged.
        return # Retain the current activation state.
    _update_cadence.reset() # Drop deferred time whenever streaming changes activation.
    _local_avoidance.reset()
    if not active and combat != null: combat.cancel()
    set_physics_process(active)
    set_process(active)
    collision_layer = 4 if active and not health.is_dead() else 0 # Never restore the standing collision body beneath a corpse.
    collision_mask = 1|4 if active and not health.is_dead() and not is_instance_valid(ferry_riding) else 0 # Leave dead-body contacts to physical bones.
    if home_routine != null: home_routine.apply_visibility() # Keep hidden or furniture-resting residents under their correct physical ownership.

func _prepare_mesh(node: Node) -> void:
    if node is MeshInstance3D: node.custom_aabb = AABB(Vector3(-2,-1,-2),Vector3(4,4,4))
    for child in node.get_children(): _prepare_mesh(child)

func _create_combat() -> NpcCombat: # Preserve ordinary targeting for every existing population actor.
    return NpcCombat.new() # Compose the standard combat component unless an encounter supplies a specialization.

func get_damage_source() -> Node3D: # Expose synchronous death attribution without leaking mutable hit state.
    return _damage_source # Let quest completion distinguish an actual player kill from another cause.

func get_health_component() -> DamageableHealth: return health
func receive_equipment_hit(hit: EquipmentHit):
    if hit == null or health == null: return
    _damage_source = hit.source
    var applied: float = health.apply_damage(hit.damage)
    _damage_source = null
    if applied > 0.0:
        NpcRelationships.damage_received(self,hit.source,applied)
        if hit.source is FirstPersonPlayer:
            combat.awareness.remember(hit.source as FirstPersonPlayer)
            combat.awareness.suspicion = 1.0
            combat.awareness.forced_alert = true
func _on_death():
    if adventure != null and adventure.is_active(): adventure.leave() # Remove dead companions from the persistent and runtime player party immediately.
    if is_instance_valid(ferry_riding): ferry_riding.release(self,ferry_riding.side)
    _loot_record["position"] = world_position # Keep newly recorded death positions compatible with serialized dictionary keys.
    if home_routine != null: home_routine.on_death() # Keep deaths in a visited home tagged to their household while preserving safe exterior identity.
    var player = get_tree().get_first_node_in_group("player")
    if player != null and _damage_source == player:
        var vitals = player.get_node_or_null("PlayerVitals")
        if vitals != null: vitals.add_experience(25.0)
        if self is BountyMonster or role in ["city_king", "city_shadow", "royal_shadow"]: OddityHaptics.pattern([[1.0, 1.0, 0.2], [0.0, 0.0, 0.08], [0.6, 0.9, 0.18], [0.0, 0.0, 0.06], [1.0, 1.0, 0.4]]) # A notable foe falls.
        else: OddityHaptics.pattern([[0.8, 0.8, 0.12], [0.0, 0.0, 0.06], [0.2, 0.55, 0.18]])
    _show_corpse()
func _on_health_changed():
    if not health.is_dead() and is_instance_valid(_ragdoll): # Reclaim the imported visual when persistent health revives the actor.
        _ragdoll.stop_ragdoll() # Stop physics before animation resumes ownership of the skeleton.
        if _rig.skeleton_updated.is_connected(equipment.update_pose): # Release the corpse-only final-pose equipment callback.
            _rig.skeleton_updated.disconnect(equipment.update_pose) # Restore ordinary living-animation equipment updates.
        _visual.reparent(self) # Return the original visual without creating another character model.
        _ragdoll.queue_free() # Release the now-empty corpse container.
        _ragdoll = null # Permit a later death to create a fresh ragdoll.
        _visual.transform = Transform3D.IDENTITY # Restore the live actor's local visual frame.
        collision_layer = 4 # Restore the living actor's ordinary collision membership.
        collision_mask = 1 | 4 # Restore the living actor's world contacts.
        _corpse_collider.set_deferred("disabled", false) # Restore the standing shape outside collision callbacks.
        _play("idle") # Resume the existing animation library.
        _animation.advance(0.0) # Apply the live pose before grounding it.
        _ground_feet() # Restore the existing foot-grounding convention.
    if health.is_dead() or _visual == null or is_zero_approx(_visual.rotation.z): return
    _visual.rotation = Vector3.ZERO
    var shape = CapsuleShape3D.new()
    shape.radius = .24
    shape.height = 1.65
    _corpse_collider.set_deferred("shape",shape)
    _corpse_collider.set_deferred("position",Vector3(0,.825,0))
    _play("idle")
    _animation.advance(0)
    _ground_feet()

func _show_corpse() -> void: # Transfers the current pose and motion into an articulated corpse once per death.
    if is_instance_valid(_ragdoll): # Prevents duplicate bodies when restoring an already-dead actor.
        return # Keeps the existing corpse intact.
    var motion: Vector3 = velocity # Preserves walking and falling momentum before stopping actor movement.
    velocity = Vector3.ZERO # Stops the living controller from moving after death.
    _animation.pause() # Preserves the last evaluated pose instead of resetting animation playback.
    _rig.skeleton_updated.connect(equipment.update_pose) # Follow the final simulated hand pose after skeleton modifiers finish.
    _ragdoll = RagdollCorpse.new() # Composes the corpse controller with its bounded physical skeleton.
    _ragdoll.name = "RagdollCorpse" # Provides a stable scene-tree inspection name.
    _ragdoll.freeze = true # Prevents the temporary container from moving before its physical bones are ready.
    _ragdoll.collision_layer = 0 # Removes the enclosing body from collision from the start.
    _ragdoll.collision_mask = 0 # Allows the articulated limbs to collapse freely.
    _ragdoll.set_meta("loot_target", self) # Retains the existing persistent inventory owner.
    _ragdoll.set_terrain(_terrain) # Supplies occupied-water and current queries for overworld corpses.
    get_parent().add_child(_ragdoll) # Keeps the corpse independent from the stationary character controller.
    _ragdoll.global_transform = global_transform # Assigns world coordinates only after the corpse has a parent.
    _visual.reparent(_ragdoll, true) # Preserves imported scale, facing, grounding offset and the exact current pose.
    collision_layer = 0 # Stops the dead standing body from colliding with its own ragdoll.
    collision_mask = 0 # Leaves corpse movement entirely to the physical skeleton.
    _corpse_collider.set_deferred("disabled", true) # Removes the standing capsule safely after the current callback.
    _ragdoll.linear_velocity = motion + global_basis.z * 0.35 # Supplies a small directional fall even from a balanced idle stance.
    _ragdoll.angular_velocity = global_basis.x * 0.8 # Starts a gentle topple that gravity and passive joints can continue.

func get_loot_inventory() -> LootStorage:
    return _loot_record.inventory if _loot_record.health.is_dead() else null
func get_loot_title() -> String:
    if model_index == 12: return "Shadow person's belongings"
    if model_index == 11: return "King\'s belongings"
    if model_index == VAMPIRE_MODEL: return "Vampire's belongings"
    if model_index == 9: return "Knight's belongings"
    if model_index == WEREWOLF_MODEL: return "Werewolf's belongings"
    return ["Pilgrim","Weaver","Orc","Demon","Ghost","Zombie","Fish-man","Wizard"][model_index]+"'s belongings"

func get_affection() -> float: return affection.get_score()
func set_affection(value: float): affection.set_score(value)
func change_affection(amount: float): affection.change_score(amount)

func can_adventure_with_player(player: FirstPersonPlayer) -> bool: # Expose recruitment eligibility without leaking component persistence to dialogue.
    return String(home_definition.get("business", "")).is_empty() and adventure != null and adventure.can_join(player) # Require the dedicated component and its strict affection gate.
func start_adventuring_with_player(player: FirstPersonPlayer) -> bool: # Transition an eligible NPC from authored route travel into player-party following.
    if not can_adventure_with_player(player) or not adventure.join(player): # Let the component validate and persist the membership change atomically.
        return false # Leave patrol state untouched after a rejected request.
    follow_leader = null # Detach generated NPC formations so the player becomes the sole movement leader.
    _wait = 0.0 # Cancel patrol waiting immediately after recruitment.
    _visit_remaining = 0.0 # Cancel settlement visit idling while the NPC is adventuring.
    _advance_after_wait = false # Preserve the existing waypoint until the NPC eventually leaves the party.
    return true # Confirm that dialogue can present the successful recruitment result.
func stop_adventuring_with_player() -> void: # Return an active companion to ordinary authored NPC behaviour.
    if adventure != null: adventure.leave() # Persist dismissal and release player protection through the component.
    _wait = 0.0 # Resume the existing route without an inherited party wait.
    _advance_after_wait = false # Continue from the retained waypoint rather than skipping a route step.
func is_adventuring_with_player() -> bool: # Report runtime and persisted party membership through the actor API.
    return adventure != null and adventure.is_active() # Keep dialogue and other callers decoupled from record keys.

func get_social_record() -> Dictionary: return _loot_record
func get_default_affection() -> float: return AffectionState.starting_score(SPECIES[model_index])
func get_relationship_species() -> String:
    if model_index in [0,1,7,9,11]: return "human"
    return SPECIES[model_index]
func get_social_space() -> Object:
    if _space != null: return _space
    if _dungeon != null: return _dungeon
    return _terrain.get_world_3d() if _terrain != null and _terrain.is_inside_tree() else _terrain
func get_npc_affection(other: Node): return NpcRelationships.get_score(self,other)
func set_npc_affection(other: Node, value: float) -> bool: return NpcRelationships.set_score(self,other,value)
func change_npc_affection(other: Node, amount: float) -> bool: return NpcRelationships.change_score(self,other,amount)

func is_in_combat() -> bool: return combat != null and combat.active

func _investigate_movement(delta: float) -> void:
    var local_point: Vector3 = combat.awareness.search_position()
    var world_point: Vector3 = _to_world(local_point)
    var target_point: Vector2 = Vector2(world_point.x, world_point.z)
    var distance: float = Vector2(world_position.x, world_position.z).distance_to(target_point)
    velocity.x = 0.0
    velocity.z = 0.0
    if distance < 1.0:
        rotation.y += delta * 0.6
        _play("idle")
        return
    var direction: Vector2 = _combat_chase_direction(target_point, delta)
    var speed: float = 1.65 * magic.get_effects().movement_multiplier()
    velocity.x = direction.x * speed
    velocity.z = direction.y * speed
    if not direction.is_zero_approx(): rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.y), minf(1.0, delta * 6.0))
    _play("walk" if not direction.is_zero_approx() else "idle")

func _fight_movement(delta: float):
    _action_remaining = maxf(0,_action_remaining-delta)
    velocity.x = 0
    velocity.z = 0
    var player_point = _to_world(combat.target.global_position)
    var point = Vector2(world_position.x,world_position.z)
    var target_point = Vector2(player_point.x,player_point.z)
    var facing = (target_point-point).normalized()
    rotation.y = lerp_angle(rotation.y,atan2(facing.x,facing.y),minf(1,delta*8))
    if combat.attacking or magic.is_casting() or _action_remaining > 0: return # Hold combat movement during real spell preparation as well as physical attacks.
    if global_position.distance_to(combat.target.global_position) <= combat.get_attack_reach()*.85:
        _play("idle")
        return
    var direction = _combat_chase_direction(target_point,delta)
    if direction.is_zero_approx():
        _play("idle")
        return
    var speed: float = 3.0 * magic.get_effects().movement_multiplier() # Apply timed movement effects to collision-backed combat pursuit.
    velocity.x = direction.x * speed # Use the shared magic-adjusted chase speed.
    velocity.z = direction.y * speed # Keep both horizontal chase axes under the same timed effect.
    _play("run")

func _combat_chase_direction(target: Vector2, delta: float) -> Vector2:
    var point = Vector2(world_position.x,world_position.z)
    if _dungeon != null:
        _combat_path_timer -= delta
        if _combat_path_timer <= 0:
            _combat_path_timer = .5
            _combat_path = _cave_chase_path(point,target)
        while not _combat_path.is_empty() and point.distance_to(_combat_path[0]) < .5:
            _combat_path.pop_front()
        if not _combat_path.is_empty(): target = _combat_path[0]
    var direct = (target-point).normalized()
    # Small dry-ground detours avoid shorelines, slopes and house footprints.
    for turn in [0.0,.65,-.65,1.3,-1.3]:
        var direction = direct.rotated(turn)
        if _walkable(point+direction*maxf(.6,3*delta)): return direction
    return Vector2.ZERO

func _cave_chase_path(start: Vector2, goal: Vector2) -> Array[Vector2]:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        return _profile__cave_chase_path(start, goal)
    var _profile_token = RuntimeProfiler.begin("npcs.cave_path")
    var _profile_result = _profile__cave_chase_path(start, goal)
    RuntimeProfiler.end(_profile_token)
    return _profile_result

func _profile__cave_chase_path(start: Vector2, goal: Vector2) -> Array[Vector2]:
    var result: Array[Vector2] = []
    var layout = _dungeon._layout
    var scale = DungeonGeometryBuilder.CELL_SIZE
    var offset = Vector2(layout.width,layout.height)*.5
    var first = Vector2i((start/scale+offset).floor())
    var last = Vector2i((goal/scale+offset).floor())
    if first == last or not layout.is_walkable(last): return result
    var queue: Array[Vector2i] = [first]
    var parents: Dictionary = {first:first}
    var cursor = 0
    while cursor < queue.size() and cursor < 512 and not parents.has(last):
        var cell = queue[cursor]
        cursor += 1
        for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
            var next = cell+step
            if layout.is_walkable(next) and not parents.has(next):
                parents[next] = cell
                queue.append(next)
    if not parents.has(last): return result
    var cell = last
    while cell != first:
        result.push_front((Vector2(cell)+Vector2(.5,.5)-offset)*scale)
        cell = parents[cell]
    result.append(goal)
    return result

func get_inventory() -> LootStorage: return _loot_record.inventory
func get_equipped_weapon() -> EquipmentDefinition:
    if equipment == null: return null
    equipment.sync_inventory()
    return equipment.weapon
func get_weapon_attack_action() -> String: return equipment.get_attack_action()

func trail_target(gap: float, follower: Vector2 = Vector2(INF,INF)) -> Vector2:
    var previous := Vector2(world_position.x,world_position.z)
    var remaining := gap
    var goal := previous
    var goal_index := 0
    for index in range(_travel_trail.size()-1,-1,-1):
        var point := _travel_trail[index]
        var distance := previous.distance_to(point)
        goal = point
        goal_index = index
        if distance >= remaining:
            goal = previous.lerp(point,remaining/maxf(distance,.001))
            break
        remaining -= distance
        previous = point
    # A lagging companion takes intermediate footsteps around bends.
    if follower.is_finite() and goal_index>2:
        var nearest := 0
        var closest := INF
        for index in range(goal_index+1):
            var distance := follower.distance_squared_to(_travel_trail[index])
            if distance < closest:
                closest = distance
                nearest = index
        if nearest+2 < goal_index: return _travel_trail[nearest+2]
    return goal

func _exit_tree() -> void:
    if is_instance_valid(_ragdoll): # Keep sibling corpse lifetime tied to the persistent actor's streaming lifetime.
        _ragdoll.queue_free() # Prevent orphaned ragdoll bodies after unloading an NPC.
    NearbyActorIndex.invalidate() # Force subsequent perception queries to release this actor.
    if home_routine != null: home_routine.persist() # Preserve household occupancy through ordinary population unloading.
    if _space == null: persist_journey()

func can_talk() -> bool: # Expose eligibility without leaking actor implementation to the dialogue UI.
    return is_inside_tree() and is_visible_in_tree() and can_process() and health != null and not health.is_dead() and get_relationship_species() in DIALOGUE_SPECIES and not is_in_combat() and not is_instance_valid(ferry_riding) # Restrict conversations to living peaceful dialogue-capable species.

func begin_dialogue(owner: Node) -> bool: # Reserve this speaker for one live conversation owner.
    if not can_talk() or (_dialogue_owner != null and _dialogue_owner.get_ref() != null): # Reject unavailable or already occupied actors.
        return false # Leave existing ownership intact.
    _dialogue_owner = weakref(owner) # Allow automatic recovery if the interface disappears.
    velocity = Vector3.ZERO # Stop current route movement immediately.
    return true # Confirm ownership to the menu controller.

func end_dialogue(owner: Node) -> void: # Release only the interface that owns this conversation.
    if _dialogue_owner != null and _dialogue_owner.get_ref() == owner: # Protect a different active conversation.
        _dialogue_owner = null # Resume ordinary NPC route updates.

func get_dialogue_terrain() -> InfiniteTerrain: # Expose geographical context through a bounded public accessor.
    return _terrain # Distinguish overworld actors from interior populations.

func get_dialogue_opening() -> String: return ""

func get_dialogue_title() -> String:
    return (get_relationship_species()+" "+role.trim_prefix("radiant_").replace("_"," ")).capitalize()

func set_encounter_destination(point: Vector2) -> void: # Steer a dedicated radiant actor using ordinary collision-backed NPC movement.
    if role not in ["radiant_challenger","temple_shadow_ninja"] or not point.is_finite(): # Keep directed steering separate from ordinary resident patrols.
        return # Preserve unrelated actors' authored routes.
    var current: Vector2 = Vector2(world_position.x, world_position.z) # Anchor the route to authoritative absolute actor state.
    route.assign([point, current]) # Follow the live destination without teleporting the actor.
    _waypoint = 0 # Direct the next actor update toward the event destination.
    _wait = 0.0 # Remove patrol waiting while approaching or leaving.
    _state = "run" # Make the actor visibly hurry toward the encounter.
    _advance_after_wait = false # Avoid advancing the patrol during event steering.

func set_household_home(definition: Dictionary) -> void: # Associate an existing ready resident with its real generated home.
    home_definition = definition.duplicate(true) # Retain independent ownership facts without keeping exterior nodes alive.
    if home_definition.is_empty() or health == null: return # Leave visitors, patrols and uninitialized actors unchanged.
    if not String(home_definition.get("business", "")).is_empty() and adventure != null and adventure.is_active():
        adventure.leave(false) # Restore an older recruited shopkeeper to their permanent business.
    if home_routine != null: return # Preserve an already configured household routine.
    home_routine = NpcHouseholdRoutine.new() # Compose one lightweight actor-local behavior.
    home_routine.configure(self, home_definition, _loot_record) # Restore the same persistent resident into its original household.
