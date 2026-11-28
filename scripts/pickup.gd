extends Area2D
## Objets : pièce FC, mikate (grandit), pili-pili (invincible), drapeau d'arrivée.

var level
var kind := "coin"
var t := 0.0
var base := Vector2.ZERO
var taken := false
var popping := false   # pièce qui jaillit d'une caisse (décorative)
var drop := 0.0        # drapeau : 0 = en haut du mât, 1 = descendu en bas
const POLE_H := 576.0  # 9 cases : impossible à sauter par-dessus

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
		# zone de contact sur toute la hauteur (même au-dessus du mât)
		sh.size = Vector2(36, 3000)
		cs.position = Vector2(0, -1500)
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
			_finish_flag()

func _finish_flag() -> void:
	# mât + socle
	draw_rect(Rect2(-30, -30, 60, 30), Color("#8C8C88"))
	draw_rect(Rect2(-30, -30, 60, 30), Color("#5E5E5A"), false, 3.0)
	draw_rect(Rect2(-5, -POLE_H, 10, POLE_H - 30), Color("#E0E0E0"))
	draw_circle(Vector2(0, -POLE_H - 4), 12.0, Color("#F7D618"))
	# drapeau de la RDC qui flotte et se hisse
	var fw := 150.0
	var fh := 100.0
	var top := lerpf(-POLE_H + 12.0, -140.0, drop)
	var sky := Color("#007FFF")
	var yel := Color("#F7D618")
	var red := Color("#CE1021")
	var cols := 14
	for k in cols:
		var u0 := float(k) / cols
		var u1 := float(k + 1) / cols
		var x0 := 5.0 + u0 * fw
		var x1 := 5.0 + u1 * fw
		var w0 := sin(t * 5.0 - u0 * 5.0) * 9.0 * u0
		var w1 := sin(t * 5.0 - u1 * 5.0) * 9.0 * u1
		var shade := 1.0 - 0.12 * (0.5 + 0.5 * sin(t * 5.0 - u0 * 5.0))
		var sh := Color(shade, shade, shade)
		draw_colored_polygon(PackedVector2Array([Vector2(x0, top + w0), Vector2(x1, top + w1), Vector2(x1, top + fh + w1), Vector2(x0, top + fh + w0)]), sky * sh)
		var c0 := fh * (1.0 - u0)
		var c1 := fh * (1.0 - u1)
		for band in [[0.17, yel], [0.11, red]]:
			var half: float = float(band[0]) * fh
			var bc: Color = band[1]
			var a0 := clampf(c0 - half, 0.0, fh)
			var b0 := clampf(c0 + half, 0.0, fh)
			var a1 := clampf(c1 - half, 0.0, fh)
			var b1 := clampf(c1 + half, 0.0, fh)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, top + w0 + a0), Vector2(x1, top + w1 + a1), Vector2(x1, top + w1 + b1), Vector2(x0, top + w0 + b0)]), bc * sh)
	var sw := sin(t * 5.0 - 0.75) * 9.0 * 0.15
	_star(Vector2(5.0 + fw * 0.17, top + fh * 0.24 + sw), fh * 0.16, yel)
	if drop > 0.99:
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(-70, -POLE_H - 30), "MBOTE !", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#F7D618"))

func _star(c: Vector2, r: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for j in 10:
		var rr := r if j % 2 == 0 else r * 0.45
		var ang := -PI / 2.0 + j * PI / 5.0
		poly.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(poly, col)
