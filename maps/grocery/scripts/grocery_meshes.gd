@tool
class_name GroceryMeshes
extends RefCounted

## The small low-poly meshes and the materials GroceryFixture builds the shop's displays from, made
## in code once and shared. Every mesh fits a 1 x 1 x 1 box: an instance is scaled to its size.
## All but "box" (centred) stand on y = 0. Sides carry UVs (v = 0 at the top) for the product
## shader's labels; tops and bottoms have v = -1, which the shader leaves plain.

const PRODUCT_SHADER := "
shader_type spatial;
// COLOR: the instance's main colour. INSTANCE_CUSTOM: rgb = second colour, a = pattern / 10.
varying vec4 second;
varying vec3 at;
// Softer than the sRGB curve (2.2): the filmic tonemap deepens colours again.
vec3 lin(vec3 c) { return pow(c, vec3(1.45)); }
float inside(float v, float a, float b) { return step(a, v) * step(v, b); }
void vertex() { second = INSTANCE_CUSTOM; at = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	vec3 s = second.rgb;
	int p = int(second.a * 10.0 + 0.5);
	float u = UV.x;
	float v = UV.y;
	if (v >= 0.0) {
		if (p == 1) {            // box or bag: a printed panel with lines of text, a stripe below
			float panel = inside(u, 0.1, 0.9) * inside(v, 0.16, 0.6);
			c = mix(c, s, panel);
			float text = inside(u, 0.2, 0.8) * inside(v, 0.25, 0.36) + inside(u, 0.2, 0.62) * inside(v, 0.43, 0.48);
			c = mix(c, COLOR.rgb * 0.55, clamp(text, 0.0, 1.0));
			c = mix(c, s, inside(v, 0.82, 0.9));
		} else if (p == 2) {     // can: a label all round between bare metal rims
			c = mix(vec3(0.72, 0.73, 0.75), c, inside(v, 0.08, 0.92));
			c = mix(c, s, inside(v, 0.3, 0.66));
			c = mix(c, COLOR.rgb * 0.6, inside(v, 0.42, 0.52) * step(0.35, fract(u * 4.0)));
		} else if (p == 3) {     // bottle or jar: a cap and a label
			c = mix(c, s, step(v, 0.14));
			c = mix(c, s, inside(v, 0.46, 0.8));
			c = mix(c, COLOR.rgb * 0.5, inside(v, 0.56, 0.66) * step(0.3, fract(u * 4.0)));
		}
	}
	if (p == 4) {                // meat cut: a fat rim and marbling
		float r = length(at.xz) * 2.0;
		float vein = sin(at.x * 21.0 + sin(at.z * 17.0) * 2.5) * sin(at.z * 13.0 + at.x * 6.0);
		c = mix(c, s, max(smoothstep(0.8, 0.88, r), smoothstep(0.72, 0.9, vein) * 0.6));
	} else if (p == 5) {         // stripes along x: fillets, sausages, melons
		c = mix(c, s, smoothstep(0.55, 0.8, sin(at.x * 34.0 + abs(at.z) * 9.0)));
	} else if (p == 6) {         // fish: dark back, pale belly
		c = mix(s, c, smoothstep(0.35, 0.6, at.y));
	} else if (p == 7) {         // speckled: bread crust, potatoes, mince
		c = mix(c, s, step(0.62, fract(sin(dot(floor(at * 11.0), vec3(12.99, 78.23, 37.7))) * 43758.5)) * 0.55);
	}
	ALBEDO = lin(c);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
"

const TILE_SHADER := "
shader_type spatial;
// Tiles laid on the world axes, so neighbouring pieces line up.
uniform vec3 colour_a : source_color = vec3(0.8);
uniform vec3 colour_b : source_color = vec3(0.8);
uniform vec3 grout : source_color = vec3(0.6);
uniform vec2 tile = vec2(0.6, 0.6);
uniform float brick = 0.0;
uniform float joint = 0.012;
uniform float shine = 0.35;
varying vec3 w;
varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = abs(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 q = n.y > 0.5 ? w.xz : (n.x > 0.5 ? w.zy : w.xy);
	q /= tile;
	q.x += brick * 0.5 * mod(floor(q.y), 2.0);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	vec2 aa = fwidth(q);
	vec2 edge = joint / tile;
	vec2 line = smoothstep(edge + aa, edge, min(f, 1.0 - f));
	float far = clamp(1.0 - max(aa.x, aa.y) * 2.0, 0.0, 1.0);
	vec3 c = mix(colour_a, colour_b, mix(0.5, mod(cell.x + cell.y, 2.0), far));
	c *= 1.0 + (fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5) - 0.5) * 0.06 * far;
	ALBEDO = mix(c, grout, max(line.x, line.y) * far);
	ROUGHNESS = 1.0 - shine;
	SPECULAR = 0.4;
}
"

