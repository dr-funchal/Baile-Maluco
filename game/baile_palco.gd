extends Node2D
## Palco do Baile Maluco: fundo 3D pronto (tools/cenarios3d/baile.js) e, por cima, o que se mexe com a musica:
## piso de luz em perspectiva, fachos, globo, caixas de som, banda, visitas malucas e confete.

const Dancarino = preload("res://game/dancarino.gd")
const W := 1280.0
const H := 720.0

# mesma camera do fundo: altura 2.6, distancia 9, olhando para y = 1.3
const PISO := "shader_type canvas_item; render_mode blend_add;
uniform float batida = 0.0; uniform float brilho = 1.0; uniform vec3 cor_a : source_color = vec3(1.0, 0.25, 0.75); uniform vec3 cor_b : source_color = vec3(0.2, 0.7, 1.0); uniform vec3 cor_c : source_color = vec3(1.0, 0.8, 0.2);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.7, 78.2))) * 4375.5); }
void fragment() {
	vec2 s = vec2(UV.x * 1280.0 - 640.0, UV.y * 236.0 + 124.0) / 1141.7;
	vec3 d = vec3(s.x, -s.y * 0.98973 - 0.14294, -0.98973 + s.y * 0.14294);
	vec2 q = vec2(0.0, 9.0) + d.xz * (-2.6 / d.y);
	vec2 c = floor(q), f = abs(fract(q) - 0.5);
	float n = floor(batida), k = fract(batida), a = h(c + n * 3.7), lig = step(0.52, a) * (1.0 - k) + step(0.52, h(c + n * 3.7 - 3.7)) * 0.25 * (1.0 - k);
	float m = smoothstep(0.49, 0.43, max(f.x, f.y)), g = smoothstep(0.55, 0.0, length(f));
	vec3 cor = mix(mix(cor_a, cor_b, step(0.35, h(c.yx + 1.3))), cor_c, step(0.74, h(c.yx + 1.3)));
	float v = smoothstep(5.2, 1.5, length(q - vec2(0.0, 2.2)));
	COLOR = vec4(cor * (0.06 + lig * (0.35 + 0.65 * g)) * m * v * brilho, 1.0); }"

const GLOBO := "shader_type canvas_item;
uniform float giro = 0.0; uniform float k = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.7, 78.2))) * 4375.5); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = dot(p, p); if (r > 1.0) discard;
	float z = sqrt(1.0 - r), la = asin(p.y), lo = atan(p.x, z) + giro;
	float li = floor(la * 7.0), n = max(4.0, floor(cos((li + 0.5) / 7.0) * 26.0));
	vec2 id = vec2(floor(lo / 6.2832 * n), li); vec2 f = abs(vec2(fract(lo / 6.2832 * n), fract(la * 7.0)) - 0.5);
	float v = h(id), t = step(max(f.x, f.y), 0.44);
	float lum = 0.22 + 0.5 * z * v + 0.9 * pow(max(0.0, sin(v * 40.0 + giro * 5.0)), 14.0) + 0.35 * max(0.0, dot(vec3(p, z), vec3(-0.5, -0.6, 0.6)));
	vec3 cor = mix(vec3(0.75, 0.8, 1.0), 0.5 + 0.5 * cos(6.28 * (v + vec3(0.0, 0.33, 0.67))), 0.38);
	COLOR = vec4(cor * lum * mix(0.35, 1.0, t) * k, smoothstep(1.0, 0.96, r)); }"

const TEMAS := {
	"teatro": {"globo": Vector2(640, 240), "globo_d": 142.0, "banda": [[0, 395, 412], [1, 885, 412], [2, 640, 420]], "caixas": true,
		"cores": [Color(1.0, 0.25, 0.75), Color(0.2, 0.7, 1.0), Color(1.0, 0.8, 0.2)], "e": Color(1.0, 0.32, 0.8), "d": Color(0.3, 0.8, 1.0)},
	"galinheiro": {"globo": Vector2(640, 174), "globo_d": 92.0, "banda": [[0, 440, 412], [1, 842, 412]], "caixas": false,
		"cores": [Color(1.0, 0.45, 0.15), Color(1.0, 0.85, 0.25), Color(0.5, 1.0, 0.45)], "e": Color(1.0, 0.5, 0.2), "d": Color(1.0, 0.85, 0.35)},
	"noite": {"globo": Vector2.ZERO, "globo_d": 0.0, "banda": [], "caixas": false,
		"cores": [Color(0.3, 0.4, 1.0), Color(0.5, 0.35, 1.0), Color(0.3, 0.7, 1.0)], "e": Color(1.0, 0.66, 0.36), "d": Color(0.62, 0.74, 1.0)},
}

