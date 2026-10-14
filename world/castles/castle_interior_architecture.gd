extends RefCounted
class_name CastleInteriorArchitecture
## Stonework, open room thresholds and heraldry stay in the shared static batch.

const STONE: Color = Color("aaa99b")
const TRIM: Color = Color("d3cbb2")
const DARK: Color = Color("454e55")
const GOLD: Color = Color("bf9853")
const RED: Color = Color("712d3d")

static func build(g: InteriorGeometry, plan: Dictionary) -> void:
    var height: float = float(plan.height)
    var rect: Rect2 = HouseInteriorPlan.floor_rect(plan.modules[0], 0, 0)
    for level: int in range(2):
        var y: float = float(level) * height
        var pieces: Array[Rect2] = [rect]
        if level > 0: pieces = HouseInteriorPlan.subtract(rect, plan.stairs)
        for piece: Rect2 in pieces: _tiles(g, piece, y)
        for x: float in [-11.78, 11.78]:
            g.box("Stone Skirting", Vector3(x, y + 0.3, 0), Vector3(0.2, 0.4, 17.6), DARK)
            g.box("Carved Cornice", Vector3(x, y + height - 0.24, 0), Vector3(0.24, 0.2, 17.6), TRIM)
        for z: float in [-8.78, 8.78]:
            g.box("Stone Skirting", Vector3(0, y + 0.3, z), Vector3(23.6, 0.4, 0.2), DARK)
            g.box("Carved Cornice", Vector3(0, y + height - 0.24, z), Vector3(23.6, 0.2, 0.24), TRIM)
    # A front cross-passage keeps both stair landings connected to every room.
    _partition(g, -6.2, -6.0, 8.8, 0.08, height, [-2.8, 4.8])
    _partition(g, 6.2, -6.0, 8.8, 0.08, height, [-2.8, 5.8])
    _partition(g, -2.2, -6.0, 8.8, height + 0.08, height, [-3.8, 4.0])
    _partition(g, 2.2, -6.0, 8.8, height + 0.08, height, [-3.8, 4.0])
    _cross_wall(g, -11.8, -2.2, 1.1, height + 0.08, height, -4.0)
    _cross_wall(g, 2.2, 11.8, 0.0, height + 0.08, height, 4.0)
    _cross_wall(g, 6.2, 11.8, 5.5, 0.08, height, 7.6)
    for z: float in [-4.7, 0.0, 4.6]:
        for x: float in [-5.8, 5.8]:
            g.box("Hall Pier", Vector3(x, 2.15, z), Vector3(0.5, 4.1, 0.65), STONE, true)
            g.box("Pier Base", Vector3(x, 0.28, z), Vector3(0.7, 0.4, 0.85), DARK)
            g.box("Pier Capital", Vector3(x, 3.1, z), Vector3(0.76, 0.3, 0.92), TRIM)
        _arch(g, Vector3(0, 2.7, z), 11.6, 1.3, 0.28)
    _runner(g, Vector3(0, 0.13, 0.8), Vector2(2.6, 13.4), RED)
    _runner(g, Vector3(0, height + 0.13, 0), Vector2(1.7, 16.2), RED.darkened(0.1))
    for x: float in [-3.8, 3.8]:
        _banner(g, Vector3(x, 2.7, 8.65), RED)
        _banner(g, Vector3(x, height + 2.6, -8.65), Color("314c64"))
    _glass(g, Vector3(0, 2.7, 8.78))
    for z: float in [-3.0, 3.1]: _chandelier(g, Vector3(0, 3.35, z))
    # Small rooms have their own warm fixtures; no per-frame lighting scripts.
    for point: Vector3 in [Vector3(-9, 3.5, 3), Vector3(9, 3.5, 1), Vector3(-7, height + 3.5, 5), Vector3(-7, height + 3.5, -3), Vector3(7, height + 3.5, 4), Vector3(7, height + 3.5, -4)]:
        var light: OmniLight3D = OmniLight3D.new()
        light.position = point
        light.light_color = Color("ffdeae")
        light.light_energy = 0.55
        light.omni_range = 7.0
        light.shadow_enabled = false
        g.add_component(light)
    for x: float in [-4.7, 4.7]:
        for z: float in [-4.5, 4.5]: _sconce(g, Vector3(x, 2.4, z))

