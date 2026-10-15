extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")

func _initialize() -> void: run.call_deferred()

func clear(point: Vector2, obstacles: Array[Rect2]) -> bool:
    for bounds: Rect2 in obstacles:
        if bounds.grow(0.4).has_point(point): return false
    return true

func run() -> void:
    var city: Node3D = Node3D.new()
    root.add_child(city)
    var obstacles: Array[Rect2] = []
    var market: Node3D = CityMarket.build(city, obstacles)
    var stalls: Array = market.get_meta("market_stalls")
    assert(stalls.size() == 6)
    var kinds: Dictionary = {}
    for stall: Dictionary in stalls:
        kinds[stall.kind] = true
        assert(Rect2(-22, -22, 44, 44).encloses(stall.bounds))
        var node: Node3D = market.get_node(NodePath(stall.name))
        assert((-node.basis.z).dot(-stall.position.normalized()) > 0.5, "Stall fronts should face the market aisle")
        assert(node.has_meta("market_kind") and node.get_node("Trade Sign") is Label3D)
        assert(node.get_node("Interior Collision").get_child_count() >= 7)
        assert(node.get_node("Interior Geometry").mesh != null)
    assert(kinds.size() == 6)
    for first: int in range(obstacles.size()):
        for second: int in range(first + 1, obstacles.size()):
            assert(not obstacles[first].intersects(obstacles[second]), "Market furniture reservations must not overlap")
    for coordinate: int in range(-22, 23):
        for width: float in [-2.5, 0, 2.5]:
            assert(clear(Vector2(width, coordinate), obstacles), "Keep the gate/castle avenue open")
            assert(clear(Vector2(coordinate, width), obstacles), "Keep the cross street open")
        for edge: float in [-22, 22]:
            assert(clear(Vector2(edge, coordinate), obstacles))
            assert(clear(Vector2(coordinate, edge), obstacles))
    var route: Array[Vector2] = SettlementWizardPopulation.city_resident(300).route
    for index: int in range(route.size()):
        for sample: int in range(21):
            assert(clear(route[index].lerp(route[(index + 1) % route.size()], sample / 20.0), obstacles))
    var vertices: PackedVector3Array = market.get_node("Interior Geometry").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var duplicate_city: Node3D = Node3D.new()
    var duplicate_obstacles: Array[Rect2] = []
    var duplicate_market: Node3D = CityMarket.build(duplicate_city, duplicate_obstacles)
    assert(duplicate_obstacles == obstacles)
    assert(duplicate_market.get_node("Interior Geometry").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == vertices)
    duplicate_city.free()
    CityStaticBatch.build_sync(city)
    assert(market.get_meta("market_stalls").size() == 6)
    for stall: Dictionary in stalls:
        assert(market.get_node(NodePath(stall.name)).get_node("Trade Sign") is Label3D)
    var palette: Dictionary = {}
    var batches: int = 0
    for child: Node in city.get_children():
        if String(child.name).begins_with("SceneryBatch"):
            batches += 1
            var colours: PackedColorArray = child.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
            for colour: Color in colours: palette[colour.to_html()] = true
    assert(batches > 0 and batches <= 8)
    assert(palette.size() >= 20, "Static batching must preserve colourful stalls and wares")
    city.free()
    print("PASS city market: six distinct stalls, signs/collision, non-overlapping reservations, open cross streets/perimeter, wizard route, deterministic geometry and bounded static batching")
    quit()
