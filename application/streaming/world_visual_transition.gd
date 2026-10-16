extends Node
class_name WorldVisualTransition
# Temporary material copies keep authored resources and steady-state rendering intact.
const DURATION: float = 0.65
static var instance: WorldVisualTransition
var _scope: Node
var _active: Dictionary[int, Dictionary] = {}
var _shaders: Dictionary[String, Shader] = {}
var _material_frame: int = -1
var _material_cohorts: Dictionary[String, Material] = {}

func initialize(scope: Node) -> void:
    instance = self
    _scope = scope
    get_tree().node_added.connect(_on_node_added)
    _scan(scope)

func _exit_tree() -> void:
    if instance == self: instance = null

func _scan(node: Node) -> void:
    _on_node_added(node)
    for child: Node in node.get_children(): _scan(child)

func _on_node_added(node: Node) -> void:
    if not (node is MeshInstance3D or node is MultiMeshInstance3D): return
    if not _scope.is_ancestor_of(node): return
    var parent: Node = node
    while parent != _scope:
        if parent is DenseGroundCoverStreamer or parent is FirstPersonPlayer or parent is CanvasLayer or parent is SubViewport: return
        parent = parent.get_parent()
    reveal.call_deferred(weakref(node))

func reveal(reference: WeakRef) -> void:
    var node: GeometryInstance3D = reference.get_ref() as GeometryInstance3D
    if not is_instance_valid(node) or node.is_queued_for_deletion(): return
    if node.has_meta("visual_transition_ghost"): return
    if _active.has(node.get_instance_id()): return
    _fade(node, false)

func _fade(node: GeometryInstance3D, outgoing: bool) -> void:
    var token := RuntimeProfiler.begin("visual_transition.prepare")
    _prepare_fade(node, outgoing)
    RuntimeProfiler.end(token)

func _prepare_fade(node: GeometryInstance3D, outgoing: bool) -> void:
    # A repeated reveal restores its originals before installing another transition.
    var identity: int = node.get_instance_id()
    if _active.has(identity):
        _restore(_active[identity])
        _active.erase(identity)
    if node is MultiMeshInstance3D and node.multimesh == null: return
    var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh
    if mesh == null: return
    var originals: Array[Material] = []
    var materials: Array[Material] = []
    var override: Material = node.material_override
    var count: int = 1 if override != null else mesh.get_surface_count()
    for surface: int in range(count):
        var source: Material = override
        if override == null:
            source = node.get_surface_override_material(surface) if node is MeshInstance3D else null
            originals.append(source)
            if source == null: source = mesh.surface_get_material(surface)
        var material: Material = _transition_material(source, outgoing)
        materials.append(material)
        if override != null: node.material_override = material
        elif node is MeshInstance3D: node.set_surface_override_material(surface, material)
    # Single-surface batches need only a node override. Multi-surface batches
    # need a private mesh resource; neither path rewrites instance buffers.
    var original_mesh: Mesh = mesh
    if node is MultiMeshInstance3D and override == null:
        if count == 1:
            node.material_override = materials[0]
        else:
            var private_mesh: Mesh = mesh.duplicate() as Mesh
            for surface: int in range(count): private_mesh.surface_set_material(surface, materials[surface])
            node.multimesh.mesh = private_mesh
    var record: Dictionary = {"node": weakref(node), "identity": identity, "elapsed": 0.0, "outgoing": outgoing,
        "override": override, "originals": originals, "materials": materials, "mesh": original_mesh}
    _active[identity] = record
    _apply(record, 1.0 if outgoing else 0.0)

func _transition_material(source: Material, outgoing: bool = false) -> Material:
    var frame: int = Engine.get_process_frames()
    if frame != _material_frame:
        _material_frame = frame
        _material_cohorts.clear()
    var key := "%s:%s" % [source.get_instance_id() if source != null else 0, outgoing]
    if not _material_cohorts.has(key): _material_cohorts[key] = _create_transition_material(source)
    return _material_cohorts[key]

