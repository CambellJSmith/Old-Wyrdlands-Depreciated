extends RefCounted
class_name CastleInteriorFurniture
## Furnished royal rooms and role-owned activity anchors share household navigation.

const WOOD: Color = Color("594232")
const GOLD: Color = Color("bf9853")
const RED: Color = Color("712d3d")

static func build(g: InteriorGeometry, plan: Dictionary) -> Array[Dictionary]:
    var activities: Array[Dictionary] = []
    var upper: float = float(plan.height) + 0.09
    _throne(g)
    activities.append(_activity("royal_throne", "audience", "city_king", Vector3(0, 0.08, 6.2), Vector3(0, 0.08, 7.2), PI, "sit"))
    for index: int in range(6):
        var position: Vector3 = Vector3(-10.6 if index % 2 == 0 else -8.1, 0.09, 0.6 + float(index / 2) * 2.7)
        _bed(g, position, 1.15, false)
        var entry: Dictionary = _activity("guard_bed_%d" % index, "sleep", "city_knight", position + Vector3(0.95, -0.01, 0), position + Vector3(0, 0.69, -0.8), 0, "sleep")
        entry["slot"] = index
        activities.append(entry)
        _footlocker(g, position + Vector3(0, 0, -1.15))
    for index: int in range(2):
        var point: Vector3 = Vector3(-4.5 if index == 0 else 4.5, 0.08, 5.1)
        activities.append(_activity("hall_watch_%d" % index, "watch", "city_knight", point, point, PI, "watch"))
    _armoury(g)
    _banquet(g, activities)
    _kitchen(g)
    var royal_bed: Vector3 = Vector3(-8.1, upper, 6.3)
    _bed(g, royal_bed, 2.2, true)
    activities.append(_activity("royal_bed", "sleep", "city_king", royal_bed + Vector3(1.5, -0.01, 0), royal_bed + Vector3(0, 0.69, -0.8), 0, "sleep"))
    HouseInteriorFurniture.wardrobe(g, Vector3(-10.9, upper, 7.3), 1.2)
    HouseInteriorFurniture.desk(g, Vector3(-4.2, upper, 7.8), 1.5)
    _fireplace(g, Vector3(-11.1, upper, 3.4))
    _solar(g, upper)
    _council(g, upper)
    _library(g, upper)
    CastleInteriorArchitecture._runner(g, Vector3(-8.1, upper + 0.04, 3.2), Vector2(4.5, 2.4), RED)
    var chest: LootChest = LootChest.new()
    chest.name = "Household Chest"
    chest.loot_key = String(plan.parameters.get("interior_key", "castle:%d" % int(plan.parameters.get("seed", 1))))
    chest.seed_value = int(plan.parameters.get("seed", 1))
    chest.position = Vector3(-4.1, upper, 2.3)
    g.add_component(chest)
    return activities

static func _activity(key: String, kind: String, role: String, approach: Vector3, pose: Vector3, yaw: float, posture: String) -> Dictionary:
    return {"key": key, "kind": kind, "role": role, "approach": approach, "pose": pose, "yaw": yaw, "posture": posture}

static func _throne(g: InteriorGeometry) -> void:
    g.box("Throne Stone Inlay", Vector3(0, 0.12, 7.1), Vector3(4.5, 0.025, 3.1), Color("d0c6ae"))
    g.proxy("Royal Throne", Vector3(0, 0.65, 7.25), Vector3(1.45, 1.15, 1.0))
    g.box("Throne Seat", Vector3(0, 0.58, 7.2), Vector3(1.35, 0.2, 1.05), RED)
    g.box("Throne Back", Vector3(0, 1.6, 7.7), Vector3(1.45, 2.2, 0.16), WOOD)
    g.box("Throne Upholstery", Vector3(0, 1.6, 7.59), Vector3(1.12, 1.7, 0.07), RED)
    for side: float in [-1, 1]:
        g.box("Throne Gilt Upright", Vector3(side * 0.7, 1.55, 7.65), Vector3(0.12, 2.7, 0.18), GOLD)
        g.box("Throne Arm", Vector3(side * 0.7, 0.96, 7.15), Vector3(0.18, 0.17, 1.25), GOLD)
    g.box("Throne Crest", Vector3(0, 2.8, 7.65), Vector3(1.7, 0.22, 0.2), GOLD)
    for x: float in [-0.6, -0.3, 0, 0.3, 0.6]:
        g.box("Throne Crown", Vector3(x, 2.98 + (0.15 if x == 0 else 0), 7.65), Vector3(0.13, 0.4, 0.18), GOLD)

