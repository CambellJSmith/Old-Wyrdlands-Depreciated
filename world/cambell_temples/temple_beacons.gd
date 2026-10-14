extends Node3D
class_name TempleBeacons
## Permanent beam ownership is independent of streamed temple geometry.

signal beacon_activated(identity: String, point: Vector3)

const HEIGHT: float = 8192.0
const MAX_BEACONS: int = 4096
var activated: Dictionary[String, Vector3] = {}
var _beams: Dictionary[String, Node3D] = {}
@onready var _terrain: InfiniteTerrain = $"../Terrain"
@onready var _story: LocketStory = $"../../LocketStory"

func _ready() -> void:
    _terrain.origin_shifted.connect(_rebase)

func can_activate(podium: TemplePodium) -> bool:
    return is_instance_valid(podium) and podium.is_inside_tree() and _story.has_temple_permission() and not activated.has(podium.temple_id) and activated.size() < MAX_BEACONS

func activate(podium: TemplePodium) -> bool:
    if not can_activate(podium): return false
    var point: Vector3 = _terrain.local_to_world_position(podium.global_position + Vector3.UP * 1.62)
    if not valid_snapshot({podium.temple_id: point}): return false
    activated[podium.temple_id] = point
    _create_beam(podium.temple_id, point)
    beacon_activated.emit(podium.temple_id, point)
    return true

func snapshot() -> Dictionary:
    return activated.duplicate()

func restore(data: Dictionary) -> void:
    for beam: Node3D in _beams.values(): beam.free()
    _beams.clear()
    activated.clear()
    if not valid_snapshot(data): return
    for identity: String in data:
        activated[identity] = data[identity]
        _create_beam(identity, data[identity])

static func valid_snapshot(data: Variant) -> bool:
    if not data is Dictionary or data.size() > MAX_BEACONS: return false
    for identity: Variant in data:
        if not identity is String or not identity.begins_with("cambell_temple:") or identity.length() > 128: return false
        if not data[identity] is Vector3 or not data[identity].is_finite(): return false
    return true

func _create_beam(identity: String, point: Vector3) -> void:
    var beam: Node3D = Node3D.new()
    beam.name = "Permanent Blue Temple Beam"
    for glow: bool in [false, true]:
        var visual: MeshInstance3D = MeshInstance3D.new()
        var mesh: CylinderMesh = CylinderMesh.new()
        mesh.top_radius = 0.5 if glow else 0.16
        mesh.bottom_radius = mesh.top_radius
        mesh.height = HEIGHT
        mesh.radial_segments = 12
        visual.mesh = mesh
        visual.position.y = HEIGHT * 0.5
        visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var material: StandardMaterial3D = StandardMaterial3D.new()
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.albedo_color = Color(0.03, 0.3, 1.0, 0.2 if glow else 0.9)
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
        material.emission_enabled = true
        material.emission = Color(0.03, 0.3, 1.0)
        material.emission_energy_multiplier = 3.0
        visual.material_override = material
        beam.add_child(visual)
    add_child(beam)
    beam.global_position = _terrain.world_to_local_position(point)
    _beams[identity] = beam

func _rebase() -> void:
    for identity: String in _beams:
        _beams[identity].global_position = _terrain.world_to_local_position(activated[identity])
