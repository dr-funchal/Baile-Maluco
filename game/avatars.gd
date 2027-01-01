extends RefCounted
## Fotos redondas dos dancarinos (fotos/1.png ...).

const Players = preload("res://data/players.gd")
const UiKit = preload("res://screens/ui_kit.gd")
const SHADER_CODE := """shader_type canvas_item;
uniform float radius = 80.0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float dd = distance(lp, vec2(radius));
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= 1.0 - smoothstep(radius - 1.5, radius, dd);
}
"""

static var _shader: Shader


static func photo(i: int, d: float) -> Control:
	var path := "res://fotos/%d.png" % (i + 1)
	if not ResourceLoader.exists(path):
		return null
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var ring := maxf(4.0, d * 0.045)
	var root := Control.new()
	root.size = Vector2(d, d)
	root.pivot_offset = Vector2(d, d) / 2.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(UiKit.panel(Vector2.ZERO, Vector2(d, d), Color(1, 1, 1), Players.color_of(i), int(ring), int(d / 2.0)))
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.position = Vector2(ring, ring)
	tr.size = Vector2(d - ring * 2.0, d - ring * 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("radius", (d - ring * 2.0) / 2.0)
	tr.material = mat
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr)
	return root
