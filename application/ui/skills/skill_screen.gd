extends CanvasLayer
class_name SkillScreen

signal completed
var _hint: Label
var canvas: SkillConstellation
var _vitals: PlayerVitals
var _points: Label
var _title: Label
var _description: Label
var _state: Label
var _buy: Button
var _continue: Button

func _ready() -> void:
    layer = 94
    process_mode = Node.PROCESS_MODE_ALWAYS
    var background: ColorRect = ColorRect.new()
    background.color = Color("070c17")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)
    var margin: MarginContainer = MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 24)
    background.add_child(margin)
    var stack: VBoxContainer = VBoxContainer.new()
    stack.add_theme_constant_override("separation", 14)
    margin.add_child(stack)
    var heading: HBoxContainer = HBoxContainer.new()
    stack.add_child(heading)
    var name_label: Label = _label("THE INNER SKY", 30, Color("eee1bf"))
    name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_child(name_label)
    _points = _label("", 19, Color("e5c785"))
    heading.add_child(_points)
    var subtitle: Label = _label("One light becomes a constellation. Follow the stars to grow your power.", 15, Color("8f9fb7"))
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(subtitle)
    var body: HBoxContainer = HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 20)
    stack.add_child(body)
    canvas = SkillConstellation.new()
    canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
    canvas.custom_minimum_size = Vector2(200, 300)
    canvas.star_selected.connect(_selection_changed)
    body.add_child(canvas)
    var panel: PanelContainer = PanelContainer.new()
    panel.custom_minimum_size.x = 290
    panel.add_theme_stylebox_override("panel", _panel_style())
    body.add_child(panel)
    var details: VBoxContainer = VBoxContainer.new()
    details.add_theme_constant_override("separation", 18)
    panel.add_child(details)
    details.add_child(_label("SELECTED STAR", 12, Color("8f9fb7")))
    _title = _label("", 23, Color("eee1bf"))
    details.add_child(_title)
    _description = _label("", 17, Color("c3cedd"))
    _description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _description.custom_minimum_size.x = 240
    _description.size_flags_vertical = Control.SIZE_EXPAND_FILL
    details.add_child(_description)
    _state = _label("", 15, Color("b9a77c"))
    _state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.add_child(_state)
    _buy = _button("Learn Skill")
    _buy.pressed.connect(_purchase)
    details.add_child(_buy)
    _continue = _button("Continue")
    _continue.pressed.connect(finish)
    details.add_child(_continue)
    var footer: HBoxContainer = HBoxContainer.new()
    stack.add_child(footer)
    var hint: Label = _label("", 14, Color("8f9fb7"))
    _hint = hint
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(hint)
    var centre: Button = _button("Recenter")
    centre.custom_minimum_size = Vector2(110, 36)
    centre.pressed.connect(_recenter)
    footer.add_child(centre)
    add_to_group(OddityManifest.PROMPT_GROUP)
    refresh_prompts()
    hide()

func present(vitals: PlayerVitals) -> void:
    _vitals = vitals
    canvas.tree = vitals.skill_tree
    _recenter()
    show()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    refresh()
    canvas.focus_star()

func refresh() -> void:
    canvas.refresh()
    _points.text = "%d SKILL POINT%s" % [_vitals.skill_tree.points, "" if _vitals.skill_tree.points == 1 else "S"]
    _selection_changed(canvas.selected)

func _selection_changed(id: String) -> void:
    if _vitals == null: return
    var definition: Dictionary = SkillCatalogue.definition(id)
    _title.text = definition.title
    _description.text = definition.description
    _title.modulate = SkillCatalogue.colour(definition.cluster)
    var owned: bool = _vitals.skill_tree.owns(id)
    _state.text = "Learned · Permanent" if owned else "%d point%s · Ready to learn" % [int(definition.cost), "" if int(definition.cost) == 1 else "s"] if _vitals.skill_tree.can_purchase(id) else "Save more skill points to learn this star."
    _buy.text = "Learned" if owned else "Learn · %d Point%s" % [int(definition.cost), "" if int(definition.cost) == 1 else "s"]
    _buy.disabled = not _vitals.skill_tree.can_purchase(id)

func _purchase() -> void:
    if _vitals.try_purchase_skill(canvas.selected):
        OddityHaptics.pattern([[0.25, 0.1, 0.08], [0.45, 0.25, 0.09], [0.75, 0.5, 0.18]], -1, true) # A star lights.
        refresh()

func _recenter() -> void:
    canvas.pan = Vector2.ZERO
    canvas.zoom = clampf(minf(canvas.size.x / 1200.0, (canvas.size.y - 80.0) / 1000.0), 0.35, 0.75)
    canvas.refresh()

func finish() -> void:
    if not visible: return
    hide()
    completed.emit()

func _input(event: InputEvent) -> void:
    if not visible or event.is_echo(): return
    if event.is_action_pressed("Button_L1") or event.is_action_pressed("Button_R1"):
        canvas.zoom = clampf(canvas.zoom * (1.2 if event.is_action_pressed("Button_R1") else 0.833333), 0.25, 1.5)
        canvas.refresh()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_B"):
        finish()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("Button_A"):
        var focus: Control = get_viewport().gui_get_focus_owner()
        if focus is Button: (focus as Button).pressed.emit()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("StickLeft_North") or event.is_action_pressed("StickLeft_South"):
        var focus: Control = get_viewport().gui_get_focus_owner()
        if focus != null:
            var next: Control = focus.find_prev_valid_focus() if event.is_action_pressed("StickLeft_North") else focus.find_next_valid_focus()
            if next != null: next.grab_focus()
        get_viewport().set_input_as_handled()

func _label(text: String, font_size: int, colour: Color) -> Label:
    var label: Label = Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", colour)
    return label

func _button(text: String) -> Button:
    var button: Button = Button.new()
    button.text = text
    button.custom_minimum_size.y = 46
    button.add_theme_font_size_override("font_size", 16)
    for state: String in ["normal", "hover", "pressed"]:
        var style: StyleBoxFlat = StyleBoxFlat.new()
        style.bg_color = Color("1c2a40") if state == "normal" else Color("2b405c")
        style.border_color = Color("546987")
        style.set_border_width_all(1)
        style.set_corner_radius_all(7)
        button.add_theme_stylebox_override(state, style)
    button.add_theme_color_override("font_color", Color("eee1bf"))
    return button

func _panel_style() -> StyleBoxFlat:
    var style: StyleBoxFlat = StyleBoxFlat.new()
    style.bg_color = Color("111a2b")
    style.border_color = Color("34435e")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    for side: int in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]: style.set_content_margin(side, 20)
    return style

func _process(delta: float) -> void:
    if not visible: return
    var direction: Vector2 = Input.get_vector("StickRight_West", "StickRight_East", "StickRight_North", "StickRight_South")
    if not direction.is_zero_approx():
        canvas.pan -= direction * delta * 500.0
        canvas.refresh()

func refresh_prompts() -> void:
    _hint.text = OddityManifest.prompt("Right stick: Pan · LB / RB: Zoom · B: Continue", "IJKL / Drag: Pan · R / Q: Zoom · Esc: Continue") + " · Points can be saved"
