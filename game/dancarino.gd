extends Node2D
## Heroi articulado do Baile Maluco. As pecas (personagens/danca/, tools/recortar_dancarinos.gd) sao montadas num
## quadro proprio (SubViewport) e aparecem tres vezes no palco: o heroi com luz de contorno, o reflexo no piso e a sombra.
## Bracos e pernas sao tiras que dobram no vertex shader; os pes ficam plantados e o joelho e calculado (IK).

const Passos = preload("res://data/passos.gd")

# encaixe de cada peca (saida de recortar_dancarinos.gd) e juntas, em pixels do desenho original
const GEO := {
	"a": {"cabeca": Vector2(88, 17), "olhos": Vector2(144, 73.5), "tronco": Vector2(110, 124), "ombro_e": Vector2(110, 124), "ombro_d": Vector2(175, 123), "cabelo": Vector2(58, 4),
		"cap": [17.0, 21.0], "sh": [Vector2(119, 147), Vector2(195, 146)], "neck": Vector2(163, 138), "hair": Vector2(147, 96), "size": 0.96},
	"g": {"cabeca": Vector2(94, 12), "olhos": Vector2(145, 76.5), "tronco": Vector2(108, 123), "ombro_e": Vector2(109, 125), "ombro_d": Vector2(177, 121),
		"cap": [18.0, 22.0], "sh": [Vector2(120, 148), Vector2(195, 146)], "neck": Vector2(166, 142), "size": 0.96},
	"b": {"cabeca": Vector2(113, 12), "olhos": Vector2(149.5, 63.5), "tronco": Vector2(98, 105), "ombro_e": Vector2(99, 105), "ombro_d": Vector2(182, 107),
		"cap": [21.0, 22.0], "sh": [Vector2(112, 131), Vector2(200, 131)], "neck": Vector2(166, 126), "size": 1.03},
	"t": {"cabeca": Vector2(88, 9), "olhos": Vector2(147.5, 63.5), "tronco": Vector2(110, 112), "ombro_e": Vector2(111, 113), "ombro_d": Vector2(175, 111), "cabelo": Vector2(58, 4),
		"cap": [16.0, 22.0], "sh": [Vector2(122, 135), Vector2(193, 133)], "neck": Vector2(166, 126), "hair": Vector2(150, 88), "size": 1.0},
}
const HIP := Vector2(153, 242)
const HIPX := 17.5                      # do centro ate cada quadril
const L1 := 66.0                        # coxa
const L2 := 62.0                        # canela
const ANKLE := 27.0                     # altura do tornozelo com o pe no chao
const STAND := 157.0                    # quadril ao chao, em pe
const BOX := Vector2(392, 474)          # quadro do heroi
const FEET := Vector2(196, 446)         # chao dentro do quadro

const LIMB := "shader_type canvas_item;
uniform float j1; uniform float j2; uniform float a1; uniform float a2; uniform float r = 13.0; uniform float lod = 0.0;
vec2 rot(vec2 p, vec2 c, float a) { p -= c; float s = sin(a), k = cos(a); return vec2(p.x * k - p.y * s, p.x * s + p.y * k) + c; }
void vertex() { float y = VERTEX.y; vec2 p = VERTEX;
	p = rot(p, vec2(0.0, j2), a2 * smoothstep(j2 - r * 0.8, j2 + r * 0.8, y));
	VERTEX = rot(p, vec2(0.0, j1), a1 * smoothstep(j1 - r, j1 + r, y)); }
void fragment() { COLOR = textureLod(TEXTURE, UV, lod); }"

