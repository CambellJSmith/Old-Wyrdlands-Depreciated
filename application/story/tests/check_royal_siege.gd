extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
var _folder: String = "user://royal-siege-test-" + str(Time.get_ticks_usec())
var _game: Node3D
var _save: SaveSystem
var _story: LocketStory
var _siege: RoyalSiegeDirector
var _player: FirstPersonPlayer
var _terrain: InfiniteTerrain
var _dialogue: DialogueInteraction
var _cities: CityTravel
var _interiors: BuildingInteriors
var _gate: Vector3 = Vector3(700, 200.05, 700)

class HeadlessDialogue extends DialogueInteraction:
    func _gameplay_active() -> bool:
        return is_instance_valid(_player) and _player.is_physics_processing() and not _player.get_health_state().is_dead()

func _initialize() -> void: run.call_deferred()

func run() -> void:
    await _spawn()
    for id: String in ["a", "b", "c"]: _story.progress.meet_resident(id)
    assert(_story.progress.ask_resident("c") and _story.progress.reveal())
    assert(LocketStory.WIZARD_REPLY.contains("royally protected") and LocketStory.WIZARD_REPLY.contains("permission from the king"))
    assert(not _story.discover_temple("protected-shrine"))
    var king: Villager = await _enter_court()
    _player.global_position = king.global_position + Vector3(0, 0, -2.5)
    assert(_dialogue.open_dialogue(king))
    var menu: DialogueMenu = _dialogue.get_node("Menu") as DialogueMenu
    assert(menu._visible_topics.front() == LocketStory.TOPIC_ID)
    _dialogue._speak(LocketStory.TOPIC_ID)
    assert(menu._response.text == RoyalSiegeDirector.REFUSAL)
    assert(_story.progress.royal.stage == RoyalPermissionState.Stage.REFUSED)
    assert(_save.save_slot("quick"))
    assert(_save.read_slot("quick").locket_story.royal.stage == RoyalPermissionState.Stage.REFUSED)
    for frame: int in range(180):
        await physics_frame
        if is_instance_valid(_siege._herald): break
    assert(is_instance_valid(_siege._herald))
    var beginning: Vector3 = _siege._herald.global_position
    assert(await _wait_stage(RoyalPermissionState.Stage.ALARM))
    assert(beginning.distance_to(_siege._herald.global_position) > 5.0, "The guard must physically run into court")
    assert(menu._response.text == RoyalSiegeDirector.ALARM)
    assert(_save.save_slot("quick"))
    assert(_save.read_slot("quick").locket_story.royal.stage == RoyalPermissionState.Stage.ALARM)
    _dialogue.close_dialogue()
    assert(await _wait_stage(RoyalPermissionState.Stage.DEFENDING))
    assert(_story.progress.royal.stage == RoyalPermissionState.Stage.DEFENDING)
    assert(_dialogue._context.is_empty())
    await _interiors._leave_room()
    await _cities.leave()
    await _ground()
    _player.global_position = _terrain.world_to_local_position(_gate + Vector3(12, 0, -12))
    assert(await _wait_fighters(24), "All eighteen zombies and six royal guards must materialize")
    var zombie_count: int = 0
    var knight_count: int = 0
    for actor: Villager in _siege._fighters.values():
        if actor.get_meta("siege_side") == "undead": zombie_count += 1
        else: knight_count += 1
    assert(zombie_count == 18 and knight_count == 6)
    var zombie: Villager = _siege._fighters.z0
    var knight: Villager = _siege._fighters.g0
    assert(zombie.combat.eligible(knight) and knight.combat.eligible(zombie))
    assert(not knight.combat.eligible(_player))
    for actor: Villager in _siege._fighters.values(): actor.set_physics_process(false)
    zombie.health.apply_damage(7.0)
    var wound: float = zombie.health.get_health()
    _siege._fighters.z1.health.set_health(0)
    assert(_story.progress.royal.defeated == [1])
    assert(_story.progress.royal.stage == RoyalPermissionState.Stage.DEFENDING)
    assert(_save.save_slot("quick"))
    var partial: Dictionary = _save.read_slot("quick")
    assert(partial.locket_story.royal.defeated.size() == 1 and int(partial.locket_story.royal.defeated[0]) == 1)
    _game.free()
    SaveSystem.requested_load = "quick"
    SaveSystem.requested_folder = _folder
    await _spawn()
    await _ground()
    assert(_story.progress.royal.stage == RoyalPermissionState.Stage.DEFENDING)
    assert(await _wait_fighters(23))
    assert(not _siege._fighters.has("z1"), "Reload must not resurrect killed zombies")
    assert(is_equal_approx(_siege._fighters.z0.health.get_health(), wound))
    for actor: Villager in _siege._fighters.values(): actor.set_physics_process(false)
    for key: String in _siege._fighters.keys():
        if key.begins_with("z"): _siege._fighters[key].health.set_health(0)
    assert(_story.progress.royal.stage == RoyalPermissionState.Stage.VICTORY)
    assert(not _story.discover_temple("protected-shrine"))
    var reporter_start: Vector3 = Vector3.ZERO
    for frame: int in range(120):
        await physics_frame
        if is_instance_valid(_siege._reporter):
            reporter_start = _siege._reporter.global_position
            break
    assert(is_instance_valid(_siege._reporter))
    assert(await _wait_stage(RoyalPermissionState.Stage.REPORT_REQUESTED))
    assert(reporter_start.distance_to(_siege._reporter.global_position) > 1.0)
    menu = _dialogue.get_node("Menu") as DialogueMenu
    assert(menu._response.text == RoyalSiegeDirector.REPORT)
    _dialogue.close_dialogue()
    assert(_save.save_slot("quick"))
    assert(_save.read_slot("quick").locket_story.royal.stage == RoyalPermissionState.Stage.REPORT_REQUESTED)
    # Reconstruct a victory with every original defender dead: a living relief knight must still bring the report.
    _story.progress.royal.stage = RoyalPermissionState.Stage.VICTORY
    for actor: Villager in _siege._fighters.values():
        if actor.get_meta("siege_side", "") == "royal": actor.health.set_health(0)
    _siege._retire_battle()
    assert(_save.save_slot("quick"))
    _game.free()
    SaveSystem.requested_load = "quick"
    SaveSystem.requested_folder = _folder
    await _spawn()
    await _ground()
    for frame: int in range(120):
        await physics_frame
        if is_instance_valid(_siege._reporter): break
    assert(is_instance_valid(_siege._reporter) and _siege._reporter.role == "royal_relief")
    var first_relief: String = str(_siege._reporter.get_social_record().npc_id)
    _siege._reporter.health.set_health(0)
    assert(await _wait_stage(RoyalPermissionState.Stage.REPORT_REQUESTED))
    assert(_siege._reporter.role == "royal_relief" and str(_siege._reporter.get_social_record().npc_id) != first_relief)
    menu = _dialogue.get_node("Menu") as DialogueMenu
    assert(menu._response.text == RoyalSiegeDirector.REPORT)
    _dialogue.close_dialogue()
    king = await _enter_court()
    _player.global_position = king.global_position + Vector3(0, 0, -2.5)
    assert(_dialogue.open_dialogue(king))
    var guard_record: Dictionary = LootSession.records["npc:city_knight:9:900400"]
    assert(not _story.progress.royal.positions.has("g0"))
    var home_state: Dictionary = guard_record.get("household", {}).duplicate(true)
    _siege.prepare_city_entry(300)
    assert(guard_record.get("household", {}) == home_state, "Subsequent visits must preserve normal castle life")
    var shadow: Villager
    for child: Node in _cities.active.get_children():
        if child is Villager and child.role == "city_shadow": shadow = child as Villager
    assert(shadow != null)
    shadow.set_affection(20)
    var permission_events: Array[bool] = []
    _story.temple_permission_changed.connect(func(granted: bool) -> void: permission_events.append(granted))
    var replace_shadow: bool = "--dead-shadow" in OS.get_cmdline_user_args()
    if replace_shadow: shadow.health.set_health(0)
    _dialogue._speak(LocketStory.TOPIC_ID)
    if replace_shadow:
        assert(shadow.health.is_dead(), "Assignment must not resurrect the original ninja")
        for child: Node in _cities.active.get_children():
            if child is Villager and child.role == "royal_shadow": shadow = child as Villager
        assert(shadow.role == "royal_shadow" and not shadow.health.is_dead())
    assert(permission_events == [true], "The king must notify every loaded temple when granting permission")
    assert(shadow.get_affection() == NpcAdventureCompanion.AFFECTION_THRESHOLD + 1.0)
    assert(shadow.can_adventure_with_player(_player) and not shadow.is_adventuring_with_player())
    assert(menu._response.text == RoyalSiegeDirector.PERMISSION)
    assert(_story.progress.royal.stage == RoyalPermissionState.Stage.PERMITTED)
    assert(not menu._choices.has(LocketStory.TOPIC_ID))
    assert(_story.discover_temple("protected-shrine"))
    _dialogue.close_dialogue()
    assert(_save.save_slot("quick"))
    var complete: Dictionary = _save.read_slot("quick")
    assert(complete.locket_story.royal.stage == RoyalPermissionState.Stage.PERMITTED)
    assert(complete.locket_story.temple_id == "protected-shrine")
    await _interiors._leave_room()
    _player.global_position = shadow.global_position + Vector3(0, 0, 2)
    assert(_dialogue.open_dialogue(shadow))
    assert(menu._choices.has(DialogueInteraction.ADVENTURE_TOPIC_ID))
    _dialogue._speak(DialogueInteraction.ADVENTURE_TOPIC_ID)
    _dialogue._resolve_adventure_invitation(true)
    assert(shadow.is_adventuring_with_player())
    _dialogue.close_dialogue()
    assert(_save.save_slot("quick"))
    var shadow_record: Dictionary = _save.read_slot("quick").loot[shadow.get_social_record().npc_id]
    assert(shadow_record[NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY] and shadow_record[NpcAdventureCompanion.RECORD_KEY])
    assert(shadow_record.affection.get_score() == NpcAdventureCompanion.AFFECTION_THRESHOLD + 1.0)
    await _cities.leave()
    assert(is_instance_valid(shadow) and shadow.is_adventuring_with_player())
    _game.free()
    _cleanup()
    print("PASS royal siege: king refusal, real running alarm guard, royal orders, 18 zombies versus six original knights, partial-battle restart and wounds, no resurrection, running victory messenger, victory reload and relief after all knights die, king gratitude and persistent temple permission")
    quit()

