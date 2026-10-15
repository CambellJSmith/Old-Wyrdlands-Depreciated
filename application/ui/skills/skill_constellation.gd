extends Control
class_name SkillConstellation

signal star_selected(id: String)
var tree: SkillProgression
var selected: String = SkillCatalogue.ROOT
var zoom: float = 0.65
var pan: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _buttons: Dictionary[String, Button] = {}

func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    resized.connect(refresh)

func point(position: Vector2) -> Vector2:
    return size * 0.5 + Vector2(0, -35) + pan + position * zoom

func refresh() -> void:
    if tree == null: return
    var visible_stars: Array[String] = tree.visible_ids()
    for id: String in _buttons:
        if not visible_stars.has(id): _buttons[id].hide()
    for id: String in visible_stars:
        if not _buttons.has(id):
            var button: Button = Button.new()
            button.name = "Star_" + id
            button.custom_minimum_size = Vector2(44, 44)
            for style: String in ["normal", "hover", "pressed", "disabled"]: button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
            var focus: StyleBoxFlat = StyleBoxFlat.new()
            focus.bg_color = Color(1, 1, 1, 0.025)
            focus.border_color = Color("ead39c")
            focus.set_border_width_all(1)
            focus.set_corner_radius_all(22)
            button.add_theme_stylebox_override("focus", focus)
            button.pressed.connect(select.bind(id))
            button.focus_entered.connect(_focus_entered.bind(id))
            add_child(button)
            _buttons[id] = button
        var button: Button = _buttons[id]
        button.tooltip_text = SkillCatalogue.definition(id).title
        button.position = point(SkillCatalogue.definition(id).position) - Vector2(22, 22)
        button.size = Vector2(44, 44)
        button.show()
    queue_redraw()

func select(id: String) -> void:
    selected = id
    star_selected.emit(id)
    queue_redraw()

func _focus_entered(id: String) -> void:
    select(id)
    var location: Vector2 = point(SkillCatalogue.definition(id).position)
    var safe: Rect2 = Rect2(Vector2(36, 36), size - Vector2(72, 90))
    if not safe.has_point(location):
        pan += size * 0.5 - location
        refresh()

func focus_star() -> void:
    if _buttons.has(selected): _buttons[selected].grab_focus()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
            _dragging = event.pressed
            accept_event()
        elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
            var previous: float = zoom
            zoom = clampf(zoom * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89), 0.35, 1.3)
            var origin: Vector2 = size * 0.5 + Vector2(0, -35)
            pan = event.position - origin - (event.position - origin - pan) * zoom / previous
            refresh()
            accept_event()
    elif event is InputEventMouseMotion and _dragging:
        pan += event.relative
        refresh()
        accept_event()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("090f20"))
    draw_circle(size * Vector2(0.23, 0.3), size.x * 0.27, Color(0.15, 0.23, 0.4, 0.10))
    draw_circle(size * Vector2(0.72, 0.68), size.x * 0.32, Color(0.18, 0.15, 0.35, 0.12))
    for index: int in range(130):
        var location: Vector2 = Vector2(fposmod(index * 0.6180339, 1.0) * size.x, fposmod(index * 0.381966 + index * index * 0.0137, 1.0) * size.y)
        draw_circle(location, 1.3 if index % 7 == 0 else 0.6, Color(0.65, 0.76, 0.95, 0.45 if index % 7 == 0 else 0.2))
    if tree == null: return
    var font: Font = ThemeDB.fallback_font
    for id: String in tree.visible_ids():
        var node: Dictionary = SkillCatalogue.definition(id)
        var colour: Color = SkillCatalogue.colour(node.cluster)
        var location: Vector2 = point(node.position)
        if not String(node.parent).is_empty():
            var start: Vector2 = point(SkillCatalogue.definition(node.parent).position)
            var bend: Vector2 = (location - start).orthogonal() * 0.12
            var line: PackedVector2Array = PackedVector2Array()
            for step: int in range(25): line.append(start.bezier_interpolate(start.lerp(location, 0.35) + bend, start.lerp(location, 0.65) + bend, location, step / 24.0))
            draw_polyline(line, Color(colour, 0.09), 7.0, true)
            draw_polyline(line, Color(colour, 0.7 if tree.owns(id) else 0.25), 1.3, true)
        var bright: bool = tree.owns(id) or tree.can_purchase(id)
        for ring: int in range(3): draw_circle(location, 22 - ring * 5, Color(colour, (0.045 + ring * 0.025) if bright else 0.02))
        if selected == id: draw_arc(location, 25, 0, TAU, 48, Color("ead39c"), 1.3, true)
        var star: PackedVector2Array = PackedVector2Array()
        for vertex: int in range(16):
            var angle: float = -PI * 0.5 + vertex * TAU / 16.0
            star.append(location + Vector2(cos(angle), sin(angle)) * (10.0 if vertex % 2 == 0 else 3.2))
        draw_colored_polygon(star, Color("fff0ca") if tree.owns(id) else colour if bright else colour.darkened(0.55))
        draw_circle(location, 2.5, Color("ffffff") if bright else colour.darkened(0.3))
        var title: String = node.title
        var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
        draw_string(font, location + Vector2(-width * 0.5, 38), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("efe5d3") if bright else Color("76849d"))
    if tree.owns(SkillCatalogue.ROOT):
        for cluster: Dictionary in [{"text":"V I T A L I T Y", "position":Vector2(-350,-410), "kind":"health"}, {"text":"E N D U R A N C E", "position":Vector2(350,-410), "kind":"stamina"}, {"text":"A R C A N A", "position":Vector2(0,560), "kind":"mana"}]:
            var width: float = font.get_string_size(cluster.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
            draw_string(font, point(cluster.position) - Vector2(width * 0.5, 0), cluster.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(SkillCatalogue.colour(cluster.kind), 0.65))
