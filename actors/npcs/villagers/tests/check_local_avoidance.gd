extends SceneTree

class FlatTerrain extends InfiniteTerrain:
    func _ready(): pass
    func get_height_at(_point: Vector2) -> float: return 0.0
    func has_water_at(_point: Vector2) -> bool: return false

class Walker extends Villager:
    var narrow := false
    func _walkable(point: Vector2) -> bool:
        return absf(point.y) < (0.12 if narrow and absf(point.x)<1.6 else 3.0)

var terrain: FlatTerrain
var scene: Node3D

func _initialize() -> void: run.call_deferred()

func box(size: Vector3, position: Vector3) -> void:
    var body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.position = position
    body.add_child(collision)
    scene.add_child(body)

func setup() -> void:
    scene = Node3D.new()
    root.add_child(scene)
    terrain = FlatTerrain.new()
    scene.add_child(terrain)
    terrain.set_process(false)
    terrain.set_physics_process(false)
    box(Vector3(64,1,32),Vector3(0,-0.5,0))

func walker(from: Vector2, to: Vector2, seed_value: int, narrow: bool = false) -> Walker:
    var actor := Walker.new()
    actor.narrow = narrow
    var path: Array[Vector2] = [from,to]
    actor.configure(terrain,{"role":"resident","model":0,"seed":seed_value,"route":path,"start":0})
    scene.add_child(actor)
    actor._waypoint = 1
    actor._wait = 0.0
    actor._state = "walk"
    actor._advance_after_wait = false
    return actor

func cleanup() -> void:
    scene.queue_free()
    await process_frame
    NearbyActorIndex.invalidate()

func run() -> void:
    assert(load("res://application/game/game.tscn") != null)
    Engine.time_scale = 4.0
    Engine.physics_ticks_per_second = 120
    setup()
    var a := walker(Vector2(-4,0),Vector2(8,0),91001)
    var b := walker(Vector2(4,0),Vector2(-8,0),91002)
    var passed := false
    var lateral := 0.0
    for frame in range(360):
        await physics_frame
        lateral = maxf(lateral,maxf(absf(a.global_position.z),absf(b.global_position.z)))
        assert(a.global_position.distance_to(b.global_position) > 0.46,"NPC capsules overlapped")
        if a.global_position.x>b.global_position.x+1.0: passed = true; break
    assert(passed,"Opposing NPCs remained stuck on an open road")
    assert(lateral>0.25 and lateral<3.0,"NPCs did not make a controlled passing move")
    assert(a._waypoint == 1 and b._waypoint == 1 and a._travel_direction == 1 and b._travel_direction == 1,"Passing reversed an NPC's journey")
    assert(a.collision_layer == 4 and b.collision_mask & 4 != 0,"Passing disabled actor collision")
    await cleanup()
    setup()
    box(Vector3(24,3,2),Vector3(0,1.5,1.5)) # Only one world-space passing side is open.
    a = walker(Vector2(-4,0),Vector2(8,0),91011)
    b = walker(Vector2(4,0),Vector2(-8,0),91012)
    passed = false
    for frame in range(360):
        await physics_frame
        assert(a.global_position.z<0.27 and b.global_position.z<0.27,"Passing entered the wall")
        if a.global_position.x>b.global_position.x+1.0: passed = true; break
    assert(passed,"Opposing NPCs could not coordinate when the usual passing side was blocked")
    await cleanup()
    setup()
    a = walker(Vector2(-0.3,0),Vector2(8,0),91009)
    b = walker(Vector2(0.3,0),Vector2(-8,0),91010)
    passed = false
    for frame in range(360):
        await physics_frame
        if a.global_position.x>b.global_position.x+1.0: passed = true; break
    assert(passed,"An already face-to-face pair failed to recover")
    await cleanup()
    setup()
    a = walker(Vector2(-4,0),Vector2(8,0),91003,true)
    b = walker(Vector2(4,0),Vector2(-8,0),91004,true)
    # A single-file bridge/doorway with open ground at each end.
    box(Vector3(3.2,3,2),Vector3(0,1.5,1.38))
    box(Vector3(3.2,3,2),Vector3(0,1.5,-1.38))
    passed = false
    var retreated := false
    for frame in range(540):
        await physics_frame
        retreated = retreated or (a.velocity.x < -0.1 or b.velocity.x > 0.1)
        for actor: Walker in [a,b]:
            if absf(actor.global_position.x)<1.5: assert(absf(actor.global_position.z)<0.14,"Avoidance stepped off the narrow deck")
        if a.global_position.x>b.global_position.x+1.0: passed = true; break
    assert(passed and retreated,"Single-file encounter did not yield/back out and pass at the open end")
    assert(a._waypoint == 1 and b._waypoint == 1,"Yielding changed route ownership")
    await cleanup()
    setup()
    a = walker(Vector2(-4,0),Vector2(8,0),91005)
    b = walker(Vector2.ZERO,Vector2(0,8),91006)
    b._wait = 1000.0 # A stationary speaker or waiting traveller stays solid.
    passed = false
    for frame in range(360):
        await physics_frame
        if a.global_position.x>2.0: passed = true; break
    assert(passed,"Walking NPC could not go around a waiting NPC")
    assert(b.global_position.distance_to(Vector3(0,0.04,0))<0.1,"Avoidance pushed the waiting NPC out of place")
    await cleanup()
    setup()
    a = walker(Vector2(-4,0),Vector2(12,0),91007)
    a._state = "run"
    b = walker(Vector2.ZERO,Vector2(12,0),91008)
    passed = false
    for frame in range(360):
        await physics_frame
        if a.global_position.x > b.global_position.x+1.0: passed = true; break
    assert(passed,"A faster NPC remained stuck behind a slower walker")
    await cleanup()
    setup()
    var east: Array[Walker] = []
    var west: Array[Walker] = []
    for i in range(3):
        east.append(walker(Vector2(-5-i*1.5,0),Vector2(12,0),91100+i))
        west.append(walker(Vector2(5+i*1.5,0),Vector2(-12,0),91200+i))
    passed = false
    for frame in range(720):
        await physics_frame
        var last_east := INF
        var last_west := -INF
        for actor in east: last_east = minf(last_east,actor.global_position.x)
        for actor in west: last_west = maxf(last_west,actor.global_position.x)
        if last_east > last_west+1.0: passed = true; break
    assert(passed,"Opposing three-person groups jammed on the road")
    for actor in east+west: assert(actor._waypoint == 1,"Crowd passing changed a route waypoint")
    await cleanup()
    Engine.time_scale = 1.0
    Engine.physics_ticks_per_second = 60
    print("PASS physical head-on passing, stable routes/solid capsules, single-file yielding/retreat, safe deck edges, stationary actors, overtaking and opposing three-person groups")
    quit()
