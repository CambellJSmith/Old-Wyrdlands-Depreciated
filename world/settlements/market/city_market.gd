extends RefCounted
class_name CityMarket

const STALL_KINDS: Array[String] = ["bakery", "produce", "clothier", "pottery", "apothecary", "carpenter"]
const STALL_TITLES: Array[String] = ["Bread & Pastries", "Orchard & Garden", "Cloth & Thread", "Clay & Crockery", "Herbs & Remedies", "Timber & Tools"]
const STALL_COLOURS: Array[Color] = [Color("b17b3f"), Color("64815a"), Color("845b86"), Color("b16c4b"), Color("4e7977"), Color("697c94")]

static func build(city: Node3D, obstacles: Array[Rect2]) -> Node3D:
    var market: Node3D = Node3D.new()
    market.name = "Market Square"
    city.add_child(market)
    var geometry: InteriorGeometry = InteriorGeometry.new(market)
    _paving(geometry)
    var stalls: Array[Dictionary] = []
    for index: int in range(STALL_KINDS.size()):
        var west: bool = index < 3
        var point: Vector3 = Vector3(-14 if west else 14, 0, [-15, -7, 7][index % 3])
        var stall: Node3D = _stall(market, point, -PI * 0.5 if west else PI * 0.5, index)
        var bounds: Rect2 = Rect2(Vector2(point.x - 2.3, point.z - 3.3), Vector2(4.6, 6.6))
        obstacles.append(bounds)
        stalls.append({"kind":STALL_KINDS[index], "position":point, "bounds":bounds, "name":stall.name})
    _fountain(geometry, obstacles)
    _seating(geometry, obstacles)
    _bunting(geometry, obstacles)
    _sign(market, "Market Sign", "MARKET SQUARE", Vector3(-7.5, 2.7, 18), 0.0, 50)
    geometry.box("Market Signpost", Vector3(-7.5, 1.4, 18), Vector3(0.16, 2.8, 0.16), CityGeometry.WOOD, true)
    geometry.box("Market Notice Board", Vector3(-7.5, 2.7, 18), Vector3(3.6, 0.65, 0.16), Color("49382d"), true)
    obstacles.append(Rect2(-9.4, 17.7, 3.8, 0.6))
    geometry.finish()
    market.set_meta("market_stalls", stalls)
    return market

static func _paving(geometry: InteriorGeometry) -> void:
    # Low paving has no collision lip; leave the existing cross streets visible.
    for x: int in [-1, 1]:
        for z: int in [-1, 1]:
            geometry.box("Market Paving", Vector3(x * 12.0, 0.115, z * 12.0), Vector3(18.0, 0.03, 18.0), Color("80796b"))
    for side: int in [-1, 1]:
        geometry.box("Processional Border", Vector3(side * 4.0, 0.135, 0), Vector3(0.25, 0.02, 42), Color("b3a58b"))
        geometry.box("Cross Street Border", Vector3(0, 0.135, side * 3.4), Vector3(42, 0.02, 0.2), Color("b3a58b"))
    for z: int in range(-20, 22, 2):
        geometry.box("Centre Stone Inlay", Vector3(0, 0.14, z), Vector3(0.8, 0.02, 0.7), Color("9c927d"))

