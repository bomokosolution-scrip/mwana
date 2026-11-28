extends Node2D
## Arrière-plan dessiné dans le monde (sans CanvasLayer ni ParallaxBackground) :
## ciel, nuages, monuments de la RDC et drapeaux qui flottent.
## La parallaxe est calculée à la main à partir de la caméra : simple et fiable.

var data: Dictionary = {}
var ground_y := 768.0
var sky: SkyArt
var layers: Array = []   # [Art, facteur de vitesse]

func setup(d: Dictionary, gy: float) -> void:
	data = d
	ground_y = gy

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_as_relative = false
	z_index = -100
	show_behind_parent = true
	sky = SkyArt.new()
	sky.top = Color(String(data["sky_top"]))
	sky.bottom = Color(String(data["sky_bottom"]))
	add_child(sky)
	var far := Color(String(data["far"]))
	var near := Color(String(data["near"]))
	_layer(0.08, 3200.0, "far", far.lerp(Color(String(data["sky_bottom"])), 0.45))
	_layer(0.22, 3200.0, "landmarks", far)
	_layer(0.45, 2400.0, "houses", near)

func _layer(speed: float, mirror: float, kind: String, col: Color) -> void:
	var art := Art.new()
	art.kind = kind
	art.col = col
	art.width = mirror
	art.ground_y = ground_y
	art.items = data.get("landmarks", [])
	art.river = bool(data.get("river", false))
	add_child(art)
	layers.append([art, speed])

func _process(delta: float) -> void:
	var vp := get_viewport()
	var ct := vp.get_canvas_transform()
	var vr := vp.get_visible_rect()
	var sc := ct.get_scale()
	var tl := ct.affine_inverse() * vr.position
	var sz := vr.size / sc
	sky.view = Rect2(tl, sz)
	sky.t += delta
	sky.queue_redraw()
	for L in layers:
		var art: Art = L[0]
		var f: float = L[1]
		art.position = Vector2(tl.x * (1.0 - f), 0.0)
		art.set_view(tl.x * f, sz.x)
		if art.kind == "landmarks":
			art.t += delta
			art.queue_redraw()

# ----------------------------------------------------------------------------
class SkyArt extends Node2D:
	var top := Color.SKY_BLUE
	var bottom := Color.WHITE
	var view := Rect2(0, 0, 1280, 720)
	var t := 0.0

	func _draw() -> void:
		var r := view.grow(4.0)
		var n := 28
		for i in n:
			draw_rect(Rect2(r.position.x, r.position.y + r.size.y * i / n, r.size.x, r.size.y / n + 2.0), top.lerp(bottom, float(i) / float(n - 1)))
		var sun := r.position + Vector2(r.size.x * 0.8, r.size.y * 0.26)
		draw_circle(sun, 95.0, Color(1.0, 0.92, 0.65, 0.25))
		draw_circle(sun, 62.0, Color(1.0, 0.95, 0.75, 0.95))
		for k in 5:
			var cx := r.position.x + fmod(k * 420.0 + t * (10.0 + k * 3.0), r.size.x + 400.0) - 200.0
			var cy := r.position.y + 70.0 + float(k % 3) * 55.0
			var c := Color(1, 1, 1, 0.75)
			draw_circle(Vector2(cx, cy), 30.0, c)
			draw_circle(Vector2(cx + 35, cy - 12), 38.0, c)
			draw_circle(Vector2(cx + 75, cy), 28.0, c)
			draw_rect(Rect2(cx, cy, 75, 26), c)

