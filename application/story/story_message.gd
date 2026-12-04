extends CanvasLayer
class_name StoryMessage
## Readable, dismissible quest narration using the existing gameplay input owner.

@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player"
var _panel: PanelContainer
var _text: Label
var _scroll: ScrollContainer
var _continue: Button
var _queue: Array[String] = []
var _was_paused: bool = false

func _ready() -> void:
    layer = 40
    process_mode = Node.PROCESS_MODE_ALWAYS
    _panel = PanelContainer.new()
    var style: StyleBoxFlat = StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.045, 0.08, 0.98)
    style.border_color = Color(0.15, 0.4, 0.65)
    style.set_border_width_all(2)
    style.set_corner_radius_all(8)
    _panel.add_theme_stylebox_override("panel", style)
    _panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _panel.offset_left = -340
    _panel.offset_right = 340
    _panel.offset_top = -220
    _panel.offset_bottom = 220
    add_child(_panel)
    var margin: MarginContainer = MarginContainer.new()
    for edge: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + edge, 24)
    _panel.add_child(margin)
    var column: VBoxContainer = VBoxContainer.new()
    column.add_theme_constant_override("separation", 20)
    margin.add_child(column)
    _text = Label.new()
    _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _text.custom_minimum_size = Vector2(580, 0)
    _text.add_theme_font_size_override("font_size", 20)
    var scroll: ScrollContainer = ScrollContainer.new()
    _scroll = scroll
    scroll.custom_minimum_size.y = 300
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(scroll)
    scroll.add_child(_text)
    _continue = Button.new()
    _continue.text = "Continue"
    _continue.pressed.connect(dismiss)
    column.add_child(_continue)
    _panel.hide()

func show_message(message: String) -> void:
    if message.is_empty(): return
    if _panel.visible: _queue.append(message); return
    _text.text = message
    _scroll.scroll_vertical = 0
    _panel.show()
    _was_paused = get_tree().paused
    get_tree().paused = true
    _player.set_gameplay_input_enabled(false)
    OddityHaptics.pattern([[0.1, 0.25, 0.14], [0.0, 0.0, 0.1], [0.2, 0.4, 0.18]], -1, true) # A quest beat arrives.
    _continue.grab_focus()

func is_open() -> bool:
    return _panel.visible

func dismiss() -> void:
    if not _panel.visible: return
    if not _queue.is_empty():
        _text.text = _queue.pop_front()
        _scroll.scroll_vertical = 0
        return
    _panel.hide()
    get_tree().paused = _was_paused
    _player.set_gameplay_input_enabled(true)

func _input(event: InputEvent) -> void:
    if not _panel.visible: return
    if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
        _scroll.scroll_vertical += 60 if event.is_action_pressed("ui_down") else -60
        get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
    if _panel.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_B")):
        dismiss()
        get_viewport().set_input_as_handled()

func _exit_tree() -> void:
    if is_instance_valid(_panel) and _panel.visible: get_tree().paused = _was_paused
