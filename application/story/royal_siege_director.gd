extends Node
class_name RoyalSiegeDirector
## Orchestrate the court interruption, persistent gate battle and royal warrant.

const REFUSAL: String = "No. Cambell's temples are under royal protection. I will not permit a stranger to disturb them, whatever trinket they carry."
const ALARM: String = "Guard: Your Majesty! A large group of zombies is attacking the town! The knights are fighting outside the gate!\n\nKing: Then we have no time for this dispute. You and my guards will go to the gates and fight them off. Defend my people!"
const REPORT: String = "The last zombie has fallen. The city is safe! Return to the king and tell him we have driven off the attack."
const PERMISSION: String = "You stood with my knights and helped save this city. You have my thanks. I grant you royal permission to investigate and work with the temples of Cambell. I also assign one of my shadow ninjas to accompany you. They await you in the castle courtyard. Speak with them and invite them to join your party. May you find the answers you seek."

@onready var _story: LocketStory = $"../LocketStory"
@onready var _terrain: InfiniteTerrain = $"../World/Terrain"
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player"
@onready var _dialogue: DialogueInteraction = $"../Dialogue Interaction"
@onready var _interiors: BuildingInteriors = $"../BuildingInteriors"
@onready var _map: ExplorationTracker = $"../ExplorationMap"
var _actors: Node3D
var _fighters: Dictionary[String, Villager] = {}
var _herald: Villager
var _reporter: Villager
var _approach: RoyalApproach = RoyalApproach.new()
var _arrived: bool = false
var _elapsed: float = 0.0
var _report_goal: Vector3 = Vector3(INF, INF, INF)
var _report_repath: int = 0

func _ready() -> void:
    _actors = Node3D.new()
    _actors.name = "RoyalSiegeActors"
    get_node("../DynamicEntities").add_child(_actors)
    _restore.call_deferred()

func _restore() -> void:
    _sync_marker.call_deferred()
    _story.reconcile_known_temples.call_deferred() # Wait for the map's own deferred save restoration.

func state() -> RoyalPermissionState:
    return _story.progress.royal

func _cities() -> CityTravel:
    return get_node_or_null("../CityTravel") as CityTravel

func _in_castle() -> bool:
    var cities: CityTravel = _cities()
    return cities != null and cities.active != null and is_instance_valid(_interiors._active_exterior) and _interiors._active_exterior.name == CastleResidence.NAME

func topic_for(npc: Villager) -> String:
    if not is_instance_valid(npc) or not npc.can_talk() or npc.role != "city_king" or not _in_castle(): return ""
    var quest: RoyalPermissionState = state()
    if quest.stage != RoyalPermissionState.Stage.NONE and str(npc.get_social_record().get("npc_id", "")) != quest.king_id: return ""
    match quest.stage:
        RoyalPermissionState.Stage.NONE: return "May I Investigate Cambell's Protected Temples?"
        RoyalPermissionState.Stage.REFUSED: return "About Permission To Visit The Temples"
        RoyalPermissionState.Stage.ALARM: return "To The Gates!"
        RoyalPermissionState.Stage.DEFENDING: return "About The Zombie Attack"
        RoyalPermissionState.Stage.VICTORY: return "Have The Knights Reported Back?"
        RoyalPermissionState.Stage.REPORT_REQUESTED: return "The City Is Safe. The Zombies Are Defeated."
    return ""

func ask_king(npc: Villager) -> String:
    if topic_for(npc).is_empty(): return ""
    var quest: RoyalPermissionState = state()
    var identity: String = str(npc.get_social_record().get("npc_id", ""))
    match quest.stage:
        RoyalPermissionState.Stage.NONE:
            var cities: CityTravel = _cities()
            if quest.refuse(identity, cities.cell, int(cities.active.definition.seed), cities.return_position, cities.return_yaw): return REFUSAL
        RoyalPermissionState.Stage.REFUSED: return REFUSAL
        RoyalPermissionState.Stage.ALARM:
            if _begin_defense():
                _dialogue.close_dialogue.call_deferred()
                return "Go to the town gate. My guards will fight beside you."
        RoyalPermissionState.Stage.DEFENDING: return "The attack is not over. Go outside the town gate and help my knights defeat the zombies."
        RoyalPermissionState.Stage.VICTORY: return "Find the surviving knight outside the gate and hear his report, then return to me."
        RoyalPermissionState.Stage.REPORT_REQUESTED:
            if quest.permit(identity):
                _assign_shadow()
                _story.on_royal_permission_granted()
                _sync_marker()
                return PERMISSION
    return ""

