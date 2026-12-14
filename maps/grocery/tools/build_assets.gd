extends SceneTree

## Development tool: makes the files of maps/grocery/assets that are missing. Existing files are
## kept, so a model changed or replaced by hand is safe; delete a file first to have it made again.
##   godot --headless --path . --script res://maps/grocery/tools/build_assets.gd
##   meshes/     the low-poly goods on the shelves     materials/  their materials, the tiled floors
##   items/      the targets to steal                  fixtures/   shelving, chillers, counters...
##   props/      cars, lorry, tree, bin outside        shaders/    written by hand
## Exits with code 0 on success and 1 on failure.

const ROOT := "res://maps/grocery/assets/"
const MESH_IDS := [&"box", &"pack", &"carton", &"bag", &"can", &"bottle", &"jug", &"ball", &"ham", &"steak", &"roll", &"cone", &"crescent", &"fish"]
const GOLD := Color(0.95, 0.75, 0.2)
const CREAM := Color(0.97, 0.94, 0.84)
## How far the golden outline stands out round a target (metres).
const OUTLINE := 0.014

## A fixture's scene: kind -> its usual size and look (build_grocery.gd sets its own per piece).
const FIXTURES := {
	&"gondola": {"size": Vector3(9, 2, 1.2)},
	&"wall_shelf": {"size": Vector3(9, 2.6, 0.8), "theme": &"drinks", "title": "DRINKS"},
	&"cooler": {"size": Vector3(8, 2.2, 1.2), "theme": &"frozen", "title": "FROZEN FOOD"},
	&"freezer_island": {"size": Vector3(16, 1.2, 1.6), "theme": &"frozen"},
	&"produce": {"size": Vector3(4.2, 0.9, 1.8)},
	&"counter": {"size": Vector3(9, 1.1, 1.2), "theme": &"meat"},
	&"bunker": {"size": Vector3(4.6, 0.95, 1.5), "theme": &"meat", "title": "FRESH MEAT"},
	&"tank": {"size": Vector3(3, 2, 0.9), "title": "LIVE LOBSTER"},
	&"butcher_wall": {"size": Vector3(24, 5, 1), "title": "MEAT & SEAFOOD"},
	&"bread_wall": {"size": Vector3(13.6, 3, 0.34), "title": "FRESH BREAD DAILY"},
	&"pallet": {"size": Vector3(3, 1.5, 1.2), "title": "SALE"},
	&"rack": {"size": Vector3(5, 2.4, 1.4)},
	&"crate": {"size": Vector3.ONE},
	&"carts": {"size": Vector3(3.6, 1, 0.6)},
}

var _made := 0
var _failed := 0


func _init() -> void:
	for id in MESH_IDS:
		_save("meshes/%s.tres" % id, _make.bind(id))
	for id in [&"product", &"glass", &"water", &"lamp", &"lit", &"item_outline"]:
		_save("materials/%s.tres" % id, _make_material.bind(id))
	_save("materials/shop_floor.tres", _tiles.bind(Color(0.8, 0.78, 0.73), Color(0.77, 0.75, 0.7), Color(0.62, 0.6, 0.56), Vector2(0.8, 0.8), false))
	_save("materials/meat_floor.tres", _tiles.bind(Color(0.86, 0.85, 0.81), Color(0.42, 0.47, 0.49), Color(0.55, 0.55, 0.53), Vector2(0.6, 0.6), false))
	_save("materials/wall_tiles.tres", _tiles.bind(Color(0.93, 0.94, 0.92), Color(0.9, 0.92, 0.9), Color(0.68, 0.7, 0.7), Vector2(0.4, 0.2), true))
	for id in [&"saffron", &"whisky", &"cigars", &"formula", &"caviar"]:
		_save("items/%s.tscn" % id, _make_item.bind(id))
	for id in [&"car", &"lorry", &"tree", &"bin"]:
		_save("props/%s.tscn" % id, _make_prop.bind(id))
	# Last: GroceryFixture needs the meshes and materials above.
	for kind in FIXTURES:
		_save("fixtures/%s.tscn" % kind, _make_fixture.bind(kind))
	print("Assets: %d made, %d failed." % [_made, _failed])
	quit(1 if _failed else 0)


func _save(path: String, make: Callable) -> void:
	var full := ROOT + path
	if FileAccess.file_exists(full):
		return
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	var made: Variant = make.call()
	var resource: Resource
	if made is Node:
		for node in (made as Node).find_children("*", "", true, false):
			node.owner = made
		resource = PackedScene.new()
		(resource as PackedScene).pack(made)
		(made as Node).free()
	else:
		resource = made
	if ResourceSaver.save(resource, full) == OK:
		resource.take_over_path(full)
		_made += 1
	else:
		push_error("Could not save %s." % full)
		_failed += 1


