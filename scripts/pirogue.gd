extends AnimatableBody2D
## Pirogue qui va et vient sur le fleuve (plateforme mobile, traversable par dessous).

var width := 192.0
var origin := Vector2.ZERO
var t := 0.0

func _ready() -> void:
	origin = position
	t = randf() * TAU

func _physics_process(delta: float) -> void:
	t += delta
	position = origin + Vector2(sin(t * 1.4) * 150.0, sin(t * 2.0) * 3.0)

func _draw() -> void:
	var y := 40.0
	var pts := PackedVector2Array([Vector2(-14, y - 6), Vector2(width + 14, y - 6), Vector2(width - 10, y + 22), Vector2(10, y + 22)])
	draw_colored_polygon(pts, Color("#6B3E1D"))
	draw_line(Vector2(-14, y - 6), Vector2(width + 14, y - 6), Color("#A0682F"), 5.0)
	draw_line(Vector2(6, y + 8), Vector2(width - 6, y + 8), Color("#F2C230"), 3.0)