static func _tiles(g: InteriorGeometry, rect: Rect2, y: float) -> void:
    var count_x: int = ceili(rect.size.x / 1.2)
    var count_z: int = ceili(rect.size.y / 1.2)
    for x: int in range(count_x):
        for z: int in range(count_z):
            var size: Vector2 = Vector2(rect.size.x / count_x, rect.size.y / count_z)
            var centre: Vector2 = rect.position + Vector2(x + 0.5, z + 0.5) * size
            var colour: Color = Color("8b908c") if (x + z) % 2 == 0 else Color("767f80")
            g.box("Limestone Flagstone", Vector3(centre.x, y + 0.108, centre.y), Vector3(size.x - 0.018, 0.018, size.y - 0.018), colour)

static func _partition(g: InteriorGeometry, x: float, start: float, end: float, y: float, height: float, doors: Array[float]) -> void:
    var cursor: float = start
    for door: float in doors:
        _wall(g, Vector3(x, y + height * 0.5, (cursor + door - 1.0) * 0.5), Vector3(0.28, height, door - 1.0 - cursor))
        _wall(g, Vector3(x, y + (height + 2.7) * 0.5, door), Vector3(0.28, height - 2.7, 2.0))
        for side: float in [-1, 1]:
            g.box("Doorway Jamb", Vector3(x, y + 1.35, door + side * 1.04), Vector3(0.42, 2.7, 0.16), TRIM)
        cursor = door + 1.0
    _wall(g, Vector3(x, y + height * 0.5, (cursor + end) * 0.5), Vector3(0.28, height, end - cursor))

static func _cross_wall(g: InteriorGeometry, start: float, end: float, z: float, y: float, height: float, door: float) -> void:
    _wall(g, Vector3((start + door - 1.0) * 0.5, y + height * 0.5, z), Vector3(door - 1.0 - start, height, 0.24))
    _wall(g, Vector3((door + 1.0 + end) * 0.5, y + height * 0.5, z), Vector3(end - door - 1.0, height, 0.24))
    _wall(g, Vector3(door, y + (height + 2.7) * 0.5, z), Vector3(2, height - 2.7, 0.24))

static func _wall(g: InteriorGeometry, point: Vector3, size: Vector3) -> void:
    if size.x <= 0.01 or size.z <= 0.01: return
    g.box("Keep Partition", point, size, STONE, true)
    var along_x: bool = size.x > size.z
    var length: float = size.x if along_x else size.z
    for row: int in range(1, floori(size.y / 0.52)):
        var y: float = point.y - size.y * 0.5 + float(row) * 0.52
        for side: float in [-1, 1]:
            var offset: Vector3 = Vector3(0, 0, side * (size.z * 0.5 + 0.006)) if along_x else Vector3(side * (size.x * 0.5 + 0.006), 0, 0)
            g.box("Masonry Course", Vector3(point.x, y, point.z) + offset, Vector3(length, 0.018, 0.012) if along_x else Vector3(0.012, 0.018, length), Color("92978f"))
            for joint: int in range(ceili(length / 1.1)):
                var coordinate: float = -length * 0.5 + float(joint) * 1.1 + (0.55 if row % 2 == 0 else 0)
                if absf(coordinate) >= length * 0.5 - 0.05: continue
                var position: Vector3 = Vector3(point.x, y + 0.25, point.z) + offset
                position += Vector3(coordinate, 0, 0) if along_x else Vector3(0, 0, coordinate)
                g.box("Masonry Joint", position, Vector3(0.018, 0.48, 0.012) if along_x else Vector3(0.012, 0.48, 0.018), Color("92978f"))

