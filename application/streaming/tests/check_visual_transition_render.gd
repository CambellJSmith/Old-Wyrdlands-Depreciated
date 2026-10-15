extends SceneTree

func _initialize() -> void: run.call_deferred()

func coverage() -> int:
    for frame: int in range(3):
        await process_frame
        await RenderingServer.frame_post_draw
    var image: Image = root.get_texture().get_image()
    var count: int = 0
    for y: int in range(image.get_height()):
        for x: int in range(image.get_width()):
            if image.get_pixel(x, y).r > 0.1: count += 1
    return count

func run() -> void:
    if DisplayServer.get_name() == "headless":
        quit(1)
        return
    root.size = Vector2i(128, 128)
    RenderingServer.set_default_clear_color(Color.BLACK)
    var scope := Node3D.new()
    root.add_child(scope)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 0, 4)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 2.0
    scope.add_child(camera)
    var transitions := WorldVisualTransition.new()
    scope.add_child(transitions)
    transitions.initialize(scope)
    transitions.set_process(false)
    var standard := StandardMaterial3D.new()
    standard.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    standard.albedo_color = Color.RED
    var custom := ShaderMaterial.new()
    custom.shader = Shader.new()
    custom.shader.code = "shader_type spatial; render_mode unshaded; void fragment() { ALBEDO = vec3(1.0, 0.0, 0.0); }"
    var flora := ShaderMaterial.new()
    flora.shader = preload("res://world/vegetation/ground_flora.gdshader")
    flora.set_shader_parameter("wind_strength", 0.0)
    var environment := WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color.WHITE
    environment.environment.ambient_light_energy = 1.0
    scope.add_child(environment)
    for source: Material in [standard, custom, flora]:
        var mesh := BoxMesh.new()
        mesh.material = source
        var node := MeshInstance3D.new()
        node.mesh = mesh
        scope.add_child(node)
        var initial: int = await coverage()
        print("REVEAL ", source.get_class(), " initial=", initial)
        assert(initial == 0, "New geometry flashed before its reveal")
        
        transitions._process(WorldVisualTransition.DURATION * 0.5)
        var partial: int = await coverage()
        transitions._process(WorldVisualTransition.DURATION)
        var full: int = await coverage()
        print("REVEAL partial=", partial, " full=", full)
        assert(partial > full / 5 && partial < full * 4 / 5, "Material did not reveal gradually")
        assert(node.get_surface_override_material(0) == null)
        node.queue_free()
        await process_frame
    scope.queue_free()
    await process_frame
    print("PASS rendered StandardMaterial3D and ShaderMaterial dither reveals and authored material restoration")
    quit()
