extends CanvasLayer
## Boutons tactiles multi-touch (TouchScreenButton) liés aux actions d'entrée.

const R := 75

var btns := {}

func _ready() -> void:
	layer = 5
	_add("left", "<", Color(1, 1, 1, 0.22))
	_add("right", ">", Color(1, 1, 1, 0.22))
	_add("jump", "SAUT", Color(0.95, 0.76, 0.19, 0.45))
	get_viewport().size_changed.connect(_layout)
	_layout()

func _circle(col: Color) -> ImageTexture:
	var s := R * 2
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(R, R)
	for y in s:
		for x in s:
			var d := Vector2(x, y).distance_to(c)
			if d <= R:
				var a := col.a * clampf(R - d, 0.0, 1.0)
				var ring := d > R - 5
				img.set_pixel(x, y, Color(1, 1, 1, 0.6) if ring else Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)

func _add(action: String, text: String, col: Color) -> void:
	var b := TouchScreenButton.new()
	b.texture_normal = _circle(col)
	b.texture_pressed = _circle(Color(col.r, col.g, col.b, minf(col.a + 0.3, 1.0)))
	b.action = action
	b.passby_press = true
	var l := Label.new()
	l.text = text
	l.size = Vector2(R * 2, R * 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44 if text.length() < 2 else 30)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	add_child(b)
	btns[action] = b

func _layout() -> void:
	var sz := get_viewport().get_visible_rect().size
	var y := sz.y - R * 2 - 30
	btns["left"].position = Vector2(30, y)
	btns["right"].position = Vector2(30 + R * 2 + 30, y)
	btns["jump"].position = Vector2(sz.x - R * 2 - 40, y - 20)
