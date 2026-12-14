@tool
class_name GroceryFixture
extends Node3D

## The look of one piece of shop furniture: shelving stocked with single products, chillers, the
## fresh-food counters, pallets... Visual only: the collision is the plain box build_grocery.gd
## puts round it, so restyling never changes the navmesh, the cover or the sight lines.
##
## The parts are drawn as MultiMeshes (one per mesh and material) made when the node enters the
## tree, in the editor too; they have no owner, so the scene file only stores this node.
## `seed_value` fixes which products lie where. The node stands on the floor, its length along x,
## its front towards +z.

const STEEL := Color(0.72, 0.74, 0.77)
const DARK := Color(0.17, 0.18, 0.2)
const WHITE := Color(0.93, 0.93, 0.91)
const WOOD := Color(0.66, 0.48, 0.3)
const WOOD_DARK := Color(0.42, 0.28, 0.17)

## Which _build_<kind>() makes it.
@export var kind: StringName = &"gondola"
## Length (x), height (y), depth (z) in metres: the same as the collision box.
@export var size := Vector3(9, 2, 1.2)
## What is on it: a GroceryProducts.THEMES key (counters: "meat", "seafood", "deli").
## `theme_back` is the other side of a gondola.
@export var theme: StringName = &"snacks"
@export var theme_back: StringName = &"snacks"
@export var accent := Color(0.75, 0.2, 0.18)
@export var title := ""
@export var seed_value := 1
## "butcher_wall": how many metres of it, from the left, are the seafood end.
@export var split := 9.0
## Places (from this node) left free of goods, for the items to steal.
@export var clear := PackedVector3Array()

var _rng := RandomNumberGenerator.new()
## "mesh|material" -> Array of [Transform3D, Color, Color].
var _batches := {}
## Everything is placed through this (a gondola's back is its front turned round).
var _frame := Transform3D.IDENTITY


func _ready() -> void:
	_rng.seed = hash(seed_value)
	var method := "_build_%s" % kind
	if not has_method(method):
		push_error("GroceryFixture: unknown kind '%s'." % kind)
		return
	call(method)
	_flush()


# --- Drawing -----------------------------------------------------------------------------------

func _put(mesh: StringName, at: Vector3, dims: Vector3, colour: Color, second := Color.BLACK, pattern := 0, turn := Basis.IDENTITY, material: StringName = &"product") -> void:
	if mesh != &"box" and _is_kept_clear(_frame * at, dims):
		return
	var key := "%s|%s" % [mesh, material]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append([_frame * Transform3D(turn * Basis.from_scale(dims), at), colour, Color(second.r, second.g, second.b, pattern / 10.0)])


## True if goods of size `dims` standing at `at` would be in one of the `clear` places.
## Cartons count in full (`whole`); rows of goods may overhang a little.
func _is_kept_clear(at: Vector3, dims: Vector3, whole := false) -> bool:
	var reach := dims if whole else Vector3(minf(dims.x, 0.5), dims.y, minf(dims.z, 0.3))
	for spot in clear:
		if absf(at.x - spot.x) < 0.14 + reach.x / 2.0 and absf(at.z - spot.z) < 0.16 + reach.z / 2.0 \
				and at.y + dims.y > spot.y + 0.01 and at.y < spot.y + 0.36:
			return true
	return false


## A plain box, by its centre.
func _box(at: Vector3, dims: Vector3, colour: Color, material: StringName = &"product", turn := Basis.IDENTITY) -> void:
	_put(&"box", at, dims, colour, Color.BLACK, 0, turn, material)


func _flush() -> void:
	for key: String in _batches:
		var list: Array = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = GroceryMeshes.mesh(StringName(key.get_slice("|", 0)))
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
			mm.set_instance_custom_data(i, list[i][2])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = key.replace("|", "_")
		mmi.multimesh = mm
		mmi.material_override = GroceryMeshes.material(StringName(key.get_slice("|", 1)))
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	_batches.clear()