static func _stall(market: Node3D, point: Vector3, yaw: float, index: int) -> Node3D:
    var stall: Node3D = Node3D.new()
    stall.name = "Stall %s" % STALL_KINDS[index]
    stall.position = point
    stall.rotation.y = yaw
    stall.set_meta("market_kind", STALL_KINDS[index])
    market.add_child(stall)
    var geometry: InteriorGeometry = InteriorGeometry.new(stall)
    var colour: Color = STALL_COLOURS[index]
    geometry.box("Stall Counter", Vector3(0, 0.6, -0.65), Vector3(5.4, 1.2, 0.85), Color("725036"), true)
    geometry.box("Counter Edge", Vector3(0, 1.24, -0.65), Vector3(5.65, 0.12, 1.0), Color("b08c5e"))
    for slat: int in range(13):
        geometry.box("Counter Panelling", Vector3((slat - 6) * 0.4, 0.6, -1.09), Vector3(0.04, 1.05, 0.025), Color("9b774d"))
    for x: float in [-2.7, 2.7]:
        for z: float in [-1.4, 1.4]:
            geometry.box("Canopy Post", Vector3(x, 1.65, z), Vector3(0.13, 3.3, 0.13), CityGeometry.WOOD, true)
            geometry.box("Post Foot", Vector3(x, 0.18, z), Vector3(0.24, 0.36, 0.24), Color("57554a"))
    for stripe: int in range(12):
        var x: float = (stripe - 5.5) * 0.48
        geometry.box("Striped Canopy", Vector3(x, 3.3, 0), Vector3(0.48, 0.1, 3.4), colour if stripe % 2 == 0 else Color("e0d2b2"))
        geometry.box("Scalloped Valance", Vector3(x, 3.12 - (stripe % 2) * 0.06, -1.67), Vector3(0.48, 0.3, 0.07), colour if stripe % 2 == 0 else Color("e0d2b2"))
    geometry.box("Stall Signboard", Vector3(0, 2.65, -1.5), Vector3(3.7, 0.48, 0.1), Color("49382d"))
    _sign(stall, "Trade Sign", STALL_TITLES[index], Vector3(0, 2.65, -1.57), PI, 40)
    for display: int in range(3):
        var location: Vector3 = Vector3((display - 1) * 1.55, 1.31, -0.65)
        geometry.box("Goods Tray", location, Vector3(1.25, 0.08, 0.75), Color("4c392b"))
        if STALL_KINDS[index] == "produce": _produce(geometry, location + Vector3.UP * 0.05, display)
        else: BusinessDisplay.goods(geometry, location + Vector3.UP * 0.05, STALL_KINDS[index])
    for side: int in [-1, 1]:
        var storage: Vector3 = Vector3(side * 1.7, 0.4, 0.85)
        geometry.box("Supply Crate", storage, Vector3(0.95, 0.8, 0.75), Color("947247"), true)
        for band: float in [-0.27, 0.27]:
            geometry.box("Crate Band", storage + Vector3(0, band, -0.39), Vector3(0.98, 0.055, 0.025), Color("c5a16b"))
    _lantern(geometry, Vector3(2.5, 2.6, -1.4))
    geometry.finish()
    return stall

static func _produce(geometry: InteriorGeometry, point: Vector3, variety: int) -> void:
    var sphere: SphereMesh = SphereMesh.new()
    sphere.radius = 0.12
    sphere.height = 0.24
    sphere.radial_segments = 8
    sphere.rings = 4
    for row: int in range(2):
        for column: int in range(4):
            var location: Vector3 = point + Vector3((column - 1.5) * 0.22, 0.11, (row - 0.5) * 0.26)
            geometry.append_mesh(sphere, Transform3D(Basis.IDENTITY, location), Color("a94b38") if variety == 0 else Color("8a9b49") if variety == 1 else Color("d99b46"))
            geometry.box("Fruit Stem", location + Vector3.UP * 0.12, Vector3(0.025, 0.06, 0.025), Color("5c4930"))

static func _fountain(geometry: InteriorGeometry, obstacles: Array[Rect2]) -> void:
    var centre: Vector3 = Vector3(12, 0, 15)
    geometry.box("Fountain Plinth", centre + Vector3.UP * 0.24, Vector3(5.8, 0.48, 5.8), Color("666a65"), true)
    geometry.box("Fountain Water", centre + Vector3.UP * 0.76, Vector3(4.6, 0.06, 4.6), Color("3f8f9a"))
    for side: int in [-1, 1]:
        geometry.box("Basin Rim", centre + Vector3(side * 2.5, 0.65, 0), Vector3(0.4, 0.65, 5.4), Color("a6a48d"), true)
        geometry.box("Basin Rim", centre + Vector3(0, 0.65, side * 2.5), Vector3(4.6, 0.65, 0.4), Color("a6a48d"), true)
    geometry.box("Fountain Pillar", centre + Vector3.UP * 1.3, Vector3(0.65, 1.9, 0.65), Color("8a9088"), true)
    geometry.box("Upper Fountain Bowl", centre + Vector3.UP * 2.15, Vector3(2.1, 0.22, 2.1), Color("a6a48d"))
    geometry.box("Upper Bowl Water", centre + Vector3.UP * 2.28, Vector3(1.8, 0.035, 1.8), Color("57a6ac"))
    geometry.box("Fountain Finial", centre + Vector3.UP * 2.55, Vector3(0.3, 0.5, 0.3), Color("b8ac88"))
    for side: int in [-1, 1]:
        geometry.box("Falling Water", centre + Vector3(side * 0.95, 1.45, 0), Vector3(0.08, 1.5, 0.24), Color("76c2c5"))
        geometry.box("Falling Water", centre + Vector3(0, 1.45, side * 0.95), Vector3(0.24, 1.5, 0.08), Color("76c2c5"))
    obstacles.append(Rect2(8.9, 11.9, 6.2, 6.2))

