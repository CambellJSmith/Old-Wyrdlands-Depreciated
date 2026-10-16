extends SceneTree
func _initialize(): run.call_deferred()
func run() -> void:
    var scope := Node3D.new()
    root.add_child(scope)
    var transitions := WorldVisualTransition.new()
    scope.add_child(transitions)
    transitions.initialize(scope)
    var mesh := BoxMesh.new()
    var source := StandardMaterial3D.new()
    source.albedo_color = Color(0.2, 0.5, 0.8)
    mesh.material = source
    var a := MeshInstance3D.new()
    a.mesh = mesh
    scope.add_child(a)
    var b := MeshInstance3D.new()
    b.mesh = mesh
    scope.add_child(b)
    transitions.reveal(weakref(a))
    transitions.reveal(weakref(b))
    assert(a.get_surface_override_material(0) == b.get_surface_override_material(0), "Identical reveal cohorts duplicated materials")
    var shared: BaseMaterial3D = a.get_surface_override_material(0)
    transitions._process(0.2)
    var c := MeshInstance3D.new()
    c.mesh = mesh
    scope.add_child(c)
    transitions.reveal(weakref(c))
    assert(c.get_surface_override_material(0) != shared, "Different reveal start times shared mutable fade state")
    assert(shared.distance_fade_min_distance != c.get_surface_override_material(0).distance_fade_min_distance)
    var shader_a := Shader.new()
    shader_a.code = "shader_type spatial; void fragment() { ALBEDO = vec3(1.0); }"
    var shader_b := Shader.new()
    shader_b.code = shader_a.code
    var material_a := ShaderMaterial.new()
    material_a.shader = shader_a
    var material_b := ShaderMaterial.new()
    material_b.shader = shader_b
    var fade_a: ShaderMaterial = transitions._transition_material(material_a)
    var fade_b: ShaderMaterial = transitions._transition_material(material_b)
    assert(fade_a != fade_b and fade_a.shader == fade_b.shader, "Identical shader code compiled separate reveal shaders")
    transitions._process(2.0)
    assert(a.get_surface_override_material(0) == null and b.get_surface_override_material(0) == null and c.get_surface_override_material(0) == null)
    assert(source.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_DISABLED and source.albedo_color == Color(0.2, 0.5, 0.8))
    scope.queue_free()
    await process_frame
    print("PASS material cohort reuse, distinct fade timing, shader code reuse, source isolation and restoration")
    quit()
