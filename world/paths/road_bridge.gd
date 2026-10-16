extends RefCounted
class_name RoadBridge

static func build(definition: Dictionary, terrain: InfiniteTerrain, chunk: Vector2i) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = "RoadBridge"
    body.collision_layer = 1
    body.collision_mask = 0
    var origin := Vector2(chunk)*WorldPathNetwork.CHUNK_SIZE
    var ground := CampSampler.for_terrain(terrain)
    var sections := RoadBridgePath.sections(definition,ground.ground_height)
    var shift := Vector3(origin.x,0,origin.y)
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(.28,.19,.11)
    wood.roughness = .95
    var plank := StandardMaterial3D.new()
    plank.albedo_color = Color(.32,.225,.135)
    plank.roughness = wood.roughness
    var stone := StandardMaterial3D.new()
    stone.albedo_color = Color(.38,.37,.34)
    stone.roughness = 1.0
    var stream := SurfaceTool.new()
    stream.begin(Mesh.PRIMITIVE_TRIANGLES)
    var faces := PackedVector3Array()
    for i in range(1,sections.size()):
        var a: Vector3 = sections[i-1].centre-sections[i-1].side-shift
        var b: Vector3 = sections[i-1].centre+sections[i-1].side-shift
        var c: Vector3 = sections[i].centre-sections[i].side-shift
        var d: Vector3 = sections[i].centre+sections[i].side-shift
        # Shared mitered sections make a continuous deck: no cracks or
        # overlapping box corners at bends. Physics uses these exact top faces.
        faces.append_array(PackedVector3Array([a,b,c,b,d,c]))
        _deck_triangle(stream,a,b,c,Vector3.UP)
        _deck_triangle(stream,b,d,c,Vector3.UP)
        var down := Vector3.DOWN*0.24
        _deck_triangle(stream,a+down,c+down,b+down,Vector3.DOWN)
        _deck_triangle(stream,b+down,c+down,d+down,Vector3.DOWN)
        for pair in [[a,c],[d,b]]:
            var normal: Vector3 = (pair[1]-pair[0]).cross(Vector3.UP).normalized()
            _deck_triangle(stream,pair[0],pair[1],pair[0]+down,normal)
            _deck_triangle(stream,pair[1],pair[1]+down,pair[0]+down,normal)
    for index: int in [0,sections.size()-1]:
        var p: Vector3 = sections[index].centre-shift
        var side: Vector3 = sections[index].side
        var direction: Vector3 = (sections[1].centre-sections[0].centre) if index == 0 else (sections[-2].centre-sections[-1].centre)
        _deck_triangle(stream,p-side,p+side,p-side+Vector3.DOWN*.24,-direction.normalized())
        _deck_triangle(stream,p+side,p+side+Vector3.DOWN*.24,p-side+Vector3.DOWN*.24,-direction.normalized())
    var visual := MeshInstance3D.new()
    visual.mesh = stream.commit()
    visual.mesh.surface_set_material(0,wood)
    body.add_child(visual)
    var collision := CollisionShape3D.new()
    var shape := ConcavePolygonShape3D.new()
    shape.backface_collision = true
    shape.set_faces(faces)
    collision.shape = shape
    body.add_child(collision)
    var previous_support := -16.0
    for i in range(sections.size()):
        var p: Vector3 = sections[i].centre-shift
        var side: Vector3 = sections[i].side
        if i > 0 and i < sections.size()-1:
            _beam(body,p-side+Vector3.UP*.015,p+side+Vector3.UP*.015,.15,.025,plank,false)
        if sections[i].along-previous_support >= 16.0 and i > 0 and i < sections.size()-1:
            previous_support = sections[i].along
            var world_point := Vector2(p.x,p.z)+origin
            var bottom := ground.ground_height(world_point)+.1
            if p.y-.12-bottom >= 1.0:
                var wide := .45 if p.y-bottom < 8 else 1.4
                _beam(body,Vector3(p.x,bottom,p.z),p-Vector3.UP*.12,wide,wide,wood if p.y-bottom < 8 else stone,true)
        for sign_value in [-1,1]:
            var rail: Vector3 = p+side*sign_value*.96
            _beam(body,rail-Vector3.UP*.1,rail+Vector3.UP, .16,.16,wood,false)
            if i > 0:
                var previous: Vector3 = sections[i-1].centre-shift+sections[i-1].side*sign_value*.96
                _beam(body,previous+Vector3.UP*.85,rail+Vector3.UP*.85,.12,.12,wood,false)
    CityStaticBatch.build_sync(body)
    for child in body.get_children():
        if child is MeshInstance3D and child.mesh == null: child.free()
    return body

static func _deck_triangle(stream: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
    var face_normal := -(b-a).cross(c-a).normalized()
    if face_normal.dot(normal) < 0.0:
        stream.set_normal(-face_normal)
        stream.add_vertex(a)
        stream.add_vertex(c)
        stream.add_vertex(b)
    else:
        stream.set_normal(face_normal)
        stream.add_vertex(a)
        stream.add_vertex(b)
        stream.add_vertex(c)

static func _beam(parent: StaticBody3D, a: Vector3, b: Vector3, width: float, depth: float, material: Material, collision: bool):
    var transform := Transform3D(Basis.looking_at((b-a).normalized(),Vector3.FORWARD if absf((b-a).normalized().y) > .95 else Vector3.UP),(a+b)*.5)
    var size := Vector3(width,depth,a.distance_to(b))
    var visual := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = material
    visual.mesh = mesh
    visual.transform = transform
    parent.add_child(visual)
    if collision:
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        shape.shape = box
        shape.transform = transform
        parent.add_child(shape)

static func _beam_visual(parent: Node3D, a: Vector3, b: Vector3, width: float, depth: float, material: Material):
    var visual := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(width,depth,a.distance_to(b))
    mesh.material = material
    visual.mesh = mesh
    visual.transform = Transform3D(Basis.looking_at((b-a).normalized(),Vector3.FORWARD if absf((b-a).normalized().y)>.95 else Vector3.UP),(a+b)*.5)
    parent.add_child(visual)
