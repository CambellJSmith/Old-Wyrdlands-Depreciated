extends DungeonDoor
class_name NaturalExteriorDungeonDoor

const SIDES := 16
var _mouth: PackedVector3Array = PackedVector3Array()

func _build_frame_geometry() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = _get_masonry_seed()
    var shoulder := PackedVector3Array()
    var buried := PackedVector3Array()
    for index: int in range(SIDES):
        var angle := TAU * float(index) / float(SIDES)
        var opening := rng.randf_range(0.90, 1.13)
        _mouth.append(Vector3(cos(angle) * 1.22 * opening, 1.36 + sin(angle) * 1.5 * opening, -0.16))
        var lump := rng.randf_range(0.82, 1.32)
        var width := maxf(1.22 * opening + 0.35, 2.0 * lump)
        var height := maxf(1.5 * opening + 0.35, 1.95 * lump)
        shoulder.append(Vector3(cos(angle) * width, 1.36 + sin(angle) * height, rng.randf_range(-0.65, -0.35)))
        buried.append(Vector3(cos(angle) * 2.7 * lump, 1.36 + sin(angle) * 2.6 * lump, rng.randf_range(3.7, 4.5)))
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    tool.set_smooth_group(-1)
    var body := StaticBody3D.new()
    body.name = "NaturalRockCollision"
    body.collision_layer = 1
    body.collision_mask = 1
    add_child(body)
    for index: int in range(SIDES):
        var next := (index + 1) % SIDES
        var colour := Color(0.36, 0.365, 0.31).lightened(rng.randf_range(-0.055, 0.055))
        if shoulder[index].y > 2.5 and rng.randf() < 0.45: colour = colour.lerp(Color(0.27, 0.32, 0.19), 0.35)
        _quad(tool, _mouth[index], _mouth[next], shoulder[next], shoulder[index], colour)
        _quad(tool, shoulder[index], shoulder[next], buried[next], buried[index], colour.darkened(0.06))
        var points := PackedVector3Array([_mouth[index], _mouth[next], shoulder[index], shoulder[next], buried[index], buried[next]])
        var shape := ConvexPolygonShape3D.new()
        shape.points = points
        var collider := CollisionShape3D.new()
        collider.name = "RockLobe_%d" % index
        collider.shape = shape
        body.add_child(collider)
    tool.generate_normals()
    var mesh := tool.commit()
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    mesh.surface_set_material(0, material)
    var visual := MeshInstance3D.new()
    visual.name = "NaturalRockMouth"
    visual.mesh = mesh
    add_child(visual)
    var backstop := CollisionShape3D.new()
    backstop.name = "PortalBackstop"
    var stop := BoxShape3D.new()
    stop.size = Vector3(1.9, 2.75, 0.2)
    backstop.shape = stop
    backstop.position = Vector3(0, 1.375, 0.2)
    body.add_child(backstop)

func _build_exterior_masonry() -> void:
    pass # The exposed mouth is native rock, without masonry wings or foundations.

func _build_interaction_shape() -> void:
    # Configure builds interaction before visuals; use a compact elliptical
    # target rather than letting the old rectangle overlap the rock shoulders.
    var points := PackedVector3Array()
    for index: int in range(SIDES):
        var angle := TAU * float(index) / float(SIDES)
        for z: float in [-0.48, 0.1]:
            points.append(Vector3(cos(angle) * 0.98, 1.36 + sin(angle) * 1.3, z))
    var shape := ConvexPolygonShape3D.new()
    shape.points = points
    var collider := CollisionShape3D.new()
    collider.name = "InteractionShape"
    collider.shape = shape
    add_child(collider)

func _build_portal_surface() -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    tool.set_smooth_group(-1)
    for index: int in range(SIDES):
        var next := (index + 1) % SIDES
        for vertex: Vector3 in [Vector3(0, 1.36, -0.17), _mouth[index], _mouth[next]]:
            tool.set_color(Color(0.009, 0.012, 0.008) if vertex.x == 0.0 and vertex.y == 1.36 else Color(0.024, 0.026, 0.019))
            tool.add_vertex(vertex)
    tool.generate_normals()
    var mesh := tool.commit()
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    mesh.surface_set_material(0, material)
    var visual := MeshInstance3D.new()
    visual.name = "PortalSurface"
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # An opening cannot cast the shadow of a solid door slab.
    visual.mesh = mesh
    add_child(visual)

func _build_label(_display_name: String) -> void:
    super._build_label("Cave Entrance")
    var label := get_node("DoorLabel") as Label3D
    label.position = Vector3(0, 2.6, -0.75) # Keep the close-range hint in front of the irregular brow and inside the player's view.
    label.font_size = 23
    label.visibility_range_end = 5.0

func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
    for vertex: Vector3 in [a, b, c, a, c, d]:
        tool.set_color(colour)
        tool.add_vertex(vertex)