func _text(text: String, at: Vector3, height: float, colour: Color, yaw := 0.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = colour
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.transform = _frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	add_child(label)


## A random turn about the vertical axis.
func _jitter(degrees: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(_rng.randf_range(-degrees, degrees)))


## A framed chalkboard.
func _board(text: String, at: Vector3, dims: Vector2, letter: float) -> void:
	_box(at, Vector3(dims.x + 0.08, dims.y + 0.08, 0.04), WOOD)
	_box(at + Vector3(0, 0, 0.012), Vector3(dims.x, dims.y, 0.04), Color(0.13, 0.16, 0.15))
	_text(text, at + Vector3(0, 0, 0.04), letter, Color(0.95, 0.93, 0.84))


## A price card on a short pin.
func _price_card(at: Vector3) -> void:
	_box(at + Vector3(0, 0.03, 0), Vector3(0.008, 0.07, 0.008), STEEL)
	_put(&"pack", at + Vector3(0, 0.055, 0), Vector3(0.13, 0.085, 0.008), Color(0.85, 0.2, 0.15), Color(1, 1, 0.94), 1)


## Stocks one shelf from x0 to x1: groups of the same product side by side, standing on `y` with
## their fronts at `front`, filling `height` and `depth`, each group with a price tag on the rail.
func _stock(products: Array, x0: float, x1: float, y: float, front: float, height: float, depth: float) -> void:
	var x := x0
	var last := -1
	while x < x1 - 0.05:
		var pick := _rng.randi_range(0, products.size() - 1)
		if pick == last:
			pick = (pick + 1) % products.size()
		last = pick
		var p: Array = products[pick]
		var dims := Vector3(p[1], p[2], p[3])
		var colours: Array = p[5][_rng.randi_range(0, p[5].size() - 1)]
		var step := dims.x + 0.012
		var fits := int((x1 - x) / step)
		if fits < 1:
			break
		var count := mini(fits, maxi(2, int(_rng.randf_range(0.45, 0.95) / step)))
		var layers := clampi(int(height / (dims.y + 0.003)), 1, 3)
		# The row behind is only seen from above, on the shelves below eye level.
		var rows := clampi(int(depth / (dims.z + 0.02)), 1, 2) if y < 1.0 else 1
		for i in count:
			for r in rows:
				var stack := layers
				if r == 0 and _rng.randf() < 0.07:
					stack -= 1   # somebody bought one
				for l in stack:
					_put(p[0], Vector3(x + step * (i + 0.5), y + l * (dims.y + 0.003), front - dims.z * 0.5 - 0.02 - r * (dims.z + 0.02) - _rng.randf() * 0.012),
						dims, colours[0], colours[1], p[4], _jitter(3.0))
		_box(Vector3(x + step * count * 0.5, y - 0.02, front + 0.024), Vector3(0.07, 0.036, 0.006), Color(1.0, 0.86, 0.2) if _rng.randf() < 0.22 else Color.WHITE)
		x += step * count + 0.015


# --- Shelving ----------------------------------------------------------------------------------

## One side of shelving: `tiers` boards in front of a back panel at z = 0, out to `depth`.
func _shelf_side(length: float, depth: float, tiers: Array, top: float, products: Array) -> void:
	_box(Vector3(0, 0.06, depth * 0.5 - 0.02), Vector3(length, 0.12, depth - 0.04), DARK)
	for t in tiers.size():
		var y: float = tiers[t]
		var reach := depth - (0.02 if t == 0 else 0.06)
		var next: float = tiers[t + 1] if t + 1 < tiers.size() else top
		_box(Vector3(0, y - 0.014, reach * 0.5), Vector3(length - 0.04, 0.028, reach), WHITE)
		_box(Vector3(0, y - 0.018, reach + 0.004), Vector3(length - 0.04, 0.045, 0.012), accent)
		_stock(products, -length / 2.0 + 0.07, length / 2.0 - 0.07, y, reach - 0.012, next - y - 0.08, reach - 0.04)


func _build_gondola() -> void:
	var l := size.x
	_box(Vector3(0, size.y / 2.0, 0), Vector3(l, size.y - 0.04, 0.05), Color(0.82, 0.83, 0.82))
	_box(Vector3(0, size.y - 0.015, 0), Vector3(l, 0.03, size.z * 0.62), Color(0.86, 0.87, 0.87))
	for side in 2:
		_frame = Transform3D(Basis(Vector3.UP, side * PI), Vector3.ZERO)
		_shelf_side(l - 0.1, size.z / 2.0, [0.16, 0.61, 1.06, 1.51], size.y - 0.02, GroceryProducts.THEMES[theme if side == 0 else theme_back])
	# End panels with a promotion poster.
	var offers := ["SALE\n-30%", "BUY 2\nGET 1", "NEW IN", "WEEKLY\nDEAL"]
	for side in 2:
		_frame = Transform3D(Basis(Vector3.UP, PI / 2.0 + side * PI), Vector3.ZERO)
		_box(Vector3(0, size.y / 2.0, l / 2.0 - 0.025), Vector3(size.z, size.y, 0.05), Color(0.88, 0.88, 0.86))
		_box(Vector3(0, 0.07, l / 2.0 + 0.002), Vector3(size.z, 0.14, 0.03), DARK)
		_box(Vector3(0, 1.22, l / 2.0 + 0.004), Vector3(0.86, 1.12, 0.02), accent)
		_box(Vector3(0, 1.22, l / 2.0 + 0.008), Vector3(0.78, 1.04, 0.02), Color(1.0, 0.95, 0.8))
		_text(offers[(seed_value + side) % offers.size()], Vector3(0, 1.26, l / 2.0 + 0.022), 0.19, accent.darkened(0.15))
	_frame = Transform3D.IDENTITY


func _build_wall_shelf() -> void:
	var l := size.x
	var back := -size.z / 2.0
	_box(Vector3(0, size.y / 2.0, back + 0.03), Vector3(l, size.y, 0.06), Color(0.85, 0.83, 0.78))
	for x in [-l / 2.0 + 0.025, l / 2.0 - 0.025]:
		_box(Vector3(x, size.y / 2.0, 0), Vector3(0.05, size.y, size.z), WOOD)
	_box(Vector3(0, size.y - 0.03, 0), Vector3(l, 0.06, size.z), WOOD)
	_box(Vector3(0, size.y - 0.16, size.z / 2.0 - 0.02), Vector3(l, 0.3, 0.04), accent)
	if title != "":
		_text(title, Vector3(0, size.y - 0.16, size.z / 2.0 + 0.006), 0.2, Color.WHITE)
	_frame = Transform3D(Basis.IDENTITY, Vector3(0, 0, back + 0.06))
	_shelf_side(l - 0.1, size.z - 0.1, [0.16, 0.6, 1.04, 1.48, 1.92], size.y - 0.26, GroceryProducts.THEMES[theme])
	_frame = Transform3D.IDENTITY


## A chiller or freezer with glass doors.
func _build_cooler() -> void:
	var l := size.x
	var h := size.y
	var front := size.z / 2.0
	var shell := Color(0.9, 0.92, 0.93)
	_box(Vector3(0, h / 2.0, -front + 0.04), Vector3(l, h, 0.08), Color(0.92, 0.96, 1.0), &"lit")
	_box(Vector3(0, h - 0.04, 0), Vector3(l, 0.08, size.z), shell)
	_box(Vector3(0, 0.08, 0.005), Vector3(l + 0.01, 0.16, size.z - 0.03), DARK)
	for x in [-l / 2.0 + 0.03, l / 2.0 - 0.03]:
		_box(Vector3(x, h / 2.0, 0), Vector3(0.06, h, size.z), shell)
	_box(Vector3(0, h - 0.15, front - 0.02), Vector3(l + 0.012, 0.28, 0.05), accent)
	_box(Vector3(0, h - 0.3, front - 0.1), Vector3(l - 0.14, 0.025, 0.05), Color(1, 1, 1), &"lamp")
	var titles := maxi(1, int(l / 5.0))
	if title != "":
		for k in titles:
			_text(title, Vector3(-l / 2.0 + l * (k + 0.5) / titles, h - 0.15, front + 0.01), 0.17, Color.WHITE)
	for y in [0.2, 0.61, 1.02, 1.43]:
		_box(Vector3(0, y - 0.012, -0.02), Vector3(l - 0.12, 0.02, size.z - 0.2), Color(0.8, 0.83, 0.86))
		_stock(GroceryProducts.THEMES[theme], -l / 2.0 + 0.1, l / 2.0 - 0.1, y, front - 0.13, 0.36, size.z * 0.5)
	var doors := maxi(1, roundi(l / 0.85))
	var w := l / doors
	var mid := (h - 0.28 + 0.16) / 2.0
	var tall := h - 0.28 - 0.16
	_box(Vector3(0, mid, front - 0.03), Vector3(l - 0.08, tall, 0.012), Color.WHITE, &"glass")
	for k in doors + 1:
		_box(Vector3(clampf(-l / 2.0 + w * k, -l / 2.0 + 0.03, l / 2.0 - 0.03), mid, front - 0.02), Vector3(0.05, tall, 0.05), DARK)
		if k < doors:
			_box(Vector3(-l / 2.0 + w * k + (w - 0.1 if k % 2 == 0 else 0.1), mid, front + 0.025), Vector3(0.022, 0.6, 0.03), STEEL)
	for y in [0.18, h - 0.3]:
		_box(Vector3(0, y, front - 0.018), Vector3(l + 0.008, 0.05, 0.05), DARK)


## A chest freezer with glass lids; things can lie on the rail along its middle.
func _build_freezer_island() -> void:
	var l := size.x
	var half := size.z / 2.0
	var products: Array = GroceryProducts.THEMES[theme]
	for side in [-1.0, 1.0]:
		_box(Vector3(0, 0.55, side * (half - 0.04)), Vector3(l, 0.94, 0.08), WHITE)
		_box(Vector3(0, 0.72, side * half), Vector3(l, 0.16, 0.012), accent)
		_box(Vector3(0, 1.04, side * (half - 0.05)), Vector3(l, 0.07, 0.12), STEEL)
		_box(Vector3(side * (l / 2.0 - 0.04), 0.55, 0), Vector3(0.08, 0.94, size.z), WHITE)
		_box(Vector3(side * (l / 2.0 - 0.04), 1.09, 0), Vector3(0.08, 0.2, size.z - 0.1), STEEL)
		_box(Vector3(0, 1.11, side * half * 0.52), Vector3(l - 0.1, 0.012, half - 0.1), Color.WHITE, &"glass", Basis(Vector3.RIGHT, side * 0.14))
	_box(Vector3(0, 0.05, 0), Vector3(l - 0.1, 0.1, size.z - 0.1), DARK)
	_box(Vector3(0, 0.6, 0), Vector3(l - 0.1, 0.04, size.z - 0.1), Color(0.85, 0.93, 1.0), &"lit")
	_box(Vector3(0, 0.9, 0), Vector3(l - 0.1, 0.58, 0.05), Color(0.86, 0.93, 0.98))
	_box(Vector3(0, size.y - 0.02, 0), Vector3(l, 0.04, 0.26), STEEL)
	var bays := int(l)
	var w := (l - 0.2) / bays
	for b in bays:
		var x := -l / 2.0 + 0.1 + w * (b + 0.5)
		for side in [-1.0, 1.0]:
			if b > 0 and b % 2 == 0:
				_box(Vector3(x - w / 2.0, 1.125, side * half * 0.52), Vector3(0.05, 0.03, half - 0.1), STEEL, &"product", Basis(Vector3.RIGHT, side * 0.14))
			var p: Array = products[_rng.randi_range(0, products.size() - 1)]
			var colours: Array = p[5][_rng.randi_range(0, p[5].size() - 1)]
			var dims := Vector3(p[1], p[2], p[3])
			var lies: bool = p[0] != &"can"   # boxes and bags lie on their backs, tubs stand
			var deep := dims.y if lies else dims.z
			var tall := dims.z if lies else dims.y
			var nx := maxi(1, int((w - 0.06) / (dims.x + 0.012)))
			var nz := maxi(1, int(0.64 / (deep + 0.012)))
			var turn := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
			for i in nx:
				for j in nz:
					for k in (3 if lies else 2):
						var at := Vector3(x + (i - (nx - 1) / 2.0) * (dims.x + 0.012), 0.63 + k * tall, side * (0.1 + (j + 0.5) * (deep + 0.012)))
						if lies:
							_put(p[0], at + Vector3(0, tall / 2.0, side * deep / 2.0), dims, colours[0], colours[1], p[4], _jitter(2.0) * turn * Basis(Vector3.RIGHT, -PI / 2.0))
						else:
							_put(p[0], at, dims, colours[0], colours[1], p[4], _jitter(20.0))


# --- Fresh food --------------------------------------------------------------------------------

## A market table: two rows of tilted wooden crates heaped with fruit and vegetables.
func _build_produce() -> void:
	var l := size.x
	var half := size.z / 2.0
	_box(Vector3(0, 0.05, 0), Vector3(l - 0.2, 0.1, size.z - 0.2), DARK)
	for side in 2:
		_frame = Transform3D(Basis(Vector3.UP, side * PI), Vector3.ZERO)
		for k in 4:
			_box(Vector3(0, 0.17 + k * 0.135, half - 0.05), Vector3(l - 0.06, 0.12, 0.04), WOOD.darkened(0.05 * (k % 2)))
			_box(Vector3(l / 2.0 - 0.03, 0.17 + k * 0.135, 0), Vector3(0.04, 0.12, size.z - 0.1), WOOD.darkened(0.05 * (k % 2)))
		_box(Vector3(l / 2.0 - 0.03, 0.75, 0), Vector3(0.04, 0.2, size.z - 0.12), WOOD)
		for x in [-l / 2.0 + 0.05, 0.0, l / 2.0 - 0.05]:
			_box(Vector3(x, 0.36, half - 0.02), Vector3(0.08, 0.6, 0.04), WOOD_DARK)
		var w := l / 4.0
		var base := _frame
		for c in 4:
			var item: Array = GroceryProducts.PRODUCE[(seed_value * 3 + side * 7 + c * 2) % GroceryProducts.PRODUCE.size()]
			var x := -l / 2.0 + w * (c + 0.5)
			_frame = base * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(13.0)), Vector3(x, 0.75, half * 0.53))
			_open_crate(w - 0.04, 0.78, 0.15)
			_heap(item, w - 0.12, 0.7)
			_frame = base
			_price_card(Vector3(x, 0.76, half - 0.005))
	_frame = Transform3D.IDENTITY
	_box(Vector3(0, 0.83, 0), Vector3(l, 0.36, 0.1), WOOD_DARK)
	_box(Vector3(0, 1.01, 0), Vector3(l, 0.03, 0.2), WOOD)


