extends RefCounted
## Passos do Baile Maluco. Cada passo e uma funcao da batida (b = batidas desde que o passo comecou) que devolve a pose.
## Angulos em graus: braco 0 = caido, 90 = aberto, 180 = para cima; cotovelo positivo continua subindo, negativo volta para o corpo.

enum { HX, HY, LEAN, HEAD, AL, EL, WL, AR, ER, WR, FL, FLY, FR, FRY, JUMP, SQ, EYES, FRONT, FACE, SIZE }

# id: [nome na tela, fala]
const INFO := {
	"maos": ["Mãos pra cima!", "maos"], "palmas": ["Bate palma!", "palmas"], "agacha": ["Agacha e levanta!", "agacha"], "pula": ["Pula, pula!", "pula"],
	"gira": ["Gira, gira!", "gira"], "galinha": ["Dança da galinha!", "galinha"], "macaco": ["Vira macaco!", "macaco"], "aviao": ["Vira avião!", "aviao"],
	"robo": ["Vira robô!", "robo"], "marcha": ["Marcha, marcha!", "marcha"], "remexe": ["Remexe, remexe!", "remexe"], "foguete": ["Prepara o foguete!", "foguete"],
	"respira": ["Respira fundo", "respira"], "estica": ["Pega uma estrela", "estica"], "arvore": ["Balança como árvore", "arvore"], "abraco": ["Abraço apertado", "abraco"], "olhinhos": ["Feche os olhinhos", "olhinhos"],
}
const AGITADOS := ["maos", "palmas", "agacha", "pula", "gira", "galinha", "macaco", "aviao", "robo", "marcha", "remexe"]
const ESTATUAS := ["flamingo", "forte", "estrela", "disco", "aviao_e", "robo_e", "galinha_e", "surpresa"]


static func parado() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(SIZE)
	p[AL] = 16.0
	p[AR] = 16.0
	p[EL] = 10.0
	p[ER] = 10.0
	p[FL] = -25.0
	p[FR] = 25.0
	p[FACE] = 1.0
	p[HY] = 3.0
	return p


static func _arms(p: PackedFloat32Array, a: float, e: float, w: float = 0.0) -> void:
	p[AL] = a
	p[AR] = a
	p[EL] = e
	p[ER] = e
	p[WL] = w
	p[WR] = w


static func _hit(b: float) -> float:            # 1 na batida, 0 entre elas
	return 0.5 + 0.5 * cos(TAU * b)


static func _sw(b: float, per: float) -> float: # vai e vem macio, com as pontas um pouco seguras
	var v := cos(TAU * b / per)
	return signf(v) * pow(absf(v), 0.65)


static func _snap(b: float, k: float = 0.22) -> float:   # degrau por batida com chegada rapida (robo)
	return floorf(b) + smoothstep(0.0, k, b - floorf(b))