const HERO := "shader_type canvas_item; render_mode blend_premul_alpha;
uniform vec3 luz_e : source_color = vec3(1.0, 0.3, 0.8); uniform vec3 luz_d : source_color = vec3(0.3, 0.8, 1.0); uniform float forca = 0.6;
uniform vec3 tom : source_color = vec3(1.0); uniform float frio = 0.0; uniform float some = 1.0;
void fragment() { vec4 c = texture(TEXTURE, UV); vec2 p = TEXTURE_PIXEL_SIZE;
	float e = c.a * (1.0 - texture(TEXTURE, UV + p * vec2(-2.6, -1.4)).a), d = c.a * (1.0 - texture(TEXTURE, UV + p * vec2(2.6, -1.4)).a);
	vec3 k = c.rgb * tom * mix(1.06, 0.90, UV.y);
	k = mix(k, vec3(dot(k, vec3(0.3, 0.55, 0.15))) * vec3(0.72, 0.92, 1.25), frio);
	k += (luz_e * e + luz_d * d) * forca;
	COLOR = vec4(k, c.a) * some; }"

const REFLEXO := "shader_type canvas_item; render_mode blend_premul_alpha;
uniform float k = 0.34;
void fragment() { float y = UV.y; vec2 u = UV + vec2(sin(y * 90.0) * 0.0016, 0.0); vec4 c = texture(TEXTURE, u);
	COLOR = c * k * smoothstep(0.35, 0.95, y); }"

static var _sh := {}

var who := 0
var pose: PackedFloat32Array = Passos.parado()
var _from: PackedFloat32Array = Passos.parado()
var _mix := 1.0
var _mix_t := 0.2
var s := 1.0                            # tamanho na tela
var light := 1.0
var _vp: SubViewport
var _rig: Node2D
var _spine: Node2D
var _hair: Sprite2D
var _head: Node2D
var _eyes: Sprite2D
var _arms: Array = []                   # [no, material] esquerda, direita
var _legs: Array = []
var _hero: Sprite2D
var _refl: Sprite2D
var _shadow: Sprite2D
var _glow: Sprite2D
var _g: Dictionary
var _hv := 0.0
var _ha := 0.0
var _lx := 0.0
var _blink := 2.0


static func shader(code: String) -> ShaderMaterial:
	if not _sh.has(code):
		var x := Shader.new()
		x.code = code
		_sh[code] = x
	var m := ShaderMaterial.new()
	m.shader = _sh[code]
	return m


static func blob(inner: Color, outer: Color, w: int = 128, h: int = 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	g.add_point(0.45, inner.lerp(outer, 0.42))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.98, 0.5)
	t.width = w
	t.height = h
	return t


func setup(player: int, prefix: String, size: float, color: Color) -> void:
	who = player
	_g = GEO.get(prefix, GEO["g"])
	s = size * float(_g["size"])
	_vp = SubViewport.new()
	_vp.size = Vector2i(BOX * s)
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_rig = Node2D.new()
	_rig.scale = Vector2.ONE * s
	_rig.position = FEET * s
	_vp.add_child(_rig)
	_build(prefix)
	# piso: poca de luz da cor de cada um, sombra de contato e reflexo
	_glow = Sprite2D.new()
	_glow.texture = blob(Color(color, 0.55), Color(color, 0.0))
	_glow.scale = Vector2(2.7, 1.5) * s
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	add_child(_glow)
	var tex := _vp.get_texture()
	_refl = Sprite2D.new()
	_refl.texture = tex
	_refl.flip_v = true
	_refl.material = shader(REFLEXO)
	add_child(_refl)
	_shadow = Sprite2D.new()
	_shadow.texture = blob(Color(0.02, 0.0, 0.08, 0.75), Color(0.02, 0.0, 0.08, 0.0))
	add_child(_shadow)
	_hero = Sprite2D.new()
	_hero.texture = tex
	_hero.material = shader(HERO)
	add_child(_hero)
	_apply(0.0)


func _tex(prefix: String, n: String) -> Texture2D:
	var p := "res://personagens/danca/%s_%s.png" % [prefix, n]
	return load(p) if ResourceLoader.exists(p) else null