func _assign_shadow() -> void:
    var city: CitySpace = _cities().active
    var shadow: Villager
    for child: Node in city.get_children():
        if child is Villager and child.role == "city_shadow" and not child.health.is_dead():
            shadow = child as Villager
            break
    if shadow == null:
        var route: Array[Vector2] = [Vector2(-12, -77), Vector2(12, -77), Vector2(12, -74), Vector2(-12, -74)]
        shadow = city._npc(12, "royal_shadow", state().city_seed + 901100, route, 0)
    shadow.get_social_record()[NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY] = true
    NpcAdventureCompanion.update_royal_recruitment(shadow, shadow.get_social_record())

func _begin_defense() -> bool:
    if not state().defend(): return false
    OddityHaptics.pattern([[0.2, 0.8, 0.2], [0.0, 0.0, 0.15], [0.2, 0.8, 0.2]], -1, true) # War drums.
    if is_instance_valid(_interiors._household_residents):
        for saved: Dictionary in _interiors._household_residents._residents:
            var guard: Villager = saved.actor as Villager
            if is_instance_valid(guard) and guard.role == "city_knight" and guard.home_routine != null:
                guard.home_routine.home["duty"] = "siege"
    _sync_marker()
    return true

func guard_is_deployed(seed_value: int) -> bool:
    return state().city_seed == seed_value and state().stage in [RoyalPermissionState.Stage.DEFENDING, RoyalPermissionState.Stage.VICTORY]

func prepare_city_entry(seed_value: int) -> void:
    if state().stage == RoyalPermissionState.Stage.NONE or state().city_seed != seed_value: return
    _retire_battle()
    for index: int in range(RoyalPermissionState.GUARDS):
        var key: String = "g%d" % index
        if not state().positions.has(key): continue # Leave ordinary castle routines untouched unless this knight deployed.
        var identity: String = "npc:city_knight:9:%d" % (seed_value + 900100 + index * 113)
        var record: Dictionary = LootSession.records.get(identity, {})
        if record.is_empty(): continue
        record.erase("household") # Returning soldiers rejoin their actual castle's current clock schedule.
        record["city_position"] = Vector3(-9 + index * 3, 0.04, -72)
        if record.health.is_dead(): record["position"] = record.city_position # Keep overworld corpse coordinates out of the city pocket.
        if state().stage >= RoyalPermissionState.Stage.REPORT_REQUESTED: state().positions.erase(key)

func _physics_process(delta: float) -> void:
    if is_instance_valid(_approach.actor): _arrived = _approach.tick(delta)

func _process(delta: float) -> void:
    _elapsed += delta
    if _elapsed < 0.25: return
    _elapsed = 0.0
    var quest: RoyalPermissionState = state()
    if quest.stage == RoyalPermissionState.Stage.ALARM and not _dialogue.is_dialogue_open() and (get_node("../SaveSystem") as SaveSystem).ready_to_save:
        _begin_defense() # Orders remain active when the player leaves with Goodbye or reloads after hearing them.
    if quest.stage == RoyalPermissionState.Stage.REFUSED:
        _court_interruption()
        return
    if quest.stage not in [RoyalPermissionState.Stage.DEFENDING, RoyalPermissionState.Stage.VICTORY]:
        if quest.stage == RoyalPermissionState.Stage.PERMITTED: _retire_battle()
        return
    if not _outside_ready(): return
    if _terrain.local_to_world_position(_player.global_position).distance_to(quest.gate) > 180.0:
        _retire_battle()
        return
    if quest.stage == RoyalPermissionState.Stage.DEFENDING: _spawn_battle()
    if quest.stage == RoyalPermissionState.Stage.VICTORY: _victory_report()

func _outside_ready() -> bool:
    var cities: CityTravel = _cities()
    var save: SaveSystem = get_node("../SaveSystem") as SaveSystem
    return save.ready_to_save and _terrain.can_process() and _player.is_physics_processing() and (cities == null or cities.active == null) and _interiors._active_room == null

