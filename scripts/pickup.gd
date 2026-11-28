extends Area2D
## Objets : pièce FC, mikate (grandit), pili-pili (invincible), drapeau d'arrivée.

var level
var kind := "coin"
var t := 0.0
var base := Vector2.ZERO
var taken := false
var popping := false   # pièce qui jaillit d'une caisse (décorative)

func setup(lv, k: String, pos: Vector2, pop := false) -> void:
	level = lv
	kind = k
	position = pos
	base = pos
	popping = pop
	t = randf() * TAU

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	if kind == "flag":
		sh.size = Vector2(30, 340)
		cs.position = Vector2(0, -170)
	else:
		sh.size = Vector2(40, 40)
	cs.shape = sh
	add_child(cs)
	if popping:
		set_deferred("monitoring", false)
		var tw := create_tween()
		tw.tween_property(self, "position", base + Vector2(0, -90), 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "modulate:a", 0.0, 0.2)
		tw.tween_callback(queue_free)
	elif kind == "mikate" or kind == "pili":
		set_deferred("monitoring", false)
		var tw2 := create_tween()
		tw2.tween_property(self, "position", base + Vector2(0, -64), 0.4)
		tw2.tween_callback(_ready_to_take)
	body_entered.connect(_on_body)

func _ready_to_take() -> void:
	base = position
	monitoring = true

func _process(delta: float) -> void:
	t += delta
	if kind != "flag" and not popping and monitoring:
		position.y = base.y + sin(t * 3.0) * 4.0
	queue_redraw()

func _on_body(body: Node) -> void:
	if taken or not body.has_method("hurt") or body.get("dead"):
		return
	taken = true
	if level:
		level.collect(kind, self)
	if kind != "flag":
		queue_free()

func _draw() -> void:
	match kind:
		"coin":
			var w := absf(cos(t * 3.0)) * 16.0 + 3.0
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(w / 19.0, 1.0))
			draw_circle(Vector2.ZERO, 17.0, Color("#B8860B"))
			draw_circle(Vector2.ZERO, 14.0, Color("#F7D618"))
			var f := ThemeDB.fallback_font
			draw_string(f, Vector2(-11, 6), "FC", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#8A5A00"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mikate":
			draw_circle(Vector2.ZERO, 18.0, Color("#B8732E"))
			draw_circle(Vector2(-4, -4), 13.0, Color("#D9963F"))
			draw_circle(Vector2(-7, -8), 4.0, Color("#F2C27A"))
			for k in 5:
				draw_circle(Vector2(-8 + k * 4, 4 - (k % 2) * 6), 1.3, Color("#FFF3D6"))
		"pili":
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -14), Vector2(8, -12), Vector2(12, 0), Vector2(4, 16), Vector2(-2, 18), Vector2(0, 4), Vector2(-8, -4)]), Color("#D93A2B"))
			draw_line(Vector2(-2, -14), Vector2(2, -22), Color("#3E8034"), 4.0)
			draw_circle(Vector2(3, -8), 3.0, Color("#FF8A7A"))
		"flag":
			draw_rect(Rect2(-4, -340, 8, 340), Color("#D0D0D0"))
			draw_circle(Vector2(0, -344), 8.0, Color("#F7D618"))
			var y0 := -330.0
			var fw := 120.0
			var fh := 80.0
			var wave := sin(t * 4.0) * 4.0
			var pts := PackedVector2Array([Vector2(4, y0), Vector2(4 + fw, y0 + wave), Vector2(4 + fw, y0 + fh + wave), Vector2(4, y0 + fh)])
			draw_colored_polygon(pts, Color("#007FFF"))
			draw_colored_polygon(PackedVector2Array([Vector2(4, y0 + fh - 18), Vector2(4, y0 + fh), Vector2(4 + 26, y0 + fh), Vector2(4 + fw, y0 + 18 + wave), Vector2(4 + fw, y0 + wave), Vector2(4 + fw - 26, y0 + wave)]), Color("#F7D618"))
			draw_colored_polygon(PackedVector2Array([Vector2(4, y0 + fh - 10), Vector2(4, y0 + fh), Vector2(4 + 14, y0 + fh), Vector2(4 + fw, y0 + 10 + wave), Vector2(4 + fw, y0 + wave), Vector2(4 + fw - 14, y0 + wave)]), Color("#CE1021"))
			_star(Vector2(26, y0 + 20), 12.0, Color("#F7D618"))

func _star(c: Vector2, r: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for j in 10:
		var rr := r if j % 2 == 0 else r * 0.45
		var ang := -PI / 2.0 + j * PI / 5.0
		poly.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(poly, col)
