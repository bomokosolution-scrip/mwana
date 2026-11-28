extends Node
## MWANA — écran titre, niveaux, HUD, vies, sauvegarde.

const Level = preload("res://scripts/level.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Touch = preload("res://scripts/touch.gd")

const SKY := Color("#0086D6")
const YELLOW := Color("#F7D618")
const RED := Color("#CE1021")
const CREAM := Color("#FFF6E0")
const INK := Color("#14100C")
const SAVE_PATH := "user://mwana.cfg"

var levels: Array = []
var save := ConfigFile.new()
var sfx: Node
var level: Node2D
var ui: CanvasLayer
var screen: Control
var hud: Control
var touch: CanvasLayer
var lbl_coins: Label
var lbl_score: Label
var lbl_lives: Label
var lbl_name: Label
var lbl_time: Label
var time_left := 300.0
var hurry := false

var idx := 0
var lives := 3
var coins := 0
var score := 0
var level_time := 0.0
var playing := false

func _ready() -> void:
	_setup_input()
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	levels = d["levels"]
	save.load(SAVE_PATH)
	sfx = Sfx.new()
	add_child(sfx)
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	_build_hud()
	_title()

func _setup_input() -> void:
	var map := {"left": [KEY_LEFT, KEY_A, KEY_Q], "right": [KEY_RIGHT, KEY_D], "jump": [KEY_SPACE, KEY_UP, KEY_W, KEY_Z]}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)

