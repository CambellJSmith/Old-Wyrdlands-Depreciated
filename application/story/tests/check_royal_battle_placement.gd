extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")

class FlatTerrain extends InfiniteTerrain:
    var flooded: bool = false
    func _ready() -> void: pass
    func _process(_delta: float) -> void: pass
    func get_height_at(_point: Vector2) -> float: return 0.0
    func has_water_at(_point: Vector2) -> bool: return flooded
    func get_water_level_at(_point: Vector2) -> float: return 2.0

func _initialize() -> void: run.call_deferred()

func run() -> void:
    LootSession.records.clear()
    var scene: Node3D = Node3D.new()
    root.add_child(scene)
    var terrain: FlatTerrain = FlatTerrain.new()
    scene.add_child(terrain)
    var player: FirstPersonPlayer = load("res://actors/player/first_person_player.tscn").instantiate() as FirstPersonPlayer
    scene.add_child(player)
    player.set_physics_process(false)
    player.global_position = Vector3(10, 0.05, 0)
    _box(scene, Vector3(0, -0.1, 0), Vector3(40, 0.2, 40))
    _box(scene, Vector3(4, 1.5, 0), Vector3(1, 3, 5))
    var knight: Villager = RoyalSiegeActor.new()
    knight.configure(terrain, {"model":9, "role":"city_knight", "seed":123, "route":[Vector2.ZERO, Vector2(0, 1)], "start":0})
    knight.world_position = Vector3(0, 0.05, 0)
    scene.add_child(knight)
    knight.set_physics_process(false)
    await physics_frame
    await physics_frame
    assert(not RoyalBattlePlacement.point(terrain, player, Vector3(4, 0, 0)).is_finite())
    var adjacent: Vector3 = RoyalBattlePlacement.nearby(terrain, player, Vector3(4, 0, 0))
    assert(adjacent.is_finite() and adjacent.distance_to(Vector3(4, 0, 0)) > 0.5)
    var path: PackedVector3Array = RoyalBattlePlacement.route(terrain, player, knight, Vector3(8, 0, 0))
    assert(path.size() > 2, "The knight must detour around the wall")
    var detoured: bool = false
    for point: Vector3 in path:
        if absf(point.z) >= 3.0: detoured = true
    assert(detoured)
    var approach: RoyalApproach = RoyalApproach.new()
    approach.start(knight, null, path)
    var arrived: bool = false
    for frame: int in range(1800):
        await physics_frame
        if approach.tick(1.0 / 60.0): arrived = true; break
    assert(arrived and knight.world_position.distance_to(Vector3(8, 0.05, 0)) < 0.3)
    approach.release()
    terrain.flooded = true
    assert(not RoyalBattlePlacement.nearby(terrain, player, Vector3(-6, 0, 0)).is_finite())
    scene.free()
    print("PASS royal placement: blocked spawn alternatives, native collision detour, physically running knight and rejected water")
    quit()

func _box(scene: Node3D, position: Vector3, size: Vector3) -> void:
    var body: StaticBody3D = StaticBody3D.new()
    var collider: CollisionShape3D = CollisionShape3D.new()
    var box: BoxShape3D = BoxShape3D.new()
    box.size = size
    collider.shape = box
    body.add_child(collider)
    scene.add_child(body)
    body.global_position = position