# ----------------------------------------------------------------------------
class Art extends Node2D:
	var kind := "far"
	var col := Color.BROWN
	var width := 3200.0
	var ground_y := 768.0
	var items: Array = []
	var river := false
	var t := 0.0
	var font: Font
	var k0 := -999

	func _ready() -> void:
		font = ThemeDB.fallback_font

	## u = position dans le motif répété, w = largeur visible
	func set_view(u: float, _w: float) -> void:
		var k := int(floor(u / width))
		if k != k0:
			k0 = k
			queue_redraw()

	func _draw() -> void:
		for k in [k0, k0 + 1]:
			draw_set_transform(Vector2(float(k) * width, 0.0), 0.0, Vector2.ONE)
			match kind:
				"far":
					_far()
				"landmarks":
					_landmarks()
				"houses":
					_houses()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ---------- silhouette lointaine
	func _far() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var x := 0.0
		while x < width:
			var bw := rng.randf_range(70, 150)
			var bh := rng.randf_range(80, 240)
			draw_rect(Rect2(x, ground_y - 160 - bh, bw - 8, bh + 400), col)
			x += bw

	# ---------- monuments + drapeaux
	func _landmarks() -> void:
		var base := ground_y - 120.0
		if river:
			draw_rect(Rect2(0, base - 6, width, 600), Color("#3B7EA1"))
			for k in 40:
				var wx := fmod(k * 83.0 + t * 12.0, width)
				draw_line(Vector2(wx, base + 8 + (k % 4) * 14), Vector2(wx + 26, base + 8 + (k % 4) * 14), Color(1, 1, 1, 0.35), 2.0)
		for it in items:
			var what := String(it[0])
			var x := float(it[1])
			match what:
				"gare":
					_gare(x, base)
				"echangeur":
					_echangeur(x, base)
				"stade":
					_stade(x, base)
				"flag":
					_flag(x, base, 230.0, 1.0)
				"bigflag":
					_flag(x, base, 330.0, 1.5)
				"palm":
					_palm(x, base)
				"brazza":
					_brazza(x, base)
				"boat":
					_boat(x + sin(t * 0.3 + x) * 30.0, base + 30.0)

	func _label(text: String, center_x: float, y: float) -> void:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2(center_x - w * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.85))

	func _gare(x: float, base: float) -> void:
		var wall := Color("#E9D9B5")
		var shade := Color("#C9B48A")
		var roof := Color("#A33A2A")
		# ailes
		draw_rect(Rect2(x, base - 110, 560, 110), wall)
		draw_rect(Rect2(x - 6, base - 122, 572, 14), roof)
		for k in 9:
			var wx := x + 22 + k * 60
			if k == 4:
				continue
			draw_rect(Rect2(wx, base - 80, 28, 50), shade)
			draw_circle(Vector2(wx + 14, base - 80), 14.0, shade)
		# pavillon central avec horloge
		var cx := x + 280.0
		draw_rect(Rect2(cx - 70, base - 200, 140, 200), wall)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 82, base - 200), Vector2(cx, base - 250), Vector2(cx + 82, base - 200)]), roof)
		draw_circle(Vector2(cx, base - 160), 24.0, Color.WHITE)
		draw_arc(Vector2(cx, base - 160), 24.0, 0.0, TAU, 24, Color("#3A2A1A"), 3.0)
		draw_line(Vector2(cx, base - 160), Vector2(cx, base - 176), Color("#3A2A1A"), 3.0)
		draw_line(Vector2(cx, base - 160), Vector2(cx + 11, base - 160), Color("#3A2A1A"), 3.0)
		draw_rect(Rect2(cx - 30, base - 70, 60, 70), Color("#5A3B24"))
		draw_circle(Vector2(cx, base - 70), 30.0, Color("#5A3B24"))
		_label("GARE CENTRALE", cx, base - 262)
		_flag(cx + 50, base - 250, 70.0, 0.5)

	func _echangeur(x: float, base: float) -> void:
		var c := Color("#D8D2C4")
		var dark := Color("#A69F90")
		# quatre pieds évasés
		draw_colored_polygon(PackedVector2Array([Vector2(x - 70, base), Vector2(x - 18, base - 160), Vector2(x + 18, base - 160), Vector2(x + 70, base)]), dark)
		draw_rect(Rect2(x - 18, base - 470, 36, 320), c)
		draw_line(Vector2(x, base - 470), Vector2(x, base - 160), dark, 4.0)
		# couronne d'observation
		draw_colored_polygon(PackedVector2Array([Vector2(x - 20, base - 470), Vector2(x - 62, base - 510), Vector2(x + 62, base - 510), Vector2(x + 20, base - 470)]), c)
		draw_rect(Rect2(x - 62, base - 530, 124, 20), dark)
		draw_line(Vector2(x, base - 530), Vector2(x, base - 590), dark, 4.0)
		draw_circle(Vector2(x, base - 592), 4.0, Color("#E2574C"))
		_label("TOUR DE L'ÉCHANGEUR", x, base - 606)

	func _stade(x: float, base: float) -> void:
		var c := Color("#CFC8B8")
		var pts := PackedVector2Array()
		for k in 21:
			var a := PI + PI * float(k) / 20.0
			pts.append(Vector2(x + cos(a) * 260.0, base - 40 + sin(a) * 95.0))
		pts.append(Vector2(x + 260, base))
		pts.append(Vector2(x - 260, base))
		draw_colored_polygon(pts, c)
		draw_rect(Rect2(x - 260, base - 60, 520, 60), c.darkened(0.12))
		for k in 7:
			var px := x - 240 + k * 80
			draw_rect(Rect2(px, base - 58, 40, 18), Color("#1F8A5B") if k % 2 == 0 else Color("#F2C230"))
		for sx in [-280.0, 280.0]:
			var lx: float = x + float(sx)
			draw_line(Vector2(lx, base), Vector2(lx, base - 200), Color("#8C8C88"), 5.0)
			draw_rect(Rect2(lx - 18, base - 214, 36, 16), Color("#FFF6D0"))
		_label("STADE DES MARTYRS", x, base - 150)

	func _brazza(x: float, base: float) -> void:
		var c := col.lightened(0.15)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var bx := x - 400.0
		while bx < x + 400.0:
			var bw := rng.randf_range(40, 90)
			var bh := rng.randf_range(30, 110)
			draw_rect(Rect2(bx, base - 6 - bh, bw - 6, bh), c)
			bx += bw
		draw_rect(Rect2(x - 22, base - 300, 44, 294), c)      # grande tour sur l'autre rive
		draw_rect(Rect2(x - 28, base - 310, 56, 12), c.darkened(0.1))
		_label("BRAZZAVILLE", x, base - 322)

	func _palm(x: float, base: float) -> void:
		var c := Color("#2C5A2E")
		draw_line(Vector2(x, base), Vector2(x + 14, base - 170), Color("#5A3B24"), 9.0)
		for k in 7:
			var a := -PI + k * PI / 6.0
			var tip := Vector2(x + 14 + cos(a) * 75.0, base - 170 + sin(a) * 28.0 + 30.0 + sin(t * 1.5 + k) * 3.0)
			draw_line(Vector2(x + 14, base - 170), tip, c, 8.0)

	func _boat(x: float, base: float) -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 70, base - 12), Vector2(x + 70, base - 12), Vector2(x + 50, base + 6), Vector2(x - 50, base + 6)]), Color("#4A2C1A"))
		draw_line(Vector2(x - 20, base - 12), Vector2(x - 20, base - 40), Color("#4A2C1A"), 3.0)
		draw_circle(Vector2(x - 20, base - 46), 7.0, Color("#3E2416"))
		draw_line(Vector2(x - 20, base - 34), Vector2(x + 10, base - 6), Color("#7A4B2E"), 3.0)   # pagaie

	## Drapeau de la RDC qui flotte : bleu ciel, diagonale rouge bordée de jaune, étoile jaune.
	func _flag(x: float, base: float, pole_h: float, s: float) -> void:
		var top := base - pole_h
		draw_line(Vector2(x, base), Vector2(x, top - 6 * s), Color("#DADADA"), 4.0 * s)
		draw_circle(Vector2(x, top - 8 * s), 5.0 * s, Color("#F7D618"))
		var fw := 110.0 * s
		var fh := 74.0 * s
		var cols := 12
		var sky := Color("#007FFF")
		var yel := Color("#F7D618")
		var red := Color("#CE1021")
		for k in cols:
			var u0 := float(k) / cols
			var u1 := float(k + 1) / cols
			var x0 := x + u0 * fw
			var x1 := x + u1 * fw
			var w0 := sin(t * 5.0 - u0 * 5.0) * 7.0 * s * u0
			var w1 := sin(t * 5.0 - u1 * 5.0) * 7.0 * s * u1
			var shade := 1.0 - 0.12 * (0.5 + 0.5 * sin(t * 5.0 - u0 * 5.0))
			draw_colored_polygon(PackedVector2Array([Vector2(x0, top + w0), Vector2(x1, top + w1), Vector2(x1, top + fh + w1), Vector2(x0, top + fh + w0)]), sky * Color(shade, shade, shade))
			# diagonale (du coin bas-gauche au coin haut-droit)
			var c0 := fh * (1.0 - u0)
			var c1 := fh * (1.0 - u1)
			for band in [[0.17, yel], [0.11, red]]:
				var half: float = float(band[0]) * fh
				var bc: Color = band[1]
				var a0 := clampf(c0 - half, 0.0, fh)
				var b0 := clampf(c0 + half, 0.0, fh)
				var a1 := clampf(c1 - half, 0.0, fh)
				var b1 := clampf(c1 + half, 0.0, fh)
				draw_colored_polygon(PackedVector2Array([Vector2(x0, top + w0 + a0), Vector2(x1, top + w1 + a1), Vector2(x1, top + w1 + b1), Vector2(x0, top + w0 + b0)]), bc * Color(shade, shade, shade))
		# étoile dans le coin supérieur gauche
		var sw := sin(t * 5.0 - 0.15 * 5.0) * 7.0 * s * 0.15
		_star(Vector2(x + fw * 0.17, top + fh * 0.24 + sw), fh * 0.16, yel)

	func _star(c: Vector2, r: float, color: Color) -> void:
		var poly := PackedVector2Array()
		for j in 10:
			var rr := r if j % 2 == 0 else r * 0.45
			var ang := -PI / 2.0 + j * PI / 5.0
			poly.append(c + Vector2(cos(ang), sin(ang)) * rr)
		draw_colored_polygon(poly, color)

	# ---------- maisons proches (tôles, couleurs vives)
	func _houses() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 29
		var walls := [Color("#E9D9B5"), Color("#D98F4E"), Color("#9FC3D6"), Color("#E6A6A0"), Color("#F2C230"), Color("#7FB77E")]
		var x := 0.0
		var base := ground_y - 30.0
		while x < width:
			var bw := rng.randf_range(110, 190)
			if rng.randf() < 0.22:
				var px := x + bw * 0.5
				draw_line(Vector2(px, base), Vector2(px + 10, base - 160), col.darkened(0.2), 8.0)
				for k in 6:
					var a := -PI + k * PI / 5.0
					draw_line(Vector2(px + 10, base - 160), Vector2(px + 10 + cos(a) * 62, base - 160 + sin(a) * 24 + 22), col.darkened(0.25), 7.0)
			else:
				var bh := rng.randf_range(80, 150)
				var wc: Color = walls[rng.randi() % walls.size()]
				wc = wc.lerp(col, 0.45)
				draw_rect(Rect2(x, base - bh, bw - 14, bh + 300), wc)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 8, base - bh), Vector2(x + (bw - 14) * 0.5, base - bh - 34), Vector2(x + bw - 6, base - bh)]), Color("#8C8C88").lerp(col, 0.3))
				draw_rect(Rect2(x + (bw - 14) * 0.5 - 12, base - 46, 24, 46), wc.darkened(0.4))
				draw_rect(Rect2(x + 14, base - bh + 22, 22, 22), wc.darkened(0.3))
			x += bw
		draw_rect(Rect2(0, base, width, 400), col.darkened(0.25))