static func _bed(g: InteriorGeometry, point: Vector3, width: float, royal: bool) -> void:
    g.box("Royal Bed Frame" if royal else "Guard Bed Frame", point + Vector3.UP * 0.26, Vector3(width, 0.5, 1.9), WOOD, true)
    g.box("Mattress", point + Vector3.UP * 0.55, Vector3(width - 0.06, 0.16, 1.82), Color("d6c7a7"))
    g.box("Woven Bedding", point + Vector3(0, 0.65, -0.12), Vector3(width - 0.08, 0.06, 1.4), RED if royal else Color("3e586a"))
    g.box("Bed Headboard", point + Vector3(0, 0.68, 0.96), Vector3(width + 0.04, 0.85, 0.08), WOOD)
    for x: float in [-width * 0.24, width * 0.24] if royal else [0.0]:
        g.box("Linen Pillow", point + Vector3(x, 0.7, 0.65), Vector3(width * (0.35 if royal else 0.7), 0.13, 0.38), Color("eee2c9"))
    if royal:
        for x: float in [-width * 0.52, width * 0.52]:
            for z: float in [-0.98, 0.98]:
                g.box("Canopy Post", point + Vector3(x, 1.7, z), Vector3(0.12, 3.3, 0.12), WOOD)
        g.box("Royal Bed Canopy", point + Vector3.UP * 3.3, Vector3(width + 0.3, 0.18, 2.2), RED)
        for x: float in [-width * 0.51, width * 0.51]:
            g.box("Canopy Curtain", point + Vector3(x, 2.25, 0.6), Vector3(0.05, 1.9, 0.8), RED)
        g.box("Bedding Gold Border", point + Vector3(0, 0.69, -0.72), Vector3(width - 0.08, 0.02, 0.12), GOLD)

static func _footlocker(g: InteriorGeometry, point: Vector3) -> void:
    g.box("Guard Footlocker", point + Vector3.UP * 0.23, Vector3(0.85, 0.46, 0.4), WOOD, true)
    for x: float in [-0.28, 0.28]:
        g.box("Footlocker Iron Band", point + Vector3(x, 0.24, -0.21), Vector3(0.06, 0.45, 0.025), Color("354049"))

static func _armoury(g: InteriorGeometry) -> void:
    g.proxy("Armoury Rack", Vector3(-10.9, 0.85, -3.2), Vector3(0.8, 1.5, 3.0))
    for z: float in [-4.2, -3.2, -2.2]:
        g.box("Spear Shaft", Vector3(-10.6, 1.4, z), Vector3(0.055, 2.6, 0.055), WOOD)
        var head: PrismMesh = PrismMesh.new()
        head.size = Vector3(0.2, 0.35, 0.08)
        g.append_mesh(head, Transform3D(Basis.IDENTITY, Vector3(-10.6, 2.85, z)), Color("b4c0c5"))
        var shield: CylinderMesh = CylinderMesh.new()
        shield.top_radius = 0.38
        shield.bottom_radius = 0.38
        shield.height = 0.08
        shield.radial_segments = 12
        g.append_mesh(shield, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-11.4, 1.3, z)), Color("536c79"))
    HouseInteriorFurniture.desk(g, Vector3(-8.1, 0.09, -4.5), 1.4)
    for x: float in [-8.6, -8.1, -7.6]:
        g.box("Armoury Sword", Vector3(x, 0.97, -4.5), Vector3(0.08, 0.06, 0.65), Color("aab7bb"))

static func _banquet(g: InteriorGeometry, activities: Array[Dictionary]) -> void:
    var table: Vector3 = Vector3(9.1, 0.09, 0.3)
    g.proxy("Banquet Table", table + Vector3.UP * 0.43, Vector3(1.5, 0.86, 7.0))
    g.box("Banquet Tabletop", table + Vector3.UP * 0.86, Vector3(1.6, 0.12, 7.1), Color("8e6946"))
    g.box("Banquet Table Runner", table + Vector3.UP * 0.93, Vector3(0.65, 0.02, 6.9), RED)
    for z: float in [-2.2, 2.8]:
        g.box("Table Trestle", Vector3(9.1, 0.53, z), Vector3(1.25, 0.8, 0.18), WOOD)
        g.box("Trestle Foot", Vector3(9.1, 0.18, z), Vector3(1.5, 0.18, 0.4), WOOD)
    for row: int in range(4):
        var z: float = -2.0 + row * 1.5
        for side: float in [-1, 1]:
            var seat: Vector3 = Vector3(9.1 + side * 1.2, 0.08, z)
            g.proxy("Banquet Chair", seat + Vector3.UP * 0.28, Vector3(0.55, 0.5, 0.55))
            g.box("Banquet Chair Seat", seat + Vector3.UP * 0.5, Vector3(0.55, 0.1, 0.55), WOOD)
            for x: float in [-0.21, 0.21]:
                for leg_z: float in [-0.21, 0.21]:
                    g.box("Chair Leg", seat + Vector3(x, 0.23, leg_z), Vector3(0.07, 0.46, 0.07), WOOD)
            g.box("Banquet Chair Back", seat + Vector3(side * 0.25, 0.8, 0), Vector3(0.1, 0.9, 0.6), WOOD)
            activities.append(_activity("banquet_%d_%d" % [row, int(side)], "eat", "", seat + Vector3(0, 0, -0.6), seat, -PI / 2 if side > 0 else PI / 2, "eat"))
            _place_setting(g, Vector3(9.1 + side * 0.5, 1.04, z))