# guitarra e bateria ficam nos vaos entre os dancarinos
const VAOS := {"teatro": [[395, 885], [290, 990], [462, 818], [344, 936]], "galinheiro": [[440, 842], [524, 756], [470, 810], [372, 908]]}

var tema := ""
var cold := 0.0                 # 0 = festa, 1 = estatua
var _bg: Sprite2D
var _piso: ColorRect
var _globo: ColorRect
var _fio: Line2D
var _pontos: Array = []         # reflexos do globo passeando
var _fachos: Array = []
var _spots: Array = []          # canhao de luz branca em cada heroi (estatua)
var _banda: Array = []
var _caixas: Array = []
var _estrelas: CPUParticles2D
var _confete: Array = []
var _conf_i := 0
var _visita: Sprite2D
var _visita_sombra: Sprite2D
var _vk := -1
var _vt := 0.0
var _vlen := 4.6
var _front: Node2D
var _tex := {}
var _t := 0.0
var _add: CanvasItemMaterial


func setup() -> void:
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_bg = Sprite2D.new()
	_bg.centered = false
	add_child(_bg)
	for q in [Vector2(107, 407), Vector2(1173, 407), Vector2(97, 271), Vector2(1187, 271)]:
		var r := Sprite2D.new()
		r.texture = Dancarino.blob(Color(1.0, 0.4, 0.8, 0.55) if q.x < 640.0 else Color(0.3, 0.8, 1.0, 0.55), Color(0, 0, 0, 0), 128, 128)
		r.position = q
		r.material = _add
		add_child(r)
		_caixas.append(r)
	_piso = ColorRect.new()
	_piso.position = Vector2(0, H - 236.0)
	_piso.size = Vector2(W, 236)
	_piso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_piso.material = Dancarino.shader(PISO)
	add_child(_piso)
	for i in 12:
		var d := Sprite2D.new()
		d.texture = Dancarino.blob(Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0), 32, 32)
		d.material = _add
		add_child(d)
		_pontos.append(d)
	for i in 4:
		_fachos.append(_cone(i, 120.0, 620.0, 0.17))
	_fio = Line2D.new()
	_fio.width = 3.0
	_fio.default_color = Color(0.85, 0.88, 1.0, 0.8)
	add_child(_fio)
	_globo = ColorRect.new()
	_globo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_globo.material = Dancarino.shader(GLOBO)
	add_child(_globo)
	for i in 3:
		var b := Sprite2D.new()
		b.visible = false
		add_child(b)
		_banda.append(b)
	for i in 4:
		var c := _cone(i, 150.0, 660.0, 0.34)
		c.visible = false
		_spots.append(c)
	# o que passa na frente dos herois
	_front = Node2D.new()
	_front.z_index = 2
	add_child(_front)
	_visita_sombra = Sprite2D.new()
	_visita_sombra.texture = Dancarino.blob(Color(0, 0, 0.05, 0.6), Color(0, 0, 0.05, 0.0))
	_visita_sombra.visible = false
	_front.add_child(_visita_sombra)
	_visita = Sprite2D.new()
	_visita.visible = false
	_front.add_child(_visita)
	for i in 2:
		var p := _particles(42, 2.4)
		p.one_shot = true
		p.explosiveness = 0.92
		p.position = Vector2(80 if i == 0 else 1200, 560)
		p.direction = Vector2(0.45 if i == 0 else -0.45, -1)
		p.spread = 24.0
		p.initial_velocity_min = 560.0
		p.initial_velocity_max = 980.0
		p.gravity = Vector2(0, 720)
		p.damping_min = 60.0
		p.damping_max = 160.0
		_confete.append(p)
	_estrelas = _particles(16, 7.0)
	_estrelas.texture = load("res://icones/star.png")
	_estrelas.scale_amount_min = 0.05
	_estrelas.scale_amount_max = 0.13
	_estrelas.color_initial_ramp = null
	_estrelas.preprocess = 7.0
	_estrelas.position = Vector2(640, -30)
	_estrelas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_estrelas.emission_rect_extents = Vector2(620, 10)
	_estrelas.direction = Vector2(0.2, 1)
	_estrelas.initial_velocity_min = 60.0
	_estrelas.initial_velocity_max = 110.0
	_estrelas.gravity = Vector2.ZERO


func _cone(i: int, top: float, bottom: float, alpha: float) -> Polygon2D:
	var p := Polygon2D.new()
	p.material = _add
	p.polygon = PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(top * 0.75, bottom), Vector2(-top * 0.75, bottom)])
	p.vertex_colors = PackedColorArray([Color(1, 1, 1, alpha), Color(1, 1, 1, alpha), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)])
	p.position = Vector2(80.0 + float(i) * 373.0, 20)
	add_child(p)
	return p


