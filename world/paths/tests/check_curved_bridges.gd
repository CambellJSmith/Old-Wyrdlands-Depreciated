extends SceneTree
const Fixtures = preload("res://world/paths/tests/check_terrain_roads.gd")
class ObstructedCurve extends Fixtures.TestNetwork:
    var obstacle: Vector2
    func obstructed(p: Vector2) -> bool: return p.distance_to(obstacle) < 3.0

func _initialize() -> void: run.call_deferred()

func run() -> void:
    var terrain := Fixtures.TestTerrain.new()
    terrain.river = true
    root.add_child(terrain)
    terrain.set_process(false)
    var network := Fixtures.TestNetwork.new(terrain)
    network._settlements = Fixtures.TestSettlements.new(terrain)
    var planner := TerrainRoadPlanner.new(network)
    # Both banks previously made an instant right-angle turn onto a straight deck.
    var route: Array[Vector2] = [Vector2(960,540),Vector2(960,700),Vector2(1088,700),Vector2(1088,860)]
    var prepared: Dictionary = await network._prepare_bridges(planner,route,4.4,"curved-test",null)
    assert(prepared.valid and prepared.bridges.size() == 1,"Safe curved crossing was rejected")
    var bridge: Dictionary = prepared.bridges[0]
    var path := RoadBridgePath.points(bridge)
    assert((path[1]-path[0]).normalized().dot(Vector2.DOWN) > 0.99999,"Bridge turned at the road endpoint")
    assert((path[-1]-path[-2]).normalized().dot(Vector2.DOWN) > 0.99999,"Bridge did not align with the far road")
    var maximum_bend := 0.0
    for point in path: maximum_bend = maxf(maximum_bend,absf(point.y-700.0))
    assert(maximum_bend > 10.0,"Bridge stayed straight")
    var at_exit: Array[Vector2] = [route[1],route[2]]
    var exit_prepared: Dictionary = await network._prepare_bridges(planner,at_exit,4.4,"exit",null,Vector2.DOWN,Vector2.DOWN)
    assert(exit_prepared.valid,"Bridge ignored the settlement street heading")
    assert((exit_prepared.points[1]-exit_prepared.points[0]).normalized().dot(Vector2.DOWN) > 0.99999)
    var blocked_network := ObstructedCurve.new(terrain)
    blocked_network._settlements = network._settlements
    blocked_network.obstacle = path[path.size()/4]
    assert((await TerrainRoadPlanner.new(blocked_network).inspect_crossing(path,4.4)).is_empty(),"Curve ignored an obstacle away from its endpoint chord")
    var road := network.route(prepared.points,2.2,3.2,"arterial")
    road.merge({"key":"curved-test","from":route[0],"to":route[-1]},true)
    road.bridges = prepared.bridges
    network._index_bridge(bridge)
    var population := VillagerPopulationSampler.new(terrain)
    population._paths = network
    population._settlements = network._settlements
    assert(population.route_safe(prepared.points,false),"NPCs rejected the curved crossing")
    var body := RoadBridge.build(bridge,terrain,Vector2i(3,2))
    body.position = Vector3(768,0,512)
    root.add_child(body)
    await physics_frame
    await physics_frame
    for section: Dictionary in bridge.sections:
        for side: float in [-0.8,0.0,0.8]:
            var p: Vector3 = section.centre+section.side*side
            var height = network.bridge_height(Vector2(p.x,p.z))
            assert(height != null and absf(height-p.y) < 0.001,"Curved walking height diverged from the deck")
            var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*4,p-Vector3.UP*4,1))
            assert(not hit.is_empty() and hit.collider == body,"Curved deck has a physics gap")
            assert(absf(hit.position.y-float(height)) < 0.03,"Physical deck disagreed with walking height")
    assert(network.bridge_height(Vector2(1024,700+40)) == null,"Bridge support leaked onto its straight bounding chord")
    var owner_point := RoadBridgePath.position(path,RoadBridgePath.length(path)*0.5)
    var owner := Vector2i((owner_point/WorldPathNetwork.CHUNK_SIZE).floor())
    var sections: Array[Dictionary] = []
    network._append_chunk(sections,road,Rect2(Vector2(owner)*WorldPathNetwork.CHUNK_SIZE,Vector2.ONE*WorldPathNetwork.CHUNK_SIZE))
    assert(sections.any(func(section): return not section.bridges.is_empty()),"Curved bridge missing from its owning chunk")
    network._chunks[owner] = sections
    WorldPathNetwork._networks[terrain.get_instance_id()] = weakref(network)
    var streamer := PathStreamer.new()
    streamer._terrain = terrain
    var owner_node := MeshInstance3D.new()
    streamer._add_bridges(owner_node,owner)
    assert(owner_node.get_child_count() == 1,"Streamer omitted or duplicated the curved bridge")
    owner_node.free()
    streamer.free()
    var generated_link := {"key":"generated-curved-test","start":Vector2(800,600),"end":Vector2(1280,800),"kind":"arterial","a":{"position":Vector2(800,600)},"b":{"position":Vector2(1280,800)}}
    var generated: Dictionary = await network._road(generated_link,null,false)
    assert(not generated.is_empty() and not generated.bridges.is_empty(),"Planner failed to publish a river crossing")
    for crossing: Dictionary in generated.bridges:
        var crossing_points := RoadBridgePath.points(crossing)
        var start_index: int = generated.points.find(crossing.a)
        var end_index: int = generated.points.find(crossing.b)
        if start_index > 0:
            assert((crossing_points[1]-crossing_points[0]).normalized().dot((generated.points[start_index]-generated.points[start_index-1]).normalized()) > 0.99999)
        if end_index < generated.points.size()-1:
            assert((crossing_points[-1]-crossing_points[-2]).normalized().dot((generated.points[end_index+1]-generated.points[end_index]).normalized()) > 0.99999)
    var cache := RoadPlanCache.new(false)
    cache.directory = "/tmp/wyrd-curved-bridge-cache/"
    var link := {"key":road.key,"start":route[0],"end":route[-1]}
    cache.write(link,road)
    var reloaded = cache.read(link)
    assert(reloaded != null and reloaded.points == road.points and reloaded.bridges[0].points == bridge.points,"Curved road cache lost its path")
    var corrupt := road.duplicate(true)
    corrupt.bridges[0].points[1] = corrupt.bridges[0].points[0]
    cache.write(link,corrupt)
    assert(cache.read(link) == null,"Cache accepted a degenerate curved deck")
    var reversed := path.duplicate()
    reversed.reverse()
    assert(not (await planner.inspect_crossing(reversed,4.4)).is_empty(),"Reverse curved crossing differed")
    terrain.ocean = true
    terrain.river = false
    var ocean := TerrainRoadPlanner.new(network)
    assert((await ocean.inspect_crossing(path,4.4)).is_empty(),"Curve bypassed dry-bank/ocean rejection")
    body.free()
    terrain.free()
    print("PASS aligned right-angle approaches, curved deck, exact physical/walking support, chunk ownership, cache round-trip/corruption and unsafe crossing rejection")
    quit()
