extends Node2D
## Baile Maluco: a crianca danca de verdade na frente da TV, copiando os herois como num espelho.
## Imitar (passos com fala e a figura do proximo passo), Estatua (a musica para e a galinha tenta fazer rir) e Calma (respirar e esticar).
## O jogo nao mede nada: todo mundo ganha. As musicas tem batida exata, medida nos arquivos (BPM e primeiro tempo).

signal closed
signal covering(on: bool)      # o palco cobre a tela toda: o mundo atras pode descansar

const UiKit = preload("res://screens/ui_kit.gd")
const CardGrid = preload("res://screens/card_grid.gd")
const Players = preload("res://data/players.gd")
const Passos = preload("res://data/passos.gd")
const Palco = preload("res://game/baile_palco.gd")
const Dancarino = preload("res://game/dancarino.gd")

const W := 1280.0
const GOLD := Color(1, 0.85, 0.3)
const MUSICA := {
	"imitar": {"bpm": 120.0, "t0": 0.020, "db": -3.0, "tema": "teatro"},
	"estatua": {"bpm": 126.0, "t0": 0.015, "db": -3.0, "tema": "galinheiro"},
	"calma": {"bpm": 70.0, "t0": 0.0, "db": -2.0, "tema": "noite"},
}
const POS := {1: [640.0], 2: [430.0, 850.0], 3: [300.0, 640.0, 980.0], 4: [196.0, 492.0, 788.0, 1084.0]}

enum St { OFF, WHO, MODE, INTRO, SONG, OUT, PRIZE }

var st := St.OFF
var owner_player := 0
var pick: Array = []
var auto := false                    # teste: relogio pelo delta (o som nao acompanha o --fixed-fps)
var _who: CardGrid
var _mode: CardGrid
var _palco: Palco
var _show: Node2D                    # tudo do palco
var _hud: Node2D
var _heroes: Array = []
var _xs: Array = []
var _demo: Dancarino                 # figura do proximo passo
var _demo_box: Node2D
var _demo_who := -1
var _dots: Array = []
var _name_box: Panel
var _name: Label
var _bar: Panel
var _bar_star: Sprite2D
var _fade: ColorRect
var _prize: Node2D
var _mus: AudioStreamPlayer
var _queue: Array = []
var _total := 0
var _kind := ""
var _t := 0.0                        # tempo da musica (s)
var _len := 1.0
var _wait := 0.0
var _says: Array = []
var _plan: Array = []                # [batida de inicio, passo, fala dita?]
var _cur := -1
var _step := "ginga"
var _step_b := 0.0
var _announced := -1
var _frz := 0.0                      # estatua: tempo que falta parado
var _frz_len := 0.0
var _frz_said := 0
var _stops: Array = []
var _stop_i := 0
var _visits: Array = []
var _statue := ""
var _clock := 0.0
var _cheer := 0.0
var _name_t := 0.0
var _back_cd := 0.0
var _built := false


## Monta na primeira vez que abre, para nao pesar na abertura do jogo.
func setup() -> void:
	if _built:
		return
	_built = true
	_show = Node2D.new()
	add_child(_show)
	_palco = Palco.new()
	_show.add_child(_palco)
	_palco.setup()
	_hud = Node2D.new()
	_hud.z_index = 4
	add_child(_hud)
	_build_hud()
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.02, 0.12, 0.0)
	_fade.size = Vector2(W, 720)
	_fade.z_index = 6
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_who = _grid(Players.count() + 1, "Sair")
	_who.chosen.connect(_on_who)
	_who.closed.connect(back)
	_mode = _grid(4)
	_mode.chosen.connect(_on_mode)
	_mode.closed.connect(back)
	_mus = AudioStreamPlayer.new()
	_mus.bus = "Musica"
	add_child(_mus)
	visible = false


func _grid(n: int, back_text: String = "Voltar") -> CardGrid:
	var g := CardGrid.new()
	g.z_index = 5
	add_child(g)
	g.cols = n
	g.back_text = back_text
	g.gap = 18.0
	g.card = Vector2(minf(262.0, (1180.0 - 18.0 * float(n - 1)) / float(n)), 300)
	g.origin = Vector2(640.0 - (g.card.x * float(n) + 18.0 * float(n - 1)) / 2.0, 196)
	g.setup()
	return g


