extends RefCounted
class_name BusinessDisplay

static func goods(geometry: InteriorGeometry, point: Vector3, kind: String) -> void:
    var colour: Color = SettlementBusinesses.colour(kind)
    match kind:
        "bakery":
            for index: int in range(3):
                var loaf: SphereMesh = SphereMesh.new()
                loaf.radius = 0.5
                loaf.height = 1.0
                loaf.radial_segments = 12
                loaf.rings = 6
                geometry.append_mesh(loaf, Transform3D(Basis.IDENTITY.scaled(Vector3(0.25, 0.16, 0.36)), point + Vector3((index - 1) * 0.18, 0.09, 0)), Color("c28c48"))
                geometry.box("Bread Score", point + Vector3((index - 1) * 0.18, 0.17, 0), Vector3(0.12, 0.012, 0.035), Color("e9be76"))
        "blacksmith":
            geometry.box("Anvil Foot", point + Vector3.UP * 0.08, Vector3(0.45, 0.16, 0.35), Color("343b41"))
            geometry.box("Anvil Waist", point + Vector3.UP * 0.22, Vector3(0.2, 0.16, 0.22), Color("414950"))
            geometry.box("Anvil Face", point + Vector3.UP * 0.34, Vector3(0.62, 0.12, 0.29), Color("748087"))
            geometry.box("Hammer Handle", point + Vector3(0.15, 0.06, 0.23), Vector3(0.36, 0.045, 0.045), Color("805d39"))
            geometry.box("Hammer Head", point + Vector3(-0.02, 0.07, 0.23), Vector3(0.12, 0.08, 0.14), Color("56616a"))
        "clothier":
            for index: int in range(4): geometry.box("Folded Cloth", point + Vector3(0, 0.04 + index * 0.06, 0), Vector3(0.5, 0.055, 0.4), colour.lightened(index * 0.1))
            HouseInteriorProps.vessel(geometry, point + Vector3(0.25, 0, 0.24), 0.07, 0.2, Color("d4bc87"), true)
        "cobbler":
            for side: int in [-1, 1]:
                geometry.box("Leather Boot Sole", point + Vector3(side * 0.15, 0.025, 0), Vector3(0.18, 0.05, 0.35), Color("302d28"))
                geometry.box("Leather Boot Toe", point + Vector3(side * 0.15, 0.09, -0.08), Vector3(0.17, 0.1, 0.2), Color("916844"))
                geometry.box("Leather Boot Upper", point + Vector3(side * 0.15, 0.19, 0.08), Vector3(0.16, 0.3, 0.14), Color("795234"))
        "apothecary":
            for index: int in range(3): HouseInteriorProps.vessel(geometry, point + Vector3((index - 1) * 0.2, 0, 0), 0.07, 0.22 + index * 0.03, colour.lightened(index * 0.1), true)
            HouseInteriorProps.herbs(geometry, point + Vector3(0, 0, 0.23), Color("829953"))
        "bookseller":
            for index: int in range(5):
                geometry.box("Bound Book", point + Vector3((index - 2) * 0.1, 0.16, 0), Vector3(0.08, 0.32 + (index % 2) * 0.06, 0.23), colour.lightened(index * 0.07))
                geometry.box("Book Spine Band", point + Vector3((index - 2) * 0.1, 0.11, -0.12), Vector3(0.07, 0.025, 0.012), Color("d4bc87"))
        "carpenter":
            for index: int in range(3): geometry.box("Planed Timber", point + Vector3(0, 0.04 + index * 0.06, 0), Vector3(0.6, 0.055, 0.25), Color("b69264"))
            geometry.box("Saw Blade", point + Vector3(0, 0.24, 0), Vector3(0.45, 0.04, 0.12), Color("8c969d"))
        "pottery":
            for index: int in range(3): HouseInteriorProps.vessel(geometry, point + Vector3((index - 1) * 0.22, 0, 0), 0.09, 0.2 + (index % 2) * 0.12, colour.lightened(index * 0.09))
        "inn":
            for side: int in [-1, 1]: HouseInteriorProps.vessel(geometry, point + Vector3(side * 0.2, 0, 0), 0.1, 0.22, Color("aa8454"))
            geometry.box("Serving Tray", point + Vector3(0, 0.015, 0), Vector3(0.65, 0.03, 0.45), Color("6e4f35"))
        _:
            geometry.box("Merchant Crate", point + Vector3(0, 0.16, 0), Vector3(0.5, 0.32, 0.45), Color("9b7648"))
            for index: int in range(3): geometry.box("Crate Slat", point + Vector3((index - 1) * 0.16, 0.16, -0.23), Vector3(0.025, 0.3, 0.015), Color("d0a66b"))