func _open_crate(w: float, d: float, h: float) -> void:
	_box(Vector3(0, 0.01, 0), Vector3(w, 0.02, d), WOOD_DARK)
	for s in [-1.0, 1.0]:
		_box(Vector3(0, h / 2.0, s * (d / 2.0 - 0.012)), Vector3(w, h, 0.024), WOOD)
		_box(Vector3(s * (w / 2.0 - 0.012), h / 2.0, 0), Vector3(0.024, h, d), WOOD)


## A heap of `item` filling w x d, higher in the middle.
func _heap(item: Array, w: float, d: float) -> void:
	var dims := Vector3(item[1], item[2], item[3])
	var colour: Color = item[5]
	var nx := maxi(1, int(w / (dims.x * 0.96)))
	var nz := maxi(1, int(d / (dims.z * 0.96)))
	var round_item: bool = item[0] == &"ball"
	_box(Vector3(0, 0.05, 0), Vector3(w, 0.08, d), colour.darkened(0.45))
	for l in (2 if dims.y < 0.15 else 1):
		for i in nx - l:
			for j in nz - l:
				var x := (i - (nx - l - 1) / 2.0) * w / nx
				var z := (j - (nz - l - 1) / 2.0) * d / nz
				var shade := _rng.randf_range(-0.1, 0.08)
				_put(item[0], Vector3(x, 0.05 + l * dims.y * 0.72 + 0.04 * (1.0 - absf(x) / w - absf(z) / d), z), dims * _rng.randf_range(0.92, 1.06),
					colour.lightened(shade) if shade > 0.0 else colour.darkened(-shade), item[6], item[4], _jitter(180.0 if round_item else 9.0))