func _piece(parent: Node2D, prefix: String, n: String, origin: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _tex(prefix, n)
	sp.centered = false
	sp.scale = Vector2(0.5, 0.5)
	sp.position = Vector2(_g[n]) - origin
	parent.add_child(sp)
	return sp


func _build(prefix: String) -> void:
	_legs = [_limb(_rig, prefix, "perna", 38.0, L1, L1 + L2, 15.0), _limb(_rig, prefix, "perna", 38.0, L1, L1 + L2, 15.0)]
	_spine = Node2D.new()
	_rig.add_child(_spine)
	if _g.has("cabelo"):
		_hair = Sprite2D.new()
		_hair.texture = _tex(prefix, "cabelo")
		_hair.centered = false
		_hair.offset = -Vector2(_g["cabelo"]) * 2.0
		_hair.scale = Vector2(0.62, 0.86)
		_hair.position = Vector2(_g["hair"]) - HIP
		_spine.add_child(_hair)
		_spine.move_child(_hair, 0)
	_piece(_spine, prefix, "tronco", HIP)
	_arms = [_limb(_spine, prefix, "braco", 46.0, 38.0, 73.0, 11.0), _limb(_spine, prefix, "braco", 46.0, 38.0, 73.0, 11.0)]
	for i in 2:
		_arms[i][0].position = _g["sh"][i] - HIP
	_piece(_spine, prefix, "ombro_e", HIP)
	_piece(_spine, prefix, "ombro_d", HIP)
	_head = Node2D.new()
	_head.position = _g["neck"] - HIP
	_spine.add_child(_head)
	_piece(_head, prefix, "cabeca", _g["neck"])
	_eyes = _piece(_head, prefix, "olhos", _g["neck"])
	_eyes.visible = false


## Tira com 22 fileiras; ox = coluna da junta na figura.
func _limb(parent: Node2D, prefix: String, n: String, ox: float, j1: float, j2: float, r: float) -> Array:
	var tex := _tex(prefix, n)
	var cap: float = _g["cap"][0 if n == "braco" else 1]
	var w: float = tex.get_width() / 2.0
	var h: float = tex.get_height() / 2.0
	var v := PackedVector2Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	const ROWS := 26
	for i in ROWS + 1:
		for k in 3:
			u.append(Vector2(k / 2.0, i / float(ROWS)))
			v.append(Vector2(w * k / 2.0 - ox, h * i / float(ROWS) - cap))
			if i < ROWS and k < 2:
				var a := i * 3 + k
				ix.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var mi := MeshInstance2D.new()
	mi.mesh = me
	mi.texture = tex
	var m := shader(LIMB)
	m.set_shader_parameter("j1", j1)
	m.set_shader_parameter("j2", j2)
	m.set_shader_parameter("r", r)
	# detalhe fixo: na dobra a textura encolhe e o nivel automatico deixava pontinhos claros soltos
	m.set_shader_parameter("lod", maxf(0.0, log(2.0 / s) / log(2.0)))
	mi.material = m
	parent.add_child(mi)
	return [mi, m]


## Troca de passo sem tranco: mistura a pose atual com a nova em 'secs'.
func blend(secs: float = 0.22) -> void:
	_from = pose.duplicate()
	_mix = 0.0
	_mix_t = maxf(secs, 0.01)


func set_pose(target: PackedFloat32Array, delta: float) -> void:
	if _mix < 1.0:
		_mix = minf(1.0, _mix + delta / _mix_t)
		var k := _mix * _mix * (3.0 - 2.0 * _mix)
		for i in target.size():
			pose[i] = lerpf(_from[i], target[i], k)
	else:
		pose = target
	_apply(delta)


func tint(e: Color, d: Color, tone: Color, cold: float, k: float) -> void:
	var m: ShaderMaterial = _hero.material
	m.set_shader_parameter("luz_e", e)
	m.set_shader_parameter("luz_d", d)
	m.set_shader_parameter("tom", tone)
	m.set_shader_parameter("frio", cold)
	m.set_shader_parameter("forca", k)


## So a figura (cartao do proximo passo): sem luz no chao, sombra ou reflexo.
func solo() -> void:
	_glow.visible = false
	_refl.visible = false
	_shadow.visible = false


## Escondido nao gasta: o quadro so e redesenhado quando aparece.
func awake(on: bool) -> void:
	var m := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if _vp.render_target_update_mode != m:
		_vp.render_target_update_mode = m


func set_glow(v: float) -> void:
	_glow.modulate.a = v


func _apply(delta: float) -> void:
	var p := pose
	var P := Passos
	var hip := Vector2(p[P.HX], -STAND + p[P.HY])
	_spine.position = hip
	_spine.rotation = deg_to_rad(p[P.LEAN])
	var q := 1.0 + p[P.SQ]
	_rig.scale = Vector2(s * (2.0 - q) * _face(p[P.FACE]), s * q)
	_head.rotation = deg_to_rad(p[P.HEAD])
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var o := i * 3
		var arm: Array = _arms[i]
		arm[0].scale.x = side
		arm[0].rotation = -deg_to_rad(p[P.AL + o]) * side
		arm[1].set_shader_parameter("a1", -deg_to_rad(p[P.AL + o + 1]))
		arm[1].set_shader_parameter("a2", -deg_to_rad(p[P.AL + o + 2]))
		arm[0].z_index = 1 if p[P.FRONT] > 0.5 else 0
		# perna: o alvo e o tornozelo; tudo no espaco espelhado (x para fora)
		var fx: float = p[P.FL + i * 2]
		var fy: float = p[P.FL + i * 2 + 1]
		var h := hip + Vector2(side * HIPX, 2.0).rotated(deg_to_rad(p[P.LEAN]) * 0.35)
		var t := Vector2((fx - h.x) * side, -ANKLE - fy - h.y)
		var d := clampf(t.length(), 26.0, L1 + L2 - 0.4)
		var th := atan2(-t.x, t.y) - acos(clampf((L1 * L1 + d * d - L2 * L2) / (2.0 * L1 * d), -1.0, 1.0))
		var kn := PI - acos(clampf((L1 * L1 + L2 * L2 - d * d) / (2.0 * L1 * L2), -1.0, 1.0))
		var leg: Array = _legs[i]
		leg[0].position = h
		leg[0].scale.x = side
		leg[0].rotation = th * side
		leg[1].set_shader_parameter("a1", kn)
		leg[1].set_shader_parameter("a2", wrapf(deg_to_rad(lerpf(-34.0, -4.0, clampf((fy + p[P.JUMP]) / 40.0, 0.0, 1.0))) - th - kn, -PI, PI))
	# cabelo com peso: atrasa em relacao ao corpo
	if _hair != null and delta > 0.0:
		var x := hip.x + p[P.LEAN] * 2.2 + p[P.HEAD] * 1.2 + p[P.JUMP] * 0.05
		var dt := minf(delta, 0.034)
		_hv += ((x - _lx) * 0.9 - _ha * 95.0 - _hv * 9.0) * dt * (1.0 if delta < 0.1 else 0.0) + (x - _lx) * -0.055
		_lx = x
		_ha = clampf(_ha + _hv * dt, -0.5, 0.5)
		_hair.rotation = _ha + _head.rotation * 0.5
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.8, 4.5)
	_eyes.visible = p[P.EYES] > 0.5 or _blink < 0.0
	# no palco
	var up := p[P.JUMP] * s
	var dy := (BOX.y / 2.0 - FEET.y) * s
	_hero.position = Vector2(0.0, dy - up)
	_refl.position = Vector2(0.0, -dy + up - 6.0 * s)
	var k := clampf(1.0 - p[P.JUMP] / 260.0, 0.3, 1.0)
	_shadow.position = Vector2(p[P.HX] * 0.5 * s, -5.0 * s)
	_shadow.scale = Vector2(1.55, 0.62) * s * k
	_shadow.modulate.a = k


static func _face(v: float) -> float:
	return v if absf(v) > 0.1 else (0.1 if v >= 0.0 else -0.1)
