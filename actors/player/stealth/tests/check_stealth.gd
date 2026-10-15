extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
const PLAYER: PackedScene = preload("res://actors/player/first_person_player.tscn")

class TerrainFixture extends InfiniteTerrain:
    func _ready() -> void: pass
    func _process(_delta: float) -> void: pass
    func _physics_process(_delta: float) -> void: pass

class TrackerFixture extends ExplorationTracker:
    func _ready() -> void: pass
    func _physics_process(_delta: float) -> void: pass
class CycleFixture extends DayNightCycle:
    var hour: float = 0.0
    func _ready() -> void: add_to_group(DayNightCycle.GROUP_NAME)
    func _process(_delta: float) -> void: pass
    func get_time_of_day_hours() -> float: return hour

class SightCombat extends NpcCombat:
    var clear: bool = true
    func line_of_sight_to(_body: Node3D) -> bool: return clear

func _initialize() -> void: run.call_deferred()
func run() -> void:
    var player: FirstPersonPlayer = PLAYER.instantiate()
    root.add_child(player)
    player.set_physics_process(false)
    player.position = Vector3(0, 0, 8)
    player.sneaking.restore_posture(true)
    var actor: CharacterBody3D = CharacterBody3D.new()
    root.add_child(actor)
    var combat: SightCombat = SightCombat.new()
    combat.name = "Combat"
    actor.add_child(combat)
    combat.actor = actor
    actor.add_to_group("npc")
    var awareness: NpcAwareness = combat.awareness
    assert(not awareness.observe(combat, player, 0.25))
    assert(awareness.suspicion > 0.0 and awareness.search_remaining > 0.0)
    for index: int in range(8):
        awareness.tick(0.25)
        awareness.observe(combat, player, 0.25)
    assert(awareness.suspicion >= 1.0, "Continuous sight never detected player")
    combat.clear = false
    awareness.remember(player)
    var last_seen: Vector3 = awareness.search_position()
    player.position.x = 4
    assert(not awareness.track(combat, player, 3.1))
    assert(awareness.search_position() == last_seen and awareness.search_remaining > 0.0)
    awareness.tick(8.0)
    assert(awareness.search_remaining == 0.0 and awareness.suspicion == 0.0)
    awareness.reset()
    player.position = Vector3(0, 0, -8)
    player.stealth.emit_noise(16.0)
    combat.clear = true
    assert(not awareness.observe(combat, player, 0.25))
    assert(awareness.search_remaining > 0.0 and is_equal_approx(awareness.suspicion, 0.25))
    var heard: Vector3 = awareness.search_position()
    player.position.x = 3
    awareness.observe(combat, player, 0.25)
    assert(awareness.search_position() == heard, "Investigation followed an unheard moving player")
    awareness.reset()
    player.stealth.noise_radius = 0.0
    assert(not awareness.observe(combat, player, 1.0) and awareness.suspicion == 0.0, "Quiet rear approach was seen")
    player.position = Vector3(0, 0, -1.5)
    NearbyActorIndex.invalidate()
    player.stealth.begin_attack()
    assert(player.stealth.melee_multiplier(actor) == 2.0)
    assert(player.stealth.melee_multiplier(actor) == 1.0, "Repeated sneak bonus")
    player.sneaking._revealed = 0.0
    awareness.suspicion = 1.0
    player.stealth.begin_attack()
    assert(player.stealth.melee_multiplier(actor) == 1.0, "Aware victim took sneak damage")
    awareness.reset()
    player.sneaking._revealed = 0.0
    player.position.z = 1.5
    player.stealth.begin_attack()
    assert(player.stealth.melee_multiplier(actor) == 1.0, "Frontal attack took sneak bonus")
    player.stealth.emit_noise(18.0)
    player.stealth.emit_noise(2.0)
    assert(player.stealth.noise_radius == 18.0, "Footstep erased attack noise")
    assert(DenseGroundCoverStreamer.tall_grass_growth(Vector2.ZERO) == 0.0)
    assert(DenseGroundCoverStreamer.tall_grass_growth(Vector2(PI / 0.14, PI / 0.13)) > 0.9)
    var game: Node3D = Node3D.new()
    root.add_child(game)
    var dynamic: Node3D = Node3D.new()
    dynamic.name = "DynamicEntities"
    game.add_child(dynamic)
    player.name = "Player"
    player.reparent(dynamic)
    var world: Node3D = Node3D.new()
    world.name = "World"
    game.add_child(world)
    var terrain: TerrainFixture = TerrainFixture.new()
    terrain.name = "Terrain"
    world.add_child(terrain)
    var tracker: TrackerFixture = TrackerFixture.new()
    tracker.name = "ExplorationMap"
    game.add_child(tracker)
    tracker.exterior_active = true
    var cycle: CycleFixture = CycleFixture.new()
    var environment: WorldEnvironment = WorldEnvironment.new()
    environment.name = "WorldEnvironment"
    cycle.add_child(environment)
    for title: String in ["Sun", "Moon"]:
        var light: DirectionalLight3D = DirectionalLight3D.new()
        light.name = title
        cycle.add_child(light)
    game.add_child(cycle)
    var grass: DenseGroundCoverStreamer = DenseGroundCoverStreamer.new()
    grass.name = "DenseGroundCover"
    game.add_child(grass)
    grass.set_process(false)
    grass._terrain = terrain
    grass._initialized = true
    grass._terrain_image = Image.create_empty(43, 43, false, Image.FORMAT_RGF)
    grass._terrain_image.fill(Color(0, 1, 0))
    player.position = Vector3(PI / 0.14, 0, PI / 0.13)
    player.stealth._sample_concealment()
    assert(is_equal_approx(player.stealth.concealment, 0.65 * 0.6))
    assert("Tall grass" in player.stealth.concealment_label)
    grass._terrain_image.fill(Color(0, 0, 0))
    player.stealth._sample_concealment()
    assert(is_equal_approx(player.stealth.concealment, 0.65), "Bare ground granted grass concealment")
    cycle.hour = 12.0
    player.stealth._sample_concealment()
    assert(player.stealth.concealment == 1.0)
    cycle.hour = 0.0
    tracker.exterior_active = false
    player.stealth._sample_concealment()
    assert(player.stealth.concealment == 1.0, "Outdoor darkness leaked into a room")
    # Absolute noise positions survive terrain origin changes.
    player._terrain = terrain
    player.stealth._noise_time = 0.0
    player.stealth.emit_noise(16.0)
    var noise_before: Vector3 = player.stealth.noise_position()
    terrain._world_origin_offset = Vector2(100, 100)
    assert(player.stealth.noise_position() == noise_before - Vector3(100, 0, 100))
    player._terrain = null
    grass._terrain = null
    terrain.queue_free()
    game.queue_free()
    actor.queue_free()
    await process_frame
    print("PASS stealth: gradual suspicion, last-seen search/expiry, noise direction and memory, quiet rear approach, one-shot rear-only unaware damage, grass patches")
    quit()