static func pose(id: String, b: float) -> PackedFloat32Array:
	var p := parado()
	var h := _hit(b)
	var w := _sw(b, 2.0)
	match id:
		"ginga":
			p[HX] = w * 13.0
			p[HY] = 4.0 + 9.0 * h
			p[LEAN] = w * 4.0
			p[HEAD] = -w * 6.0
			p[AL] = 42.0 + w * 14.0
			p[AR] = 42.0 - w * 14.0
			p[EL] = 70.0
			p[ER] = 70.0
			p[FLY] = maxf(0.0, w) * 10.0
			p[FRY] = maxf(0.0, -w) * 10.0
		"maos":
			var u := smoothstep(0.15, 0.85, 0.5 + 0.5 * cos(PI * b))
			_arms(p, lerpf(92.0, 158.0, u), lerpf(84.0, 8.0, u), lerpf(0.0, 12.0 * sin(TAU * b * 2.0), u))
			p[HY] = lerpf(20.0, -2.0, u)
			p[SQ] = lerpf(-0.03, 0.035, u)
			p[HX] = _sw(b, 4.0) * 8.0
			p[HEAD] = _sw(b, 4.0) * 7.0
		"palmas":
			var c := pow(h, 0.8)
			_arms(p, lerpf(78.0, 36.0, c), lerpf(-38.0, -98.0, c), lerpf(10.0, -8.0, c))
			p[FRONT] = 1.0
			p[HX] = _sw(b, 4.0) * 14.0
			p[LEAN] = _sw(b, 4.0) * 6.0
			p[HEAD] = -_sw(b, 4.0) * 8.0
			p[HY] = 4.0 + 10.0 * c
			p[SQ] = 0.02 - 0.04 * c
		"agacha":
			var d := smoothstep(0.1, 0.9, 0.5 - 0.5 * cos(PI * b * 0.5))
			p[HY] = d * 66.0
			_arms(p, lerpf(160.0, 62.0, d), lerpf(8.0, 74.0, d))
			p[FL] = -34.0
			p[FR] = 34.0
			p[SQ] = lerpf(0.03, -0.04, d)
			p[HEAD] = sin(PI * b * 0.5) * 5.0
		"pula":
			var f := fposmod(b, 1.0)
			var air := sin(PI * clampf((f - 0.16) / 0.72, 0.0, 1.0))
			var low := 1.0 - smoothstep(0.0, 0.2, f) + smoothstep(0.86, 1.0, f)
			p[JUMP] = air * 62.0
			p[HY] = low * 30.0 - 2.0
			_arms(p, lerpf(48.0, 146.0, air), lerpf(30.0, 14.0, air))
			p[FL] = lerpf(-28.0, -42.0, air)
			p[FR] = -p[FL]
			p[FLY] = air * 14.0
			p[FRY] = air * 14.0
			p[SQ] = air * 0.05 - low * 0.06
		"gira":
			var g := fposmod(b, 4.0) / 4.0
			g = g * g * (3.0 - 2.0 * g)
			p[FACE] = cos(TAU * g)
			_arms(p, 96.0 + 10.0 * sin(PI * b), 6.0)
			p[HY] = 2.0 + 7.0 * h
			p[FL] = -17.0
			p[FR] = 17.0
			p[FLY] = maxf(0.0, w) * 16.0
			p[FRY] = maxf(0.0, -w) * 16.0
			p[HEAD] = sin(PI * b) * 5.0
		"galinha":
			var fl := 0.5 - 0.5 * cos(TAU * b)
			_arms(p, lerpf(38.0, 88.0, fl), -146.0, -20.0)
			p[HY] = 18.0 + 14.0 * h
			p[LEAN] = _sw(b, 4.0) * 9.0
			p[HEAD] = 12.0 * h - 5.0
			p[HX] = _sw(b, 4.0) * 16.0
			p[FL] = -30.0
			p[FR] = 30.0
			p[FLY] = maxf(0.0, _sw(b, 2.0)) * 14.0
			p[FRY] = maxf(0.0, -_sw(b, 2.0)) * 14.0
			p[FRONT] = 1.0
		"macaco":
			var m := smoothstep(-0.4, 0.4, _sw(b, 4.0))
			var co := sin(TAU * b * 2.0) * 9.0
			p[AL] = lerpf(48.0, 136.0, m)
			p[EL] = lerpf(-128.0, 54.0, m) + co
			p[AR] = lerpf(136.0, 48.0, m)
			p[ER] = lerpf(54.0, -128.0, m) - co
			p[HY] = 32.0 + 12.0 * h
			p[HX] = lerpf(16.0, -16.0, m)
			p[LEAN] = lerpf(9.0, -9.0, m)
			p[HEAD] = lerpf(-10.0, 10.0, m)
			p[FL] = -36.0
			p[FR] = 36.0
			p[FRONT] = 1.0
		"aviao":
			var a := sin(TAU * b / 8.0)
			_arms(p, 92.0, 0.0)
			p[LEAN] = a * 20.0
			p[HX] = a * 18.0
			p[HEAD] = -a * 8.0
			p[HY] = 8.0 + 4.0 * h
			p[FLY] = maxf(0.0, a) * 34.0
			p[FL] = -25.0 - maxf(0.0, a) * 26.0
			p[FRY] = maxf(0.0, -a) * 34.0
			p[FR] = 25.0 + maxf(0.0, -a) * 26.0
		"robo":
			var n := _snap(b)
			var k := absf(fposmod(n, 2.0) - 1.0)            # 1 -> 0 -> 1 em degraus
			var z := sin(TAU * n / 4.0)
			p[AL] = 84.0
			p[AR] = 84.0
			p[EL] = lerpf(-88.0, 88.0, k)
			p[ER] = lerpf(88.0, -88.0, k)
			p[LEAN] = z * 7.0
			p[HEAD] = z * 13.0
			p[HY] = 4.0 + 10.0 * k
			p[HX] = z * 8.0
		"marcha":
			var l := maxf(0.0, sin(PI * (b + 0.5)))
			var r := maxf(0.0, -sin(PI * (b + 0.5)))
			p[FLY] = l * 58.0
			p[FRY] = r * 58.0
			p[FL] = -23.0 - l * 8.0
			p[FR] = 23.0 + r * 8.0
			p[AL] = lerpf(24.0, 62.0, r)
			p[EL] = lerpf(30.0, 92.0, r)
			p[AR] = lerpf(24.0, 62.0, l)
			p[ER] = lerpf(30.0, 92.0, l)
			p[HX] = (l - r) * 7.0
			p[LEAN] = (l - r) * 3.0
			p[HY] = 5.0 - 5.0 * h
		"remexe":
			p[HX] = w * 25.0
			p[LEAN] = -w * 10.0
			p[HEAD] = w * 11.0
			p[HY] = 17.0 + 6.0 * h
			p[AL] = 64.0 - w * 22.0
			p[AR] = 64.0 + w * 22.0
			p[EL] = 62.0 + w * 26.0
			p[ER] = 62.0 - w * 26.0
			p[FL] = -33.0
			p[FR] = 33.0
		"foguete":
			var f2 := fposmod(b, 8.0)
			var low2 := smoothstep(0.0, 1.0, f2) * (1.0 - smoothstep(4.6, 5.0, f2)) + smoothstep(6.8, 7.0, f2) * (1.0 - smoothstep(7.0, 7.9, f2)) * 0.7
			var air2 := sin(PI * clampf((f2 - 4.85) / 2.05, 0.0, 1.0))
			p[HY] = low2 * 64.0
			_arms(p, lerpf(20.0, 158.0, smoothstep(0.2, 1.4, f2)), lerpf(10.0, 26.0, low2))
			p[FL] = lerpf(-30.0, -13.0, air2)
			p[FR] = -p[FL]
			p[JUMP] = air2 * 118.0
			p[SQ] = air2 * 0.07 - low2 * 0.04
			if f2 > 1.0 and f2 < 4.7:
				p[HX] = sin(b * 40.0) * 1.8 * (f2 / 4.0)     # tremendo antes de decolar
		"festa":
			p = pose("pula", b)
			p[HEAD] = _sw(b, 4.0) * 8.0
		# ------------------------------------------------ calma (b = batidas lentas, 70 por minuto)
		"respira":
			var br := 0.5 - 0.5 * cos(TAU * b / 8.0)
			_arms(p, lerpf(18.0, 150.0, br), lerpf(8.0, 22.0, br))
			p[HY] = lerpf(10.0, -1.0, br)
			p[SQ] = lerpf(-0.02, 0.035, br)
			p[HEAD] = lerpf(5.0, -5.0, br)
			p[EYES] = 1.0 if br > 0.55 else 0.0
		"estica":
			var e1 := smoothstep(-0.35, 0.35, cos(TAU * b / 8.0))
			p[AR] = lerpf(26.0, 163.0, e1)
			p[AL] = lerpf(163.0, 26.0, e1)
			p[ER] = 6.0
			p[EL] = 6.0
			p[LEAN] = lerpf(7.0, -7.0, e1)
			p[HEAD] = lerpf(-11.0, 11.0, e1)
			p[HY] = -1.0
			p[SQ] = 0.045 * absf(cos(TAU * b / 8.0))
			p[HX] = lerpf(-9.0, 9.0, e1)
		"arvore":
			var v := sin(TAU * b / 8.0)
			_arms(p, 142.0, 14.0)
			p[AL] += v * 12.0
			p[AR] -= v * 12.0
			p[LEAN] = v * 12.0
			p[HX] = v * 15.0
			p[HEAD] = v * 7.0
			p[FL] = -30.0
			p[FR] = 30.0
		"abraco":
			var ab := sin(TAU * b / 8.0)
			_arms(p, 30.0, -112.0, -14.0)
			p[AR] = 38.0
			p[FRONT] = 1.0
			p[LEAN] = ab * 5.0
			p[HX] = ab * 9.0
			p[HEAD] = 8.0 + ab * 5.0
			p[HY] = 6.0
			p[EYES] = 1.0
		"olhinhos":
			var o := 0.5 - 0.5 * cos(TAU * b / 8.0)
			_arms(p, 14.0 + o * 5.0, 8.0)
			p[HEAD] = 9.0 + o * 3.0
			p[HY] = 6.0 - o * 5.0
			p[SQ] = o * 0.018
			p[EYES] = 1.0
		# ------------------------------------------------ estatuas (paradas, com um tremidinho de quem segura o riso)
		"flamingo":
			_arms(p, 96.0, 20.0)
			p[FRY] = 62.0
			p[FR] = 26.0
			p[HX] = -16.0
			p[LEAN] = -6.0
			p[HEAD] = 9.0
		"forte":
			_arms(p, 88.0, 112.0, 10.0)
			p[HY] = 16.0
			p[FL] = -38.0
			p[FR] = 38.0
			p[HEAD] = -8.0
		"estrela":
			_arms(p, 126.0, 0.0)
			p[HY] = 14.0
			p[FL] = -58.0
			p[FR] = 58.0
		"disco":
			p[AR] = 146.0
			p[ER] = 4.0
			p[AL] = 58.0
			p[EL] = -108.0
			p[HX] = 14.0
			p[LEAN] = -7.0
			p[HEAD] = -9.0
			p[HY] = 8.0
			p[FL] = -36.0
		"aviao_e":
			p = pose("aviao", 2.0)
		"robo_e":
			p = pose("robo", 2.0)
		"galinha_e":
			p = pose("galinha", 0.5)
		"surpresa":
			_arms(p, 62.0, 116.0, 14.0)
			p[FRONT] = 1.0
			p[HY] = 30.0
			p[FL] = -36.0
			p[FR] = 36.0
			p[HEAD] = 10.0
	return p
