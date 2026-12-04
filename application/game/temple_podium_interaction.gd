extends CanvasLayer
class_name TemplePodiumInteraction

const REACH: float = 3.0
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player"
@onready var _beacons: TempleBeacons = $"../World/TempleBeacons"
@onready var _awakening: CambellAwakening = $"../CambellAwakening"
var _prompt: Label
var _elapsed: float = 0.0

func _ready() -> void:
    layer = 12
    _prompt = Label.new()
    _prompt.text = "Awaken Temple Podium"
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _prompt.add_theme_font_size_override("font_size", 20)
    _prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
    _prompt.add_theme_constant_override("shadow_offset_x", 2)
    _prompt.add_theme_constant_override("shadow_offset_y", 2)
    add_child(_prompt)
    _prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    _prompt.offset_left = -300
    _prompt.offset_right = 300
    _prompt.offset_top = -105
    _prompt.offset_bottom = -65
    _prompt.hide()

func _gameplay_active() -> bool:
    return _player.is_physics_processing() and not _player.get_health_state().is_dead() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
    if not _gameplay_active(): _prompt.hide(); return
    _elapsed += delta
    if _elapsed < 0.12: return
    _elapsed = 0.0
    var podium: TemplePodium = _target()
    _prompt.visible = podium != null
    if podium != null: _prompt.text = OddityManifest.interact_prompt("Listen To Cambell" if _awakening.can_commune(podium) else "Awaken Temple Podium")

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and (event as InputEventKey).echo: return
    if not event.is_action_pressed("Interact") or not _gameplay_active(): return
    var podium: TemplePodium = _target()
    if podium == null: return
    if _beacons.activate(podium) or _awakening.commune(podium):
        OddityHaptics.pattern([[0.1, 0.3, 0.2], [0.2, 0.5, 0.2], [0.4, 0.75, 0.2], [0.9, 1.0, 0.45], [0.3, 0.4, 0.35]], -1, true) # The beam erupts.
        _prompt.hide()
        get_viewport().set_input_as_handled()

func _target() -> TemplePodium:
    var camera: Camera3D = _player.get_view_camera()
    var start: Vector3 = camera.global_position
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start - camera.global_basis.z * REACH)
    query.collide_with_areas = true
    query.exclude = [_player.get_rid()]
    var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty() or not hit.collider is TemplePodium: return null
    var podium: TemplePodium = hit.collider as TemplePodium
    if not podium.is_visible_in_tree() or not podium.can_process() or (not _beacons.can_activate(podium) and not _awakening.can_commune(podium)): return null
    return podium
