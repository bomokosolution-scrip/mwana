extends CharacterBody2D
## Mwana : petit Kinois en vareuse des Léopards.
## Origine du nœud = sous les pieds.

const SPEED := 430.0
const ACCEL := 2600.0
const FRICTION := 3200.0
const GRAVITY := 3000.0       # gravité normale (chute nerveuse)
const RISE_GRAVITY := 1550.0  # en montée tant que SAUT est maintenu
const JUMP_V := -1000.0       # appui long ≈ 5 cases, appui court ≈ 2 cases
const MAX_FALL := 1400.0
const SMALL := Vector2(34, 56)
const BIG := Vector2(40, 78)

var level            # level.gd (non typé pour éviter un préchargement circulaire)
var big := false
var pili_time := 0.0
var invuln := 0.0
var coyote := 0.0
var jump_buf := 0.0
var facing := 1.0
var anim_t := 0.0
var dead := false
var frozen := false
var bump_cd := 0.0
var pole := false        # glisse le long du mât d'arrivée
var auto_walk := false   # marche seul après le drapeau
var shape := RectangleShape2D.new()
var cs := CollisionShape2D.new()

func _ready() -> void:
	cs.shape = shape
	add_child(cs)
	floor_snap_length = 8.0
	_apply_size()

func _apply_size() -> void:
	var sz := BIG if big else SMALL
	shape.size = sz
	cs.position = Vector2(0, -sz.y * 0.5)

func set_big(v: bool) -> void:
	big = v
	_apply_size()

func _sfx(id: String) -> void:
	var s := get_tree().get_first_node_in_group("sfx")
	if s:
		s.call("play", id)

func _physics_process(delta: float) -> void:
	anim_t += delta
	if dead:
		velocity.y += GRAVITY * delta
		position += velocity * delta
		queue_redraw()
		return
	if pole:
		velocity = Vector2(0, 480)
		move_and_slide()
		queue_redraw()
		return
	if auto_walk:
		velocity.x = 260.0
		facing = 1.0
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		queue_redraw()
		return
	invuln = maxf(0.0, invuln - delta)
	pili_time = maxf(0.0, pili_time - delta)
	bump_cd = maxf(0.0, bump_cd - delta)
	var dir := 0.0 if frozen else Input.get_axis("left", "right")
	var spd := SPEED * (1.25 if pili_time > 0.0 else 1.0)
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * spd, ACCEL * delta)
		facing = signf(dir)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	var g := GRAVITY
	if velocity.y < 0.0 and not frozen and Input.is_action_pressed("jump"):
		g = RISE_GRAVITY
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)
	coyote = 0.1 if is_on_floor() else coyote - delta
	if not frozen and Input.is_action_just_pressed("jump"):
		jump_buf = 0.12
	else:
		jump_buf -= delta
	if jump_buf > 0.0 and coyote > 0.0:
		velocity.y = JUMP_V
		jump_buf = 0.0
		coyote = 0.0
		_sfx("jump")
	if Input.is_action_just_released("jump") and velocity.y < -380.0:
		velocity.y = -380.0
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7 and bump_cd <= 0.0:
			var col := c.get_collider()
			if col and col.has_meta("cell"):
				bump_cd = 0.15
				level.hit_box(col.get_meta("cell"), self)
	if level and level.is_deadly(global_position):
		die()
	queue_redraw()

func hurt() -> void:
	if dead or invuln > 0.0 or pili_time > 0.0:
		return
	if big:
		set_big(false)
		invuln = 1.6
		_sfx("hurt")
	else:
		die()

func die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2(0, -900)
	collision_layer = 0
	collision_mask = 0
	_sfx("die")
	if level:
		level.player_died()

func bounce() -> void:
	velocity.y = -1000.0 if Input.is_action_pressed("jump") else -700.0

# ---------------------------------------------------------------- dessin
func _draw() -> void:
	var s := 1.38 if big else 1.0
	if invuln > 0.0 and int(anim_t * 15.0) % 2 == 0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * s, s))
	var run := (absf(velocity.x) > 30.0 and is_on_floor()) or auto_walk
	var air := not is_on_floor() and not dead and not pole
	var sw := sin(anim_t * 18.0) * 7.0 if run else 0.0
	var skin := Color("#5A3520")
	var sky := Color("#0086D6")
	if pili_time > 0.0 and int(anim_t * 10.0) % 2 == 0:
		sky = Color("#E2574C")
	var red := Color("#CE1021")
	var yellow := Color("#F7D618")
	var shorts := Color("#1E2235")
	var shoe := Color("#E8E8E8")
	# jambes
	var l1 := Vector2(-6 + sw, 0)
	var l2 := Vector2(6 - sw, 0)
	if air:
		l1 = Vector2(-9, -6)
		l2 = Vector2(8, -2)
	draw_line(Vector2(-5, -18), l1 + Vector2(0, -4), skin, 7.0)
	draw_line(Vector2(5, -18), l2 + Vector2(0, -4), skin, 7.0)
	draw_rect(Rect2(l1 + Vector2(-5, -6), Vector2(12, 6)), shoe)
	draw_rect(Rect2(l2 + Vector2(-5, -6), Vector2(12, 6)), shoe)
	draw_rect(Rect2(-11, -26, 22, 10), shorts)
	# maillot des Léopards
	draw_rect(Rect2(-13, -46, 26, 22), sky)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -30), Vector2(-13, -25), Vector2(13, -43), Vector2(13, -48)]), red)
	draw_line(Vector2(-13, -31), Vector2(13, -49), yellow, 1.5)
	draw_line(Vector2(-13, -24), Vector2(13, -42), yellow, 1.5)
	_star(Vector2(-6, -40), 3.5, yellow)
	# bras
	var a := sin(anim_t * 18.0) * 6.0 if run else 0.0
	if air:
		draw_line(Vector2(9, -43), Vector2(17, -56), skin, 6.0)
		draw_line(Vector2(-9, -43), Vector2(-16, -36), skin, 6.0)
	else:
		draw_line(Vector2(10, -43), Vector2(14 - a, -28), skin, 6.0)
		draw_line(Vector2(-10, -43), Vector2(-14 + a, -28), skin, 6.0)
	draw_rect(Rect2(8, -46, 7, 7), sky)
	draw_rect(Rect2(-15, -46, 7, 7), sky)
	# tête
	draw_circle(Vector2(0, -56), 11.0, skin)
	draw_arc(Vector2(0, -57), 11.0, PI * 1.05, PI * 1.95, 12, Color("#120C08"), 6.0)
	draw_circle(Vector2(5, -58), 3.2, Color.WHITE)
	draw_circle(Vector2(6.2, -58), 1.6, Color("#120C08"))
	draw_arc(Vector2(3, -53), 4.0, 0.2, PI * 0.8, 6, Color("#2A120A"), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _star(c: Vector2, r: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for j in 10:
		var rr := r if j % 2 == 0 else r * 0.45
		var ang := -PI / 2.0 + j * PI / 5.0
		poly.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(poly, col)
