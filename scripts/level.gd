extends Node2D
## Construit un niveau à partir d'une carte texte (data/levels.json).
## # sol   B briques   ? caisse (pièce)   M caisse (mikate)   P caisse (pili-pili)
## o pièce   g chèvre   m moustique   = pirogue   ~ eau   S départ   F drapeau

signal collected(kind: String)
signal enemy_down
signal died
signal won

const T := 64.0
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Pirogue = preload("res://scripts/pirogue.gd")

var data: Dictionary = {}
var grid: Array = []    # Array d'Array de caractères
var w := 0
var h := 0
var player: CharacterBody2D
var boxes := {}         # Vector2i -> {"body", "kind", "used"}
var finished := false
var c_ground: Color
var c_top: Color
var c_brick: Color

func build(d: Dictionary) -> void:
	data = d
	var rows: Array = d["map"]
	h = rows.size()
	w = String(rows[0]).length()
	grid.clear()
	for r in rows:
		var line := String(r)
		var arr: Array = []
		for i in line.length():
			arr.append(line[i])
		grid.append(arr)
	c_ground = Color(String(d["ground"]))
	c_top = Color(String(d["ground_top"]))
	c_brick = Color(String(d["brick"]))
	_background()
	_entities()
	_colliders()
	queue_redraw()

func cell(c: Vector2i) -> String:
	if c.y < 0 or c.y >= h:
		return "."
	if c.x < 0 or c.x >= w:
		return "#"
	return grid[c.y][c.x]

func is_solid(c: Vector2i) -> bool:
	return cell(c) in ["#", "B", "?", "M", "P", "U"]

func is_solid_px(p: Vector2) -> bool:
	return is_solid(Vector2i(floori(p.x / T), floori(p.y / T)))

func is_deadly(p: Vector2) -> bool:
	if p.y > h * T + 150.0:
		return true
	return cell(Vector2i(floori(p.x / T), floori((p.y - 8.0) / T))) == "~"

# ---------------------------------------------------------------- construction
func _entities() -> void:
	var start := Vector2(2 * T, 10 * T)
	var y := 0
	while y < h:
		var x := 0
		while x < w:
			var ch: String = grid[y][x]
			var pos := Vector2((x + 0.5) * T, (y + 1) * T)
			match ch:
				"S":
					start = pos
					grid[y][x] = "."
				"o":
					_pickup("coin", Vector2((x + 0.5) * T, (y + 0.5) * T))
					grid[y][x] = "."
				"g":
					_enemy("goat", pos)
					grid[y][x] = "."
				"m":
					_enemy("mosquito", Vector2((x + 0.5) * T, (y + 0.5) * T))
					grid[y][x] = "."
				"F":
					_pickup("flag", pos)
					grid[y][x] = "."
				"=":
					var n := 0
					while x + n < w and grid[y][x + n] == "=":
						grid[y][x + n] = "."
						n += 1
					_pirogue(Vector2(x * T, y * T), n)
					x += n - 1
			x += 1
		y += 1
	var p := Player.new()
	p.level = self
	p.position = start
	add_child(p)
	player = p
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = int(w * T)
	cam.limit_top = -200
	cam.limit_bottom = int(h * T)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.drag_horizontal_enabled = true
	cam.drag_left_margin = 0.1
	cam.drag_right_margin = 0.1
	cam.offset = Vector2(0, -60)
	p.add_child(cam)

func _pickup(kind: String, pos: Vector2, pop := false) -> void:
	var p := Pickup.new()
	p.setup(self, kind, pos, pop)
	add_child(p)

func _enemy(kind: String, pos: Vector2) -> void:
	var e := Enemy.new()
	e.setup(self, kind, pos)
	add_child(e)

func _colliders() -> void:
	for y in h:
		var x := 0
		while x < w:
			var ch: String = grid[y][x]
			if ch == "#":
				var x0 := x
				while x < w and grid[y][x] == "#":
					x += 1
				_static(Rect2(x0 * T, y * T, (x - x0) * T, T), Vector2i(-1, -1))
				continue
			if ch in ["B", "?", "M", "P"]:
				var body := _static(Rect2(x * T, y * T, T, T), Vector2i(x, y))
				boxes[Vector2i(x, y)] = {"body": body, "kind": ch, "used": false}
			x += 1