func _build_hud() -> void:
	_demo_box = Node2D.new()
	_demo_box.position = Vector2(1056, 16)
	_hud.add_child(_demo_box)
	_demo_box.add_child(UiKit.panel(Vector2.ZERO, Vector2(206, 236), Color(0.13, 0.08, 0.38, 0.88), GOLD, 5, 30))
	_demo_box.add_child(UiKit.label("A seguir", 24, GOLD, Vector2(0, 6), Vector2(206, 30)))
	for i in 4:
		var d := UiKit.panel(Vector2(37.0 + 36.0 * float(i), 208), Vector2(24, 14), Color.WHITE, Color.WHITE, 0, 7)
		_demo_box.add_child(d)
		_dots.append(d)
	_name_box = UiKit.panel(Vector2(400, 14), Vector2(480, 74), Color(0.13, 0.08, 0.38, 0.92), GOLD, 5, 37)
	_name_box.pivot_offset = Vector2(240, 37)
	_hud.add_child(_name_box)
	_name = UiKit.label("", 42, Color.WHITE, Vector2(12, 8), Vector2(456, 56))
	_name_box.add_child(_name)
	var bg := UiKit.panel(Vector2(24, 24), Vector2(300, 26), Color(0.13, 0.08, 0.38, 0.85), Color.WHITE, 3, 13)
	_hud.add_child(bg)
	_bar = UiKit.panel(Vector2(28, 28), Vector2(18, 18), GOLD, GOLD, 0, 9)
	_hud.add_child(_bar)
	_bar_star = UiKit.icon("star", Vector2(28, 37), 54)
	_hud.add_child(_bar_star)
	_prize = Node2D.new()
	_hud.add_child(_prize)


# ================================================================== abrir e fechar

func open(p: int) -> void:
	setup()
	visible = true
	owner_player = p
	if pick.size() != Players.count():
		pick = []
		for i in Players.count():
			pick.append(i == p)
	_show.visible = false
	_hud.visible = false
	_fade.color.a = 0.0
	st = St.WHO
	_mode.close()
	_who.open("Quem vai dançar?", _who_items(), p)
	Sound.say_now("baile_titulo")


func close() -> void:
	if st == St.OFF:
		visible = false
		return
	st = St.OFF
	_mus.stop()
	_clear_heroes()
	_palco.release()
	_who.close()
	_mode.close()
	covering.emit(false)
	visible = false


## Voltar: da danca para a escolha, da escolha para os dancarinos, dai para fora.
func back() -> void:
	if _back_cd > 0.0:
		return
	_back_cd = 0.3
	match st:
		St.INTRO, St.SONG, St.OUT, St.PRIZE:
			_leave_show()
		St.MODE:
			_mode.close()
			st = St.WHO
			_who.open("Quem vai dançar?", _who_items(), 0)
			Sound.play("blip")
		_:
			close()
			closed.emit()


func _leave_show() -> void:
	_mus.stop()
	_clear_heroes()
	_show.visible = false
	_hud.visible = false
	_fade.color.a = 0.0
	covering.emit(false)
	_open_mode()


func _who_items() -> Array:
	var out: Array = []
	var n := 0
	for i in Players.count():
		n += 1 if pick[i] else 0
		out.append({"id": "p%d" % i, "photo": i, "text": Players.name_of(i), "col": Players.color_of(i), "check": pick[i], "off": not pick[i],
			"say": "nome_%s" % Players.LIST[i]["prefix"], "desc": "Aperte OK para entrar ou sair da dança"})
	out.append({"id": "go", "icon": "jogar", "text": "Dançar", "col": Color(0.16, 0.50, 0.36), "off": n < 1, "say": "op_comecar", "desc": "Todo mundo pronto? Vamos lá!"})
	return out


func _on_who(id: String) -> void:
	if id == "go":
		if not pick.has(true):
			_who.show_message("Escolha pelo menos um dançarino!", "baile_escolha")
			Sound.play("hit")
			return
		_who.close()
		_open_mode()
		Sound.play("start")
		return
	var i := int(id.substr(1))
	pick[i] = not pick[i]
	Sound.play("shield" if pick[i] else "blip")
	_who.open("Quem vai dançar?", _who_items(), i)


func _open_mode() -> void:
	st = St.MODE
	_mode.open("Baile Maluco", [
		{"id": "tudo", "icon": "baile", "text": "Baile completo", "col": Color(0.82, 0.32, 0.66), "say": "baile_completo", "desc": "As três danças, uma depois da outra"},
		{"id": "imitar", "icon": "imitar", "text": "Imitar", "col": Color(0.24, 0.66, 0.42), "say": "baile_m_imitar", "desc": "Faça igualzinho aos heróis"},
		{"id": "estatua", "icon": "congela", "text": "Estátua", "col": Color(0.16, 0.50, 0.80), "say": "baile_m_estatua", "desc": "A música parou? Ninguém se mexe!"},
		{"id": "calma", "icon": "calma", "text": "Calminha", "col": Color(0.36, 0.36, 0.78), "say": "baile_m_calma", "desc": "Respirar, esticar e relaxar"},
	], 0)