# ---------------------------------------------------------------- UI helpers
func _sb(bg: Color, r := 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(r)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.border_color = INK
	s.set_border_width_all(4)
	return s

func _theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 30
	th.set_stylebox("normal", "Button", _sb(YELLOW))
	th.set_stylebox("hover", "Button", _sb(YELLOW.lightened(0.2)))
	th.set_stylebox("pressed", "Button", _sb(YELLOW.darkened(0.15)))
	th.set_stylebox("disabled", "Button", _sb(Color(0.5, 0.5, 0.5, 0.7)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", INK)
	th.set_color("font_disabled_color", "Button", Color(0.2, 0.2, 0.2))
	th.set_color("font_color", "Label", CREAM)
	th.set_color("font_outline_color", "Label", INK)
	th.set_constant("outline_size", "Label", 8)
	th.set_stylebox("panel", "PanelContainer", _sb(Color(0.08, 0.06, 0.05, 0.9), 26))
	return th

func _lbl(t: String, size: int, col := CREAM) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _btn(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(cb)
	return b

func _clear_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null

func _new_screen(dim: float) -> VBoxContainer:
	_clear_screen()
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.theme = _theme()
	ui.add_child(screen)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.02, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(cc)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	cc.add_child(box)
	return box

# ---------------------------------------------------------------- écrans
func _title() -> void:
	playing = false
	hud.visible = false
	_remove_touch()
	_load_level_bg(0)
	sfx.call("play_music", true)
	var box := _new_screen(0.25)
	var t := _lbl("MWANA", 150, YELLOW)
	t.add_theme_constant_override("outline_size", 26)
	t.add_theme_color_override("font_outline_color", RED)
	box.add_child(t)
	box.add_child(_lbl("Les aventures du petit Kinois", 34))
	box.add_child(_lbl("Ramasse les FC · Saute sur les chèvres têtues · Évite les moustiques", 22))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var unlocked := int(save.get_value("p", "unlocked", 1))
	for i in levels.size():
		var L: Dictionary = levels[i]
		var b := _btn("%d. %s" % [i + 1, L["name"]], _new_game.bind(i))
		b.disabled = i >= unlocked
		row.add_child(b)
	box.add_child(_lbl("Record : %d pts" % int(save.get_value("p", "best", 0)), 24, YELLOW))

func _new_game(i: int) -> void:
	lives = 3
	coins = 0
	score = 0
	_start(i)

func _load_level_bg(i: int) -> void:
	if level:
		level.queue_free()
	level = Level.new()
	add_child(level)
	level.call("build", levels[i])
	level.set_process_mode(Node.PROCESS_MODE_DISABLED)
	var p: Node = level.get("player")
	if p:
		p.set("frozen", true)

func _start(i: int) -> void:
	idx = i
	_clear_screen()
	if level:
		level.queue_free()
	level = Level.new()
	add_child(level)
	level.call("build", levels[i])
	level.connect("collected", _on_collected)
	level.connect("enemy_down", _on_enemy)
	level.connect("died", _on_died)
	level.connect("won", _on_won)
	level_time = 0.0
	time_left = float(levels[i].get("time", 300))
	hurry = false
	var mp: AudioStreamPlayer = sfx.get("music")
	mp.pitch_scale = 1.0
	playing = true
	hud.visible = true
	if touch == null:
		touch = Touch.new()
		add_child(touch)
	var L: Dictionary = levels[i]
	lbl_name.text = String(L["name"])
	_banner("%s\n%s" % [L["name"], L["sub"]])
	_update_hud()

func _banner(text: String) -> void:
	var l := _lbl(text, 44, YELLOW)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.offset_left = -600
	l.offset_right = 600
	l.offset_top = -160
	l.theme = _theme()
	ui.add_child(l)
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)

func _remove_touch() -> void:
	if touch:
		touch.queue_free()
		touch = null

# ---------------------------------------------------------------- HUD
func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme = _theme()
	ui.add_child(hud)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 30
	row.offset_right = -30
	row.offset_top = 14
	row.add_theme_constant_override("separation", 40)
	hud.add_child(row)
	lbl_name = _lbl("", 28)
	row.add_child(lbl_name)
	lbl_coins = _lbl("", 30, YELLOW)
	row.add_child(lbl_coins)
	lbl_score = _lbl("", 30)
	lbl_score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl_score)
	lbl_time = _lbl("", 30)
	row.add_child(lbl_time)
	lbl_lives = _lbl("", 30)
	row.add_child(lbl_lives)
	var pause := _btn("II", _pause)
	pause.add_theme_font_size_override("font_size", 24)
	row.add_child(pause)
	hud.visible = false

func _update_hud() -> void:
	lbl_coins.text = "FC x %d" % coins
	lbl_score.text = "%d pts" % score
	lbl_lives.text = "VIES x %d" % lives
	lbl_time.text = "TEMPS %d" % maxi(0, int(ceil(time_left)))
	lbl_time.add_theme_color_override("font_color", RED if time_left <= 50.0 else CREAM)

func _process(delta: float) -> void:
	if not playing or level == null or bool(level.get("finished")):
		return
	level_time += delta
	var before := int(ceil(time_left))
	time_left -= delta
	if int(ceil(time_left)) != before:
		_update_hud()
	if time_left <= 50.0 and not hurry:
		hurry = true
		_banner("DÉPÊCHE-TOI !")
		sfx.call("play", "hurry")
		var mp: AudioStreamPlayer = sfx.get("music")
		mp.pitch_scale = 1.3
	if time_left <= 0.0:
		time_left = 0.0
		_update_hud()
		_banner("TEMPS ÉCOULÉ !")
		level.call("time_up")

# ---------------------------------------------------------------- événements
func _on_collected(kind: String) -> void:
	match kind:
		"coin":
			coins += 1
			score += 100
			if coins >= 100:
				coins -= 100
				lives += 1
				_banner("+1 VIE !")
		"brick":
			score += 50
		"mikate":
			score += 500
			_banner("MIKATE ! Mwana grandit")
		"pili":
			score += 500
			_banner("PILI-PILI ! Invincible")
	_update_hud()

func _on_enemy() -> void:
	score += 200
	_update_hud()

func _on_died() -> void:
	lives -= 1
	_update_hud()
	if lives <= 0:
		playing = false
		_save_best()
		var box := _new_screen(0.7)
		box.add_child(_lbl("FIN DE PARTIE", 72, RED))
		box.add_child(_lbl("Score : %d pts" % score, 34))
		box.add_child(_btn("Réessayer", _new_game.bind(idx)))
		box.add_child(_btn("Menu", _title))
	else:
		_start(idx)

func _on_won() -> void:
	playing = false
	var flag_pts := int(level.get("flag_points"))
	score += flag_pts
	var secs := maxi(0, int(ceil(time_left)))
	var bonus := secs * 50
	var start_score := score
	score += bonus
	var tw := create_tween()
	tw.tween_method(_count_bonus.bind(start_score, secs), 0.0, 1.0, 1.4)
	var unlocked := int(save.get_value("p", "unlocked", 1))
	save.set_value("p", "unlocked", maxi(unlocked, mini(idx + 2, levels.size())))
	_save_best()
	await get_tree().create_timer(0.4).timeout
	var box := _new_screen(0.6)
	box.add_child(_lbl("NIVEAU RÉUSSI !", 72, YELLOW))
	box.add_child(_lbl("Drapeau : +%d pts" % flag_pts, 30))
	box.add_child(_lbl("Temps restant : %d s  =  +%d pts" % [secs, bonus], 30))
	box.add_child(_lbl("Score : %d pts" % score, 36))
	if idx + 1 < levels.size():
		box.add_child(_btn("Niveau suivant", _start.bind(idx + 1)))
	else:
		box.add_child(_lbl("Tu as traversé Kinshasa. Bravo Mwana !", 30))
	box.add_child(_btn("Menu", _title))

func _save_best() -> void:
	if score > int(save.get_value("p", "best", 0)):
		save.set_value("p", "best", score)
	save.save(SAVE_PATH)

func _pause() -> void:
	if not playing:
		return
	get_tree().paused = true
	var box := _new_screen(0.6)
	screen.process_mode = Node.PROCESS_MODE_ALWAYS
	box.add_child(_lbl("PAUSE", 72, YELLOW))
	box.add_child(_btn("Continuer", _resume))
	box.add_child(_btn("Menu", _quit_to_menu))

func _resume() -> void:
	get_tree().paused = false
	_clear_screen()

func _quit_to_menu() -> void:
	get_tree().paused = false
	_title()

func _count_bonus(p: float, start_score: int, secs: int) -> void:
	var left := int(round(float(secs) * (1.0 - p)))
	time_left = float(left)
	lbl_score.text = "%d pts" % (start_score + (secs - left) * 50)
	lbl_time.text = "TEMPS %d" % left
	if left % 4 == 0 and left > 0:
		sfx.call("play", "tick")
