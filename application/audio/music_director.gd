extends Node
## Persistent score director: two streaming decks, bounded polling and stable context changes.
const Score = preload("res://application/audio/music_library.gd")
const FADE_SECONDS := 3.0
const COMBAT_RELEASE := 8.0
var current_track: String = ""
var _decks: Array[AudioStreamPlayer] = []
var _front: int = 0
var _fade: Tween
var _cinematic: bool = false
var _poll: float = 0.0
var _candidate: String = ""
var _candidate_age: float = 0.0
var _combat_remaining: float = 0.0
var _previous_health: float = -1.0
var _last_player: int = 0
var _resume_positions: Dictionary = {}

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    MenuSettings.load_preferences()
    for stream: AudioStreamOggVorbis in Score.TRACKS.values():
        stream.loop = true
    for index in range(2):
        var deck := AudioStreamPlayer.new()
        deck.name = "ScoreDeck%d" % index
        deck.bus = &"Menu Music"
        deck.volume_db = -60.0
        add_child(deck)
        _decks.append(deck)
    play_track("title")

func _process(delta: float) -> void:
    # Music continues while paused; world and danger state remain frozen.
    if get_tree().paused or _cinematic: return
    _combat_remaining = maxf(0.0, _combat_remaining - delta)
    _poll += delta
    if _poll < 0.5: return
    var elapsed := _poll
    _poll = 0.0
    var next := choose_context(_snapshot())
    if next != _candidate:
        _candidate = next
        _candidate_age = 0.0
    else:
        _candidate_age += elapsed
    # Danger/death/title react at once. Geographic boundaries must stay stable for two seconds.
    if next in ["combat", "siege", "death", "title"] or _candidate_age >= 2.0:
        play_track(next)

static func choose_context(s: Dictionary) -> String:
    if not s.get("playing", false): return "title"
    if s.get("dead", false): return "death"
    if s.get("siege", false): return "siege"
    if s.get("combat", false): return "combat"
    if s.get("victory", false): return "victory"
    if s.get("suspicious", false): return "stealth"
    if s.get("dungeon", false): return "dungeon"
    var room: String = s.get("room", "")
    if not room.is_empty(): return room
    if s.get("city", false): return "city"
    if s.get("water", false): return "water"
    var landmark: String = s.get("landmark", "")
    if not landmark.is_empty(): return landmark
    var biome: String = s.get("biome", "wilderness")
    if biome != "wilderness": return biome
    if s.get("night", false): return "night"
    return "wilderness"

func play_track(id: String) -> void:
    if id == current_track or not Score.TRACKS.has(id): return
    if is_instance_valid(_fade): _fade.kill()
    var outgoing := _decks[_front]
    if not current_track.is_empty() and outgoing.playing:
        _resume_positions[current_track] = outgoing.get_playback_position()
    _front = 1 - _front
    var incoming := _decks[_front]
    incoming.stop()
    incoming.stream = Score.TRACKS[id]
    incoming.volume_db = -60.0
    # Resume exploration sentences after brief interruptions; danger cues begin at their opening.
    var position: float = float(_resume_positions.get(id, 0.0)) if id not in ["combat", "siege", "death", "victory"] else 0.0
    incoming.play(fmod(position, incoming.stream.get_length()))
    current_track = id
    _fade = create_tween().set_parallel(true)
    _fade.tween_property(outgoing, "volume_db", -60.0, FADE_SECONDS)
    _fade.tween_property(incoming, "volume_db", -3.0, FADE_SECONDS)
    _fade.chain().tween_callback(outgoing.stop)

func set_cinematic(enabled: bool) -> void:
    _cinematic = enabled
    if not enabled: return
    if is_instance_valid(_fade): _fade.kill()
    for deck in _decks: deck.stop()
    current_track = ""
    _candidate = ""
    _candidate_age = 0.0