func _court_interruption() -> void:
    if not _in_castle():
        if is_instance_valid(_herald): _herald.queue_free()
        _herald = null
        _approach.release()
        return
    var observer: HouseholdInteriorResidents = _interiors._household_residents
    var king: Villager
    for saved: Dictionary in observer._residents:
        var candidate: Villager = saved.actor as Villager
        if is_instance_valid(candidate) and str(candidate.get_social_record().get("npc_id", "")) == state().king_id: king = candidate; break
    if king == null or not king.home_routine.is_materialized() or king.health.is_dead(): return
    if not is_instance_valid(_herald):
        _herald = RoyalSiegeActor.new()
        _herald.name = "Royal Alarm Guard"
        _herald.set_meta("siege_side", "messenger")
        var spawn: Vector3 = _interiors._active_room.get_meta("spawn_position")
        var route: Array[Vector2] = [Vector2(spawn.x, spawn.z), Vector2(spawn.x, spawn.z + 1)]
        _herald.configure_space(observer, {"model":9, "role":"royal_herald", "seed":state().city_seed + 901000, "route":route})
        _herald.world_position = spawn
        observer.add_child(_herald)
        _herald._synchronize_world_position()
        _herald.set_affection(100)
        var target: Vector3 = observer.navigation.nearest(king.world_position + Vector3(1.8, 0, -0.8))
        var occupants: Array[Vector3] = [observer.to_local(_player.global_position), king.world_position]
        _approach.start(_herald, observer, observer.navigation.path_avoiding(spawn, target, occupants))
        _arrived = false
    var audience: bool = _dialogue.get_speaker() == king
    if _arrived and not audience and not _dialogue.is_dialogue_open(): audience = _dialogue.open_dialogue(king)
    if _arrived and audience and state().alert():
        _approach.release()
        _herald.set_physics_process(false)
        _dialogue.show_story_response(king, ALARM)

func _spawn_battle() -> void:
    var created: int = 0
    for index: int in range(RoyalPermissionState.GUARDS + RoyalPermissionState.ZOMBIES):
        var guard: bool = index < RoyalPermissionState.GUARDS
        var slot: int = index if guard else index - RoyalPermissionState.GUARDS
        var key: String = ("g" if guard else "z") + str(slot)
        if is_instance_valid(_fighters.get(key)): continue
        if not guard and state().defeated.has(slot): continue
        var seed_value: int = state().city_seed + 900100 + slot * 113 if guard else posmod(hash("royal-zombie:%d:%d" % [state().city_seed, slot]), 2147483647)
        var role_value: String = "city_knight" if guard else "royal_zombie"
        var model: int = 9 if guard else 5
        var identity: String = "npc:%s:%d:%d" % [role_value, model, seed_value]
        var record: Dictionary = LootSession.records.get(identity, {})
        if not record.is_empty() and record.health.is_dead():
            if not guard: state().mark_dead(slot)
            continue
        var forward: Vector3 = -Basis(Vector3.UP, state().yaw).z
        var right: Vector3 = Basis(Vector3.UP, state().yaw).x
        var proposed: Vector3 = state().gate + forward * (7.0 + float(slot / 3) * 2.6 if guard else 16.0 + float(slot / 3) * 2.6) + right * float(slot % 3 - 1) * 2.6
        var point: Vector3 = RoyalBattlePlacement.point(_terrain, _player, state().positions.get(key, proposed))
        if not point.is_finite(): point = RoyalBattlePlacement.nearby(_terrain, _player, proposed)
        if not point.is_finite(): continue
        var fighter: Villager = _spawn_fighter(key, model, role_value, seed_value, point, "royal" if guard else "undead")
        if not guard: fighter.health.died.connect(_zombie_died.bind(slot))
        created += 1
        if created >= 3: break # Spread imported models and collider installation over bounded updates.
    _assign_opponents()

func _assign_opponents() -> void:
    for actor: Villager in _fighters.values():
        if not is_instance_valid(actor) or actor.health.is_dead(): continue
        var nearest: Villager
        var distance: float = INF
        for other: Villager in _fighters.values():
            if not is_instance_valid(other) or other.health.is_dead() or actor.get_meta("siege_side") == other.get_meta("siege_side"): continue
            var value: float = actor.global_position.distance_squared_to(other.global_position)
            if value < distance: nearest = other; distance = value
        if nearest != null and (not actor.combat.eligible(actor.combat.target) or actor.combat.target.is_in_group("player")):
            actor.combat.cancel()
            actor.combat.target = nearest

func _spawn_fighter(key: String, model: int, role_value: String, seed_value: int, point: Vector3, side: String) -> Villager:
    var fighter: Villager = RoyalSiegeActor.new()
    fighter.name = "Royal Knight" if side == "royal" else "Siege Zombie"
    fighter.set_meta("siege_side", side)
    var route: Array[Vector2] = [Vector2(point.x, point.z), Vector2(point.x + 0.5, point.z)]
    fighter.configure(_terrain, {"model":model, "role":role_value, "seed":seed_value, "route":route, "start":0})
    fighter.world_position = point
    _actors.add_child(fighter)
    fighter._synchronize_world_position()
    fighter.set_affection(100 if side == "royal" else AffectionState.HATE)
    _fighters[key] = fighter
    return fighter