## The served counters (deli, meat, seafood): a panelled base, a sloping chilled deck behind
## slanted glass, and a steel shelf along the top that things can stand on (at size.y + 0.03).
func _build_counter() -> void:
	var l := size.x
	var front := size.z / 2.0
	_box(Vector3(0, 0.06, -0.04), Vector3(l - 0.04, 0.12, size.z - 0.1), DARK)
	_box(Vector3(0, 0.37, -0.02), Vector3(l, 0.52, size.z - 0.06), accent)
	for k in int(l / 1.5) + 1:
		_box(Vector3(clampf(-l / 2.0 + k * 1.5, -l / 2.0 + 0.03, l / 2.0 - 0.03), 0.37, front - 0.04), Vector3(0.05, 0.52, 0.03), accent.darkened(0.3))
	_box(Vector3(0, 0.645, 0), Vector3(l, 0.04, size.z), STEEL)
	_box(Vector3(0, 0.86, -front + 0.05), Vector3(l, 0.46, 0.08), Color(0.9, 0.94, 0.97), &"lit")
	_box(Vector3(0, 1.09, -front + 0.14), Vector3(l, 0.03, 0.28), STEEL)
	for x in [-l / 2.0 + 0.02, l / 2.0 - 0.02]:
		_box(Vector3(x, 0.88, -0.05), Vector3(0.04, 0.46, size.z - 0.12), STEEL)
	# The shelf over the goods, its posts, the lamp under it, and the glass down to the front.
	_box(Vector3(0, size.y + 0.015, 0), Vector3(l, 0.03, 0.34), Color(0.82, 0.84, 0.86))
	_box(Vector3(0, size.y - 0.015, 0.1), Vector3(l - 0.1, 0.02, 0.05), Color(1.0, 0.97, 0.9), &"lamp")
	var foot := Vector3(0, 0.67, front - 0.03)
	var run := Vector3(0, size.y + 0.02, 0.2) - foot
	var lean := Basis(Vector3.RIGHT, atan2(run.z, run.y))
	_box(foot + run / 2.0, Vector3(l - 0.04, run.length(), 0.01), Color.WHITE, &"glass", lean)
	for k in int(l / 2.0) + 1:
		var px := clampf(-l / 2.0 + k * 2.0, -l / 2.0 + 0.03, l / 2.0 - 0.03)
		_box(Vector3(px, 0.88, 0), Vector3(0.03, 0.46, 0.03), STEEL)
		_box(foot + run / 2.0 + Vector3(px, 0, 0), Vector3(0.02, run.length(), 0.018), STEEL, &"product", lean)
	# The deck, sloping down to the customer, in bays of one kind of food each.
	_frame = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(7.0)), Vector3(0, 0.75, 0.02))
	_box(Vector3(0, -0.02, 0), Vector3(l - 0.08, 0.04, 0.98), Color(0.9, 0.93, 0.95))
	if theme == &"seafood":
		for i in int(l * 70.0):   # crushed ice
			var d := _rng.randf_range(0.04, 0.09)
			_box(Vector3(_rng.randf_range(-l / 2.0 + 0.08, l / 2.0 - 0.08), _rng.randf_range(0.0, 0.035), _rng.randf_range(-0.46, 0.46)), Vector3(d, d * 0.7, d),
				Color(0.86, 0.94, 0.99).lerp(Color.WHITE, _rng.randf()), &"product", Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * 3.0, _rng.randf())))
	var bays := int((l - 0.2) / 0.74)
	var w := (l - 0.2) / bays
	for b in bays:
		var x := -l / 2.0 + 0.1 + w * (b + 0.5)
		match theme:
			&"seafood": _seafood_bay(x, w, (b + seed_value) % 6)
			&"deli": _deli_bay(x, w, (b + seed_value) % 6)
			_: _meat_bay(x, w, (b + seed_value) % 7)
		_price_card(Vector3(x, 0.02, 0.45))
		if theme != &"deli" and b > 0:
			for g in 9:   # parsley between the trays
				_put(&"ball", Vector3(x - w / 2.0 + _rng.randf_range(-0.015, 0.015), 0.0, -0.42 + g * 0.1), Vector3(0.07, 0.06, 0.08) * _rng.randf_range(0.8, 1.2),
					Color(0.2, 0.5, 0.18).lightened(_rng.randf() * 0.15), Color(0.4, 0.68, 0.3), 7, _jitter(180.0))
	_frame = Transform3D.IDENTITY


func _tray(x: float, w: float, colour: Color) -> void:
	_box(Vector3(x, 0.012, 0.0), Vector3(w, 0.024, 0.86), colour)
	for s in [-1.0, 1.0]:
		_box(Vector3(x + s * w / 2.0, 0.025, 0), Vector3(0.012, 0.05, 0.86), colour.darkened(0.12))
		_box(Vector3(x, 0.025, s * 0.43), Vector3(w, 0.05, 0.012), colour.darkened(0.12))


func _meat_bay(x: float, w: float, pick: int) -> void:
	_tray(x, w - 0.12, Color(0.95, 0.95, 0.94) if pick % 2 == 0 else Color(0.15, 0.16, 0.17))
	var fat := Color("f3ddd0")
	match pick:
		0, 3:   # steaks and chops, overlapping like roof tiles
			var red := Color("a8242a") if pick == 0 else Color("c4585a")
			for i in 3:
				for j in 6:
					_put(&"steak", Vector3(x + (i - 1) * 0.19, 0.035, -0.35 + j * 0.135), Vector3(0.2, 0.04, 0.16), red.lightened(_rng.randf() * 0.06), fat, 4, Basis(Vector3.RIGHT, 0.22) * _jitter(14.0))
		1:   # mince
			for i in 42:
				_put(&"ball", Vector3(x + _rng.randf_range(-0.23, 0.23), 0.02 + _rng.randf() * 0.05, _rng.randf_range(-0.36, 0.36)), Vector3(0.13, 0.08, 0.13), Color("b5393a"), Color("e39a90"), 7, _jitter(180.0))
		2:   # sausages
			for i in 3:
				for j in 11:
					_put(&"roll", Vector3(x + (i - 1) * 0.185, 0.026, -0.37 + j * 0.073), Vector3(0.18, 0.055, 0.06), Color("b4614a") if i != 1 else Color("8f3a2c"), Color("d08a70"), 7, _jitter(5.0))
		4:   # whole chickens
			for i in 2:
				for j in 3:
					var at := Vector3(x + (i - 0.5) * 0.28, 0.026, -0.27 + j * 0.27)
					_put(&"ball", at, Vector3(0.21, 0.14, 0.25), Color("ecc9a0"))
					for s in [-1.0, 1.0]:
						_put(&"roll", at + Vector3(s * 0.07, 0.04, 0.1), Vector3(0.14, 0.06, 0.06), Color("e6bd90"), Color.BLACK, 0, Basis(Vector3.UP, PI / 2.0 + s * 0.35))
		5:   # rib racks
			for j in 3:
				var z := -0.28 + j * 0.28
				_put(&"pack", Vector3(x, 0.026, z), Vector3(0.52, 0.055, 0.2), Color("9c2b2c"))
				for r in 8:
					_put(&"roll", Vector3(x - 0.22 + r * 0.063, 0.06, z + 0.01), Vector3(0.25, 0.03, 0.026), Color("f0dfcd"), Color.BLACK, 0, Basis(Vector3.UP, PI / 2.0))
		6:   # joints tied with string
			for i in 2:
				for j in 2:
					_put(&"roll", Vector3(x + (i - 0.5) * 0.28, 0.026, -0.2 + j * 0.4), Vector3(0.34, 0.16, 0.18), Color("8c2226"), fat, 5, Basis(Vector3.UP, PI / 2.0))


