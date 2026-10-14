extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
var _folder: String = "user://cambell-awakening-test-" + str(Time.get_ticks_usec())
var _game: Node3D
var _player: FirstPersonPlayer
var _terrain: InfiniteTerrain
var _story: LocketStory
var _awakening: CambellAwakening
var _beacons: TempleBeacons
var _messages: StoryMessage
var _interaction: TemplePodiumInteraction
var _dialogue: DialogueInteraction
var _save: SaveSystem
var _unrest: CambellUnrest
var _anchor: Vector3 = Vector3(100, 1000, 100)

class HeadlessDialogue extends DialogueInteraction:
    func _gameplay_active() -> bool:
        return _player.is_physics_processing() and not _player.get_health_state().is_dead()
class HeadlessPodium extends TemplePodiumInteraction:
    func _gameplay_active() -> bool:
        return _player.is_physics_processing() and not _player.get_health_state().is_dead()

func _initialize() -> void: run.call_deferred()

func run() -> void:
    await _spawn()
    _story.restore({"stage":LocketStoryState.Stage.TEMPLE_FOUND,"residents":["a","b","c"],"temple_id":"cambell_temple:0:0"})
    var shadow: Villager = _actor(12, "city_shadow", 7676, _anchor + Vector3(5, 0, 0))
    shadow.set_affection(176)
    assert(shadow.start_adventuring_with_player(_player))
    shadow.set_physics_process(false)
    var first: TemplePodium = _podium("cambell_temple:0:0", _anchor)
    _position(first)
    await physics_frame
    await physics_frame
    _interact()
    assert(_messages.is_open() and paused)
    assert(_messages._text.text.contains("locket grows warm") and _messages._text.text.contains("You remembered"))
    assert(_messages._text.text.contains("Your shadow ninja") and _messages._text.text.contains("The Healer"))
    _messages.dismiss()
    assert(not paused and _awakening.progress.temples.size() == 1)
    var point: Vector3 = _terrain.local_to_world_position(_player.global_position)
    _unrest._watch_temple(point)
    await physics_frame
    _unrest._watch_temple(point)
    await physics_frame
    assert(_unrest._watchers.size() == 2 and _awakening.progress.watchers_seen)
    for watcher: Villager in _unrest._watchers:
        watcher.set_physics_process(false)
        assert(watcher.model_index == 12 and not watcher.combat.eligible(_player))
    var watcher: Villager = _unrest._watchers[0]
    _unrest._watch_temple(watcher.world_position + Vector3(1, 0, 0))
    assert(watcher.route[0].distance_to(Vector2(watcher.world_position.x, watcher.world_position.z)) > 20, "Watching figures must retreat when approached")
    var wizard: Villager = _actor(7, "resident", 7677, _anchor + Vector3(-5, 0, 0))
    _player.global_position = wizard.global_position + Vector3(0, 0, 2)
    _player.set_physics_process(true)
    assert(_dialogue.open_dialogue(wizard))
    var menu: DialogueMenu = _dialogue.get_node("Menu") as DialogueMenu
    assert(menu._choices.has(LocketStory.TOPIC_ID))
    _dialogue._speak(LocketStory.TOPIC_ID)
    assert(menu._response.text == CambellAwakening.DECREE and _awakening.progress.counsel)
    assert(menu._response.text.contains("name erased") and menu._response.text.contains("royal decree") and menu._response.text.contains("three different temples"))
    _dialogue.close_dialogue()
    _player.set_physics_process(false)
    var king: Villager = _actor(11, "city_king", 7678, _anchor + Vector3(-10, 0, 0))
    _story.progress.royal.king_id = str(king.get_social_record().npc_id)
    _story.progress.royal.defeated.assign(range(RoyalPermissionState.ZOMBIES))
    _player.global_position = king.global_position + Vector3(0, 0, 2)
    _player.set_physics_process(true)
    assert(_dialogue.open_dialogue(king))
    _dialogue._speak(LocketStory.TOPIC_ID)
    assert(menu._response.text == CambellAwakening.KING_REPLY)
    _dialogue.close_dialogue()
    _player.set_physics_process(false)
    var second: TemplePodium = _podium("cambell_temple:1:0", _anchor + Vector3(8, 0, 0))
    _position(second)
    await physics_frame
    await physics_frame
    _interact()
    assert(_messages._text.text.contains("The Tyrant") and _awakening.progress.temples.size() == 2)
    _messages.dismiss()
    assert(not _beacons.activate(first) and _awakening.progress.temples.size() == 2)
    assert(not _awakening.can_commune(first))
    assert(_unrest._spawn_attack(_anchor + Vector3(12, 0, 15)))
    assert(_unrest._zombies.size() == 3 and _awakening.progress.unrest_remaining == 150)
    for zombie: Villager in _unrest._zombies:
        zombie.set_physics_process(false)
        assert(zombie.model_index == 5 and zombie.combat.eligible(_player))
    var dead_id: String = str(_unrest._zombies[0].get_social_record().npc_id)
    _unrest._zombies[0].health.set_health(0)
    _player.set_physics_process(true)
    assert(_save.save_slot("quick"))
    _player.set_physics_process(false)
    var disk: Dictionary = _save.read_slot("quick")
    assert(disk.cambell_awakening.temples.size() == 2 and disk.cambell_awakening.counsel and disk.cambell_awakening.wave == 1)
    var bad: Dictionary = disk.duplicate(true)
    bad.temple_beacons.erase("cambell_temple:1:0")
    assert(not SaveFileJob.valid_state(bad))
    _awakening.restore({})
    assert(_awakening.progress.temples.size() == 2 and not _awakening.progress.counsel, "Older activated-beacon saves must migrate into the chapter")
    _awakening.restore(disk.cambell_awakening)
    _game.free()
    SaveSystem.requested_load = "quick"
    SaveSystem.requested_folder = _folder
    await _spawn()
    assert(_awakening.progress.temples.size() == 2 and _awakening.progress.counsel and _awakening.progress.watchers_seen)
    assert(LootSession.records[dead_id].health.is_dead() and _awakening.progress.wave == 1)
    var third: TemplePodium = _podium("cambell_temple:2:0", _anchor + Vector3(16, 0, 0))
    _position(third)
    await physics_frame
    await physics_frame
    _interact()
    assert(_messages._text.text.contains("The Prisoner") and _messages._text.text.contains("first king"))
    _messages.dismiss()
    assert(_awakening.progress.attack_interval() == 90 and _awakening.can_commune(third))
    var inventory: PlayerInventory = _player.get_node("PlayerInventory") as PlayerInventory
    assert(inventory.remove_item(StartingInventory.MYSTERIOUS_LOCKET_ID) == 1)
    assert(not _awakening.can_commune(third), "Speaking to Cambell requires the actual locket")
    assert(inventory.try_add_item(StartingInventory.MYSTERIOUS_LOCKET_ID, StartingInventory.MYSTERIOUS_LOCKET_NAME, StartingInventory.MYSTERIOUS_LOCKET_WEIGHT))
    _interact()
    assert(_interaction._prompt.text.contains("Listen To Cambell"))
    assert(_messages.is_open() and _messages._text.text == CambellAwakening.VOICE and _awakening.progress.communed)
    assert(not _awakening.commune(third) and _beacons._beams.size() == 3)
    _player.set_physics_process(true)
    assert(_save.save_slot("quick")) # Save while reading: the modal and chapter must restore safely.
    _game.free()
    assert(not paused)
    SaveSystem.requested_load = "quick"
    SaveSystem.requested_folder = _folder
    await _spawn()
    assert(_awakening.progress.communed and _beacons._beams.size() == 3 and not _messages.is_open())
    assert(_awakening.ask_wizard().contains("protector or prisoner"))
    _game.free()
    SaveSystem.requested_new_game = true
    SaveSystem.requested_folder = _folder
    await _spawn()
    assert(_awakening.progress.temples.is_empty() and _beacons.activated.is_empty())
    _game.free()
    var directory: DirAccess = DirAccess.open(_folder)
    for file: String in directory.get_files(): directory.remove(file)
    DirAccess.remove_absolute(_folder)
    print("PASS awakening chapter: first whisper and recruited ninja, physical retreating watchers, wizard decree dialogue, three distinct accounts, real zombie ambush, escalating intervals, locket communion, persistent progress and beam migration")
    quit()