func _on_mode(id: String) -> void:
	_mode.close()
	start(["imitar", "estatua", "calma"] if id == "tudo" else [id])


# ================================================================== o baile

func start(kinds: Array) -> void:
	_queue = kinds.duplicate()
	_total = kinds.size()
	Sound.play("start")
	_show.visible = true
	_hud.visible = true
	covering.emit(true)
	_cast()
	_next_song(true)


func _clear_heroes() -> void:
	for h in _heroes:
		h.queue_free()
	_heroes.clear()
	if _demo != null:
		_demo.queue_free()
		_demo = null


func _cast() -> void:
	_clear_heroes()
	var ids: Array = []
	for i in pick.size():
		if pick[i]:
			ids.append(i)
	if ids.is_empty():
		ids = [owner_player]
	_xs = POS[mini(ids.size(), 4)]
	for k in mini(ids.size(), 4):
		var d := Dancarino.new()
		_show.add_child(d)
		d.setup(ids[k], Players.LIST[ids[k]]["prefix"], 1.10 if ids.size() <= 2 else (1.0 if ids.size() == 3 else 0.88), Players.color_of(ids[k]))
		d.position = Vector2(_xs[k], 652)
		_heroes.append(d)
	_demo = Dancarino.new()
	_demo_box.add_child(_demo)
	_demo.setup(ids[0], Players.LIST[ids[0]]["prefix"], 0.45, Color.WHITE)
	_demo.position = Vector2(103, 204)
	_demo.solo()


func _next_song(first: bool) -> void:
	_kind = _queue.pop_front()
	var m: Dictionary = MUSICA[_kind]
	_palco.show_theme(m["tema"])
	var th: Dictionary = Palco.TEMAS[m["tema"]]
	for h in _heroes:
		h.tint(th["e"], th["d"], Color(0.90, 0.92, 1.08) if _kind == "calma" else Color.WHITE, 0.0, 0.6)
	_mus.stream = load("res://audio/baile_%s.wav" % _kind)
	_mus.stop()
	_len = _mus.stream.get_length()
	_t = 0.0
	_clear_prize()
	_plan_song()
	_set_step("ginga" if _kind != "calma" else "respira", 0.0)
	_name_box.visible = false
	_demo_box.visible = false
	_says = []
	if first and _kind != "calma":
		_says.append("baile_espaco")
	_says.append({"imitar": "baile_regra_imitar", "estatua": "baile_regra_estatua", "calma": "baile_calminho"}[_kind])
	_wait = 0.5
	st = St.INTRO
	_fade.color.a = 1.0


func _plan_song() -> void:
	_plan = []
	_cur = -1
	_announced = -1
	_stops = []
	_stop_i = 0
	_frz = 0.0
	if _kind == "imitar":
		# 8 de ginga, 6 passos de 16, ginga rapida, passos de 8 e o foguete no fim
		var bag := _bag(11)
		var b := 8.0
		for i in 6:
			_plan.append([b, bag[i]])
			b += 16.0
		_plan.append([b, "ginga"])
		b += 8.0
		for i in 9:
			_plan.append([b, bag[(6 + i) % bag.size()]])
			b += 8.0
		_plan.append([b, "foguete"])
		_plan.append([b + 8.0, "festa"])
	elif _kind == "estatua":
		var bag := _bag(11)
		for i in 23:
			_plan.append([float(i) * 8.0, bag[i % bag.size()]])
		var b := 0.0
		while true:
			b += [16.0, 20.0, 24.0][randi() % 3]
			if b > 172.0:
				break
			_stops.append(b)
		_visits = range(Palco.VISITAS)
		_visits.shuffle()
	else:
		_plan = [[0.0, "respira"], [16.0, "estica"], [32.0, "arvore"], [48.0, "abraco"], [60.0, "olhinhos"]]