func _seafood_bay(x: float, w: float, pick: int) -> void:
	match pick:
		0, 3:   # whole fish, side by side
			for j in 6:
				_put(&"fish", Vector3(x + _rng.randf_range(-0.02, 0.02), 0.05, -0.36 + j * 0.14), Vector3(0.52, 0.07, 0.14), Color("5f7482") if pick == 0 else Color("b5483a"),
					Color("e8ecec") if pick == 0 else Color("f0b9a4"), 6, Basis(Vector3.UP, 0.3))
		1:   # salmon fillets
			for i in 2:
				for j in 5:
					_put(&"pack", Vector3(x + (i - 0.5) * 0.3, 0.05, -0.34 + j * 0.17), Vector3(0.27, 0.045, 0.14), Color("f08552"), Color("f9c3a0"), 5, _jitter(5.0))
		2:   # prawns
			for i in 46:
				_put(&"crescent", Vector3(x + _rng.randf_range(-0.25, 0.25), 0.045 + _rng.randf() * 0.05, _rng.randf_range(-0.38, 0.38)), Vector3(0.12, 0.035, 0.1), Color("f09a78").lightened(_rng.randf() * 0.2), Color.BLACK, 0, _jitter(180.0))
		4:   # crabs
			for i in 2:
				for j in 3:
					_crab(Vector3(x + (i - 0.5) * 0.31, 0.05, -0.28 + j * 0.28), _rng.randf_range(-0.4, 0.4))
		5:   # mussels
			for i in 60:
				_put(&"ball", Vector3(x + _rng.randf_range(-0.25, 0.25), 0.04 + _rng.randf() * 0.04, _rng.randf_range(-0.38, 0.38)), Vector3(0.085, 0.03, 0.05), Color("23283a").lightened(_rng.randf() * 0.12), Color.BLACK, 0, _jitter(180.0))
	for s in [-1.0, 1.0]:   # lemons
		_put(&"ball", Vector3(x + s * (w / 2.0 - 0.08), 0.04, 0.38), Vector3(0.07, 0.06, 0.07), Color("ecd63e"))