static var _meshes := {}
static var _materials := {}


static func mesh(id: StringName) -> Mesh:
	if not _meshes.has(id):
		_meshes[id] = _make(id)
	return _meshes[id]


## "product" (opaque, patterned), "glass", "water", "lamp" (glowing) or "lit" (a lit inner wall).
static func material(id: StringName) -> Material:
	if _materials.has(id):
		return _materials[id]
	var made: Material
	if id == &"product":
		var shader := Shader.new()
		shader.code = PRODUCT_SHADER
		made = ShaderMaterial.new()
		(made as ShaderMaterial).shader = shader
	else:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		match id:
			&"glass", &"water":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(0.85, 0.95, 1.0, 0.13) if id == &"glass" else Color(0.25, 0.6, 0.75, 0.38)
				m.roughness = 0.05
				m.metallic_specular = 0.6
			&"lamp":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			&"lit":
				m.emission_enabled = true
				m.emission = Color(0.8, 0.88, 0.95)
				m.emission_energy_multiplier = 0.25
		made = m
	_materials[id] = made
	return made


static func tiles(a: Color, b: Color, grout: Color, tile: Vector2, brick := false) -> ShaderMaterial:
	var shader: Shader = _materials.get(&"tile_shader")
	if shader == null:
		shader = Shader.new()
		shader.code = TILE_SHADER
		_materials[&"tile_shader"] = shader
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("colour_a", a)
	m.set_shader_parameter("colour_b", b)
	m.set_shader_parameter("grout", grout)
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("brick", 1.0 if brick else 0.0)
	return m


static func _make(id: StringName) -> Mesh:
	if id == &"box":
		return BoxMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match id:
		&"pack":
			_block(st, 1.0)
		&"carton":
			_block(st, 0.76, false)
			_roof(st, 0.76)
		&"bag":
			_bag(st)
		&"can":
			_lathe(st, [[0.5, 0.0], [0.5, 1.0]], 10, true)
		&"bottle":
			_lathe(st, [[0.46, 0.0], [0.5, 0.06], [0.5, 0.58], [0.2, 0.82], [0.2, 1.0]], 8, true)
		&"jug":
			_lathe(st, [[0.5, 0.0], [0.5, 0.66], [0.2, 0.86], [0.2, 1.0]], 4, true)
		&"ball":
			_lathe(st, [[0.0, 0.0], [0.33, 0.1], [0.5, 0.4], [0.46, 0.68], [0.27, 0.93], [0.0, 1.0]], 8, false)
		&"ham":
			_lathe(st, [[0.0, 0.0], [0.36, 0.06], [0.5, 0.26], [0.42, 0.52], [0.16, 0.78], [0.09, 0.96], [0.0, 1.0]], 9, false)
		&"steak":
			_lathe(st, [[0.44, 0.0], [0.5, 0.4], [0.46, 1.0]], 11, true)
		&"roll":
			_lathe(st, [[0.0, 0.0], [0.34, 0.05], [0.5, 0.18], [0.5, 0.82], [0.34, 0.95], [0.0, 1.0]], 7, false, true)
		&"cone":
			_lathe(st, [[0.0, 0.0], [0.28, 0.35], [0.5, 0.94], [0.0, 1.0]], 7, false, true)
		&"crescent":
			_crescent(st)
		&"fish":
			_lathe(st, [[0.0, 0.0], [0.3, 0.08], [0.5, 0.3], [0.38, 0.58], [0.12, 0.82], [0.1, 0.86]], 8, false, true)
			for flip in [false, true]:
				_tri(st, Vector3(0.32, 0.5, 0), Vector3(0.5, 1.0, 0), Vector3(0.5, 0.0, 0), flip)
	st.generate_normals()
	return st.commit()


## a, b, c, d: top left, top right, bottom right, bottom left, seen from outside.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv := Rect2(0, 0, 1, 1), plain := false, smooth := false) -> void:
	st.set_smooth_group(0 if smooth else -1)
	var uvs := [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	var points := [a, b, c, d]
	for tri in [[0, 1, 2], [0, 2, 3]]:
		if points[tri[0]].is_equal_approx(points[tri[1]]) or points[tri[1]].is_equal_approx(points[tri[2]]) or points[tri[0]].is_equal_approx(points[tri[2]]):
			continue
		for k in tri:
			st.set_uv(Vector2(0, -1) if plain else uvs[k])
			st.add_vertex(points[k])


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, flip := false) -> void:
	st.set_smooth_group(-1)
	for p in ([a, c, b] if flip else [a, b, c]):
		st.set_uv(Vector2(0, -1))
		st.add_vertex(p)


