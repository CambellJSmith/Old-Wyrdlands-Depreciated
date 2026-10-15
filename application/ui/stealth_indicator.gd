extends Control
class_name StealthIndicator

var amount: float = 0.0
var caption: String = "Hidden"
var detail: String = ""

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(250, 74)

func _draw() -> void:
    var colour: Color = Color("ed7968") if amount >= 0.99 else Color("e0bd75") if amount > 0.05 else Color("91c5c1")
    var centre: Vector2 = Vector2(125, 18)
    var outline: PackedVector2Array = PackedVector2Array()
    for index: int in range(33):
        var angle: float = TAU * float(index) / 32.0
        outline.append(centre + Vector2(cos(angle) * 28, sin(angle) * 12))
    draw_polyline(outline, colour * Color(1, 1, 1, 0.6), 2.0, true)
    draw_circle(centre, 3.0 + amount * 7.0, colour)
    draw_line(Vector2(45, 38), Vector2(205, 38), Color("263846"), 3.0)
    if amount > 0.0: draw_line(Vector2(45, 38), Vector2(45 + amount * 160, 38), colour, 3.0)
    var font: Font = ThemeDB.fallback_font
    draw_string(font, Vector2(0, 58), caption, HORIZONTAL_ALIGNMENT_CENTER, 250, 16, colour)
    draw_string(font, Vector2(0, 77), detail, HORIZONTAL_ALIGNMENT_CENTER, 250, 12, Color("b9c6ce"))