func _crab(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var red := Color("c8482a")
	_put(&"ball", at, Vector3(0.17, 0.07, 0.12), red, Color.BLACK, 0, turn)
	for s in [-1.0, 1.0]:
		_put(&"ball", at + turn * Vector3(s * 0.11, 0.0, 0.08), Vector3(0.06, 0.04, 0.08), red.lightened(0.1), Color.BLACK, 0, turn)
		for k in 3:
			_put(&"roll", at + turn * Vector3(s * 0.11, 0.01, -0.05 + k * 0.035), Vector3(0.09, 0.016, 0.016), red.darkened(0.1), Color.BLACK, 0, turn * Basis(Vector3.UP, s * (0.4 - k * 0.3)))


func _deli_bay(x: float, w: float, pick: int) -> void:
	_tray(x, w - 0.1, WOOD if pick in [0, 3, 5] else Color(0.95, 0.95, 0.94))
	match pick:
		0:   # baguettes
			for j in 6:
				_put(&"roll", Vector3(x, 0.026, -0.35 + j * 0.14), Vector3(0.54, 0.08, 0.1), Color("c98a45"), Color("e6b877"), 7, _jitter(3.0))
		1:   # cheese wheels and wedges
			for j in 3:
				var tone: Color = [Color("f0c84a"), Color("f3e6bd"), Color("d9822f")][j]
				_put(&"can", Vector3(x - 0.14, 0.026, -0.28 + j * 0.28), Vector3(0.24, 0.1, 0.24), tone)
				_put(&"pack", Vector3(x + 0.15, 0.026, -0.28 + j * 0.28), Vector3(0.2, 0.08, 0.12), tone.lightened(0.12), Color.BLACK, 0, _jitter(25.0))
		2:   # cooked hams and salami
			for j in 4:
				_put(&"roll", Vector3(x, 0.026, -0.32 + j * 0.21), Vector3(0.48, 0.14, 0.15), Color("c9706a") if j % 2 == 0 else Color("7f2a26"), Color("eab3a6"), 7)
		3:   # croissants
			for i in 3:
				for j in 5:
					_put(&"crescent", Vector3(x + (i - 1) * 0.18, 0.03, -0.32 + j * 0.16), Vector3(0.18, 0.08, 0.16), Color("d1913f").lightened(_rng.randf() * 0.1), Color.BLACK, 0, _jitter(12.0))
		4:   # cakes with cherries
			for j in 3:
				var z := -0.28 + j * 0.28
				_put(&"can", Vector3(x, 0.026, z), Vector3(0.25, 0.11, 0.25), [Color("f4e8dc"), Color("5a3020"), Color("f0b7c4")][j])
				for k in 8:
					_put(&"ball", Vector3(x + cos(k * TAU / 8.0) * 0.095, 0.135, z + sin(k * TAU / 8.0) * 0.095), Vector3(0.035, 0.03, 0.035), Color("c2252e"))
		5:   # buns
			for i in 4:
				for j in 6:
					_put(&"ball", Vector3(x + (i - 1.5) * 0.135, 0.026, -0.34 + j * 0.135), Vector3(0.13, 0.075, 0.13), Color("cf9550"), Color("e8bd80"), 7, _jitter(180.0))


## An open chilled island of packed meat or fish: wrapped trays in rows, with a sign over it.
func _build_bunker() -> void:
	var l := size.x
	var half := size.z / 2.0
	var h := size.y
	var fish := theme == &"seafood"
	_box(Vector3(0, 0.06, 0), Vector3(l - 0.1, 0.12, size.z - 0.1), DARK)
	for s in [-1.0, 1.0]:
		_box(Vector3(0, h / 2.0 + 0.04, s * (half - 0.035)), Vector3(l, h - 0.12, 0.07), WHITE)
		_box(Vector3(s * (l / 2.0 - 0.035), h / 2.0 + 0.04, 0), Vector3(0.07, h - 0.12, size.z), WHITE)
		_box(Vector3(0, 0.55, s * half), Vector3(l, 0.26, 0.014), accent)
		_box(Vector3(s * l / 2.0, 0.55, 0), Vector3(0.014, 0.26, size.z), accent)
		_box(Vector3(0, h - 0.02, s * (half - 0.04)), Vector3(l, 0.04, 0.1), STEEL)
		_box(Vector3(s * (l / 2.0 - 0.04), h - 0.02, 0), Vector3(0.1, 0.04, size.z), STEEL)
		_text(title, Vector3(0, 0.55, s * (half + 0.01)), 0.17, Color.WHITE, 0.0 if s > 0.0 else 180.0)
		_box(Vector3(s * 0.75, 1.3, 0), Vector3(0.035, 1.1, 0.035), STEEL)
	_box(Vector3(0, 1.72, 0), Vector3(1.9, 0.42, 0.06), accent)
	_box(Vector3(0, 1.72, 0), Vector3(1.8, 0.33, 0.07), Color(1.0, 0.96, 0.84))
	for s in [-1.0, 1.0]:
		_text("FRESH CATCH  $8.99" if fish else "BUTCHER'S DEAL  $6.99", Vector3(0, 1.72, s * 0.04), 0.14, accent.darkened(0.2), 0.0 if s > 0.0 else 180.0)
	_box(Vector3(0, 0.72, 0), Vector3(l - 0.14, 0.04, size.z - 0.14), Color(0.85, 0.92, 0.97), &"lit")
	_box(Vector3(0, 0.83, 0), Vector3(l - 0.14, 0.2, 0.03), Color(0.88, 0.93, 0.96))
	var w := 0.27
	var d := 0.2
	var nx := int((l - 0.2) / (w + 0.012))
	for side in 2:
		_frame = Transform3D(Basis(Vector3.UP, side * PI), Vector3.ZERO)
		for i in nx:
			for j in 3:
				for k in (2 if _rng.randf() < 0.75 else 1):
					_packed_tray(Vector3((i - (nx - 1) / 2.0) * (w + 0.012), 0.745 + k * 0.075, 0.13 + j * (d + 0.012)), w, d, (i / 4 + side) % 4, fish)
	_frame = Transform3D.IDENTITY


func _packed_tray(at: Vector3, w: float, d: float, sort: int, fish: bool) -> void:
	_put(&"pack", at, Vector3(w, 0.03, d), Color(0.96, 0.96, 0.95) if sort % 2 == 0 else Color(0.14, 0.15, 0.17))
	var top := at + Vector3(0, 0.028, 0)
	if fish:
		match sort:
			0: _put(&"pack", top, Vector3(w - 0.05, 0.035, d - 0.07), Color("f08552"), Color("f9c3a0"), 5)
			1: _put(&"fish", top, Vector3(w - 0.03, 0.04, 0.09), Color("5f7482"), Color("e8ecec"), 6)
			2: _put(&"pack", top, Vector3(w - 0.05, 0.035, d - 0.07), Color("ecd9cc"), Color.WHITE, 5)
			3:
				for i in 3:
					_put(&"crescent", top + Vector3((i - 1) * 0.075, 0, 0), Vector3(0.1, 0.035, 0.1), Color("f29d7c"))
	else:
		match sort:
			0: _put(&"steak", top, Vector3(w - 0.05, 0.035, d - 0.05), Color("a8242a"), Color("f3ddd0"), 4, _jitter(12.0))
			1: _put(&"ball", top, Vector3(w - 0.05, 0.042, d - 0.05), Color("b5393a"), Color("e39a90"), 7)
			2:
				for i in 2:
					_put(&"ball", top + Vector3((i - 0.5) * 0.11, 0, 0), Vector3(0.12, 0.04, 0.14), Color("efc3b0"))
			3:
				for i in 4:
					_put(&"roll", top + Vector3(0, 0, (i - 1.5) * 0.036), Vector3(w - 0.06, 0.036, 0.034), Color("b4614a"))
	_box(at + Vector3(w * 0.3, 0.071, d * 0.22), Vector3(0.07, 0.003, 0.05), Color(1.0, 0.9, 0.3) if sort == 1 else Color.WHITE)


## A tank of live lobsters on a stand.
func _build_tank() -> void:
	var l := size.x
	var half := size.z / 2.0
	var top := size.y - 0.12
	var mid := (top + 0.84) / 2.0
	_box(Vector3(0, 0.4, 0), Vector3(l, 0.8, size.z), accent)
	_box(Vector3(0, 0.05, 0.01), Vector3(l, 0.1, size.z), DARK)
	_box(Vector3(0, 0.82, 0), Vector3(l + 0.02, 0.05, size.z + 0.02), STEEL)
	_text(title, Vector3(0, 0.46, half + 0.01), 0.24, Color.WHITE)
	_box(Vector3(0, mid, -half + 0.03), Vector3(l - 0.06, top - 0.84, 0.03), Color(0.32, 0.66, 0.78), &"lit")
	_box(Vector3(0, 0.87, 0), Vector3(l - 0.08, 0.06, size.z - 0.08), Color(0.72, 0.64, 0.48))
	for x in [-l / 2.0 + 0.02, 0.0, l / 2.0 - 0.02]:
		for z in [-half + 0.02, half - 0.02]:
			_box(Vector3(x, mid, z), Vector3(0.035, top - 0.84, 0.035), STEEL)
	_box(Vector3(0, size.y - 0.07, 0), Vector3(l, 0.14, size.z), DARK)
	_box(Vector3(0, size.y - 0.15, 0), Vector3(l - 0.2, 0.02, 0.2), Color(0.85, 0.97, 1.0), &"lamp")
	for i in 26:   # pebbles
		_put(&"ball", Vector3(_rng.randf_range(-l / 2.0 + 0.15, l / 2.0 - 0.15), 0.89, _rng.randf_range(-half + 0.1, half - 0.1)), Vector3(0.12, 0.07, 0.1) * _rng.randf_range(0.5, 1.2), Color(0.5, 0.5, 0.48).lightened(_rng.randf() * 0.25))
	for i in 7:
		_lobster(Vector3(-l / 2.0 + 0.35 + i * (l - 0.7) / 6.0, 0.91, _rng.randf_range(-0.12, 0.22)), _rng.randf_range(0.0, TAU))
	for c in 2:   # air bubbles
		for i in 12:
			_put(&"ball", Vector3((c - 0.5) * l * 0.62 + _rng.randf_range(-0.03, 0.03), 0.95 + i * (top - 1.05) / 12.0, -half + 0.12), Vector3.ONE * _rng.randf_range(0.012, 0.03), Color(0.9, 1.0, 1.0))
	_box(Vector3(0, (top + 0.76) / 2.0, 0), Vector3(l - 0.07, top - 0.92, size.z - 0.07), Color.WHITE, &"water")
	_box(Vector3(0, mid, half - 0.012), Vector3(l - 0.04, top - 0.84, 0.01), Color.WHITE, &"glass")


func _lobster(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var shell := Color("8a3220").lightened(_rng.randf() * 0.15)
	_put(&"roll", at, Vector3(0.2, 0.08, 0.09), shell, Color.BLACK, 0, turn)
	for k in 4:
		_put(&"ball", at + turn * Vector3(0.11 + k * 0.035, 0, 0), Vector3(0.06, 0.06, 0.085 - k * 0.012), shell.darkened(0.12), Color.BLACK, 0, turn)
	for s in [-1.0, 1.0]:
		_put(&"roll", at + turn * Vector3(-0.13, 0.01, s * 0.06), Vector3(0.1, 0.025, 0.025), shell, Color.BLACK, 0, turn)
		_put(&"ball", at + turn * Vector3(-0.21, 0.0, s * 0.07), Vector3(0.12, 0.04, 0.065), shell.lightened(0.1), Color.BLACK, 0, turn)


## The wall behind the meat and seafood counters: tiles, a rail of hanging meat, menu boards, a
## striped awning and the department's sign. The left `split` metres are the seafood end.
func _build_butcher_wall() -> void:
	var l := size.x
	var left := -l / 2.0
	var cut := left + split
	var red := Color("9c2a26")
	var teal := Color("1f6b78")
	var mesh := BoxMesh.new()
	mesh.size = Vector3(l, 3.0, 0.04)
	var tile := MeshInstance3D.new()
	tile.name = "Tiles"
	tile.mesh = mesh
	tile.position = Vector3(0, 1.5, 0.02)
	tile.material_override = GroceryMeshes.tiles(Color(0.93, 0.94, 0.92), Color(0.9, 0.92, 0.9), Color(0.68, 0.7, 0.7), Vector2(0.4, 0.2), true)
	add_child(tile)
	for part in [[left, cut, teal], [cut, -left, red]]:
		var centre: float = (part[0] + part[1]) / 2.0
		_box(Vector3(centre, 1.28, 0.05), Vector3(part[1] - part[0], 0.12, 0.03), part[2])
		_box(Vector3(centre, 2.98, 0.05), Vector3(part[1] - part[0], 0.1, 0.05), part[2])
	_hanging_meat(cut + 0.5, -left - 0.5)
	# Two mounted fish and a life ring over the seafood end.
	for k in [0, 2]:
		var fx: float = left + split * (k * 2 + 1) / 6.0
		_box(Vector3(fx, 2.05, 0.06), Vector3(1.5, 0.62, 0.05), WOOD_DARK)
		_put(&"fish", Vector3(fx, 1.84, 0.14), Vector3(1.3, 0.42, 0.16), Color("3f6276") if k == 0 else Color("b5553f"), Color("dfe6e6"), 6, Basis(Vector3.UP, 0.0 if k == 0 else PI))
	for a in 16:
		var angle := a * TAU / 16.0
		_box(Vector3(left + split / 2.0 + cos(angle) * 0.34, 2.05 + sin(angle) * 0.34, 0.1 + 0.004 * (a % 2)), Vector3(0.14, 0.15, 0.1), Color.WHITE if (a / 2) % 2 == 0 else Color("c8372d"), &"product", Basis(Vector3.BACK, angle))
	var meat := l - split
	for b in [[left + split * 0.25, "SALMON FILLET   $12.99\nTIGER PRAWNS   $14.50"], [left + split * 0.75, "WHOLE SEA BASS   $9.80\nMUSSELS   $5.20"],
			[cut + meat / 6.0, "RIBEYE STEAK   $18.90\nBEEF MINCE   $7.40"], [cut + meat / 2.0, "PORK SAUSAGES   $6.20\nRIB RACK   $11.00"],
			[cut + meat * 5.0 / 6.0, "WHOLE CHICKEN   $8.30\nSMOKED HAM   $13.60"]]:
		_board(b[1], Vector3(b[0], 3.33, 0.06), Vector2(2.7, 0.5), 0.135)
	# The awning: sloping stripes and a hanging edge.
	var stripes := int(l / 0.4)
	var sw := l / stripes
	for i in stripes:
		var sx := left + sw * (i + 0.5)
		var tone: Color = Color(0.97, 0.96, 0.92) if i % 2 == 0 else (teal if sx < cut else red)
		_box(Vector3(sx, 3.84, 0.5), Vector3(sw, 0.03, 1.06), tone, &"product", Basis(Vector3.RIGHT, 0.3))
		_box(Vector3(sx, 3.6, 1.0), Vector3(sw, 0.2, 0.02), tone)
	_box(Vector3(0, 4.5, 0.06), Vector3(8.6, 0.95, 0.1), WOOD_DARK)
	_box(Vector3(0, 4.5, 0.08), Vector3(8.4, 0.75, 0.1), Color(0.14, 0.15, 0.16))
	_text(title, Vector3(0, 4.5, 0.14), 0.72, Color(1.0, 0.93, 0.78))


## Hams, strings of sausages, ribs and salami hanging from a rail between x0 and x1.
func _hanging_meat(x0: float, x1: float) -> void:
	_box(Vector3((x0 + x1) / 2.0, 2.5, 0.28), Vector3(x1 - x0, 0.035, 0.035), STEEL)
	for k in 5:
		_box(Vector3(lerpf(x0, x1, k / 4.0), 2.5, 0.15), Vector3(0.03, 0.03, 0.28), STEEL)
	var upright := Basis(Vector3.BACK, PI / 2.0)
	for n in int((x1 - x0 - 0.3) / 0.72) + 1:
		var x := x0 + 0.2 + n * 0.72
		_box(Vector3(x, 2.41, 0.28), Vector3(0.012, 0.18, 0.012), DARK)
		match n % 5:
			0, 3:
				_put(&"ham", Vector3(x, 1.66, 0.28), Vector3(0.3, 0.7, 0.24), Color("a8533a") if n % 2 == 0 else Color("8c3426"), Color("e3b090"), 7, _jitter(30.0))
			1:
				for s in 3:
					for k in 5:
						_put(&"roll", Vector3(x + (s - 1) * 0.075 + 0.0275, 2.2 - k * 0.15, 0.28), Vector3(0.15, 0.055, 0.055), Color("9c4030"), Color.BLACK, 0, upright)
			2:
				_put(&"pack", Vector3(x, 1.62, 0.26), Vector3(0.34, 0.72, 0.08), Color("a33032"))
				for k in 8:
					_put(&"roll", Vector3(x, 1.67 + k * 0.08, 0.3), Vector3(0.36, 0.03, 0.04), Color("f0dfcd"))
			4:
				for s in 2:
					_put(&"roll", Vector3(x + (s - 0.5) * 0.14 + 0.05, 2.04, 0.28), Vector3(0.6, 0.1, 0.1), Color("6f2420"), Color("b5665a"), 7, upright)


## Shelves of bread on the wall behind the deli and bakery counter.
func _build_bread_wall() -> void:
	var l := size.x
	var side_on := Basis(Vector3.UP, PI / 2.0)
	_box(Vector3(0, 1.9, 0.02), Vector3(l, 1.9, 0.04), WOOD_DARK)
	for t in 3:
		var y := 1.25 + t * 0.5
		_box(Vector3(0, y, size.z / 2.0), Vector3(l, 0.035, size.z), WOOD)
		_box(Vector3(0, y + 0.43, size.z * 0.35), Vector3(l - 0.1, 0.02, 0.04), Color(1.0, 0.9, 0.7), &"lamp")
		for i in int((l - 0.4) / 0.42):
			var x := -l / 2.0 + 0.4 + i * 0.42
			match (i + t) % 4:
				0:
					_put(&"ball", Vector3(x, y + 0.02, 0.17), Vector3(0.32, 0.17, 0.26), Color("b9783a"), Color("e6c08a"), 7, _jitter(40.0))
				1:
					for k in 3:
						_put(&"roll", Vector3(x + (k - 1) * 0.1, y + 0.02, 0.17), Vector3(0.3, 0.12, 0.1), Color("c98d48"), Color("e8bf85"), 7, side_on)
				2:
					for k in 2:
						_put(&"roll", Vector3(x, y + 0.02 + k * 0.1, 0.16), Vector3(0.36, 0.11, 0.17), Color("a8642f"), Color("d9a566"), 7, _jitter(6.0))
				3:
					_put(&"pack", Vector3(x, y + 0.02, 0.16), Vector3(0.26, 0.15, 0.16), Color("d9a860"), Color("f1d6a3"), 7)
	_board(title, Vector3(0, 3.1, 0.05), Vector2(2.6, 0.34), 0.2)


# --- Stacks, trolleys and the stock room ---------------------------------------------------------

## A seasonal promotion: printed cartons stacked on a pallet, with a sign at one end.
func _build_pallet() -> void:
	for z in [-size.z / 2.0 + 0.06, 0.0, size.z / 2.0 - 0.06]:
		_box(Vector3(0, 0.05, z), Vector3(size.x, 0.1, 0.1), WOOD_DARK)
	for k in int(size.x / 0.16):
		_box(Vector3(-size.x / 2.0 + 0.08 + k * 0.16, 0.115, 0), Vector3(0.12, 0.03, size.z), WOOD)
	var nx := roundi(size.x / 0.5)
	var layers := 4
	var h := (size.y - 0.13) / layers
	var w := (size.x - 0.06) / nx
	for k in layers:
		for i in nx:
			for j in 2:
				_put(&"pack", Vector3((i - (nx - 1) / 2.0) * w, 0.13 + k * h, (j - 0.5) * size.z * 0.49), Vector3(w - 0.015, h - 0.008, size.z * 0.48),
					accent if (i + k) % 3 else accent.lerp(Color.WHITE, 0.55), Color(1.0, 0.96, 0.86), 1, _jitter(1.2))
	_frame = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-size.x / 2.0 - 0.02, 0, 0))
	for s in [-1.0, 1.0]:
		_box(Vector3(s * 0.4, 1.1, 0), Vector3(0.03, 2.2, 0.03), STEEL)
		_text(title, Vector3(0, 1.95, s * 0.02), 0.17, Color.WHITE, 0.0 if s > 0.0 else 180.0)
	_box(Vector3(0, 1.95, 0), Vector3(0.95, 0.55, 0.03), accent.darkened(0.2))
	_frame = Transform3D.IDENTITY