func _spawn() -> void:
    _game = GAME.instantiate() as Node3D
    (_game.get_node("Dialogue Interaction") as DialogueInteraction).set_script(HeadlessDialogue)
    (_game.get_node("SaveSystem") as SaveSystem).folder = _folder
    root.add_child(_game)
    _save = _game.get_node("SaveSystem") as SaveSystem
    while not _save.ready_to_save: await physics_frame
    _story = _game.get_node("LocketStory") as LocketStory
    _siege = _game.get_node("RoyalSiege") as RoyalSiegeDirector
    _player = _game.get_node("DynamicEntities/Player") as FirstPersonPlayer
    _terrain = _game.get_node("World/Terrain") as InfiniteTerrain
    _gate.y = _terrain.get_height_at(Vector2(_gate.x, _gate.z)) + 80.0 # Isolate the battle fixture above procedural terrain.
    _dialogue = _game.get_node("Dialogue Interaction") as DialogueInteraction
    _interiors = _game.get_node("BuildingInteriors") as BuildingInteriors
    _cities = _game.get_node("CityTravel") as CityTravel
    (get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle).set_time_of_day_hours(10)
    (get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle).set_speed_multiplier(0)

func _enter_court() -> Villager:
    var definition: Dictionary = {"seed":300, "position":Vector2.ZERO, "height":0.0, "yaw":0.0, "houses":[]}
    await _cities.enter(definition, Vector2i.ZERO, _terrain.world_to_local_position(_gate))
    var king: Villager
    for child: Node in _cities.active.get_children():
        if child is Villager and child.role == "city_king": king = child as Villager
    assert(king != null)
    await _interiors._enter_room(_cities.active.get_node("CityCastle") as Node3D)
    for frame: int in range(6000):
        await physics_frame
        if king.home_routine.is_materialized() and king.home_routine.pose.activity == "sit": return king
    assert(false, "King did not reach the throne")
    return king