static func _seating(geometry: InteriorGeometry, obstacles: Array[Rect2]) -> void:
    for x: float in [-17, -9]:
        geometry.box("Market Bench", Vector3(x, 0.55, 15), Vector3(1.0, 0.18, 4.0), Color("9b774e"), true)
        geometry.box("Bench Back", Vector3(x - 0.4, 1.0, 15), Vector3(0.16, 0.9, 4.0), Color("805e3e"))
        for z: float in [13.5, 16.5]: geometry.box("Bench Leg", Vector3(x, 0.25, z), Vector3(0.7, 0.5, 0.16), CityGeometry.WOOD)
        obstacles.append(Rect2(x - 0.7, 12.8, 1.4, 4.4))
    for x: float in [-19, 19]:
        var point: Vector3 = Vector3(x, 0, 20)
        geometry.box("Flower Planter", point + Vector3.UP * 0.4, Vector3(2.0, 0.8, 2.0), Color("8e6247"), true)
        geometry.box("Planter Soil", point + Vector3.UP * 0.82, Vector3(1.8, 0.06, 1.8), Color("4c4231"))
        for flower: int in range(5):
            var stem: Vector3 = point + Vector3((flower % 3 - 1) * 0.45, 1.1, (flower / 3 - 0.5) * 0.6)
            geometry.box("Flower Stem", stem, Vector3(0.04, 0.6, 0.04), Color("5d7e48"))
            geometry.box("Market Flowers", stem + Vector3.UP * 0.3, Vector3(0.24, 0.16, 0.24), Color("d1aa63") if flower % 2 == 0 else Color("b47989"))
        obstacles.append(Rect2(x - 1.2, 18.8, 2.4, 2.4))

static func _bunting(geometry: InteriorGeometry, obstacles: Array[Rect2]) -> void:
    for x: float in [-9, 9]:
        for z: float in [-19, 6]:
            geometry.box("Festival Pole", Vector3(x, 2.7, z), Vector3(0.14, 5.4, 0.14), CityGeometry.WOOD, true)
            obstacles.append(Rect2(x - 0.2, z - 0.2, 0.4, 0.4))
            _lantern(geometry, Vector3(x, 4.6, z))
            var light: OmniLight3D = OmniLight3D.new()
            light.name = "Market Lantern"
            light.position = Vector3(x, 4.4, z)
            light.light_color = Color("ffd28a")
            light.light_energy = 1.4
            light.omni_range = 7.0
            light.shadow_enabled = false
            light.distance_fade_enabled = true
            light.distance_fade_begin = 25.0
            light.distance_fade_length = 15.0
            geometry.add_component(light)
        geometry.box("Bunting Cord", Vector3(x, 5.2, -6.5), Vector3(0.025, 0.025, 25), Color("594b36"))
        for flag: int in range(16):
            var colour: Color = STALL_COLOURS[flag % STALL_COLOURS.size()]
            geometry.box("Festival Pennant", Vector3(x, 4.96, -18.5 + flag * 1.5), Vector3(0.035, 0.45, 0.52), colour)

static func _lantern(geometry: InteriorGeometry, point: Vector3) -> void:
    geometry.box("Lantern Frame", point, Vector3(0.26, 0.4, 0.26), Color("453e30"))
    geometry.box("Lantern Glass", point, Vector3(0.28, 0.25, 0.28), Color("e3b963"))
    geometry.box("Lantern Cap", point + Vector3.UP * 0.24, Vector3(0.34, 0.08, 0.34), Color("453e30"))

static func _sign(root: Node3D, title: String, value: String, point: Vector3, yaw: float, font_size: int) -> void:
    var sign: Label3D = Label3D.new()
    sign.name = title
    sign.text = value
    sign.position = point
    sign.rotation.y = yaw
    sign.font_size = font_size
    sign.pixel_size = 0.0045
    sign.modulate = Color("f2e1bc")
    root.add_child(sign)