## Passos sorteados sem repetir; os de pular nao ficam colados.
func _bag(n: int) -> Array:
	var a: Array = Passos.AGITADOS.duplicate()
	a.shuffle()
	if a[0] in ["pula", "robo"]:       # comeca com um passo facil
		a.erase("maos")
		a.push_front("maos")
	for i in range(1, a.size()):
		if (a[i] == "pula" and a[i - 1] == "agacha") or (a[i] == "agacha" and a[i - 1] == "pula"):
			var x = a[i]
			a.remove_at(i)
			a.insert((i + 4) % a.size(), x)
			break
	return a.slice(0, n)


func _set_step(id: String, b: float) -> void:
	_step = id
	_step_b = b
	for h in _heroes:
		h.blend(0.55 if _kind == "calma" else 0.16)


func beat() -> float:
	var m: Dictionary = MUSICA[_kind]
	return (_t - float(m["t0"])) * float(m["bpm"]) / 60.0


func update(delta: float) -> void:
	_clock += delta
	_back_cd -= delta
	match st:
		St.WHO:
			_who.update(delta)
			return
		St.MODE:
			_mode.update(delta)
			return
		St.OFF:
			return
	_cheer = maxf(0.0, _cheer - delta)
	if Input.is_action_just_pressed("ok") or Input.is_action_just_pressed("jump"):
		_on_ok()
		if st == St.MODE:
			return
	match st:
		St.INTRO:
			_fade.color.a = maxf(0.0, _fade.color.a - delta * 2.2)
			_wait -= delta
			if _wait <= 0.0:
				if _says.is_empty():
					_go()
				else:
					var v: String = _says.pop_front()
					Sound.say_now(v)
					_wait = _voice_len(v) + 0.25
			_animate(delta, _clock * 1.6, "ginga" if _kind != "calma" else "olhinhos")
		St.SONG:
			_update_song(delta)
		St.OUT:
			_fade.color.a = minf(1.0, _fade.color.a + delta * 1.6)
			_animate(delta, beat(), _step)
			if _fade.color.a >= 1.0:
				if _queue.is_empty():
					_open_prize()
				else:
					_next_song(false)
		St.PRIZE:
			_fade.color.a = maxf(0.0, _fade.color.a - delta * 2.2)
			_animate(delta, _clock * 2.0, "festa" if fmod(_clock, 8.0) < 4.0 else "maos")
			_prize.scale = Vector2.ONE * minf(1.0, _prize.scale.x + delta * 3.0)
			_prize.position = Vector2(640, 150) * (1.0 - _prize.scale.x)
			_wait -= delta
			if _wait <= 0.0:
				_wait = 2.2
				_palco.confetti()


func _voice_len(v: String) -> float:
	if not Sound.voice_on:
		return 1.4
	var a = load("res://voz/%s.wav" % v)
	return a.get_length() if a != null else 1.0


func _on_ok() -> void:
	match st:
		St.INTRO:
			_says.clear()
			_wait = 0.0
		St.SONG:
			if _cheer <= 0.0 and _frz <= 0.0:
				_cheer = 0.9
				if _kind != "calma":
					_palco.confetti()
					Sound.play("combo")
		St.PRIZE:
			if _cheer <= 0.0:
				_leave_show()


func _go() -> void:
	st = St.SONG
	_t = 0.0
	_mus.volume_db = float(MUSICA[_kind]["db"]) if Sound.music_on else -80.0
	_mus.stream_paused = false
	_mus.play()


## O relogio anda com o quadro e e puxado de leve para o som: movimento liso e sempre na batida.
func _tick(delta: float) -> void:
	_t += delta
	if auto or not _mus.playing:
		return
	var a := _mus.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var d := a - _t
	_t += d if absf(d) > 0.25 else d * 0.08


func _update_song(delta: float) -> void:
	if _frz > 0.0:
		_update_freeze(delta)
	else:
		_tick(delta)
		_palco.cold = maxf(0.0, _palco.cold - delta * 4.0)
	var b := beat()
	if _kind == "estatua" and _frz <= 0.0 and _stop_i < _stops.size() and b >= float(_stops[_stop_i]) - 0.02:
		_freeze()
	if _frz <= 0.0:
		_follow_plan(b)
	_bar.size.x = 18.0 + 274.0 * clampf(_t / _len, 0.0, 1.0)
	_bar_star.position.x = 28.0 + 274.0 * clampf(_t / _len, 0.0, 1.0)
	_animate(delta, b, _step if _frz <= 0.0 else _statue)
	var end := _len - 0.6 if _kind != "imitar" else 97.4
	if _t >= end and _frz <= 0.0:
		_end_song()