static func _arch(g: InteriorGeometry, point: Vector3, width: float, rise: float, depth: float) -> void:
    for i: int in range(16):
        var a: float = PI * float(i) / 16.0
        var b: float = PI * float(i + 1) / 16.0
        var first: Vector3 = point + Vector3(cos(a) * width * 0.5, sin(a) * rise, 0)
        var last: Vector3 = point + Vector3(cos(b) * width * 0.5, sin(b) * rise, 0)
        var mesh: BoxMesh = BoxMesh.new()
        mesh.size = Vector3(first.distance_to(last) + 0.025, 0.25, depth)
        g.append_mesh(mesh, Transform3D(Basis(Vector3.FORWARD, -atan2(last.y - first.y, last.x - first.x)), (first + last) * 0.5), TRIM)

static func _runner(g: InteriorGeometry, point: Vector3, size: Vector2, colour: Color) -> void:
    g.box("Gilt Carpet Border", point, Vector3(size.x, 0.012, size.y), GOLD)
    g.box("Royal Carpet", point + Vector3.UP * 0.009, Vector3(size.x - 0.14, 0.012, size.y - 0.14), colour)

static func _banner(g: InteriorGeometry, point: Vector3, colour: Color) -> void:
    var facing: float = -1.0 if point.z > 0 else 1.0
    g.box("Heraldic Banner", point, Vector3(1.35, 2.2, 0.055), colour)
    g.box("Banner Rail", point + Vector3.UP * 1.13, Vector3(1.7, 0.08, 0.1), GOLD)
    g.box("Banner Gold Hem", point - Vector3.UP * 1.04 - Vector3(0, 0, 0.035), Vector3(1.35, 0.1, 0.02), GOLD)
    var emblem: BoxMesh = BoxMesh.new()
    emblem.size = Vector3(0.52, 0.52, 0.06)
    g.append_mesh(emblem, Transform3D(Basis(Vector3.BACK, PI / 4.0), point + Vector3(0, 0, facing * 0.07)), GOLD)
    g.box("Heraldic Crown", point + Vector3(0, 0.55, facing * 0.07), Vector3(0.6, 0.12, 0.07), GOLD)
    for x: float in [-0.24, 0, 0.24]: g.box("Crown Point", point + Vector3(x, 0.7, facing * 0.07), Vector3(0.12, 0.25, 0.07), GOLD)

static func _glass(g: InteriorGeometry, point: Vector3) -> void:
    g.box("Stained Glass Frame", point, Vector3(2.1, 2.65, 0.1), DARK)
    for x: int in range(3):
        for y: int in range(4):
            var colour: Color = [Color("628d9e"), Color("b68f56"), Color("557485")][(x + y) % 3]
            g.box("Stained Glass", point + Vector3((x - 1) * 0.63, (y - 1.5) * 0.61, -0.07), Vector3(0.56, 0.54, 0.035), colour)

static func _chandelier(g: InteriorGeometry, point: Vector3) -> void:
    var ring: TorusMesh = TorusMesh.new()
    ring.inner_radius = 0.75
    ring.outer_radius = 0.85
    ring.rings = 16
    ring.ring_segments = 6
    g.append_mesh(ring, Transform3D(Basis.IDENTITY, point), GOLD)
    g.box("Chandelier Chain", point + Vector3.UP * 0.45, Vector3(0.045, 0.9, 0.045), DARK)
    for index: int in range(8):
        var angle: float = float(index) * TAU / 8.0
        _candle(g, point + Vector3(sin(angle) * 0.8, 0.13, cos(angle) * 0.8))

static func _sconce(g: InteriorGeometry, point: Vector3) -> void:
    g.box("Iron Sconce", point, Vector3(0.16, 0.45, 0.16), DARK)
    _candle(g, point + Vector3.UP * 0.3)

static func _candle(g: InteriorGeometry, point: Vector3) -> void:
    g.box("Beeswax Candle", point, Vector3(0.1, 0.24, 0.1), Color("e6cf9b"))
    var flame: SphereMesh = SphereMesh.new()
    flame.radius = 0.07
    flame.height = 0.22
    flame.radial_segments = 6
    flame.rings = 3
    g.append_mesh(flame, Transform3D(Basis.IDENTITY, point + Vector3.UP * 0.2), Color("ffd291"))