# --- Materials ---------------------------------------------------------------------------------

func _make_material(id: StringName) -> Material:
	if id == &"product":
		var product := ShaderMaterial.new()
		product.shader = load(ROOT + "shaders/product.gdshader")
		return product
	var m := StandardMaterial3D.new()
	if id == &"item_outline":   # only the far side of a slightly larger copy is drawn
		m.albedo_color = Color(1.0, 0.85, 0.15)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		return m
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
	return m


func _tiles(a: Color, b: Color, grout: Color, tile: Vector2, brick: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(ROOT + "shaders/tiles.gdshader")
	m.set_shader_parameter("colour_a", a)
	m.set_shader_parameter("colour_b", b)
	m.set_shader_parameter("grout", grout)
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("brick", 1.0 if brick else 0.0)
	return m


func _plain(colour: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	if colour.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
	return m


# --- The targets -------------------------------------------------------------------------------

## A target, resting on y = 0 and centred on x/z: a little larger than life and outlined in gold.
func _make_item(id: StringName) -> Node3D:
	var model := Node3D.new()
	model.name = "Model"
	match id:
		&"whisky":
			var glass := Color(0.6, 0.3, 0.08)
			_round(model, "Body", 0.07, 0.2356, 0.0, glass, true)
			_round(model, "Neck", 0.028, 0.114, 0.2356, glass, true)
			_round(model, "Cap", 0.0322, 0.0304, 0.3496, GOLD, true)
			_round(model, "Label", 0.0714, 0.0988, 0.0608, CREAM)
		&"formula":
			_round(model, "Body", 0.1, 0.243, 0.0, Color(0.25, 0.55, 0.92), true)
			_round(model, "Lid", 0.103, 0.027, 0.243, CREAM, true)
			_round(model, "Label", 0.101, 0.0972, 0.0648, CREAM)
		&"saffron":
			_round(model, "Body", 0.1, 0.1292, 0.0, Color(0.9, 0.42, 0.08), true)
			_round(model, "Lid", 0.104, 0.0408, 0.1292, GOLD, true)
			_round(model, "Label", 0.101, 0.051, 0.0374, GOLD)
		&"caviar":
			_round(model, "Body", 0.1, 0.114, 0.0, Color(0.09, 0.09, 0.14), true)
			_round(model, "Lid", 0.104, 0.036, 0.114, GOLD, true)
			_round(model, "Label", 0.101, 0.045, 0.033, CREAM)
		&"cigars":
			var wood := Color(0.42, 0.2, 0.1)
			_block_piece(model, "Body", Vector3(0.3, 0.0744, 0.2), 0.0, wood, true)
			_block_piece(model, "Lid", Vector3(0.309, 0.0456, 0.208), 0.0744, wood.lightened(0.12), true)
			_block_piece(model, "Seal", Vector3(0.12, 0.036, 0.214), 0.0504, GOLD)
	return model


func _round(model: Node3D, part: String, radius: float, height: float, y: float, colour: Color, outlined := false) -> void:
	var grow := func(by: float) -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius + by
		mesh.bottom_radius = radius + by
		mesh.height = height + by * 2.0
		mesh.radial_segments = 20
		mesh.rings = 1
		return mesh
	_piece(model, part, grow, y + height / 2.0, colour, outlined)


func _block_piece(model: Node3D, part: String, size: Vector3, y: float, colour: Color, outlined := false) -> void:
	var grow := func(by: float) -> Mesh:
		var mesh := BoxMesh.new()
		mesh.size = size + Vector3.ONE * by * 2.0
		return mesh
	_piece(model, part, grow, y + size.y / 2.0, colour, outlined)


func _piece(model: Node3D, part: String, grow: Callable, y: float, colour: Color, outlined: bool) -> void:
	for outline in [false, true] if outlined else [false]:
		var mi := MeshInstance3D.new()
		mi.name = part + ("Outline" if outline else "")
		mi.mesh = grow.call(OUTLINE if outline else 0.0)
		mi.material_override = load(ROOT + "materials/item_outline.tres") if outline else _plain(colour, 0.4)
		mi.position.y = y
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(mi)


# --- Outside and the furniture -----------------------------------------------------------------

func _make_prop(id: StringName) -> Node3D:
	var prop := Node3D.new()
	prop.name = String(id).capitalize()
	var tyre := Color(0.05, 0.05, 0.06)
	match id:
		&"car":
			prop.set_script(load("res://maps/grocery/scripts/grocery_car.gd"))
			_part(prop, "Body", Vector3(0, 0.55, 0), Vector3(4.2, 0.8, 1.8), Color(0.75, 0.15, 0.15))
			_part(prop, "Cabin", Vector3(-0.2, 1.15, 0), Vector3(2.2, 0.6, 1.6), Color(0.7, 0.82, 0.9, 0.6))
			for i in 4:
				_part(prop, "Wheel%d" % i, Vector3(-1.3 if i < 2 else 1.3, 0.3, -0.9 if i % 2 == 0 else 0.9), Vector3(0.6, 0.6, 0.25), tyre)
		&"lorry":
			var green := Color(0.2, 0.5, 0.35)
			_part(prop, "Load", Vector3(0.6, 1.9, 0), Vector3(5.6, 2.5, 2.3), Color(0.94, 0.94, 0.92))
			_part(prop, "Stripe", Vector3(0.6, 1.5, 0), Vector3(5.62, 0.4, 2.32), green)
			_part(prop, "Cab", Vector3(-3.1, 1.35, 0), Vector3(1.6, 1.9, 2.1), green)
			_part(prop, "Screen", Vector3(-3.5, 1.75, 0), Vector3(0.84, 0.7, 1.9), Color(0.6, 0.75, 0.85))
			for i in 6:
				_part(prop, "Wheel%d" % i, Vector3([-2.9, 1.4, 2.5][i / 2], 0.42, -1.0 if i % 2 == 0 else 1.0), Vector3(0.84, 0.84, 0.3), tyre)
		&"tree":
			_part(prop, "Trunk", Vector3(0, 1.2, 0), Vector3(0.35, 2.4, 0.35), Color(0.4, 0.28, 0.18))
			_part(prop, "Crown", Vector3(0, 3.2, 0), Vector3(2.2, 2.0, 2.2), Color(0.28, 0.55, 0.25))
		&"bin":
			_part(prop, "Bin", Vector3(0, 0.65, 0), Vector3(1.2, 1.3, 1.4), Color(0.16, 0.36, 0.24))
	return prop


func _part(prop: Node3D, part: String, at: Vector3, size: Vector3, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _plain(colour, 0.85)
	mi.position = at
	prop.add_child(mi)


func _make_fixture(kind: StringName) -> Node3D:
	var fixture := Node3D.new()
	fixture.name = String(kind).to_pascal_case()
	fixture.set_script(load("res://maps/grocery/scripts/grocery_fixture.gd"))
	fixture.set("kind", kind)
	for key in FIXTURES[kind]:
		fixture.set(key, FIXTURES[kind][key])
	return fixture


# --- The goods' meshes ---------------------------------------------------------------------------
# Each fits a 1 x 1 x 1 box and, but for "box" (centred), stands on y = 0 (see GroceryMeshes).

func _make(id: StringName) -> Mesh:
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
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv := Rect2(0, 0, 1, 1), plain := false, smooth := false) -> void:
	st.set_smooth_group(0 if smooth else -1)
	var uvs := [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	var points := [a, b, c, d]
	for tri in [[0, 1, 2], [0, 2, 3]]:
		if points[tri[0]].is_equal_approx(points[tri[1]]) or points[tri[1]].is_equal_approx(points[tri[2]]) or points[tri[0]].is_equal_approx(points[tri[2]]):
			continue
		for k in tri:
			st.set_uv(Vector2(0, -1) if plain else uvs[k])
			st.add_vertex(points[k])


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, flip := false) -> void:
	st.set_smooth_group(-1)
	for p in ([a, c, b] if flip else [a, b, c]):
		st.set_uv(Vector2(0, -1))
		st.add_vertex(p)


func _block(st: SurfaceTool, top: float, lid := true) -> void:
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI / 2.0)
		_quad(st, turn * Vector3(-0.5, top, 0.5), turn * Vector3(0.5, top, 0.5), turn * Vector3(0.5, 0, 0.5), turn * Vector3(-0.5, 0, 0.5))
	if lid:
		_quad(st, Vector3(-0.5, top, -0.5), Vector3(0.5, top, -0.5), Vector3(0.5, top, 0.5), Vector3(-0.5, top, 0.5), Rect2(), true)


## A milk carton's gable.
func _roof(st: SurfaceTool, y: float) -> void:
	_quad(st, Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, y, 0.5), Vector3(-0.5, y, 0.5), Rect2(), true)
	_quad(st, Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0), Vector3(-0.5, y, -0.5), Vector3(0.5, y, -0.5), Rect2(), true)
	_tri(st, Vector3(0.5, 1, 0), Vector3(0.5, y, -0.5), Vector3(0.5, y, 0.5))
	_tri(st, Vector3(-0.5, 1, 0), Vector3(-0.5, y, 0.5), Vector3(-0.5, y, -0.5))


## A pillow bag, fat in the middle and thin at its edges.
func _bag(st: SurfaceTool) -> void:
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
func _lathe(st: SurfaceTool, profile: Array, sides: int, lid: bool, lying := false) -> void:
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
func _crescent(st: SurfaceTool) -> void:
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