func _follow_plan(b: float) -> void:
	while _cur + 1 < _plan.size() and b >= float(_plan[_cur + 1][0]):
		_cur += 1
		_set_step(_plan[_cur][1], float(_plan[_cur][0]))
		if _kind != "estatua" and Passos.INFO.has(_step):
			_say_name(_step)
			if _kind == "imitar" and _cur > 0:
				Sound.play("combo")
	var nx := _cur + 1
	if _kind == "estatua":
		_demo_box.visible = false
		_name_box.visible = false
		return
	# anuncia o proximo passo duas batidas antes; a figura fica na tela desde a metade do passo
	var lead := 2.2 if _kind == "imitar" else 1.5
	if nx < _plan.size():
		var left := float(_plan[nx][0]) - b
		var id: String = _plan[nx][1]
		_demo_box.visible = _kind == "imitar" and left < 8.5 and Passos.INFO.has(id)
		for i in 4:
			_dots[i].modulate.a = 1.0 if left <= float(4 - i) else 0.25
		if left <= lead and _announced < nx:
			_announced = nx
			if Passos.INFO.has(id):
				Sound.say_now("baile_" + str(Passos.INFO[id][1]))
			elif id == "ginga":
				Sound.say_now("baile_rapido")
			elif id == "festa":
				Sound.say_now("baile_arrasaram")
				_palco.confetti()
		if _demo_box.visible:
			_demo.set_pose(Passos.pose(id, b - float(_plan[nx][0]) + 16.0), 0.016)
			_demo_box.scale = Vector2.ONE * (1.0 + 0.03 * maxf(0.0, cos(TAU * b)))
	else:
		_demo_box.visible = false
	if _kind == "calma" and _step == "respira":
		# a fala acompanha o folego: puxa o ar por 4 batidas e solta por 4
		var k := int(floorf(b / 4.0))
		if k != _frz_said and k >= 1 and k <= 3:
			_frz_said = k
			Sound.say_now("baile_respira" if k % 2 == 0 else "baile_solta")


func _say_name(id: String) -> void:
	_name.text = Passos.INFO[id][0]
	UiKit.fit(_name, _name.text, 42, 456)
	_name_box.visible = true
	_name_box.scale = Vector2.ONE * 1.25
	_name_t = 2.8 if _kind == "imitar" else 5.0


func _freeze() -> void:
	_stop_i += 1
	_frz_len = 5.0
	_frz = _frz_len
	_frz_said = 0
	_mus.stream_paused = true
	Sound.play("screech")
	Sound.say_now("baile_estatua")
	_statue = Passos.ESTATUAS[randi() % Passos.ESTATUAS.size()]
	for h in _heroes:
		h.blend(0.10)
	_name.text = "Estátua!"
	_name_t = 0.0
	_name_box.visible = true
	_name_box.scale = Vector2.ONE * 1.35


func _update_freeze(delta: float) -> void:
	_frz -= delta
	_palco.cold = minf(1.0, _palco.cold + delta * 7.0)
	var past := _frz_len - _frz
	if _frz_said == 0 and past > 1.0:
		_frz_said = 1
		_palco.visit(_visits[_stop_i % _visits.size()], 3.7)
	elif _frz_said == 1 and past > 1.35:
		_frz_said = 2
		Sound.say_now("baile_" + ["olha_galinha", "nao_ri", "ninguem"][_stop_i % 3] if int(_visits[_stop_i % _visits.size()]) in [0, 1, 2, 3, 6] else ["baile_nao_ri", "baile_ninguem"][_stop_i % 2])
	elif _frz_said == 2 and past > 3.9:
		_frz_said = 3
		Sound.say_now("baile_dancando" if _stop_i < _stops.size() else "baile_estatua_linda")
	if _frz <= 0.0:
		_palco.end_visit()
		_mus.stream_paused = false
		if auto:
			_mus.stream_paused = false
		_name_box.visible = false
		_palco.confetti()
		for h in _heroes:
			h.blend(0.16)


