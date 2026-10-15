extends RefCounted
class_name BusinessInterior

static func furnish(geometry: InteriorGeometry, rect: Rect2, y: float, kind: String, rear: bool) -> void:
    var point: Vector3 = Vector3(rect.end.x - 0.58, y, rect.position.y + 1.85)
    geometry.proxy("Writing Desk", point + Vector3.UP * 0.45, Vector3(0.75, 0.9, 0.9))
    geometry.box("Shop Counter", point + Vector3.UP * 0.45, Vector3(0.75, 0.9, 0.9), Color("795538"))
    geometry.box("Countertop", point + Vector3.UP * 0.94, Vector3(0.79, 0.08, 0.94), Color("a18053"))
    geometry.box("Counter Panel", point + Vector3(-0.39, 0.45, 0), Vector3(0.03, 0.75, 0.8), SettlementBusinesses.colour(kind))
    BusinessDisplay.goods(geometry, point + Vector3.UP * 0.99, kind)
    if not rear: return # Keep L-shaped side-room entrances unobstructed.
    var bench: Vector3 = Vector3(rect.end.x - 0.45, y, rect.end.y - 0.75)
    geometry.proxy("Writing Desk", bench + Vector3.UP * 0.48, Vector3(0.66, 0.96, 1.0))
    geometry.box("Trade Workbench", bench + Vector3.UP * 1.0, Vector3(0.72, 0.08, 1.05), Color("99784f"))
    BusinessDisplay.goods(geometry, bench + Vector3.UP * 1.05, kind)
    for level: int in range(2):
        geometry.box("Stock Shelf", bench + Vector3(0, 1.45 + level * 0.5, 0), Vector3(0.4, 0.06, 1.0), Color("705237"))
        BusinessDisplay.goods(geometry, bench + Vector3(0, 1.49 + level * 0.5, 0), kind)
    if kind in ["bakery", "blacksmith", "pottery"] and rect.size.y >= 5.2:
        var oven: Vector3 = Vector3(rect.end.x - 0.44, y, rect.get_center().y + 0.85)
        geometry.box("Baking Oven" if kind == "bakery" else "Smith Forge" if kind == "blacksmith" else "Pottery Kiln", oven + Vector3.UP * 0.75, Vector3(0.62, 1.5, 0.8), Color("67645e"), true)
        geometry.box("Firebox", oven + Vector3(-0.32, 0.6, 0), Vector3(0.03, 0.55, 0.5), Color("292a2b"))
        geometry.box("Glowing Coals", oven + Vector3(-0.34, 0.36, 0), Vector3(0.03, 0.12, 0.4), Color("ce7034"))
