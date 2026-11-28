extends Node
## Sons et musique générés par le code (aucun fichier audio, 100 % gratuit).
## Musique : petite boucle de guitare façon rumba/seben.

const RATE := 22050

var sounds := {}
var players: Array = []
var music: AudioStreamPlayer

func _ready() -> void:
	add_to_group("sfx")
	sounds["jump"] = _sweep(380.0, 760.0, 0.16, 0.25)
	sounds["coin"] = _notes([988.0, 1319.0], 0.07, 0.22)
	sounds["stomp"] = _sweep(220.0, 70.0, 0.14, 0.4)
	sounds["bump"] = _sweep(160.0, 110.0, 0.08, 0.35)
	sounds["power"] = _notes([523.0, 659.0, 784.0, 1047.0, 1319.0], 0.06, 0.22)
	sounds["hurt"] = _sweep(600.0, 150.0, 0.35, 0.3)
	sounds["break"] = _noise(0.18, 0.35)
	sounds["win"] = _notes([523.0, 659.0, 784.0, 659.0, 784.0, 1047.0], 0.12, 0.25)
	sounds["hurry"] = _notes([880.0, 0.0, 880.0, 0.0, 880.0], 0.09, 0.25)
	sounds["tick"] = _notes([1568.0], 0.03, 0.15)
	sounds["die"] = _notes([494.0, 466.0, 440.0, 330.0], 0.16, 0.25)
	for k in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.stream = _music()
	music.volume_db = -9.0
	add_child(music)

func play(id: String) -> void:
	if not sounds.has(id):
		return
	for p in players:
		var ap: AudioStreamPlayer = p
		if not ap.playing:
			ap.stream = sounds[id]
			ap.play()
			return
	var first: AudioStreamPlayer = players[0]
	first.stream = sounds[id]
	first.play()

func play_music(on: bool) -> void:
	if on and not music.playing:
		music.play()
	elif not on:
		music.stop()

# ---------------------------------------------------------------- synthèse
func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

func _sweep(f0: float, f1: float, dur: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / float(n)
		ph += lerpf(f0, f1, t) / RATE
		var sq := 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
		s[i] = sq * vol * (1.0 - t)
	return _wav(s)

func _notes(freqs: Array, dur: float, vol: float) -> AudioStreamWAV:
	var per := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(per * freqs.size())
	var ph := 0.0
	for k in freqs.size():
		var f: float = freqs[k]
		for i in per:
			ph += f / RATE
			var env := 1.0 - float(i) / float(per) * 0.7
			var sq := (1.0 if fmod(ph, 1.0) < 0.5 else -1.0) if f > 0.0 else 0.0
			s[k * per + i] = sq * vol * env
	return _wav(s)

func _noise(dur: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		s[i] = randf_range(-1.0, 1.0) * vol * (1.0 - float(i) / float(n))
	return _wav(s)

func _music() -> AudioStreamWAV:
	# 4 mesures à 132 bpm, accords La – Ré – Mi – La, guitare en arpèges + basse
	var bpm := 132.0
	var beat := 60.0 / bpm
	var bars := 4
	var total := int(beat * 4.0 * bars * RATE)
	var s := PackedFloat32Array()
	s.resize(total)
	var chords := [[220.0, 277.2, 329.6], [293.7, 370.0, 440.0], [329.6, 415.3, 493.9], [220.0, 277.2, 329.6]]
	var pattern := [0, 1, 2, 1, 2, 1, 0, 2]   # arpège en croches
	var eighth := beat * 0.5
	for i in total:
		var t := float(i) / RATE
		var bar := int(t / (beat * 4.0)) % bars
		var ch: Array = chords[bar]
		var step := int(t / eighth)
		var tn := fmod(t, eighth)
		var f: float = float(ch[pattern[step % 8]]) * 2.0
		var env := exp(-tn * 9.0)
		var gtr := (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * env * 0.16
		var tb := fmod(t, beat)
		var bass_f: float = float(ch[0]) * 0.5
		var bass := sin(TAU * bass_f * t) * exp(-tb * 4.0) * 0.22
		var kick := sin(TAU * 60.0 * tb) * exp(-tb * 25.0) * 0.25
		s[i] = gtr + bass + kick
	return _wav(s, true)
