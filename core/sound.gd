extends Node
## Som do baile: efeitos sintetizados e falas. A musica de cada danca toca no canal "Musica".

const SFX_RATE := 16000

var music_on := true
var voice_on := true
var sfx: Dictionary = {}
var _players: Array = []
var _next := 0
var _voice: AudioStreamPlayer
var _voice_cache: Dictionary = {}
var _bus := -1
var _duck_tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_sfx()
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_players.append(p)
	AudioServer.add_bus()
	_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_bus, "Musica")
	AudioServer.set_bus_send(_bus, "Master")
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = -1.0
	add_child(_voice)


func say_now(fname: String) -> void:
	_voice.stop()
	var path := "res://voz/%s.wav" % fname
	if not voice_on or fname == "" or not ResourceLoader.exists(path):
		return
	if not _voice_cache.has(fname):
		_voice_cache[fname] = load(path)
	_voice.stream = _voice_cache[fname]
	_voice.play()
	_duck(_voice.stream.get_length() + 0.25)


func _duck(secs: float) -> void:
	if _duck_tw != null:
		_duck_tw.kill()
	AudioServer.set_bus_volume_db(_bus, -8.0)
	_duck_tw = create_tween()
	_duck_tw.tween_interval(secs)
	_duck_tw.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(_bus, v), -8.0, 0.0, 0.4)


func play(n: String) -> void:
	if not sfx.has(n):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = sfx[n]
	p.play()


func _wave(samples: PackedFloat32Array) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SFX_RATE
	s.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	s.data = bytes
	return s


func _seq(freqs: Array, note_dur: float, vol: float, sweep: float = 0.0, noise: float = 0.0) -> AudioStreamWAV:
	var arr := PackedFloat32Array()
	var n := int(note_dur * SFX_RATE)
	for fr in freqs:
		var ph := 0.0
		for i in n:
			var p := float(i) / float(n)
			var f: float = float(fr) * (1.0 + sweep * p)
			ph += TAU * f / float(SFX_RATE)
			var v := sin(ph) + 0.25 * sin(ph * 2.0)
			if noise > 0.0:
				v = lerpf(v, randf() * 2.0 - 1.0, noise)
			var env := minf(1.0, float(i) / 80.0) * pow(1.0 - p, 1.4)
			arr.append(v * vol * env)
	return _wave(arr)


func _build_sfx() -> void:
	sfx["hit"] = _seq([220.0], 0.28, 0.6, -0.6, 0.35)
	sfx["start"] = _seq([523.0, 659.0, 784.0], 0.1, 0.5)
	sfx["blip"] = _seq([700.0], 0.06, 0.4)
	sfx["tweet"] = _seq([2000.0, 2600.0, 2200.0, 2800.0], 0.045, 0.22, 0.25)
	sfx["screech"] = _seq([2600.0], 0.28, 0.30, -0.55, 0.15)
	sfx["whistle"] = _seq([2400.0], 0.55, 0.28, -0.8)
	sfx["zip"] = _seq([700.0], 0.16, 0.35, 2.0)
	sfx["power"] = _seq([220.0], 0.7, 0.5, 6.0, 0.08)
	sfx["record"] = _seq([523.0, 523.0, 523.0, 784.0, 659.0, 784.0, 1046.0, 1046.0, 1318.0], 0.11, 0.5)
	sfx["shield"] = _seq([500.0, 760.0, 1000.0], 0.07, 0.45)
	sfx["phase"] = _seq([523.0, 659.0, 784.0, 1046.0, 784.0, 1046.0, 1318.0], 0.09, 0.5)
	sfx["combo"] = _seq([784.0, 988.0, 1175.0], 0.06, 0.45)