func _carton(at: Vector3, dims: Vector3) -> void:
	if _is_kept_clear(at, dims, true):
		return
	var card := Color("b98d5a").lightened(_rng.randf_range(0.0, 0.12))
	_put(&"pack", at, dims, card)
	_box(at + Vector3(0, dims.y * 0.5, 0), Vector3(0.06, dims.y + 0.006, dims.z + 0.008), Color("d9bf8f"))
	_box(at + Vector3(dims.x * 0.28, dims.y * 0.62, dims.z / 2.0 + 0.003), Vector3(dims.x * 0.24, dims.y * 0.26, 0.006), Color.WHITE)


## Warehouse racking with cartons; its top board is at size.y.
func _build_rack() -> void:
	var l := size.x
	var d := size.z
	var tiers := [0.1, 0.88, 1.64]
	for x in [-l / 2.0 + 0.05, 0.0, l / 2.0 - 0.05]:
		for z in [-d / 2.0 + 0.05, d / 2.0 - 0.05]:
			_box(Vector3(x, size.y / 2.0, z), Vector3(0.09, size.y - 0.02, 0.08), Color("24508c"))
	for y in tiers + [size.y - 0.04]:
		for z in [-d / 2.0 + 0.04, d / 2.0 - 0.04]:
			_box(Vector3(0, y, z), Vector3(l, 0.07, 0.05), Color("d9701f"))
		_box(Vector3(0, y + 0.02, 0), Vector3(l - 0.08, 0.03, d - 0.08), WOOD)
	for y in tiers:
		var x := -l / 2.0 + 0.14
		while x < l / 2.0 - 0.45:
			var w := minf(_rng.randf_range(0.42, 0.66), l / 2.0 - 0.1 - x)
			var h := _rng.randf_range(0.36, 0.62)
			_carton(Vector3(x + w / 2.0, y + 0.036, 0.08), Vector3(w - 0.03, h, d - 0.34))
			if h < 0.42:
				_carton(Vector3(x + w / 2.0, y + 0.036 + h, 0.05), Vector3(w - 0.12, 0.2, d - 0.5))
			x += w