func _create_transition_material(source: Material) -> Material:
    if source == null: source = StandardMaterial3D.new()
    if source is BaseMaterial3D:
        var copy: BaseMaterial3D = source.duplicate() as BaseMaterial3D
        copy.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
        return copy
    if source is ShaderMaterial:
        var original: Shader = source.shader
        if original == null: return source
        var shader_key: String = original.code.sha256_text()
        if not _shaders.has(shader_key):
            var expression: RegEx = RegEx.new()
            expression.compile("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{")
            if expression.search(original.code) == null: return source
            var shader: Shader = Shader.new()
            var code: String = expression.sub(original.code, "void fragment() {\nfloat stream_sample = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));\nif (stream_sample >= stream_reveal) { discard; }\n")
            var declaration_end: int = code.find(";") + 1
            shader.code = code.insert(declaration_end, "\nuniform float stream_reveal = 1.0;\n")
            _shaders[shader_key] = shader
        var copy: ShaderMaterial = source.duplicate() as ShaderMaterial
        copy.shader = _shaders[shader_key]
        return copy
    return source

func _apply(record: Dictionary, amount: float) -> void:
    for material: Material in record.materials:
        if material is BaseMaterial3D:
            # Shift a very broad built-in dither band to approximate uniform
            # coverage while preserving all authored material features.
            const FADE_SPAN: float = 100000000.0
            material.distance_fade_min_distance = -amount * FADE_SPAN
            material.distance_fade_max_distance = (1.0 - amount) * FADE_SPAN
        elif material is ShaderMaterial and material.shader in _shaders.values():
            material.set_shader_parameter("stream_reveal", amount)

func _restore(record: Dictionary) -> void:
    var node: GeometryInstance3D = record.node.get_ref() as GeometryInstance3D
    if not is_instance_valid(node): return
    node.material_override = record.override
    if record.override == null:
        if node is MeshInstance3D:
            for surface: int in range(record.originals.size()): node.set_surface_override_material(surface, record.originals[surface])
        else: node.multimesh.mesh = record.mesh

func _process(delta: float) -> void:
    var token := RuntimeProfiler.begin("visual_transition.update")
    _update_fades(delta)
    RuntimeProfiler.end(token)

func _update_fades(delta: float) -> void:
    # Reveals created before and after this update have different elapsed times.
    _material_cohorts.clear()
    for record: Dictionary in _active.values():
        var node: GeometryInstance3D = record.node.get_ref() as GeometryInstance3D
        if not is_instance_valid(node):
            _active.erase(record.identity)
            continue
        record.elapsed += delta
        # Finish revealing the replacement before fading its predecessor. This
        # avoids holes where built-in materials use the same dither sample.
        var duration: float = DURATION * 2.0 if record.outgoing else DURATION
        var progress: float = smoothstep(DURATION if record.outgoing else 0.0, duration, record.elapsed)
        _apply(record, 1.0 - progress if record.outgoing else progress)
        if record.elapsed >= duration:
            _restore(record)
            _active.erase(record.identity)
            if record.outgoing: node.queue_free()

func retain_lod_visuals(root: Node) -> void:
    # Retain just outgoing draw resources for a short crossfade, without physics.
    for child: Node in root.get_children():
        if child.has_meta("visual_transition_ghost"):
            _active.erase(child.get_instance_id())
            child.queue_free()
    for child: Node in root.get_children():
        if not child is MultiMeshInstance3D or not child.visible or child.has_meta("visual_transition_ghost"): continue
        # Finish an in-flight reveal before capturing its authored mesh/materials.
        var identity: int = child.get_instance_id()
        if _active.has(identity):
            _restore(_active[identity])
            _active.erase(identity)
        var ghost: MultiMeshInstance3D = MultiMeshInstance3D.new()
        ghost.set_meta("visual_transition_ghost", true)
        var original: MultiMesh = child.multimesh
        var data := MultiMesh.new()
        data.transform_format = original.transform_format
        data.use_colors = original.use_colors
        data.use_custom_data = original.use_custom_data
        data.mesh = original.mesh
        data.instance_count = original.instance_count
        var buffer: PackedFloat32Array = original.buffer
        if not buffer.is_empty(): data.buffer = buffer
        data.visible_instance_count = original.visible_instance_count
        data.custom_aabb = original.custom_aabb
        ghost.multimesh = data
        ghost.transform = child.transform
        ghost.material_override = child.material_override
        ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(ghost)
        _fade(ghost, true)

func reveal_lod_visuals(root: Node) -> void:
    for child: Node in root.get_children():
        if child is MultiMeshInstance3D and child.visible and not child.has_meta("visual_transition_ghost"):
            _fade(child, false)