func _snapshot() -> Dictionary:
    var player = get_tree().get_first_node_in_group("player")
    if not is_instance_valid(player):
        _last_player = 0
        _previous_health = -1.0
        _combat_remaining = 0.0
        return {}
    if _last_player != player.get_instance_id():
        _last_player = player.get_instance_id()
        _previous_health = -1.0
        _combat_remaining = 0.0
        _resume_positions.clear()
    var game = player.get_parent().get_parent()
    var health = player.get_health_state()
    var s := {"playing": true, "dead": health.is_dead()}
    if _previous_health >= 0.0 and health.get_health() < _previous_health:
        _combat_remaining = COMBAT_RELEASE
    _previous_health = health.get_health()
    for body: Node3D in NearbyActorIndex.nearby(get_tree(), player.global_position, 60.0):
        var combat = body.get_node_or_null("Combat")
        if combat == null or combat.health == null or combat.health.is_dead() or not body.is_visible_in_tree() or not body.can_process() or not combat.eligible(player): continue
        if combat.active and combat.target == player: _combat_remaining = COMBAT_RELEASE
        elif combat.awareness.player == player and (combat.awareness.suspicion > 0.1 or combat.awareness.search_remaining > 0.0): s["suspicious"] = true
    s["combat"] = _combat_remaining > 0.0
    var siege = game.get_node_or_null("RoyalSiege")
    if siege != null:
        var royal = siege.state()
        # The siege is local to its gate, not a global combat override on distant travels.
        var terrain_for_gate := game.get_node_or_null("World/Terrain") as InfiniteTerrain
        var near_gate: bool = terrain_for_gate != null and terrain_for_gate.local_to_world_position(player.global_position).distance_to(royal.gate) < 220.0
        s["siege"] = near_gate and royal.stage in [RoyalPermissionState.Stage.ALARM, RoyalPermissionState.Stage.DEFENDING]
        s["victory"] = near_gate and royal.stage in [RoyalPermissionState.Stage.VICTORY, RoyalPermissionState.Stage.REPORT_REQUESTED]
    var dungeon := game.get_node_or_null("DungeonSystem")
    s["dungeon"] = dungeon != null and dungeon.get("_active_dungeon") != null
    var interiors = game.get_node_or_null("BuildingInteriors")
    if interiors != null and is_instance_valid(interiors._active_room) and is_instance_valid(interiors._active_exterior):
        var parameters: Dictionary = interiors._active_exterior.get_meta("house_parameters", {})
        s["room"] = room_context(parameters)
    var cities = game.get_node_or_null("CityTravel")
    s["city"] = cities != null and is_instance_valid(cities.active)
    s["water"] = player.is_swimming() or is_instance_valid(player.water_transport)
    # Detached interiors/cities are deliberately excluded from overworld position sampling.
    if s["dungeon"] or s.has("room") or s["city"]: return s
    var terrain := game.get_node_or_null("World/Terrain") as InfiniteTerrain
    if terrain == null: return s
    var world := terrain.local_to_world_position(player.global_position)
    var point := Vector2(world.x, world.z)
    var biome := BiomeProfile.region_at(point)
    if BiomeProfile.weight(point, biome) > 0.45:
        s["biome"] = ["wilderness", "ice", "river", "volcanic"][int(biome.kind)]
    elif world.y > 220.0: s["biome"] = "mountains"
    var cycle := get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    s["night"] = cycle != null and DayNightCycle.is_night_hour(cycle.get_time_of_day_hours())
    for entry in [["World/CambellTemples", "temple", 85.0], ["World/Wayshrines", "temple", 24.0], ["World/Graveyards", "graveyard", 65.0], ["EnemyCamps", "camp", 45.0], ["World/Settlements", "village", 100.0]]:
        var root := game.get_node_or_null(NodePath(entry[0]))
        if _near_landmark(root, player.global_position, float(entry[2])):
            s["landmark"] = entry[1]
            break
    return s

static func room_context(parameters: Dictionary) -> String:
    if parameters.get("interior_kind", "") == "castle": return "castle"
    if int(parameters.get("layout", -1)) == HouseRecipe.Layout.WIZARD_TOWER: return "wizard"
    var business: String = parameters.get("business", "")
    if business == "inn": return "tavern"
    if not business.is_empty(): return "shop"
    return "home"

func _near_landmark(root: Node, position: Vector3, radius: float) -> bool:
    if root == null or not root.can_process(): return false
    for child in root.get_children():
        if child is Node3D and child.is_visible_in_tree() and (child.has_meta("world_position") or child is Wayshrine):
            if Vector2(child.global_position.x, child.global_position.z).distance_to(Vector2(position.x, position.z)) < radius: return true
    return false
