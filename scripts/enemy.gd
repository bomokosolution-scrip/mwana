extends Area2D
## Ennemis : la chèvre têtue (marche, fait demi-tour) et le moustique (vole).
## Origine = sous les pieds (chèvre) ou au centre (moustique).

const T := 64.0

var level
var kind := "goat"
var dir := -1.0
var vel := Vector2.ZERO
var on_floor := false
var base := Vector2.ZERO
var t := 0.0
var dead := false
var active := false
var squash := 0.0

func setup(lv, k: String, pos: Vector2) -> void:
	level = lv
	kind = k
	position = pos
	base = pos
	t = randf() * TAU

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	if kind == "goat":
		sh.size = Vector2(50, 40)
		cs.position = Vector2(0, -20)
	else:
		sh.size = Vector2(40, 30)
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_body)

func _physics_process(delta: float) -> void:
	t += delta
	if dead:
		squash += delta
		if kind == "mosquito":
			position.y += 500.0 * delta
		if squash > 0.6:
			queue_free()
		queue_redraw()
		return
	if not active:
		if level.player and absf(level.player.global_position.x - global_position.x) < 900.0:
			active = true
		else:
			return
	if kind == "goat":
		vel.y = minf(vel.y + 2000.0 * delta, 1200.0)
		var ny := position.y + vel.y * delta
		if vel.y > 0.0 and (level.is_solid_px(Vector2(position.x - 18, ny)) or level.is_solid_px(Vector2(position.x + 18, ny))):
			position.y = floorf(ny / T) * T
			vel.y = 0.0
			on_floor = true
		else:
			position.y = ny
			on_floor = false
		var ahead := Vector2(position.x + dir * 28.0, position.y - 12.0)
		var ledge := Vector2(position.x + dir * 28.0, position.y + 12.0)
		if level.is_solid_px(ahead) or (on_floor and not level.is_solid_px(ledge)):
			dir = -dir
		position.x += dir * 80.0 * delta
		if position.y > level.h * T + 200.0:
			queue_free()
	else:
		position = base + Vector2(sin(t * 1.1) * 110.0, sin(t * 3.2) * 22.0)
		dir = signf(cos(t * 1.1))
	queue_redraw()

func _on_body(body: Node) -> void:
	if dead or not body.has_method("hurt"):
		return
	if body.get("dead"):
		return
	if float(body.get("pili_time")) > 0.0:
		kill()
		return
	var p: Vector2 = body.global_position
	var vy: float = body.get("velocity").y
	if vy > 50.0 and p.y < global_position.y - (20.0 if kind == "goat" else -6.0):
		kill()
		body.call("bounce")
	else:
		body.call("hurt")

func kill() -> void:
	if dead:
		return
	dead = true
	set_deferred("monitoring", false)
	if level:
		level.enemy_killed(global_position)

# ---------------------------------------------------------------- dessin
func _draw() -> void:
	if kind == "goat":
		_draw_goat()
	else:
		_draw_mosquito()

func _draw_goat() -> void:
	var sy := 0.35 if dead else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-dir, sy))
	var fur := Color("#F1EADB")
	var dark := Color("#6B4F35")
	var step := sin(t * 10.0) * 4.0
	for lx in [-14.0, -6.0, 8.0, 15.0]:
		var off := step if lx < 0.0 else -step
		var x: float = lx
		draw_line(Vector2(x, -14), Vector2(x + off * 0.5, 0), dark, 4.0)
	draw_rect(Rect2(-20, -34, 40, 22), fur)
	draw_circle(Vector2(-20, -23), 11.0, fur)
	draw_circle(Vector2(20, -23), 11.0, fur)
	draw_rect(Rect2(-6, -30, 14, 10), Color("#D9C9A8"))    # tache
	# tête
	draw_rect(Rect2(-36, -44, 18, 16), fur)
	draw_line(Vector2(-30, -44), Vector2(-24, -54), dark, 3.5)   # corne
	draw_line(Vector2(-24, -44), Vector2(-17, -52), dark, 3.5)
	draw_line(Vector2(-36, -40), Vector2(-42, -36), fur, 4.0)    # oreille
	draw_circle(Vector2(-31, -38), 3.0, Color("#1B1410"))       # œil fâché
	draw_line(Vector2(-35, -43), Vector2(-27, -41), Color("#1B1410"), 2.0)
	draw_line(Vector2(-34, -28), Vector2(-33, -22), Color("#D9C9A8"), 3.0)  # barbiche
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_mosquito() -> void:
	draw_set_transform(Vector2.ZERO, (PI if dead else 0.0), Vector2(dir, 1))
	var wing := Color(0.85, 0.92, 1.0, 0.55)
	var flap := sin(t * 60.0) * 8.0
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -6), Vector2(-14, -20 - flap), Vector2(4, -10)]), wing)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -6), Vector2(14, -18 + flap), Vector2(8, -6)]), wing)
	draw_circle(Vector2(-6, 0), 9.0, Color("#3A3A3A"))
	draw_circle(Vector2(8, -2), 7.0, Color("#4A4A4A"))
	draw_line(Vector2(14, -2), Vector2(28, 2), Color("#2A2A2A"), 2.0)  # dard
	draw_circle(Vector2(10, -4), 2.5, Color("#E2574C"))
	for k in 3:
		draw_line(Vector2(-6 + k * 5, 6), Vector2(-10 + k * 6, 16), Color("#2A2A2A"), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