func _animate(delta: float, b: float, id: String) -> void:
	var xs := _xs
	_demo.awake(_demo_box.visible)
	_palco.update(delta, b if _frz <= 0.0 else floorf(b), xs)
	if _name_t > 0.0:
		_name_t -= delta
		if _name_t <= 0.0:
			_name_box.visible = false       # deixa o palco aparecer
	_name_box.scale = _name_box.scale.lerp(Vector2.ONE, minf(1.0, delta * 9.0))
	for i in _heroes.size():
		var h: Dancarino = _heroes[i]
		var kind := id
		if _frz > 0.0 and i > 0:       # cada um vira uma estatua diferente
			kind = Passos.ESTATUAS[(Passos.ESTATUAS.find(id) + i * 3) % Passos.ESTATUAS.size()]
		var p := Passos.pose(kind, b - _step_b if st == St.SONG or st == St.OUT else b)
		if _frz > 0.0:                 # segurando o riso
			var k := smoothstep(1.6, 3.4, _frz_len - _frz)
			p[Passos.HX] += sin(_clock * 46.0 + float(i)) * 1.5 * k
			p[Passos.HEAD] += sin(_clock * 31.0 + float(i) * 2.0) * 1.2 * k
		h.set_pose(p, delta)
		h.set_glow((0.55 + 0.45 * pow(1.0 - fposmod(b, 1.0), 2.0)) * (1.0 - 0.7 * _palco.cold))
		if _kind == "estatua":
			var th: Dictionary = Palco.TEMAS["galinheiro"]
			h.tint(Color(th["e"]).lerp(Color(0.6, 0.85, 1.0), _palco.cold), Color(th["d"]).lerp(Color(0.6, 0.85, 1.0), _palco.cold), Color.WHITE, 0.55 * _palco.cold, 0.6 + 0.3 * _palco.cold)


func _end_song() -> void:
	st = St.OUT
	_demo_box.visible = false
	_name_box.visible = false
	var tw := create_tween()
	tw.tween_property(_mus, "volume_db", -50.0, 0.6)


# ================================================================== premio

func _clear_prize() -> void:
	for c in _prize.get_children():
		c.queue_free()


func _open_prize() -> void:
	st = St.PRIZE
	_kind = "imitar"
	_step_b = 0.0
	_mus.stop()
	_palco.show_theme("teatro")
	var th: Dictionary = Palco.TEMAS["teatro"]
	var ids := 0
	for h in _heroes:
		h.tint(th["e"], th["d"], Color.WHITE, 0.0, 0.6)
		h.blend(0.01)
		ids += 1
	var n := _count_dance()
	_clear_prize()
	_prize.scale = Vector2.ONE * 0.05
	_prize.add_child(UiKit.panel(Vector2(330, 12), Vector2(620, 188), Color(0.13, 0.08, 0.38, 0.94), GOLD, 7, 44))
	_prize.add_child(UiKit.label("Vocês arrasaram!" if ids > 1 else "Você arrasou!", 46, GOLD, Vector2(330, 22), Vector2(620, 62)))
	_prize.add_child(UiKit.icon("bailerei", Vector2(420, 138), 104))
	_prize.add_child(UiKit.icon("star", Vector2(540, 138), 92))
	_prize.add_child(UiKit.label("Baile %d!" % n, 48, Color.WHITE, Vector2(588, 100), Vector2(220, 80)))
	_prize.add_child(UiKit.icon("bailerei", Vector2(860, 138), 104))
	_prize.add_child(UiKit.hints([["ok", "Dançar de novo"], ["back", "Voltar"]], 664))
	_wait = 1.8
	_cheer = 2.5
	_palco.confetti()
	Sound.play("record")
	Sound.say_now("baile_premio")


## Quantos bailes ja foram dancados neste aparelho.
func _count_dance() -> int:
	var f := ConfigFile.new()
	f.load("user://baile.cfg")
	var n := int(f.get_value("baile", "total", 0)) + 1
	if not auto:
		f.set_value("baile", "total", n)
		f.save("user://baile.cfg")
	return n


# ================================================================== teste

func test(args: Array) -> void:
	for a in args:                       # --no=/caminho/x.gd : pendura um medidor
		if a.begins_with("--no="):
			var nd := Node.new()
			nd.set_script(load(a.substr(5)))
			add_child(nd)
	for a in args:
		if a.begins_with("--quem="):
			for i in pick.size():
				pick[i] = str(i) in a.substr(7)
	if "--modo" in args:
		_who.close()
		_open_mode()
	for a in args:
		if a.begins_with("--danca="):
			_who.close()
			var k: String = a.substr(8)
			seed(7)
			start(["imitar", "estatua", "calma"] if k == "tudo" else [k])
	for a in args:
		if a.begins_with("--bt="):
			_says.clear()
			_fade.color.a = 0.0
			_go()
			_t = float(a.substr(5))
			while _stop_i < _stops.size() and float(_stops[_stop_i]) < beat() - 0.1:
				_stop_i += 1
	if "--premio" in args:
		_queue.clear()
		_open_prize()
		_fade.color.a = 0.0
