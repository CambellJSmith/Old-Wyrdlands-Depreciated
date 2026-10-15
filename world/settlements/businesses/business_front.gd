extends RefCounted
class_name BusinessFront

static func build(root: Node3D, parameters: Dictionary) -> void:
    var kind: String = String(parameters.get("business", ""))
    if kind not in SettlementBusinesses.KINDS: return
    root.set_meta("business_kind", kind)
    root.set_meta("building_title", SettlementBusinesses.title(kind))
    var front: Node3D = Node3D.new()
    front.name = "Business Shopfront"
    root.add_child(front)
    var geometry: InteriorGeometry = InteriorGeometry.new(front)
    var width: float = float(parameters.width)
    var z: float = -float(parameters.depth) * 0.5
    var colour: Color = SettlementBusinesses.colour(kind)
    geometry.box("Shop Signboard", Vector3(0, 3.05, z - 0.16), Vector3(minf(3.3, width - 0.5), 0.55, 0.12), Color("4c382b"))
    geometry.box("Sign Border", Vector3(0, 2.77, z - 0.19), Vector3(minf(3.3, width - 0.5), 0.045, 0.14), colour.lightened(0.2))
    var sign: Label3D = Label3D.new()
    sign.name = "Business Sign"
    sign.text = SettlementBusinesses.title(kind)
    sign.font_size = 40
    sign.pixel_size = 0.003
    sign.modulate = Color("f1dfb6")
    sign.position = Vector3(0, 3.05, z - 0.24)
    sign.rotation.y = PI
    front.add_child(sign)
    for stripe: int in range(8):
        var span: float = (width - 0.6) / 8.0
        geometry.box("Striped Shop Awning", Vector3(-width * 0.5 + 0.3 + (stripe + 0.5) * span, 2.6, z - 0.35), Vector3(span, 0.07, 0.86), colour if stripe % 2 == 0 else Color("d8c8a6"))
        geometry.box("Awning Valance", Vector3(-width * 0.5 + 0.3 + (stripe + 0.5) * span, 2.48, z - 0.76), Vector3(span, 0.2, 0.04), colour if stripe % 2 == 0 else Color("d8c8a6"))
    var display: Vector3 = Vector3(width * 0.5 - 0.75, 0, z - 0.3)
    geometry.box("Street Display Stand", display + Vector3.UP * 0.65, Vector3(0.8, 0.1, 0.55), Color("805e3e"))
    for side: int in [-1, 1]: geometry.box("Display Leg", display + Vector3(side * 0.3, 0.3, 0), Vector3(0.08, 0.6, 0.4), Color("5e4530"))
    BusinessDisplay.goods(geometry, display + Vector3.UP * 0.7, kind)
    geometry.finish()