func _static(r: Rect2, c: Vector2i) -> StaticBody2D:
	var b := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.size * 0.5
	b.add_child(cs)
	b.position = r.position
	if c.x >= 0:
		b.set_meta("cell", c)
	add_child(b)
	return b

func _pirogue(pos: Vector2, n: int) -> void:
	var b := Pirogue.new()
	b.width = n * T
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(n * T, 18)
	cs.shape = sh
	cs.position = Vector2(n * T * 0.5, 40)
	cs.one_way_collision = true
	b.add_child(cs)
	b.position = pos
	add_child(b)

# ---------------------------------------------------------------- interactions
func hit_box(c: Vector2i, by: CharacterBody2D) -> void:
	if not boxes.has(c):
		return
	var b: Dictionary = boxes[c]
	if b["used"]:
		_sfx("bump")
		return
	var kind: String = b["kind"]
	var top := Vector2((c.x + 0.5) * T, c.y * T)
	match kind:
		"B":
			if by.get("big"):
				var body: StaticBody2D = b["body"]
				body.queue_free()
				boxes.erase(c)
				grid[c.y][c.x] = "."
				_sfx("break")
				_debris(top + Vector2(0, 32))
				collected.emit("brick")
			else:
				_sfx("bump")
				_bounce_tile(c)
			queue_redraw()
			return
		"?":
			_pickup("coin", top, true)
			collected.emit("coin")
			_sfx("coin")
		"M":
			_pickup("mikate", top + Vector2(0, -6))
			_sfx("bump")
		"P":
			_pickup("pili", top + Vector2(0, -6))
			_sfx("bump")
	b["used"] = true
	grid[c.y][c.x] = "U"
	_bounce_tile(c)
	queue_redraw()

var bounce_cells := {}

func _bounce_tile(c: Vector2i) -> void:
	bounce_cells[c] = 0.18

func collect(kind: String, node: Node) -> void:
	match kind:
		"coin":
			_sfx("coin")
		"mikate":
			_sfx("power")
			player.call("set_big", true)
		"pili":
			_sfx("power")
			player.set("pili_time", 8.0)
		"flag":
			if not finished:
				finished = true
				player.set("frozen", true)
				_sfx("win")
				won.emit()
			return
	collected.emit(kind)

func enemy_killed(_pos: Vector2) -> void:
	_sfx("stomp")
	enemy_down.emit()

func player_died() -> void:
	if finished:
		return
	finished = true
	get_tree().create_timer(1.6).timeout.connect(func(): died.emit())

func _sfx(id: String) -> void:
	var s := get_tree().get_first_node_in_group("sfx")
	if s:
		s.call("play", id)

func _debris(center: Vector2) -> void:
	for k in 4:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
		p.color = c_brick
		p.position = center
		add_child(p)
		var dx := -60.0 if k % 2 == 0 else 60.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", center + Vector2(dx * (1 + k / 2), 260), 0.6).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "rotation", 6.0, 0.6)
		tw.chain().tween_callback(p.queue_free)

func _process(delta: float) -> void:
	if bounce_cells.is_empty():
		return
	for k in bounce_cells.keys():
		bounce_cells[k] = float(bounce_cells[k]) - delta
		if float(bounce_cells[k]) <= 0.0:
			bounce_cells.erase(k)
	queue_redraw()