func _ground() -> void:
    _player.set_physics_process(false)
    var ground: StaticBody3D = StaticBody3D.new()
    ground.name = "Battle Test Ground"
    var shape: BoxShape3D = BoxShape3D.new()
    shape.size = Vector3(80, 0.2, 120)
    var collider: CollisionShape3D = CollisionShape3D.new()
    collider.shape = shape
    ground.add_child(collider)
    _game.get_node("DynamicEntities").add_child(ground)
    ground.global_position = _terrain.world_to_local_position(_gate - Vector3.UP * 0.15)
    await physics_frame
    await physics_frame
    _player.global_position = _terrain.world_to_local_position(_gate + Vector3(12, 0.1, -12))
    _player.velocity = Vector3.ZERO
    _player.set_physics_process(true)

func _wait_stage(value: RoyalPermissionState.Stage) -> bool:
    for frame: int in range(6000):
        await physics_frame
        if _story.progress.royal.stage == value: return true
        if frame == 1200 and is_instance_valid(_siege._reporter): print("REPORT PROGRESS ", _siege._reporter.world_position, " player ", _terrain.local_to_world_position(_player.global_position), " path ", _siege._approach._path, " index ", _siege._approach._index)
    print("STUCK ROYAL STAGE ", _story.progress.royal.stage, " wanted ", value, " herald ", _siege._herald, " reporter ", _siege._reporter)
    if is_instance_valid(_siege._reporter): print("REPORT POS ", _siege._reporter.world_position, " PLAYER ", _terrain.local_to_world_position(_player.global_position), " ARRIVED ", _siege._arrived, " PATH ", _siege._approach._path, " INDEX ", _siege._approach._index)
    return false

func _wait_fighters(count: int) -> bool:
    for frame: int in range(1200):
        await physics_frame
        for actor: Villager in _siege._fighters.values(): actor.set_physics_process(false) # Hold battle damage deterministic while checking exact save restoration.
        if _siege._fighters.size() >= count: return true
    print("FIGHTERS ", _siege._fighters.keys())
    return false

func _cleanup() -> void:
    var directory: DirAccess = DirAccess.open(_folder)
    if directory == null: return
    for file: String in directory.get_files(): directory.remove(file)
    DirAccess.remove_absolute(_folder)