static func _place_setting(g: InteriorGeometry, point: Vector3) -> void:
    var plate: CylinderMesh = CylinderMesh.new()
    plate.top_radius = 0.18
    plate.bottom_radius = 0.18
    plate.height = 0.035
    plate.radial_segments = 12
    g.append_mesh(plate, Transform3D(Basis.IDENTITY, point), Color("d1c4a4"))
    var goblet: CylinderMesh = CylinderMesh.new()
    goblet.top_radius = 0.065
    goblet.bottom_radius = 0.04
    goblet.height = 0.15
    goblet.radial_segments = 8
    g.append_mesh(goblet, Transform3D(Basis.IDENTITY, point + Vector3(0, 0.06, 0.3)), GOLD)

static func _kitchen(g: InteriorGeometry) -> void:
    g.box("Kitchen Cabinet", Vector3(9.2, 0.55, 8.2), Vector3(3.0, 0.95, 0.85), WOOD, true)
    g.box("Kitchen Worktop", Vector3(9.2, 1.05, 8.2), Vector3(3.1, 0.12, 0.95), Color("b7a888"))
    for x: float in [8.2, 8.8, 9.4, 10.0]:
        var jar: CylinderMesh = CylinderMesh.new()
        jar.top_radius = 0.12
        jar.bottom_radius = 0.16
        jar.height = 0.3
        jar.radial_segments = 8
        g.append_mesh(jar, Transform3D(Basis.IDENTITY, Vector3(x, 1.25, 8.35)), Color("ae7951"))
    _fireplace(g, Vector3(11.0, 0.09, 6.9))

static func _fireplace(g: InteriorGeometry, point: Vector3) -> void:
    var facing: float = -1.0 if point.x > 0 else 1.0
    for z: float in [-0.8, 0.8]:
        g.box("Hearth Jamb", point + Vector3(0, 0.8, z), Vector3(0.65, 1.5, 0.25), Color("bbb4a1"), true)
    g.box("Hearth Mantel", point + Vector3.UP * 1.65, Vector3(0.9, 0.3, 2.05), Color("c4baa1"), true)
    g.box("Hearth Coal", point + Vector3.UP * 0.2, Vector3(0.55, 0.12, 1.2), Color("d17b3b"))
    g.box("Hearth Iron Grate", point + Vector3(facing * 0.35, 0.35, 0), Vector3(0.06, 0.4, 1.35), Color("303a3f"))

static func _solar(g: InteriorGeometry, y: float) -> void:
    g.proxy("Settle Bench", Vector3(-10.7, y + 0.4, -2.5), Vector3(1.1, 0.8, 2.4))
    g.box("Solar Upholstery", Vector3(-10.7, y + 0.65, -2.5), Vector3(1.0, 0.15, 2.3), RED)
    HouseInteriorFurniture.desk(g, Vector3(-4.4, y, -4.8), 1.7)
    g.box("Solar Side Table", Vector3(-8.7, y + 0.45, -2.5), Vector3(0.9, 0.9, 1.3), WOOD, true)
    _place_setting(g, Vector3(-8.7, y + 0.95, -2.5))

static func _council(g: InteriorGeometry, y: float) -> void:
    HouseInteriorFurniture._table(g, Vector3(7.2, y, -3.0), 3.0, 1.8)
    g.box("Council Map", Vector3(7.2, y + 0.88, -3.0), Vector3(1.7, 0.02, 1.1), Color("d2bc88"))
    for index: int in range(5):
        g.box("Map Road", Vector3(6.65 + index * 0.26, y + 0.895, -3.0), Vector3(0.04, 0.01, 0.8 - index * 0.1), Color("82674e"))
    HouseInteriorFurniture.wardrobe(g, Vector3(10.8, y, -4.9), 1.2)

static func _library(g: InteriorGeometry, y: float) -> void:
    for z: float in [2.0, 4.5, 7.0]:
        g.box("Library Cabinet", Vector3(11.1, y + 1.1, z), Vector3(0.8, 2.2, 1.8), WOOD, true)
        for shelf: int in range(3):
            for book: int in range(7):
                var colour: Color = [Color("6e3842"), Color("3b5c62"), Color("b5945d"), Color("62597b")][(book + shelf) % 4]
                g.box("Bound Folio", Vector3(10.66, y + 0.4 + shelf * 0.65, z - 0.69 + book * 0.23), Vector3(0.24, 0.38 + 0.03 * (book % 3), 0.17), colour)
    HouseInteriorFurniture.desk(g, Vector3(5.3, y, 7.6), 2.0)
    for z: float in [2.5, 5.0]:
        g.proxy("Settle Bench", Vector3(4.0, y + 0.35, z), Vector3(1.0, 0.7, 1.5))
        g.box("Library Seat", Vector3(4.0, y + 0.6, z), Vector3(0.95, 0.12, 1.45), Color("3e586a"))