func _zombie_died(index: int) -> void:
    if state().mark_dead(index):
        if state().stage == RoyalPermissionState.Stage.VICTORY: OddityHaptics.pattern([[0.4, 0.4, 0.12], [0.0, 0.0, 0.07], [0.5, 0.5, 0.12], [0.0, 0.0, 0.07], [0.9, 0.9, 0.45]]) # The city is saved.
        _sync_marker()

func _victory_report() -> void:
    if is_instance_valid(_reporter) and _reporter.health.is_dead():
        _approach.release()
        _reporter = null
    if not is_instance_valid(_reporter):
        for fighter: Villager in _fighters.values():
            if is_instance_valid(fighter) and not fighter.health.is_dead() and fighter.get_meta("siege_side", "") == "royal":
                _reporter = fighter
                break
        if not is_instance_valid(_reporter):
            for index: int in range(RoyalPermissionState.GUARDS):
                var seed_value: int = state().city_seed + 900100 + index * 113
                var record: Dictionary = LootSession.records.get("npc:city_knight:9:%d" % seed_value, {})
                if record.is_empty() or record.health.is_dead(): continue
                var proposed: Vector3 = state().positions.get("g%d" % index, state().gate)
                var point: Vector3 = RoyalBattlePlacement.point(_terrain, _player, proposed)
                if not point.is_finite(): continue
                _reporter = _spawn_fighter("g%d" % index, 9, "city_knight", seed_value, point, "royal")
                break
        if not is_instance_valid(_reporter):
            var point: Vector3 = RoyalBattlePlacement.nearby(_terrain, _player, state().gate + -Basis(Vector3.UP, state().yaw).z * 5)
            if not point.is_finite(): return
            var relief_seed: int = state().city_seed + 901001
            while LootSession.records.has("npc:royal_relief:9:%d" % relief_seed) and LootSession.records["npc:royal_relief:9:%d" % relief_seed].health.is_dead():
                relief_seed += 1
            if is_instance_valid(_fighters.get("r")): _fighters.r.queue_free()
            _reporter = _spawn_fighter("r", 9, "royal_relief", relief_seed, point, "royal")
        _reporter.combat.cancel()
        _arrived = false
    if _arrived and _reporter.global_position.distance_to(_player.global_position) <= 4.0 and _dialogue.open_dialogue(_reporter):
        state().request_report()
        _dialogue.show_story_response(_reporter, REPORT)
        _approach.release()
        _sync_marker()
        return
    if not _dialogue.is_dialogue_open():
        var target: Vector3 = _terrain.local_to_world_position(_player.global_position)
        if not is_instance_valid(_approach.actor) or target.distance_to(_report_goal) > 2.0 or Time.get_ticks_msec() - _report_repath > 2000:
            var path: PackedVector3Array = PackedVector3Array()
            for offset: Vector3 in [Vector3(1.8, 0, 0), Vector3(-1.8, 0, 0), Vector3(0, 0, 1.8), Vector3(0, 0, -1.8)]:
                path = RoyalBattlePlacement.route(_terrain, _player, _reporter, target + offset)
                if not path.is_empty(): break
            _approach.start(_reporter, null, path)
            _report_goal = target
            _report_repath = Time.get_ticks_msec()

func persist() -> void:
    for key: String in _fighters:
        var fighter: Villager = _fighters[key]
        if is_instance_valid(fighter): state().positions[key] = fighter.world_position

func _retire_battle() -> void:
    persist()
    _approach.release()
    for fighter: Villager in _fighters.values():
        if is_instance_valid(fighter): fighter.free()
    _fighters.clear()
    _reporter = null
    _arrived = false

func _sync_marker() -> void:
    if not is_instance_valid(_map): return
    if state().stage in [RoyalPermissionState.Stage.DEFENDING, RoyalPermissionState.Stage.VICTORY]:
        _map.add_marker("royal_siege", "Defend The City" if state().stage == RoyalPermissionState.Stage.DEFENDING else "Speak To The Knight", Vector2(state().gate.x, state().gate.z), "quest")
    else: _map.record.remove_marker("royal_siege")

func _exit_tree() -> void:
    _approach.release()