## A planked wooden crate.
func _build_crate() -> void:
	_box(Vector3(0, size.y / 2.0, 0), size - Vector3(0.06, 0.04, 0.06), WOOD_DARK)
	_box(Vector3(0, size.y - 0.015, 0), Vector3(size.x, 0.03, size.z), WOOD)
	for side in 4:
		var along := size.x if side % 2 == 0 else size.z
		var out := (size.z if side % 2 == 0 else size.x) / 2.0
		_frame = Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
		for k in 5:
			_box(Vector3(0, size.y * (k + 0.5) / 5.0, out - 0.025), Vector3(along - 0.02, size.y / 5.0 - 0.025, 0.03), WOOD.darkened(0.06 * (k % 2)))
		for s in [-1.0, 1.0]:
			_box(Vector3(s * (along / 2.0 - 0.06), size.y / 2.0, out - 0.008), Vector3(0.1, size.y, 0.016), WOOD.lightened(0.08))
	_frame = Transform3D.IDENTITY


## A row of nested shopping trolleys along x, `size.x` long.
func _build_carts() -> void:
	var wire := Color(0.66, 0.68, 0.72)
	for i in int((size.x - 0.6) / 0.3):
		var x := -size.x / 2.0 + 0.45 + i * 0.3
		for s in [-1.0, 1.0]:
			_box(Vector3(x, 0.2, s * 0.24), Vector3(0.82, 0.03, 0.03), wire.darkened(0.2))
			_box(Vector3(x - 0.36, 0.6, s * 0.25), Vector3(0.03, 0.82, 0.03), wire.darkened(0.2), &"product", Basis(Vector3.BACK, 0.14))
			for k in 4:
				_box(Vector3(x, 0.52 + k * 0.12, s * 0.26), Vector3(0.82, 0.012, 0.012), wire)
			for k in 5:
				_box(Vector3(x - 0.36 + k * 0.18, 0.7, s * 0.26), Vector3(0.012, 0.38, 0.012), wire)
			for wx in [-0.34, 0.36]:
				_put(&"can", Vector3(x + wx, 0.06, s * 0.24 + 0.02), Vector3(0.12, 0.04, 0.12), DARK, Color.BLACK, 0, Basis(Vector3.RIGHT, -PI / 2.0))
		for k in 6:
			_box(Vector3(x, 0.51, -0.22 + k * 0.088), Vector3(0.82, 0.012, 0.012), wire)
		_put(&"roll", Vector3(x - 0.42, 0.98, 0), Vector3(0.54, 0.04, 0.04), accent, Color.BLACK, 0, Basis(Vector3.UP, PI / 2.0))