# ---------------------------------------------------------------- dessin
func _draw() -> void:
	var font := ThemeDB.fallback_font
	for y in h:
		for x in w:
			var ch: String = grid[y][x]
			if ch == ".":
				continue
			var c := Vector2i(x, y)
			var r := Rect2(x * T, y * T, T, T)
			if bounce_cells.has(c):
				r.position.y -= sin(float(bounce_cells[c]) / 0.18 * PI) * 12.0
			match ch:
				"#":
					draw_rect(r, c_ground)
					var hsh := (x * 73856093) ^ (y * 19349663)
					for k in 3:
						var px := float((hsh >> (k * 4)) & 63)
						var py := float((hsh >> (k * 5 + 2)) & 63)
						draw_circle(r.position + Vector2(px, py), 3.0, c_ground.darkened(0.15))
					if not is_solid(Vector2i(x, y - 1)):
						draw_rect(Rect2(r.position, Vector2(T, 14)), c_top)
						draw_rect(Rect2(r.position + Vector2(0, 14), Vector2(T, 4)), c_top.darkened(0.3))
				"B":
					draw_rect(r, c_brick)
					var m := c_brick.darkened(0.35)
					draw_line(r.position + Vector2(0, 32), r.position + Vector2(T, 32), m, 3.0)
					draw_line(r.position + Vector2(32, 0), r.position + Vector2(32, 32), m, 3.0)
					draw_line(r.position + Vector2(16, 32), r.position + Vector2(16, 64), m, 3.0)
					draw_line(r.position + Vector2(48, 32), r.position + Vector2(48, 64), m, 3.0)
					draw_rect(r, m, false, 3.0)
				"?", "M", "P":
					draw_rect(r, Color("#8A5A35"))
					draw_rect(r.grow(-5), Color("#C8873F"))
					draw_line(r.position + Vector2(5, 5), r.end - Vector2(5, 5), Color("#8A5A35"), 4.0)
					draw_line(Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), Color("#8A5A35"), 4.0)
					draw_circle(r.get_center(), 15.0, Color("#F7D618"))
					draw_string(font, r.get_center() + Vector2(-10, 7), "FC", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#8A5A00"))
				"U":
					draw_rect(r, Color("#6B4F35"))
					draw_rect(r.grow(-5), Color("#7F6043"))
				"~":
					draw_rect(r, Color("#2E6F8E"))
					var wy := r.position.y + 6.0 + sin(x * 0.9) * 3.0
					draw_line(Vector2(r.position.x, wy), Vector2(r.end.x, wy), Color("#9FD3E8"), 3.0)

func _background() -> void:
	var bg := CanvasLayer.new()
	bg.layer = -10
	add_child(bg)
	var sky := Sky2D.new()
	sky.top = Color(String(data["sky_top"]))
	sky.bottom = Color(String(data["sky_bottom"]))
	bg.add_child(sky)
	var pb := ParallaxBackground.new()
	add_child(pb)
	var layers := [[0.15, Color(String(data["far"])), 0], [0.4, Color(String(data["near"])), 1]]
	for L in layers:
		var pl := ParallaxLayer.new()
		pl.motion_scale = Vector2(float(L[0]), 0.1)
		pl.motion_mirroring = Vector2(2400, 0)
		pb.add_child(pl)
		var sk := Skyline.new()
		sk.col = L[1]
		sk.variant = int(L[2])
		sk.ground_y = h * T
		pl.add_child(sk)

class Sky2D extends Control:
	var top := Color.SKY_BLUE
	var bottom := Color.WHITE
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var sz := size
		var n := 24
		for i in n:
			var c := top.lerp(bottom, float(i) / float(n - 1))
			draw_rect(Rect2(0, sz.y * i / n, sz.x, sz.y / n + 1.0), c)
		draw_circle(Vector2(sz.x * 0.78, sz.y * 0.28), 60.0, Color(1.0, 0.93, 0.7, 0.9))

class Skyline extends Node2D:
	var col := Color.BROWN
	var variant := 0
	var ground_y := 768.0
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 + variant * 31
		var x := 0.0
		var win := col.lightened(0.35)
		while x < 2400.0:
			var bw := rng.randf_range(90, 180)
			var bh := rng.randf_range(120, 360) if variant == 0 else rng.randf_range(70, 200)
			var top := ground_y - bh
			if rng.randf() < 0.25 and variant == 1:
				# palmier
				var cx := x + bw * 0.5
				draw_line(Vector2(cx, ground_y), Vector2(cx + 10, ground_y - 190), col, 10.0)
				for k in 6:
					var a := -PI + k * PI / 5.0
					draw_line(Vector2(cx + 10, ground_y - 190), Vector2(cx + 10 + cos(a) * 70, ground_y - 190 + sin(a) * 30 + 25), col, 8.0)
			else:
				draw_rect(Rect2(x, top, bw - 12, bh + 400), col)
				if variant == 1:
					draw_colored_polygon(PackedVector2Array([Vector2(x - 8, top), Vector2(x + bw * 0.5 - 6, top - 28), Vector2(x + bw, top)]), col.darkened(0.15))
				var wy := top + 22.0
				while wy < ground_y - 30.0:
					var wx := x + 14.0
					while wx < x + bw - 34.0:
						if rng.randf() < 0.6:
							draw_rect(Rect2(wx, wy, 14, 18), win)
						wx += 30.0
					wy += 40.0
			x += bw
		draw_rect(Rect2(0, ground_y, 2400, 600), col.darkened(0.2))