static func _block(st: SurfaceTool, top: float, lid := true) -> void:
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI / 2.0)
		_quad(st, turn * Vector3(-0.5, top, 0.5), turn * Vector3(0.5, top, 0.5), turn * Vector3(0.5, 0, 0.5), turn * Vector3(-0.5, 0, 0.5))
	if lid:
		_quad(st, Vector3(-0.5, top, -0.5), Vector3(0.5, top, -0.5), Vector3(0.5, top, 0.5), Vector3(-0.5, top, 0.5), Rect2(), true)


## A milk carton's gable.
static func _roof(st: SurfaceTool, y: float) -> void:
	_quad(st, Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, y, 0.5), Vector3(-0.5, y, 0.5), Rect2(), true)
	_quad(st, Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0), Vector3(-0.5, y, -0.5), Vector3(0.5, y, -0.5), Rect2(), true)
	_tri(st, Vector3(0.5, 1, 0), Vector3(0.5, y, -0.5), Vector3(0.5, y, 0.5))
	_tri(st, Vector3(-0.5, 1, 0), Vector3(-0.5, y, 0.5), Vector3(-0.5, y, -0.5))


## A pillow bag, fat in the middle and thin at its edges.
static func _bag(st: SurfaceTool) -> void:
	var cuts := [0.0, 0.2, 0.8, 1.0]
	for k in 2:
		var turn := Basis(Vector3.UP, k * PI)
		for i in 3:
			for j in 3:
				var p := func(a: float, b: float) -> Vector3:
					var fat := 0.5 if a > 0.1 and a < 0.9 and b > 0.1 and b < 0.9 else 0.06
					return turn * Vector3(a - 0.5, 1.0 - b, fat)
				_quad(st, p.call(cuts[i], cuts[j]), p.call(cuts[i + 1], cuts[j]), p.call(cuts[i + 1], cuts[j + 1]), p.call(cuts[i], cuts[j + 1]),
					Rect2(cuts[i], cuts[j], cuts[i + 1] - cuts[i], cuts[j + 1] - cuts[j]), false, true)


## Turns `profile` ([radius, height] from the bottom up) round y; `lying` lays it along x on y = 0.
static func _lathe(st: SurfaceTool, profile: Array, sides: int, lid: bool, lying := false) -> void:
	var put := func(p: Vector3) -> Vector3:
		return Vector3(p.y - 0.5, 0.5 - p.x, p.z) if lying else p
	var offset := PI / sides if sides == 4 else 0.0
	var stretch := sqrt(2.0) if sides == 4 else 1.0
	for s in sides:
		var a0 := TAU * s / sides + offset
		var a1 := TAU * (s + 1) / sides + offset
		var d0 := Vector3(cos(a0), 0, sin(a0)) * stretch
		var d1 := Vector3(cos(a1), 0, sin(a1)) * stretch
		for i in profile.size() - 1:
			var r0: float = profile[i][0]
			var y0: float = profile[i][1]
			var r1: float = profile[i + 1][0]
			var y1: float = profile[i + 1][1]
			_quad(st, put.call(d1 * r1 + Vector3.UP * y1), put.call(d0 * r1 + Vector3.UP * y1), put.call(d0 * r0 + Vector3.UP * y0), put.call(d1 * r0 + Vector3.UP * y0),
				Rect2(1.0 - float(s + 1) / sides, 1.0 - y1, 1.0 / sides, y1 - y0), false, sides != 4)
		if lid:
			var r: float = profile[-1][0]
			var y: float = profile[-1][1]
			_tri(st, put.call(Vector3.UP * y), put.call(d0 * r + Vector3.UP * y), put.call(d1 * r + Vector3.UP * y))


## A bent, tapering tube lying on y = 0: bananas, prawns.
static func _crescent(st: SurfaceTool) -> void:
	var rings: Array = []
	for i in 6:
		var t := i / 5.0
		var a := lerpf(-1.1, 1.1, t)
		var centre := Vector3(sin(a) * 0.5, 0.5, cos(a) * 0.9 - 0.65)
		var along := Vector3(cos(a), 0, -sin(a))
		var out := Vector3(sin(a), 0, cos(a))
		var r: float = [0.05, 0.2, 0.25, 0.25, 0.19, 0.04][i]
		var ring: Array = []
		for s in 6:
			var b := TAU * s / 6.0
			ring.append(centre + out * cos(b) * r + Vector3.UP * sin(b) * r * 2.0)
		rings.append(ring)
	for i in 5:
		for s in 6:
			var n := (s + 1) % 6
			_quad(st, rings[i][n], rings[i + 1][n], rings[i + 1][s], rings[i][s], Rect2(), true, true)
