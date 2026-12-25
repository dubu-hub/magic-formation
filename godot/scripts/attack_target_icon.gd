extends Control
class_name AttackTargetIcon

const RED := Color("#D7263D")
const GOLD := Color("#D9A441")
const GRAY := Color("#9AA7B8")
const INK := Color("#2A1E2B")
const PARCHMENT := Color("#F4E3B2")

var kind := "blocked"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(58, 58)
	queue_redraw()

func set_kind(value: String, description := "") -> void:
	kind = value
	tooltip_text = description
	queue_redraw()

func _draw() -> void:
	var center := Vector2(29, 29)
	# A compact parchment seal keeps the three marks legible over either row.
	draw_circle(center, 27, Color("#16131CCC"))
	draw_arc(center, 27, 0.0, TAU, 32, Color("#D2AA64DD"), 2.0, true)
	draw_circle(center, 22, Color("#F4E3B21A"))
	match kind:
		"sword": _draw_sword(RED)
		"wizard": _draw_wizard(GOLD)
		_: _draw_slash(GRAY)

func _draw_sword(color: Color) -> void:
	# Diagonal sword: blade, guard, grip and pommel.
	draw_colored_polygon(PackedVector2Array([
		Vector2(31, 8), Vector2(36, 13), Vector2(25, 33), Vector2(21, 29)
	]), color)
	draw_line(Vector2(23, 32), Vector2(40, 43), color, 4.0, true)
	draw_line(Vector2(17, 36), Vector2(29, 25), color, 4.0, true)
	draw_circle(Vector2(41, 44), 3.0, color)
	draw_line(Vector2(28, 13), Vector2(33, 18), Color(PARCHMENT, 0.65), 1.5, true)

func _draw_wizard(color: Color) -> void:
	# A small pointed hat and robe read as the wizard target at board scale.
	draw_colored_polygon(PackedVector2Array([
		Vector2(17, 20), Vector2(41, 20), Vector2(32, 7), Vector2(27, 12)
	]), color)
	draw_line(Vector2(14, 21), Vector2(44, 21), color, 4.0, true)
	draw_circle(Vector2(29, 28), 6.0, color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(20, 36), Vector2(38, 36), Vector2(43, 48), Vector2(15, 48)
	]), color)
	draw_line(Vector2(40, 33), Vector2(49, 25), color, 2.5, true)
	draw_circle(Vector2(50, 24), 2.0, color)

func _draw_slash(color: Color) -> void:
	draw_line(Vector2(15, 43), Vector2(43, 15), color, 6.0, true)
	draw_line(Vector2(17, 44), Vector2(45, 16), Color("#E6EDF4CC"), 1.5, true)