func _spawn() -> void:
    _game = GAME.instantiate() as Node3D
    (_game.get_node("Dialogue Interaction") as DialogueInteraction).set_script(HeadlessDialogue)
    (_game.get_node("TemplePodiumInteraction") as TemplePodiumInteraction).set_script(HeadlessPodium)
    (_game.get_node("SaveSystem") as SaveSystem).folder = _folder
    root.add_child(_game)
    _save = _game.get_node("SaveSystem") as SaveSystem
    while not _save.ready_to_save: await physics_frame
    _player = _game.get_node("DynamicEntities/Player") as FirstPersonPlayer
    _player.set_physics_process(false)
    _terrain = _game.get_node("World/Terrain") as InfiniteTerrain
    _story = _game.get_node("LocketStory") as LocketStory
    _awakening = _game.get_node("CambellAwakening") as CambellAwakening
    _beacons = _game.get_node("World/TempleBeacons") as TempleBeacons
    _messages = _game.get_node("StoryMessage") as StoryMessage
    _interaction = _game.get_node("TemplePodiumInteraction") as TemplePodiumInteraction
    _dialogue = _game.get_node("Dialogue Interaction") as DialogueInteraction
    _unrest = _game.get_node("CambellUnrest") as CambellUnrest
    var floor_body: StaticBody3D = StaticBody3D.new()
    var shape: BoxShape3D = BoxShape3D.new()
    shape.size = Vector3(140, 0.2, 140)
    var collider: CollisionShape3D = CollisionShape3D.new()
    collider.shape = shape
    floor_body.add_child(collider)
    _game.get_node("World").add_child(floor_body)
    floor_body.global_position = _terrain.world_to_local_position(_anchor - Vector3.UP * 0.1)

func _podium(identity: String, point: Vector3) -> TemplePodium:
    var podium: TemplePodium = TemplePodium.new()
    podium.temple_id = identity
    _game.get_node("World").add_child(podium)
    podium.global_position = _terrain.world_to_local_position(point)
    return podium

func _actor(model: int, role: String, seed_value: int, point: Vector3) -> Villager:
    var actor: Villager = RoyalSiegeActor.new()
    actor.set_meta("siege_side", "messenger")
    var route: Array[Vector2] = [Vector2(point.x, point.z), Vector2(point.x, point.z + 1)]
    actor.configure(_terrain, {"model":model,"role":role,"seed":seed_value,"route":route,"start":0})
    actor.world_position = point
    _game.get_node("DynamicEntities").add_child(actor)
    actor._synchronize_world_position()
    actor.set_affection(100)
    actor.set_physics_process(false)
    return actor

func _position(podium: TemplePodium) -> void:
    _player.global_position = podium.global_position + Vector3(0, 0, 2)
    _player.get_view_camera().look_at(podium.global_position + Vector3.UP * 0.8)

func _interact() -> void:
    var event: InputEventAction = InputEventAction.new()
    event.action = "Interact"
    event.pressed = true
    _player.set_physics_process(true)
    _interaction._process(0.2)
    _interaction._unhandled_input(event)
    _player.set_physics_process(false)