func _particles(n: int, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = n
	p.lifetime = life
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.scale_amount_min = 7.0
	p.scale_amount_max = 14.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray([Color(1, 0.3, 0.6), Color(1, 0.85, 0.2), Color(0.3, 0.8, 1), Color(0.5, 0.95, 0.4), Color(0.75, 0.5, 1)])
	p.color_initial_ramp = g
	var f := Gradient.new()
	f.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	f.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = f
	_front.add_child(p)
	return p


func _pic(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://cenarios/%s.png" % n)
	return _tex[n]


func show_theme(t: String) -> void:
	tema = t
	cold = 0.0
	var d: Dictionary = TEMAS[t]
	_bg.texture = _pic("baile_" + t)
	for i in 3:
		_banda[i].visible = i < d["banda"].size()
		if _banda[i].visible:
			_banda[i].texture = _pic("cacto_%d" % int(d["banda"][i][0]))
	for c in _caixas:
		c.visible = d["caixas"]
	for k in 3:
		_piso.material.set_shader_parameter(["cor_a", "cor_b", "cor_c"][k], d["cores"][k])
	var dg: float = d["globo_d"]
	_globo.visible = dg > 0.0
	_globo.size = Vector2.ONE * dg
	_globo.position = Vector2(d["globo"]) - Vector2.ONE * dg / 2.0
	_fio.visible = t == "galinheiro"
	_fio.points = PackedVector2Array([Vector2(640, 0), Vector2(640, 130)])
	_estrelas.emitting = t == "noite"
	_estrelas.visible = t == "noite"
	end_visit()


func release() -> void:
	_estrelas.emitting = false
	_bg.texture = null
	_tex.clear()


func confetti() -> void:
	for p in _confete:
		p.restart()


## b = batida da musica (continua); quiet = passo calmo; spots = onde ficam os herois.
func update(delta: float, b: float, xs: Array) -> void:
	_t += delta
	var d: Dictionary = TEMAS[tema]
	var calm := tema == "noite"
	var fr := b - floorf(b)
	var hit := pow(1.0 - fr, 2.0) * (1.0 - cold)
	_bg.modulate = Color(1, 1, 1).lerp(Color(0.40, 0.52, 0.86), cold) * (1.0 + 0.07 * hit * (0.0 if calm else 1.0))
	_bg.modulate.a = 1.0
	_piso.material.set_shader_parameter("batida", b * (0.5 if calm else 1.0))
	_piso.material.set_shader_parameter("brilho", (0.30 if calm else 0.85) * (1.0 - cold))
	_globo.material.set_shader_parameter("giro", _t * 0.7 * (1.0 - cold))
	_globo.material.set_shader_parameter("k", 1.0 - 0.45 * cold)
	for i in _pontos.size():
		var p: Sprite2D = _pontos[i]
		p.visible = not calm and cold < 0.9
		if p.visible:
			var a := _t * 0.5 + float(i) * TAU / 12.0
			var ring := 0.55 + 0.45 * float(i % 3) / 2.0
			p.position = Vector2(640.0 + cos(a) * 640.0 * ring, (560.0 if i % 2 == 0 else 250.0) + sin(a) * 110.0 * ring)
			p.scale = Vector2(1.5, 0.75 if i % 2 == 0 else 1.5)
			p.modulate = Color(d["cores"][i % 3], 0.75 * (1.0 - cold))
	for i in _fachos.size():
		var f: Polygon2D = _fachos[i]
		f.visible = not calm and cold < 0.95
		f.rotation = sin(_t * 0.9 + float(i) * 1.7) * 0.42 + (0.25 if i < 2 else -0.25) * (1.0 if i % 3 == 0 else 0.3)
		f.color = Color(d["cores"][(i + int(floorf(b / 4.0))) % 3], (0.7 + 0.5 * hit) * (1.0 - cold))
	for i in _spots.size():
		var sp: Polygon2D = _spots[i]
		sp.visible = cold > 0.02 and i < xs.size()
		if sp.visible:
			sp.position = Vector2(float(xs[i]) * 0.86 + 640.0 * 0.14, -20)
			sp.rotation = -atan2(float(xs[i]) - sp.position.x, 660.0)
			sp.color = Color(0.8, 0.92, 1.0, cold)
	for i in d["banda"].size():
		var s: Sprite2D = _banda[i]
		var up := pow(absf(sin(PI * (b + float(i) * 0.5))), 0.8) * (1.0 - cold)
		var sq := 0.06 * (1.0 - up) * (1.0 - cold)
		s.scale = Vector2(1.0 + sq, 1.0 - sq) * 0.98
		s.rotation = sin(PI * b * 0.5 + float(i) * 2.0) * 0.10 * (1.0 - cold)
		s.position = Vector2(VAOS[tema][clampi(xs.size() - 1, 0, 3)][i] if i < 2 else d["banda"][i][1], float(d["banda"][i][2]) - 74.0 * s.scale.y - up * 13.0)
		s.modulate = _bg.modulate
	for i in _caixas.size():
		var c: Sprite2D = _caixas[i]
		c.scale = Vector2.ONE * (1.05 if i < 2 else 0.68) * (0.8 + 0.42 * hit)
		c.modulate.a = 0.25 + 0.75 * hit
	_update_visit(delta)


# ---------------------------------------------------------------- visitas malucas da estatua

const VISITAS := 7

func visit(k: int, secs: float) -> void:
	_vk = k
	_vt = 0.0
	_vlen = secs
	_visita.visible = true
	_visita.flip_h = false
	_visita.rotation = 0.0
	Sound.play(["zip", "whistle", "blip", "power", "tweet", "phase", "combo"][k])


func end_visit() -> void:
	_vk = -1
	_visita.visible = false
	_visita_sombra.visible = false


func _update_visit(delta: float) -> void:
	if _vk < 0:
		return
	_vt += delta
	var k := clampf(_vt / _vlen, 0.0, 1.0)
	var v := _visita
	var sh := Vector2.ZERO
	match _vk:
		0:      # corre de um lado para o outro e volta tropecando
			var back := k > 0.5
			var q := k * 2.0 if not back else 2.0 - k * 2.0
			v.texture = _pic("aula_arranca")
			v.flip_h = back
			v.scale = Vector2.ONE * 1.25
			var hop := absf(sin(_vt * 13.0))
			v.position = Vector2(1430.0 - 1580.0 * q, 590.0 - hop * 34.0)
			v.rotation = sin(_vt * 13.0) * 0.12
			sh = Vector2(v.position.x, 690)
		1:      # desce de guarda-chuva bem na frente do nariz de todo mundo
			v.texture = _pic("aula_planar")
			v.scale = Vector2.ONE * 1.5
			v.position = Vector2(640.0 + sin(_vt * 1.9) * 420.0, lerpf(-160.0, 430.0, smoothstep(0.0, 0.55, k)) - 640.0 * smoothstep(0.82, 1.0, k))
			v.rotation = sin(_vt * 1.9 + 1.2) * 0.28
		2:      # cade a galinha? achou!
			v.texture = _pic("aula_pisao")
			v.scale = Vector2.ONE * 1.9
			var n := int(k * 3.0)
			var u := sin(PI * clampf(fposmod(k * 3.0, 1.0) * 1.15, 0.0, 1.0))
			v.position = Vector2([300.0, 980.0, 640.0][mini(n, 2)], 930.0 - 400.0 * u)
			v.rotation = sin(_vt * 24.0) * 0.07 * u
		3:      # banheira voadora dando cambalhota
			v.texture = _pic("galinha_%d" % (int(_vt * 7.0) % 2))
			v.scale = Vector2.ONE * 1.35
			v.position = Vector2(lerpf(-220.0, 1500.0, k), 300.0 + sin(k * TAU * 1.5) * 130.0)
			v.rotation = TAU * smoothstep(0.36, 0.64, k)
		4:      # vaca passeando no ar, girando devagar
			v.texture = _pic("vaca_%d" % (int(_vt * 5.0) % 2))
			v.scale = Vector2.ONE * 1.35
			v.position = Vector2(lerpf(1500.0, -220.0, k), 330.0 + sin(k * TAU * 2.0) * 60.0)
			v.rotation = -k * TAU
		5:      # porco no disco voador olhando cada um
			v.texture = _pic("disco_%d" % (int(_vt * 6.0) % 2))
			v.scale = Vector2.ONE * 1.4
			v.position = Vector2(640.0 - cos(k * TAU) * 460.0 * sin(PI * k), 150.0 + sin(_vt * 7.0) * 12.0 - 330.0 * pow(absf(k * 2.0 - 1.0), 6.0))
			v.rotation = sin(_vt * 3.0) * 0.14
		6:      # galinha dancarina dando show
			v.texture = _pic("aula_duplo")
			var side := cos(_vt * 6.5)
			v.scale = Vector2(1.45 * (side if absf(side) > 0.12 else 0.12), 1.45)
			v.position = Vector2(640.0 + sin(_vt * 1.7) * 300.0, 575.0 - absf(sin(_vt * 6.5)) * 70.0 + 420.0 * (1.0 - smoothstep(0.0, 0.1, k)) + 420.0 * smoothstep(0.92, 1.0, k))
			sh = Vector2(v.position.x, 700)
	_visita_sombra.visible = sh != Vector2.ZERO
	_visita_sombra.position = sh
	_visita_sombra.scale = Vector2(1.7, 0.6)
	if k >= 1.0:
		end_visit()
