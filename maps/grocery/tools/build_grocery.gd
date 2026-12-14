extends SceneTree

## Development tool: builds the Morning Grocery graybox, bakes its navigation mesh and saves
##   res://maps/grocery/scenes/grocery_morning.tscn
##   res://maps/grocery/resources/grocery_navmesh.tres
## Run from the project folder:
##   godot --headless --path . --script res://maps/grocery/tools/build_grocery.gd
## Exits with code 0 on success and 1 on failure.
##
## While the map is a graybox this tool is the source of truth for the layout: change the data
## below and rebuild instead of editing the scene by hand. Conventions follow the Museum and
## Library scenes: every solid piece is a StaticBody3D on layer 1 with a "Mesh" and a "Shape"
## child, all level geometry sits under NavigationRegion3D (the navmesh is baked from static
## colliders; meshes without a collider, such as the dressing, are ignored), and the player and
## NPCs are instances of the shared scenes.
##
## A big American supermarket, 80 x 44 m under a 6 m roof (metres; x east, z south):
##   street          z 14..20   spawn at (0, 17); the entrance is a 6 m gap in the front wall,
##                   whose glass doors (GroceryFrontDoor) shut behind the player: not an exit
##   front end       z 8..14    four checkout lanes (cashiers walk behind them), customer service
##   produce         x -38..-8, z 3..11 (tables); seasonal pallets on the east side
##   aisles          11 double-sided gondolas along z (x -30..30 every 6 m): 10 aisles, with a
##                   cross aisle at z -10; dairy cases at the north end of the west aisles
##   walls           deli counter (west), meat counter (north-east), freezers (east)
##   back of house   stock room x -40..-6, z -30..-24 (pallet racks, door into the store)
##   exits           stock-room door (north wall, x -25) and back door (east wall, z -12): walk-through
##                   doors with a steel frame, a lit EXIT lamp and the leaves swung open outside
##   manager office  x -12.9..-6, z -30..-24 at the east end of the stock room: a card-locked door, a
##                   desk and a safe with a keypad. Some rounds one target is in the safe (see GroceryHeist)
##   security        4 cameras on the "surveillance" circuit; the breaker switch is in the stock room
##                   (east wall), right under a camera that cannot see it
##   distraction     bottles and hardbacks lying about (F throws them; staff go to the noise)

const SCENE_PATH := "res://maps/grocery/scenes/grocery_morning.tscn"
const NAVMESH_PATH := "res://maps/grocery/resources/grocery_navmesh.tres"
const PLAYER_SCENE := "res://shared/scenes/player/player.tscn"
const GUARD_SCENE := "res://shared/scenes/npc/guard.tscn"

const X_MIN := -40.0
const X_MAX := 40.0
const Z_MIN := -30.0
const FRONT_Z := 14.0
const Z_MAX := 20.0
const WALL_H := 6.0
const WALL_T := 0.4
const ROOF_T := 0.3
## Height of the exit doorways.
const DOOR_H := 2.9

const C_ROOF := Color(0.45, 0.45, 0.48)
const C_ROOF_TRIM := Color(0.8, 0.78, 0.72)
const C_CANOPY := Color(0.2, 0.5, 0.35)
const C_GLASS := Color(0.6, 0.8, 0.95, 0.22)
const C_FLOOR := Color(0.74, 0.72, 0.66)
const C_STREET := Color(0.42, 0.43, 0.45)
const C_WALL := Color(0.9, 0.87, 0.8)
const C_STOCK_WALL := Color(0.72, 0.68, 0.6)
const C_COUNTER := Color(0.35, 0.5, 0.62)
const C_DOOR := Color(0.3, 0.32, 0.36)
const C_STOCK_DOOR := Color(0.4, 0.3, 0.22)

## Double-sided gondolas along z: centre x of each, and the z spans of its two segments
## (a cross aisle between them at z -12..-8; the north end leaves room for the dairy lane).
const GONDOLA_X := [-30.0, -24.0, -18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0, 24.0, 30.0]
const GONDOLA_SPANS := [[-21.0, -12.0], [-8.0, 1.0]]
## What the aisles sell: theme, sign text and colour. Aisle n lies between gondolas n-1 and n; the
## outer faces of the first and last gondola are the first and last entry.
const AISLES := [
	[&"snacks", "", Color(0.8, 0.45, 0.12)],
	[&"cereal", "CEREAL & BREAKFAST", Color(0.8, 0.52, 0.12)],
	[&"pasta", "PASTA & SAUCES", Color(0.7, 0.2, 0.16)],
	[&"canned", "CANNED FOOD", Color(0.2, 0.45, 0.28)],
	[&"snacks", "SNACKS & CHIPS", Color(0.78, 0.22, 0.16)],
	[&"drinks", "DRINKS", Color(0.14, 0.4, 0.66)],
	[&"baking", "BAKING & SPICES", Color(0.6, 0.38, 0.2)],
	[&"coffee", "COFFEE & TEA", Color(0.36, 0.23, 0.16)],
	[&"cleaning", "HOUSEHOLD", Color(0.15, 0.48, 0.62)],
	[&"care", "PERSONAL CARE", Color(0.56, 0.3, 0.52)],
	[&"pet", "PET CARE", Color(0.22, 0.46, 0.4)],
	[&"drinks", "", Color(0.14, 0.4, 0.66)],
]
const GONDOLA_W := 1.2
const GONDOLA_H := 2.0

const WALL_SHELF_H := 2.6
## Tall shelves against the walls (centre x / z and size x / z). Those along z face +x or -x,
## those along x face +z.
const WALL_SHELVES := [
	{"name": "WestFrontShelves", "x": -39.4, "z": 7.75, "sx": 0.8, "sz": 9.5, "theme": &"baking", "title": "BAKING ESSENTIALS", "colour": Color(0.6, 0.38, 0.2)},
	{"name": "WestDairyShelves", "x": -39.4, "z": -17.5, "sx": 0.8, "sz": 9.0, "theme": &"coffee", "title": "COFFEE & TEA", "colour": Color(0.36, 0.23, 0.16)},
	{"name": "NorthEastShelves", "x": 33.5, "z": -29.4, "sx": 11.0, "sz": 0.8, "theme": &"pasta", "title": "SAUCES & MARINADES", "colour": Color(0.7, 0.2, 0.16)},
	{"name": "EastFrontShelves", "x": 39.4, "z": 7.75, "sx": 0.8, "sz": 9.5, "theme": &"drinks", "title": "DRINKS", "colour": Color(0.14, 0.4, 0.66)},
]

## Where the targets can stand: inside the displays, among the goods (GroceryFixture leaves the
## place free). `pos` is the item's resting point on its board; `yaw` points from it to the open side
## of the furniture (0 = +z, 90 = +x, 180 = -z, -90 = -x); "top" = taken from above.
const LOOT_SPOTS := [
	{"pos": Vector3(-23.6, 1.06, -4.0), "yaw": 90.0}, {"pos": Vector3(-12.4, 1.51, -16.5), "yaw": -90.0},
	{"pos": Vector3(0.4, 0.61, -4.0), "yaw": 90.0}, {"pos": Vector3(12.4, 1.06, -16.5), "yaw": 90.0},
	{"pos": Vector3(23.6, 1.51, -4.0), "yaw": -90.0}, {"pos": Vector3(30.4, 0.61, -16.5), "yaw": 90.0},
	{"pos": Vector3(17.6, 1.06, -4.0), "yaw": -90.0}, {"pos": Vector3(-29.6, 1.06, -16.5), "yaw": 90.0},
	{"pos": Vector3(-39.24, 1.04, 6.0), "yaw": 90.0}, {"pos": Vector3(-39.24, 1.48, -17.5), "yaw": 90.0},
	{"pos": Vector3(33.5, 1.04, -29.24), "yaw": 0.0}, {"pos": Vector3(-37.3, 0.92, -28.1), "yaw": 0.0},
	{"pos": Vector3(17.7, 0.745, -24.2), "yaw": 0.0, "top": true}, {"pos": Vector3(1.3, 0.745, -24.2), "yaw": 0.0, "top": true},
	{"pos": Vector3(-21.48, 0.84, 9.48), "yaw": 0.0, "top": true},
]

## Wall cameras: name, mount, point they look at, view range. Mounted high on the walls; their
## power is the "surveillance" circuit, switched off at SECURITY_SWITCH. An alarm only makes the
## staff come and look (no instant failure).
const CAMERAS := [
	{"name": "BackDoorCam", "title": "BACK DOOR", "pos": Vector3(39.4, 5.3, -6.5), "look": Vector3(30.0, 0.0, -12.0), "range": 14.0, "fov": 55.0},
	{"name": "MeatCam", "title": "MEAT", "pos": Vector3(14.0, 5.3, -29.4), "look": Vector3(14.0, 0.0, -19.0), "range": 15.0, "fov": 60.0},
	{"name": "CrossAisleCam", "title": "CROSS AISLE", "pos": Vector3(-39.4, 5.3, -10.0), "look": Vector3(-25.0, 0.0, -10.0), "range": 17.0, "fov": 45.0},
	{"name": "StockCam", "title": "STOCK ROOM", "pos": Vector3(-13.15, 5.3, -29.4), "look": Vector3(-21.0, 0.0, -27.0), "range": 16.0, "fov": 45.0},
]
## The camera breaker, on the office's west wall (the stock-room side) below StockCam (it sits in the
## camera's blind spot). Faces west (-x).
const SECURITY_SWITCH := Vector3(-13.15, 1.4, -28.4)

## The manager's office: its west partition wall, the safe, and where the staff card and the safe's
## code note can lie (one spot each is drawn per round).
const OFFICE_X := -12.9
const SAFE_X := -9.5
const SAFE_Z := -29.4
const VAULT_SPOT := Vector3(-9.5, 0.64, -29.4)
const CARD_SPOTS := [Vector3(-39.0, 1.5, -27.0), Vector3(-15.6, 1.17, 12.4), Vector3(-38.2, 1.15, -9.0)]
const NOTE_SPOTS := [Vector3(35.0, 1.2, -15.0), Vector3(10.5, 1.17, 11.8), Vector3(28.0, 1.55, 5.5)]

## Things to throw (ItemCatalog ids) and where they lie (the item's resting point).
const DISTRACTIONS := [
	{"name": "BottleProduce", "item": &"bottle", "pos": Vector3(-10.0, 1.03, 5.0)},
	{"name": "HardbackService", "item": &"hardback", "pos": Vector3(-17.0, 1.17, 12.4)},
	{"name": "BottleFreezer", "item": &"bottle", "pos": Vector3(35.0, 1.2, -9.0)},
	{"name": "HardbackStock", "item": &"hardback", "pos": Vector3(-39.0, 1.0, -25.5)},
]

## The exits. Doors in the east wall have yaw 90, in the north wall yaw 0. `zone`: where being counts as "reached the exit"; `out`: the trigger past the doorway.
## The stock-room door stands between two pallet racks, with clear floor on both sides.
const STOCK_DOOR_X := -25.0
const EXITS := [
	{"name": "BackDoor", "title": "Back door", "pos": Vector3(40.0, 1.4, -12.0), "yaw": 90.0, "colour": C_DOOR,
		"zone": Vector3(37.5, 1.5, -12.0), "zone_size": Vector3(4, 3, 5),
		"out": Vector3(41.4, 1.5, -12.0), "out_size": Vector3(2.0, 3.0, 3.0),
		"landing": Vector3(43.0, -0.125, -12.0), "landing_size": Vector3(6.0, 0.25, 8.0)},
	{"name": "StockRoomDoor", "title": "Stock-room door", "pos": Vector3(STOCK_DOOR_X, 1.4, Z_MIN), "yaw": 0.0, "colour": C_STOCK_DOOR,
		"zone": Vector3(STOCK_DOOR_X, 1.5, -27.5), "zone_size": Vector3(5, 3, 4),
		"out": Vector3(STOCK_DOOR_X, 1.5, -31.4), "out_size": Vector3(3.0, 3.0, 2.0),
		"landing": Vector3(STOCK_DOOR_X, -0.125, -33.0), "landing_size": Vector3(8.0, 0.25, 6.0)},
]

## name, role ("staff" / "customer"), speed, [start, end] on the navmesh, wait at each end. A customer
## with "browse" N also stops N times on the way out and on the way back (waits of 5-10 s), facing
## the shelf on one side going out and the other coming back ("side" 1 = its left, -1 = its right).
const WALKERS := [
	{"name": "CashierA", "role": "staff", "speed": 1.4, "points": [Vector3(8.5, 0, 13.05), Vector3(18.5, 0, 13.05)], "wait": 5.0},
	{"name": "CashierB", "role": "staff", "speed": 1.4, "points": [Vector3(22.5, 0, 13.05), Vector3(32.5, 0, 13.05)], "wait": 5.0},
	{"name": "FrontStaff", "role": "staff", "speed": 2.0, "points": [Vector3(-36, 0, 1.9), Vector3(36, 0, 1.9)], "wait": 1.5},
	{"name": "CrossAisleStaff", "role": "staff", "speed": 2.0, "points": [Vector3(-34, 0, -10), Vector3(32, 0, -10)], "wait": 2.0},
	{"name": "StockStaffA", "role": "staff", "speed": 1.9, "points": [Vector3(-36, 0, -25.8), Vector3(-14.8, 0, -25.8)], "wait": 3.0},
	{"name": "ShopperAisle3", "role": "customer", "speed": 1.3, "points": [Vector3(-15, 0, 0), Vector3(-15, 0, -20)], "wait": 2.5, "browse": 3, "side": 1.0},
	{"name": "ShopperAisle7", "role": "customer", "speed": 1.3, "points": [Vector3(9, 0, 0), Vector3(9, 0, -20)], "wait": 3.0, "browse": 3, "side": -1.0},
	{"name": "ShopperAisle10", "role": "customer", "speed": 1.1, "points": [Vector3(27, 0, 0), Vector3(27, 0, -20)], "wait": 3.5, "browse": 4, "side": 1.0},
	{"name": "ShopperProduceA", "role": "customer", "speed": 1.1, "points": [Vector3(-36, 0, 3.5), Vector3(-10, 0, 3.5)], "wait": 3.0, "browse": 5, "side": 1.0},
	{"name": "ShopperDeli", "role": "customer", "speed": 1.1, "points": [Vector3(-34, 0, -11), Vector3(-34, 0, 1)], "wait": 4.0, "browse": 2, "side": 1.0},
	{"name": "ShopperFreezer", "role": "customer", "speed": 1.1, "points": [Vector3(37.2, 0, -24), Vector3(37.2, 0, -2)], "wait": 4.0, "browse": 4, "side": -1.0},
	{"name": "ShopperQueue", "role": "customer", "speed": 1.0, "points": [Vector3(8, 0, 9.5), Vector3(32, 0, 9.5)], "wait": 4.0},
]

var _level: Node3D
var _materials := {}
var _bodies := 0
var _fixtures := 0


func _init() -> void:
	_build.call_deferred()


func _build() -> void:
	_level = Node3D.new()
	_level.name = "GroceryMorning"
	_add_environment()
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	region.navigation_mesh = _new_navmesh()
	_add(_level, region)
	_add_shell(region)
	_add_furniture(region)
	_add_street_view()
	_add_back_lots()
	_add_roof()

	# Bake from the static colliders (needs the level in the tree), then take it out again so
	# the runtime systems added below do not start while the tool runs.
	root.add_child(_level)
	region.bake_navigation_mesh(false)
	var nav_mesh := region.navigation_mesh
	if nav_mesh.get_polygon_count() == 0:
		push_error("Bake produced an empty navigation mesh.")
		quit(1)
		return
	_seat_navmesh_on_floor(nav_mesh)
	if not _save(nav_mesh, NAVMESH_PATH):
		quit(1)
		return
	nav_mesh.take_over_path(NAVMESH_PATH)
	root.remove_child(_level)

	_add_loot_spots()
	_add_walkers()
	_add_player()
	_add_systems()
	_add_gameplay()
	_add_security()
	_add_distractions()
	_add_vault()
	_add_doors_and_triggers()

	var packed := PackedScene.new()
	var error := packed.pack(_level)
	if error != OK:
		push_error("Could not pack the scene (error %d)." % error)
		quit(1)
		return
	if not _save(packed, SCENE_PATH):
		quit(1)
		return
	print("Built %s: %d solid pieces; navmesh %d polygons, %d vertices -> %s" % [
		SCENE_PATH, _bodies, nav_mesh.get_polygon_count(), nav_mesh.get_vertices().size(), NAVMESH_PATH])
	_level.free()
	quit(0)


## The bake leaves the walkable surface about 2 cell heights above the floor (0.5 m here). The
## guards' path corners would then sit a full path_desired_distance above them and never count
## as reached, so the guards' stuck detection would fire on every long walk. Lower the whole
## mesh onto the floor (y = 0), as the hand-made Museum navmesh is.
func _seat_navmesh_on_floor(nav_mesh: NavigationMesh) -> void:
	var vertices := nav_mesh.get_vertices()
	var lowest := INF
	for v in vertices:
		lowest = minf(lowest, v.y)
	for i in vertices.size():
		vertices[i].y -= lowest
	nav_mesh.set_vertices(vertices)


func _save(resource: Resource, path: String) -> bool:
	var uid := ResourceLoader.get_resource_uid(path) if FileAccess.file_exists(path) else ResourceUID.INVALID_ID
	var error := ResourceSaver.save(resource, path, ResourceSaver.FLAG_CHANGE_PATH)
	if error != OK:
		push_error("Could not save %s (error %d)." % [path, error])
		return false
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(path, uid)
	return true


# --- Helpers --------------------------------------------------------------------------------

func _add(parent: Node, node: Node) -> Node:
	node.owner = null
	parent.add_child(node)
	node.owner = _level
	return node


func _material(colour: Color) -> StandardMaterial3D:
	if not _materials.has(colour):
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		m.roughness = 0.85
		if colour.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.1
		_materials[colour] = m
	return _materials[colour]


## A solid box: StaticBody3D (layer 1) with "Mesh" and "Shape". `centre` is the box centre.
func _box(parent: Node, node_name: String, centre: Vector3, size: Vector3, colour: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = centre
	_add(parent, body)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _material(colour)
	_add(body, mi)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	_add(body, cs)
	_bodies += 1
	return body


## A piece of shop furniture: a plain collision box (what the navmesh, the NPCs' sight and the player
## know of it) with a GroceryFixture "Look" in it. `dims` is length, height, depth; `at` is on the
## floor; `yaw` (a multiple of 90) turns its front from +z: 90 faces +x, -90 faces -x.
func _furniture(parent: Node, node_name: String, kind: StringName, at: Vector3, dims: Vector3, yaw := 0.0, look := {}) -> StaticBody3D:
	var turned := absf(fmod(yaw, 180.0)) > 45.0
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at + Vector3(0, dims.y / 2.0, 0)
	_add(parent, body)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var shape := BoxShape3D.new()
	shape.size = Vector3(dims.z, dims.y, dims.x) if turned else dims
	cs.shape = shape
	_add(body, cs)
	# Keep the goods off the places where a target may stand.
	var to_local := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at).affine_inverse()
	var clear := PackedVector3Array()
	for spot in LOOT_SPOTS:
		var p: Vector3 = to_local * (spot.pos as Vector3)
		if absf(p.x) < dims.x / 2.0 and absf(p.z) < dims.z / 2.0 and p.y >= 0.0 and p.y < dims.y:
			clear.append(p)
	if not clear.is_empty():
		look = look.duplicate()
		look["clear"] = clear
	_fixture(body, "Look", kind, Vector3(0, -dims.y / 2.0, 0), dims, yaw, look)
	_bodies += 1
	return body


## Only the look, without collision.
func _fixture(parent: Node, node_name: String, kind: StringName, at: Vector3, dims: Vector3, yaw := 0.0, look := {}) -> void:
	var fixture := GroceryFixture.new()
	fixture.name = node_name
	fixture.kind = kind
	fixture.size = dims
	_fixtures += 1
	fixture.seed_value = _fixtures
	for key in look:
		fixture.set(key, look[key])
	fixture.position = at
	fixture.rotation_degrees.y = yaw
	_add(parent, fixture)


## A visual-only box (no collision, so it takes no part in the navmesh).
func _deco(parent: Node, node_name: String, centre: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = centre
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _material(colour)
	_add(parent, mi)
	return mi


## Text on a sign. `yaw` turns it: 0 faces +z (south), 180 faces -z, 90 faces +x, -90 faces -x.
func _label(parent: Node, node_name: String, text: String, at: Vector3, size: int, pixel: float, yaw := 0.0, colour := Color.WHITE) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.font_size = size
	label.pixel_size = pixel
	label.outline_size = 0
	label.modulate = colour
	label.position = at
	label.rotation_degrees = Vector3(0, yaw, 0)
	_add(parent, label)


## A wall along x at depth z from x0 to x1, or along z at x from z0 to z1.
func _wall_x(parent: Node, node_name: String, z: float, x0: float, x1: float, colour := C_WALL) -> void:
	_box(parent, node_name, Vector3((x0 + x1) / 2.0, WALL_H / 2.0, z), Vector3(x1 - x0, WALL_H, WALL_T), colour)


func _wall_z(parent: Node, node_name: String, x: float, z0: float, z1: float, colour := C_WALL) -> void:
	_box(parent, node_name, Vector3(x, WALL_H / 2.0, (z0 + z1) / 2.0), Vector3(WALL_T, WALL_H, z1 - z0), colour)


func _new_navmesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_height = 2.0
	nm.agent_radius = 0.5
	nm.agent_max_climb = 0.25
	nm.agent_max_slope = 45.0
	nm.region_min_size = 1.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	return nm


func _add_environment() -> void:
	# Morning: bright sky, warm sun from the east. The roof shuts the sun out, so the shop is
	# lit by strong ambient light (the project uses the Compatibility renderer, which has a
	# small per-mesh light limit, so there are no ceiling omni lights).
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.38, 0.6, 0.9)
	sky_material.sky_horizon_color = Color(0.82, 0.88, 0.95)
	sky_material.ground_horizon_color = Color(0.75, 0.75, 0.72)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Mostly neutral: light taken from the blue sky alone tinted everything indoors blue.
	env.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.ambient_light_sky_contribution = 0.25
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	_add(_level, we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -70, 0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	_add(_level, sun)
	# The ceiling lights' share, as two shadowless directional lights (they cost no per-mesh light):
	# one from above that shapes the goods, one weak bounce off the floor for the ceiling.
	for light in [["CeilingLight", Vector3(-62, 28, 0), 0.5], ["FloorBounce", Vector3(70, -20, 0), 0.22]]:
		var fill := DirectionalLight3D.new()
		fill.name = light[0]
		fill.rotation_degrees = light[1]
		fill.light_color = Color(1.0, 0.97, 0.91)
		fill.light_energy = light[2]
		fill.light_specular = 0.2
		fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		_add(_level, fill)


# --- Geometry -------------------------------------------------------------------------------

func _add_shell(region: Node3D) -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	_add(region, shell)
	var width := X_MAX - X_MIN
	var depth := Z_MAX - Z_MIN
	var ground := _box(shell, "Floor", Vector3(0, -0.125, (Z_MIN + Z_MAX) / 2.0), Vector3(width, 0.25, depth), C_FLOOR)
	(ground.get_node("Mesh") as MeshInstance3D).material_override = GroceryMeshes.tiles(Color(0.8, 0.78, 0.73), Color(0.77, 0.75, 0.7), Color(0.62, 0.6, 0.56), Vector2(0.8, 0.8))
	_box(shell, "StreetPaving", Vector3(0, -0.12, (FRONT_Z + Z_MAX) / 2.0), Vector3(width, 0.26, Z_MAX - FRONT_Z), C_STREET)
	# Outer walls: the east wall has the back-door gap (z -13.2..-10.8), the north wall the
	# stock-room door gap (2.4 m wide, round STOCK_DOOR_X).
	_wall_z(shell, "WestWall", X_MIN, Z_MIN, Z_MAX)
	_wall_z(shell, "EastWallA", X_MAX, Z_MIN, -13.2)
	_wall_z(shell, "EastWallB", X_MAX, -10.8, Z_MAX)
	_wall_x(shell, "NorthWallA", Z_MIN, X_MIN, STOCK_DOOR_X - 1.2)
	_wall_x(shell, "NorthWallB", Z_MIN, STOCK_DOOR_X + 1.2, X_MAX)
	# Over the doorways the wall goes on up to the roof.
	_box(shell, "BackDoorLintel", Vector3(X_MAX, (DOOR_H + WALL_H) / 2.0, -12.0), Vector3(WALL_T, WALL_H - DOOR_H, 2.4), C_WALL)
	_box(shell, "StockDoorLintel", Vector3(STOCK_DOOR_X, (DOOR_H + WALL_H) / 2.0, Z_MIN), Vector3(2.4, WALL_H - DOOR_H, WALL_T), C_WALL)
	# The street side is a kerb-high barrier so the street stays in view (the player cannot cross it).
	_box(shell, "StreetBarrier", Vector3(0, 0.6, Z_MAX), Vector3(width, 1.2, WALL_T), C_WALL)
	# Front wall with the open entrance (x -3..3): solid piers, and shop windows between them.
	for pier in [[X_MIN, -38.0], [-23.0, -21.0], [-6.0, -3.0], [3.0, 6.0], [21.0, 23.0], [38.0, X_MAX]]:
		_wall_x(shell, "FrontPier_%d" % int(pier[0]), FRONT_Z, pier[0], pier[1])
	for span in [[-38.0, -23.0], [-21.0, -6.0], [6.0, 21.0], [23.0, 38.0]]:
		var cx: float = (span[0] + span[1]) / 2.0
		var w: float = span[1] - span[0]
		_box(shell, "WindowSill_%d" % int(cx), Vector3(cx, 0.45, FRONT_Z), Vector3(w, 0.9, WALL_T), C_WALL)
		_box(shell, "WindowGlass_%d" % int(cx), Vector3(cx, 1.95, FRONT_Z), Vector3(w, 2.1, 0.1), C_GLASS)
		_box(shell, "WindowHead_%d" % int(cx), Vector3(cx, (3.0 + WALL_H) / 2.0, FRONT_Z), Vector3(w, WALL_H - 3.0, WALL_T), C_WALL)
	# Stock room (x -40..-6, z -30..-24): south wall with a door gap (x -17..-13), east wall.
	_wall_x(shell, "StockSouthWallA", -24.0, X_MIN, -17.0, C_STOCK_WALL)
	_wall_x(shell, "StockSouthWallB", -24.0, -13.0, -6.0, C_STOCK_WALL)
	_wall_z(shell, "StockEastWall", -6.0, Z_MIN, -24.0, C_STOCK_WALL)
	# Manager's office (x -12.9..-6): a partition with a door gap (z -27..-25) under a lintel.
	_wall_z(shell, "OfficeWallA", OFFICE_X, Z_MIN, -27.0, C_STOCK_WALL)
	_wall_z(shell, "OfficeWallB", OFFICE_X, -25.0, -24.0, C_STOCK_WALL)
	_box(shell, "OfficeLintel", Vector3(OFFICE_X, (2.8 + WALL_H) / 2.0, -26.0), Vector3(WALL_T, WALL_H - 2.8, 2.0), C_STOCK_WALL)


func _add_furniture(region: Node3D) -> void:
	var f := Node3D.new()
	f.name = "Furniture"
	_add(region, f)
	_add_gondolas(f)
	_add_produce(f)
	_add_walls_and_counters(f)
	_add_stock_room(f)
	_add_office(f)
	_add_checkout(f, 11.8)
	_add_front_end(f)


## Double-sided shelving along z, each side stocked for the aisle it faces, and the aisle signs.
func _add_gondolas(f: Node3D) -> void:
	for i in GONDOLA_X.size():
		var x: float = GONDOLA_X[i]
		for s in GONDOLA_SPANS.size():
			var z0: float = GONDOLA_SPANS[s][0]
			var z1: float = GONDOLA_SPANS[s][1]
			_furniture(f, "Gondola_%d_%d" % [i, s], &"gondola", Vector3(x, 0, (z0 + z1) / 2.0), Vector3(z1 - z0, GONDOLA_H, GONDOLA_W), 90.0,
				{"theme": AISLES[i + 1][0], "theme_back": AISLES[i][0], "accent": AISLES[i + 1][2]})
		# Aisle sign hanging over the front end of each aisle between two gondolas.
		if i < GONDOLA_X.size() - 1:
			var ax: float = x + 3.0
			var number := i + 1
			for hx in [-0.9, 0.9]:
				_deco(f, "SignHanger_%d_%d" % [number, int(hx * 10)], Vector3(ax + hx, WALL_H - 0.7, 1.6), Vector3(0.04, 1.4, 0.04), Color(0.6, 0.62, 0.65))
			_deco(f, "AisleSign_%d" % number, Vector3(ax, WALL_H - 1.75, 1.6), Vector3(2.7, 0.8, 0.08), Color(0.13, 0.17, 0.2))
			_deco(f, "AisleBand_%d" % number, Vector3(ax, WALL_H - 2.0, 1.6), Vector3(2.7, 0.3, 0.09), AISLES[number][2])
			for side in 2:
				var off := 0.06 if side == 0 else -0.06
				_label(f, "AisleText_%d_%d" % [number, side], "AISLE %d" % number, Vector3(ax, WALL_H - 1.6, 1.6 + off), 64, 0.0045, side * 180.0)
				_label(f, "AisleGoods_%d_%d" % [number, side], AISLES[number][1], Vector3(ax, WALL_H - 2.0, 1.6 + off), 64, 0.0026, side * 180.0)


func _add_produce(f: Node3D) -> void:
	var n := 0
	for ix in [-34.0, -28.0, -22.0, -16.0, -10.0]:
		for iz in [5.0, 9.0]:
			_furniture(f, "ProduceTable_%d" % n, &"produce", Vector3(ix, 0, iz), Vector3(4.2, 0.9, 1.8), 0.0, {"seed_value": n})
			n += 1
	_label(f, "ProduceSign", "FRESH PRODUCE", Vector3(-22.0, WALL_H - 1.5, 11.0), 96, 0.01, 0.0, Color(0.16, 0.42, 0.2))
	# Seasonal pallet displays on the east side of the front end.
	var offers := [["HONEY\n2 FOR $5", Color(0.85, 0.6, 0.12)], ["TOMATO\nJUICE $1.99", Color(0.75, 0.2, 0.16)],
		["SPARKLING\nWATER $0.99", Color(0.18, 0.45, 0.7)], ["GREEN TEA\n-20%", Color(0.25, 0.52, 0.28)]]
	for p in 4:
		_furniture(f, "PalletDisplay_%d" % p, &"pallet", Vector3(12.0 + p * 8.0, 0, 5.5), Vector3(3.0, 1.5, 1.2), 0.0, {"title": offers[p][0], "accent": offers[p][1]})


func _add_walls_and_counters(f: Node3D) -> void:
	for ws in WALL_SHELVES:
		var along_z: bool = ws.sz > ws.sx
		var yaw := (90.0 if ws.x < 0.0 else -90.0) if along_z else 0.0
		_furniture(f, ws.name, &"wall_shelf", Vector3(ws.x, 0, ws.z), Vector3(maxf(ws.sx, ws.sz), WALL_SHELF_H, minf(ws.sx, ws.sz)), yaw,
			{"theme": ws.theme, "title": ws.title, "accent": ws.colour})
	# Dairy cases along the stock-room wall (a gap at x -17..-13 for the door), freezers on the
	# east wall (a gap at z -13.2..-10.8 for the back door) and a freezer island.
	var dairy := {"theme": &"dairy", "title": "DAIRY & EGGS", "accent": Color(0.16, 0.42, 0.66)}
	var frozen := {"theme": &"frozen", "title": "FROZEN FOOD", "accent": Color(0.12, 0.3, 0.52)}
	_furniture(f, "DairyCaseA", &"cooler", Vector3(-27.75, 0, -23.4), Vector3(19.5, 2.2, 1.0), 0.0, dairy)
	_furniture(f, "DairyCaseB", &"cooler", Vector3(-10.0, 0, -23.4), Vector3(4.0, 2.2, 1.0), 0.0, dairy)
	_furniture(f, "FreezerA", &"cooler", Vector3(39.2, 0, -20.0), Vector3(11.6, 2.2, 1.2), -90.0, frozen)
	_furniture(f, "FreezerB", &"cooler", Vector3(39.2, 0, -5.0), Vector3(8.0, 2.2, 1.2), -90.0, frozen)
	_furniture(f, "FreezerIsland", &"freezer_island", Vector3(35.0, 0, -12.0), Vector3(16.0, 1.2, 1.6), 90.0, frozen)
	# Deli and bakery counter on the west wall, with the bread shelves behind it.
	_furniture(f, "DeliCounter", &"counter", Vector3(-38.2, 0, -5.0), Vector3(14.0, 1.1, 1.2), 90.0, {"theme": &"deli", "accent": Color(0.5, 0.33, 0.2)})
	_fixture(f, "BreadWall", &"bread_wall", Vector3(X_MIN + WALL_T / 2.0, 0, -5.0), Vector3(13.6, 3.0, 0.34), 90.0, {"title": "FRESH BREAD DAILY"})
	_add_meat_and_seafood(f)
	# Department signs.
	_label(f, "DeliSign", "DELI & BAKERY", Vector3(-39.7, WALL_H - 1.6, -5.0), 96, 0.01, 90.0, Color(0.36, 0.22, 0.13))
	_label(f, "DairySign", "DAIRY", Vector3(-27.0, WALL_H - 2.6, -22.8), 96, 0.01, 0.0, Color(0.12, 0.33, 0.55))
	_label(f, "FrozenSign", "FROZEN", Vector3(39.7, WALL_H - 2.6, -20.0), 96, 0.01, -90.0, Color(0.1, 0.25, 0.45))


## The meat and seafood department along the north wall: the seafood counter (x 2..11) and the
## butcher's (x 11..26) under one awning, a lobster tank and a chiller to their west, and four open
## chilled islands on a checkered floor in front, low enough (0.95 m) to see over standing up.
func _add_meat_and_seafood(f: Node3D) -> void:
	var teal := Color(0.12, 0.42, 0.47)
	var red := Color(0.61, 0.16, 0.15)
	_furniture(f, "SeafoodCounter", &"counter", Vector3(6.5, 0, -28.8), Vector3(9.0, 1.1, 1.2), 0.0, {"theme": &"seafood", "accent": teal})
	_furniture(f, "MeatCounter", &"counter", Vector3(18.5, 0, -28.8), Vector3(15.0, 1.1, 1.2), 0.0, {"theme": &"meat", "accent": red})
	_fixture(f, "ButcherWall", &"butcher_wall", Vector3(14.0, 0, Z_MIN + WALL_T / 2.0), Vector3(24.0, 5.0, 1.0), 0.0, {"title": "MEAT & SEAFOOD", "split": 9.0})
	_furniture(f, "LobsterTank", &"tank", Vector3(-0.4, 0, -29.3), Vector3(3.0, 2.0, 0.9), 0.0, {"title": "LIVE LOBSTER", "accent": teal})
	_furniture(f, "ChilledMeatCase", &"cooler", Vector3(-4.0, 0, -29.25), Vector3(3.2, 2.2, 1.0), 0.0, {"theme": &"chilled_meat", "title": "BACON & HAM", "accent": red})
	for i in 4:
		var fish := i == 0
		_furniture(f, "ChilledIsland_%d" % i, &"bunker", Vector3(2.5 + i * 7.0, 0, -24.6), Vector3(4.6, 0.95, 1.5), 0.0,
			{"theme": &"seafood" if fish else &"meat", "title": "FRESH SEAFOOD" if fish else "FRESH MEAT", "accent": teal if fish else red})
	var floor_tiles := _deco(f, "MeatFloor", Vector3(10.2, 0.006, -25.4), Vector3(32.0, 0.012, 7.2), Color.WHITE)
	floor_tiles.material_override = GroceryMeshes.tiles(Color(0.86, 0.85, 0.81), Color(0.42, 0.47, 0.49), Color(0.55, 0.55, 0.53), Vector2(0.6, 0.6))


func _add_stock_room(f: Node3D) -> void:
	for rx in [-36.4, -30.6, -20.4]:
		_furniture(f, "PalletRack_%d" % int(rx), &"rack", Vector3(rx, 0, -28.6), Vector3(5.0, 2.4, 1.4))
	for crate in [["StockCrateA", Vector3(-16.5, 0, -29.2)], ["StockCrateB", Vector3(-15.2, 0, -29.2)], ["StockCrateC", Vector3(-15.85, 1.0, -29.2)], ["StockCrateD", Vector3(-39.0, 0, -25.5)]]:
		_furniture(f, crate[0], &"crate", crate[1], Vector3.ONE)
	_furniture(f, "StockCrateE", &"crate", Vector3(-39.0, 0, -27.0), Vector3(1.6, 1.5, 1.0))


## The manager's office furniture: desk, chair, filing cabinets, rug, a sign over the door, and the
## safe's shell (an open-fronted box; its door and keypad are added at run time by _add_vault).
func _add_office(f: Node3D) -> void:
	var wood := Color(0.4, 0.28, 0.2)
	var desk := _box(f, "ManagerDesk", Vector3(-6.9, 0.4, -26.6), Vector3(1.0, 0.8, 2.4), wood)
	_deco(desk, "Top", Vector3(0, 0.42, 0), Vector3(1.1, 0.05, 2.5), Color(0.55, 0.4, 0.28))
	_deco(desk, "Monitor", Vector3(0.15, 0.7, -0.5), Vector3(0.08, 0.35, 0.55), Color(0.12, 0.13, 0.15))
	_deco(f, "ManagerChair", Vector3(-8.1, 0.5, -26.6), Vector3(0.6, 0.9, 0.6), Color(0.15, 0.17, 0.2))
	_box(f, "FilingCabinetA", Vector3(-12.1, 0.7, -29.55), Vector3(0.7, 1.4, 0.5), Color(0.5, 0.52, 0.56))
	_box(f, "FilingCabinetB", Vector3(-11.3, 0.7, -29.55), Vector3(0.7, 1.4, 0.5), Color(0.5, 0.52, 0.56))
	_deco(f, "OfficeRug", Vector3(-9.4, 0.012, -26.8), Vector3(4.0, 0.02, 3.0), Color(0.45, 0.2, 0.22))
	_label(f, "OfficeSign", "MANAGER'S OFFICE", Vector3(-13.15, 3.3, -26.0), 64, 0.0045, -90.0)
	var steel := Color(0.25, 0.27, 0.3)
	_box(f, "SafeBack", Vector3(SAFE_X, 0.6, SAFE_Z - 0.35), Vector3(1.0, 1.2, 0.1), steel)
	_box(f, "SafeLeft", Vector3(SAFE_X - 0.45, 0.6, SAFE_Z + 0.05), Vector3(0.1, 1.2, 0.7), steel)
	_box(f, "SafeRight", Vector3(SAFE_X + 0.45, 0.6, SAFE_Z + 0.05), Vector3(0.1, 1.2, 0.7), steel)
	_box(f, "SafeTop", Vector3(SAFE_X, 1.15, SAFE_Z), Vector3(1.0, 0.1, 0.8), steel)
	_box(f, "SafeBottom", Vector3(SAFE_X, 0.05, SAFE_Z), Vector3(1.0, 0.1, 0.8), steel)
	_deco(f, "SafeShelf", Vector3(SAFE_X, 0.62, SAFE_Z + 0.05), Vector3(0.8, 0.04, 0.7), Color(0.4, 0.42, 0.46))


## Four checkout lanes at depth `z`: base, belt, register, sign. Cashiers walk behind them
## (z + 0.5 .. z + 2.0). Only the counter bases are solid; everything on top is visual.
func _add_checkout(f: Node3D, z: float) -> void:
	var lanes := [{"x": 10.0, "n": 1}, {"x": 17.0, "n": 2}, {"x": 24.0, "n": 3}, {"x": 31.0, "n": 4}]
	for lane in lanes:
		var x: float = lane.x
		var base := _box(f, "CheckoutCounter%d" % lane.n, Vector3(x, 0.55, z), Vector3(5.0, 1.1, 1.0), C_COUNTER)
		_deco(base, "Top", Vector3(0, 0.58, 0), Vector3(5.2, 0.08, 1.2), Color(0.85, 0.8, 0.7))
		_deco(base, "Belt", Vector3(-0.6, 0.65, -0.1), Vector3(3.1, 0.05, 0.62), Color(0.1, 0.1, 0.12))
		_deco(base, "RailFront", Vector3(-0.6, 0.7, -0.44), Vector3(3.1, 0.06, 0.04), Color(0.7, 0.72, 0.75))
		_deco(base, "RailBack", Vector3(-0.6, 0.7, 0.24), Vector3(3.1, 0.06, 0.04), Color(0.7, 0.72, 0.75))
		_deco(base, "DividerBar", Vector3(1.05, 0.72, -0.15), Vector3(0.05, 0.1, 0.5), Color(0.9, 0.5, 0.1))
		_deco(base, "Register", Vector3(1.8, 0.78, 0.2), Vector3(0.55, 0.34, 0.45), Color(0.25, 0.27, 0.3))
		var screen := _deco(base, "Screen", Vector3(1.8, 1.08, 0.3), Vector3(0.42, 0.26, 0.04), Color(0.15, 0.4, 0.55))
		screen.rotation_degrees = Vector3(20, 0, 0)
		_deco(base, "CardReader", Vector3(1.8, 0.66, -0.2), Vector3(0.14, 0.04, 0.2), Color(0.12, 0.12, 0.14))
		_deco(base, "GumDisplay", Vector3(2.15, 0.72, -0.35), Vector3(0.32, 0.18, 0.14), Color(0.2, 0.7, 0.45))
		_deco(base, "BagHolder", Vector3(2.35, 0.8, 0.1), Vector3(0.05, 0.4, 0.2), Color(0.8, 0.8, 0.8))
		for side in [-2.2, 2.2]:
			_deco(base, "SignPole_%d" % int(side * 10), Vector3(side, 2.8, 0.0), Vector3(0.07, 4.5, 0.07), Color(0.6, 0.62, 0.65))
		_deco(base, "SignBoard", Vector3(0, 4.9, 0.0), Vector3(1.6, 0.55, 0.1), Color(0.15, 0.45, 0.3))
		_label(base, "SignText", "CHECKOUT %d" % lane.n, Vector3(0, 4.9, -0.07), 64, 0.0035, 180.0)
	_deco(f, "QueueMark", Vector3(20.5, 0.005, z - 2.4), Vector3(28.0, 0.01, 0.12), Color(0.95, 0.75, 0.15))


## Entrance mat, a lit ENTRANCE header over the front opening, baskets, a customer service desk and a row of shopping carts.
func _add_front_end(f: Node3D) -> void:
	_deco(f, "EntranceMat", Vector3(0, 0.01, 12.4), Vector3(5.6, 0.02, 2.4), Color(0.25, 0.25, 0.28))
	_deco(f, "EntranceHeader", Vector3(0, 3.3, FRONT_Z), Vector3(6.0, 0.5, 0.4), Color(0.3, 0.33, 0.38))
	var entrance_lamp := StandardMaterial3D.new()
	entrance_lamp.albedo_color = Color(0.15, 0.55, 0.3)
	entrance_lamp.emission_enabled = true
	entrance_lamp.emission = Color(0.15, 0.7, 0.35)
	entrance_lamp.emission_energy_multiplier = 1.2
	var entrance_board := _deco(f, "EntranceBoard", Vector3(0, 3.3, FRONT_Z - 0.22), Vector3(3.0, 0.36, 0.06), Color(0.15, 0.55, 0.3))
	entrance_board.material_override = entrance_lamp
	_label(f, "EntranceText", "ENTRANCE", Vector3(0, 3.3, FRONT_Z - 0.26), 72, 0.0045, 180.0)
	_label(f, "EntranceTextOutside", "WELCOME", Vector3(0, 3.3, FRONT_Z + 0.22), 72, 0.0045)
	for i in 4:
		_deco(f, "BasketStack%d" % i, Vector3(-4.6, 0.2 + i * 0.11, 13.0), Vector3(0.42, 0.14, 0.3), Color(0.85, 0.2, 0.15))
	var desk := _box(f, "ServiceDesk", Vector3(-17.0, 0.55, 12.4), Vector3(5.0, 1.1, 1.2), C_COUNTER)
	_deco(desk, "Top", Vector3(0, 0.58, 0), Vector3(5.2, 0.08, 1.4), Color(0.85, 0.8, 0.7))
	_deco(f, "ServiceSignBoard", Vector3(-17.0, 3.6, 12.4), Vector3(3.2, 0.7, 0.1), Color(0.15, 0.4, 0.55))
	_label(f, "ServiceSignText", "CUSTOMER SERVICE", Vector3(-17.0, 3.6, 12.33), 64, 0.0035, 180.0)
	_fixture(f, "Carts", &"carts", Vector3(-8.2, 0, 13.1), Vector3(3.6, 1.0, 0.6), 0.0, {"accent": Color(0.15, 0.45, 0.3)})


# --- Runtime content (added outside the tree, after the bake) --------------------------------

func _add_loot_spots() -> void:
	var spots := Node3D.new()
	spots.name = "LootSpots"
	_add(_level, spots)
	for i in LOOT_SPOTS.size():
		var m := Marker3D.new()
		m.name = "Spot%d" % i
		m.position = LOOT_SPOTS[i].pos
		m.rotation_degrees.y = LOOT_SPOTS[i].yaw
		if LOOT_SPOTS[i].get("top", false):
			m.set_meta("open", "top")
		_add(spots, m)
		m.add_to_group("loot_spots", true)


func _add_walkers() -> void:
	var holder := Node3D.new()
	holder.name = "Walkers"
	_add(_level, holder)
	for w in WALKERS:
		var route := Node3D.new()
		route.name = "%sRoute" % w.name
		route.set_script(load("res://shared/scripts/npc/patrol_route.gd"))
		route.set("loop", true)
		route.set("debug_color", Color(0.3, 0.9, 0.4) if w.role == "staff" else Color(0.95, 0.75, 0.2))
		_add(holder, route)
		for stop in _stops(w):
			var point := Marker3D.new()
			point.name = "Point%d" % route.get_child_count()
			point.set_script(load("res://shared/scripts/npc/patrol_point.gd"))
			point.position = stop.pos
			point.set("wait_time", stop.wait)
			_add(route, point)
			if stop.has("look"):
				point.set_meta("look_at", stop.look)
		var walker := (load(GUARD_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		var is_staff: bool = w.role == "staff"
		walker.set_script(load("res://maps/grocery/scripts/grocery_staff.gd" if is_staff else "res://maps/grocery/scripts/shopper.gd"))
		walker.name = w.name
		walker.position = w.points[0] + Vector3(0, 0.05, 0)
		var to: Vector3 = w.points[1] - w.points[0]
		walker.rotation.y = atan2(-to.x, -to.z)
		walker.set("patrol_route", route)
		walker.set("patrol_speed", w.speed)
		holder.add_child(walker)
		walker.owner = _level
		if not is_staff:
			walker.set("investigate_speed", w.speed)
			var vision := walker.get_node("Vision")
			vision.set("detection_distance", 12.0)
			vision.set("fov_degrees", 100.0)


## A walker's route stops: its two ends and, for a browsing customer, stops on the way out and back.
func _stops(w: Dictionary) -> Array:
	var a: Vector3 = w.points[0]
	var b: Vector3 = w.points[1]
	var stops: Array = [{"pos": a, "wait": w.wait}]
	if w.has("browse"):
		var n: int = w.browse
		var side: float = w.side
		var dir := (b - a).normalized()
		var perp := Vector3(-dir.z, 0, dir.x) * side
		var out: Array = []
		for k in n:
			var pos := a.lerp(b, (k + 0.5) / n)
			out.append({"pos": pos, "look": pos + perp * 3.0, "wait": 5.0 + (k * 2 + int(absf(a.x))) % 6})
		stops.append_array(out)
		stops.append({"pos": b, "wait": w.wait})
		for k in range(n - 1, -1, -1):
			var back: Dictionary = out[k].duplicate()
			back.look = back.pos - perp * 3.0
			back.wait = 5.0 + (k * 3 + int(absf(b.x))) % 6
			stops.append(back)
	else:
		stops.append({"pos": b, "wait": w.wait})
	return stops


func _add_player() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	player.name = "Player"
	player.position = Vector3(0, 0, 17.0)
	# This map's movement tuning (overrides on the shared player; other maps keep 3.5 / 5.5 / 1.8):
	# a store this big is a long way on foot, and sprinting is limited by the stamina bar instead.
	player.set("walk_speed", 4.2)
	player.set("sprint_speed", 6.5)
	player.set("crouch_speed", 2.2)
	player.set("use_stamina", true)
	player.set("use_inventory", true)
	_level.add_child(player)
	player.owner = _level


func _add_systems() -> void:
	_add_scripted("StealthDirector", Node.new(), "res://shared/scripts/stealth/stealth_director.gd")
	_add_scripted("StealthHud", CanvasLayer.new(), "res://maps/grocery/scripts/grocery_stealth_hud.gd")
	_add_scripted("NoiseSystem", Node3D.new(), "res://shared/scripts/noise/noise_system.gd")
	_add_scripted("ObjectiveHud", CanvasLayer.new(), "res://maps/grocery/scripts/grocery_objective_hud.gd")
	_add_scripted("GameFlow", Node.new(), "res://shared/scripts/game/game_flow.gd")
	_add_scripted("GameMenus", CanvasLayer.new(), "res://shared/scripts/ui/game_menus.gd")
	_add_scripted("AudioDirector", Node.new(), "res://shared/scripts/presentation/audio_director.gd")


func _add_scripted(node_name: String, node: Node, script_path: String, parent: Node = null) -> Node:
	node.name = node_name
	node.set_script(load(script_path))
	return _add(parent if parent else _level, node)


func _add_gameplay() -> void:
	var gameplay := Node3D.new()
	gameplay.name = "Gameplay"
	_add(_level, gameplay)
	var manager := _add_scripted("ObjectiveManager", Node.new(), "res://features/objectives/objective_manager.gd", gameplay)
	# Placeholder titles; GroceryHeist.setup()s the real flow (with the drawn item) at run time.
	manager.set("objectives", GroceryHeist.build_objectives(["item 1", "item 2", "item 3"]))
	_add_scripted("CheckpointManager", Node.new(), "res://features/checkpoints/checkpoint_manager.gd", gameplay)
	for i in GroceryHeist.COUNT:
		var loot := Loot.new()
		loot.name = "Loot%d" % i
		loot.position = LOOT_SPOTS[i].pos
		_add(gameplay, loot)
	# After the ObjectiveManager (it is ready first), so setup() runs before anything listens.
	_add_scripted("GroceryHeist", Node.new(), "res://maps/grocery/scripts/grocery_heist.gd", gameplay)


## The power network and alarm, the camera breaker and the cameras.
func _add_security() -> void:
	var security := Node3D.new()
	security.name = "Security"
	_add(_level, security)
	var power := _add_scripted("PowerNetwork", Node.new(), "res://features/puzzles/power_network.gd", security)
	power.set("circuits", {&"surveillance": true})
	_add_scripted("SecurityAlarm", Node3D.new(), "res://features/puzzles/security_alarm.gd", security)

	var breaker := Area3D.new()
	breaker.name = "CameraBreaker"
	breaker.set_script(load("res://features/security/circuit_switch.gd"))
	breaker.position = SECURITY_SWITCH
	breaker.rotation_degrees = Vector3(0, -90.0, 0)
	breaker.set("circuit", &"surveillance")
	breaker.set("circuit_title", "CAMERAS")
	breaker.set("on_text", "Cameras back on.")
	breaker.set("off_text", "Cameras off: the lenses went dark.")
	breaker.set("style", "rotary")
	_add(security, breaker)

	var cameras := Node3D.new()
	cameras.name = "Cameras"
	_add(security, cameras)
	for c in CAMERAS:
		var cam := Node3D.new()
		cam.name = c.name
		cam.set_script(load("res://maps/grocery/scripts/grocery_camera.gd"))
		cam.position = c.pos
		var to: Vector3 = c.look - c.pos
		cam.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
		cam.set("camera_name", c.title)
		cam.set("pitch_degrees", rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length())))
		cam.set("view_range", c.range)
		cam.set("fov_degrees", c.fov)
		_add(cameras, cam)


## Bottles and hardbacks to throw as distractions (needs the player's inventory).
func _add_distractions() -> void:
	var holder := Node3D.new()
	holder.name = "Distractions"
	_add(_level, holder)
	for d in DISTRACTIONS:
		var pickup := GroceryItemPickup.new()
		pickup.name = d.name
		pickup.position = d.pos
		pickup.set("item_id", d.item)
		_add(holder, pickup)


## Runtime parts of the manager's vault: the markers the heist draws from, the staff card and the
## code note (GroceryHeist places them, or removes them in a round without the vault), the safe's
## door with its keypad, and the card-locked office door.
func _add_vault() -> void:
	var vault := Node3D.new()
	vault.name = "Vault"
	_add(_level, vault)
	_add_marker(vault, "VaultSpot", VAULT_SPOT, "vault_spot")
	for i in CARD_SPOTS.size():
		_add_marker(vault, "CardSpot%d" % i, CARD_SPOTS[i], "card_spots")
	for i in NOTE_SPOTS.size():
		_add_marker(vault, "NoteSpot%d" % i, NOTE_SPOTS[i], "note_spots")
	var card := GroceryItemPickup.new()
	card.name = "StaffCard"
	card.position = CARD_SPOTS[0]
	card.set("item_id", ItemCatalog.STAFF_CARD)
	card.set("show_marker", false)   # GroceryHeist marks it
	_add(vault, card)
	card.add_to_group("vault_card", true)
	var note := DocumentPickup.new()
	note.name = "SafeNote"
	note.position = NOTE_SPOTS[0]
	note.set("document_id", &"safe_code")
	note.set("title", "Manager's memo")
	note.set("text", "(the code is written here each round)")
	# GroceryHeist marks it.
	_add(vault, note)
	note.add_to_group("vault_note", true)
	# The safe's door swings open on its hinge (the left edge) and carries the keypad.
	var hinge := Node3D.new()
	hinge.name = "SafeHinge"
	hinge.position = Vector3(SAFE_X - 0.5, 0.6, SAFE_Z + 0.4)
	_add(vault, hinge)
	_deco(hinge, "Door", Vector3(0.5, 0.0, 0.04), Vector3(1.0, 1.2, 0.08), Color(0.3, 0.32, 0.36))
	var lock := CodeLock.new()
	lock.name = "SafeLock"
	lock.position = Vector3(SAFE_X, 0.7, SAFE_Z + 0.49)
	lock.set("puzzle_name", "Safe")
	lock.set("lock_style", "keypad")
	lock.set("code", "0000")
	lock.set("alarm_radius", 70.0)   # through the office walls: the stock-room staff hear it
	lock.set("door_visual_path", NodePath("../SafeHinge"))
	lock.set("door_open_angle", -100.0)
	_add(vault, lock)
	lock.add_to_group("vault_lock", true)
	# Its state, under the keys: the shared default place is over the digits.
	var display := Label3D.new()
	display.name = "Display"
	display.font_size = 30
	display.pixel_size = 0.0019
	display.outline_size = 8
	display.double_sided = false
	display.position = Vector3(0, -0.3, 0.01)
	_add(lock, display)
	_add_office_door()


func _add_marker(parent: Node, node_name: String, at: Vector3, group: String) -> void:
	var m := Marker3D.new()
	m.name = node_name
	m.position = at
	_add(parent, m)
	m.add_to_group(group, true)


## The door in the office partition: opens with E while the player carries the staff card.
func _add_office_door() -> void:
	var door := Area3D.new()
	door.name = "OfficeDoor"
	door.position = Vector3(OFFICE_X, 1.4, -26.0)
	door.set_script(load("res://features/objectives/access_door.gd"))
	door.set("door_name", "Manager's office")
	door.set("key_item", ItemCatalog.STAFF_CARD)
	door.set("key_name", "staff access card")
	door.set("key_objective_id", &"")
	_add(_level, door)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.8, 2.0)
	cs.shape = box
	_add(door, cs)
	var panel := StaticBody3D.new()
	panel.name = "Panel"
	_add(door, panel)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.3, 2.8, 2.0)
	mi.mesh = mesh
	mi.material_override = _material(Color(0.5, 0.2, 0.18))
	_add(panel, mi)
	var pcs := CollisionShape3D.new()
	pcs.name = "Shape"
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.3, 2.8, 2.0)
	pcs.shape = pbox
	_add(panel, pcs)
	_add_scripted("Noise", Node3D.new(), "res://shared/scripts/noise/noise_maker.gd", door)


func _add_doors_and_triggers() -> void:
	var gameplay := _level.get_node("Gameplay")
	var heist := gameplay.get_node("GroceryHeist")
	_trigger("EnterStoreTrigger", Vector3(0, 1.5, 11.0), Vector3(7, 3, 4), GroceryHeist.ENTER)
	# The entrance doors, just inside the front wall (added after the bake: no part of the navmesh).
	var front := _add_scripted("FrontDoor", StaticBody3D.new(), "res://maps/grocery/scripts/grocery_front_door.gd", _level) as Node3D
	front.position = Vector3(0, 0, FRONT_Z - 0.2)
	for e in EXITS:
		_trigger("%sTrigger" % e.name, e.zone, e.zone_size, GroceryHeist.REACH_EXIT)
		_exit_door(e)
		_landing(e)


func _trigger(node_name: String, at: Vector3, size: Vector3, objective: StringName) -> void:
	var area := Area3D.new()
	area.name = node_name
	area.position = at
	area.set_script(load("res://features/objectives/objective_trigger.gd"))
	area.set("objective_id", objective)
	_add(_level, area)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	_add(area, cs)


## An exit door filling a wall gap, walk-through like the Library's: the gap is open, walking out
## with the goods escapes (the invisible barrier and the trigger outside refuse and explain
## without them). `yaw` 90 turns it for a door in an east wall (the sign then faces -x, inside).
func _exit_door(e: Dictionary) -> void:
	var door := Area3D.new()
	door.name = e.name
	door.position = e.pos
	door.rotation_degrees = Vector3(0, e.yaw, 0)
	door.set_script(load("res://maps/grocery/scripts/grocery_exit_door.gd"))
	door.set("objective_id", ObjectiveManager.ESCAPE)
	door.set("key_objective_id", GroceryHeist.STEAL)
	door.set("locked_sign", "EXIT · TAKE ALL 3 ITEMS FIRST")
	door.set("locked_reason", "You haven't taken everything yet.")
	door.set("locked_prompt", "Exit (take the items first)")
	door.set("door_name", e.title)
	door.set("walk_through", true)
	door.set("trigger_path", NodePath("../%sOut" % e.name))
	door.set("panel_path", NodePath("Panel"))
	door.set("route_id", StringName(e.name))
	door.set("route_name", e.title)
	door.set("open_sign", "EXIT · OPEN")
	_add(_level, door)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.8, 1.6)
	cs.shape = box
	_add(door, cs)
	var panel := StaticBody3D.new()
	panel.name = "Panel"
	panel.position = Vector3(0, DOOR_H / 2.0 - 1.4, 0)
	_add(door, panel)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.4, DOOR_H, 0.3)
	mi.mesh = mesh
	mi.material_override = _material(e.colour)
	_add(panel, mi)
	var pcs := CollisionShape3D.new()
	pcs.name = "Shape"
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(2.4, DOOR_H, 0.3)
	pcs.shape = pbox
	_add(panel, pcs)
	door.set("door_mesh", mi)
	var sign_label := Label3D.new()
	sign_label.name = "Sign"
	sign_label.text = "EXIT"
	sign_label.font_size = 40
	sign_label.pixel_size = 0.004
	sign_label.outline_size = 6
	sign_label.position = Vector3(0, 2.2, 0.4 if e.yaw == 0.0 else -0.4)
	sign_label.rotation_degrees = Vector3(0, 0.0 if e.yaw == 0.0 else 180.0, 0)
	_add(door, sign_label)
	_add_scripted("Noise", Node3D.new(), "res://shared/scripts/noise/noise_maker.gd", door)
	_dress_exit(door, e)
	# The trigger just outside the doorway: walking into it with the goods escapes.
	var out := Area3D.new()
	out.name = "%sOut" % e.name
	out.position = e.out
	_add(_level, out)
	var ocs := CollisionShape3D.new()
	ocs.name = "Shape"
	var obox := BoxShape3D.new()
	obox.size = e.out_size
	ocs.shape = obox
	_add(out, ocs)


## Dresses an exit doorway (visual only, in the door's frame: local -z is "outside" for a north door,
## +z for an east door): a steel frame, a glowing green EXIT lamp, the two door leaves swung open
## against the outside wall (a window and a push bar each), a threshold plate, a hazard-striped mat
## inside and two bollards outside.
func _dress_exit(door: Node3D, e: Dictionary) -> void:
	var out := -1.0 if e.yaw == 0.0 else 1.0
	var steel := Color(0.3, 0.33, 0.38)
	for side in [-1.0, 1.0]:
		_deco(door, "Jamb_%d" % int(side), Vector3(side * 1.25, 0.05, 0.0), Vector3(0.16, 2.9, 0.5), steel)
	_deco(door, "Header", Vector3(0, 1.5, 0.0), Vector3(2.66, 0.22, 0.5), steel)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(0.1, 0.8, 0.35)
	lamp.emission_enabled = true
	lamp.emission = Color(0.1, 0.9, 0.35)
	lamp.emission_energy_multiplier = 1.6
	var board := _deco(door, "ExitLamp", Vector3(0, 1.9, -out * 0.28), Vector3(1.1, 0.34, 0.08), Color(0.1, 0.8, 0.35))
	board.material_override = lamp
	var word := Label3D.new()
	word.name = "ExitWord"
	word.text = "EXIT"
	word.font_size = 72
	word.pixel_size = 0.0042
	word.outline_size = 0
	word.modulate = Color(1, 1, 1)
	word.position = Vector3(0, 1.9, -out * 0.33)
	if out > 0.0:
		word.rotation_degrees = Vector3(0, 180.0, 0)
	_add(door, word)
	for side in [-1.0, 1.0]:
		var leaf := _deco(door, "Leaf_%d" % int(side), Vector3(side * 1.3, -0.05, out * 0.75), Vector3(0.07, 2.7, 1.1), Color(0.42, 0.46, 0.52))
		_deco(leaf, "Window", Vector3(0, 0.55, 0), Vector3(0.09, 0.55, 0.55), Color(0.6, 0.8, 0.95, 0.5))
		_deco(leaf, "PushBar", Vector3(-side * 0.07, -0.1, 0), Vector3(0.07, 0.06, 0.8), Color(0.8, 0.82, 0.86))
	_deco(door, "Threshold", Vector3(0, -1.385, 0), Vector3(2.4, 0.03, 0.42), Color(0.7, 0.7, 0.72))
	for i in 6:
		_deco(door, "Hazard_%d" % i, Vector3(-1.125 + i * 0.45, -1.39, -out * 0.62), Vector3(0.45, 0.02, 0.7),
			Color(0.95, 0.8, 0.1) if i % 2 == 0 else Color(0.12, 0.12, 0.13))
	for side in [-1.0, 1.0]:
		_deco(door, "Bollard_%d" % int(side), Vector3(side * 1.9, -0.95, out * 2.3), Vector3(0.18, 0.9, 0.18), Color(0.95, 0.8, 0.1))


## A paved strip outside an exit so the way out has a floor (outside the navigation region).
func _landing(e: Dictionary) -> void:
	_box(_level, "%sLanding" % e.name, e.landing, e.landing_size, C_STREET)


# --- Street scenery (visual only: no collision, outside the NavigationRegion3D) ---------------

## What the shop windows look out on: a road, parked cars, trees and buildings across the street.
func _add_street_view() -> void:
	var view := Node3D.new()
	view.name = "StreetView"
	_add(_level, view)
	_deco(view, "Road", Vector3(0, -0.14, 27.0), Vector3(260, 0.2, 14.0), Color(0.2, 0.21, 0.23))
	for i in 24:
		_deco(view, "LaneMark%d" % i, Vector3(-100 + i * 9.0, -0.03, 27.0), Vector3(3.5, 0.02, 0.25), Color(0.9, 0.85, 0.4))
	_deco(view, "FarPavement", Vector3(0, -0.12, 36.0), Vector3(260, 0.24, 4.0), C_STREET)
	_deco(view, "NearPavementWest", Vector3(-71, -0.12, 17.0), Vector3(62, 0.24, 6.0), C_STREET)
	_deco(view, "NearPavementEast", Vector3(71, -0.12, 17.0), Vector3(62, 0.24, 6.0), C_STREET)
	# Parked cars along the near kerb: body, cabin and four dark wheels.
	var car_colours := [Color(0.75, 0.15, 0.15), Color(0.2, 0.35, 0.7), Color(0.85, 0.85, 0.8), Color(0.9, 0.7, 0.15), Color(0.2, 0.2, 0.22)]
	var car_x := [-32.0, -14.0, 9.0, 26.0, 36.0]
	for i in car_x.size():
		_parked_car(view, "Car%d" % i, Vector3(car_x[i], 0, 23.0), 0.0, car_colours[i])
	# Trees on the pavement outside the windows.
	for tx in [-36.0, -28.0, -14.0, -4.5, 4.5, 14.0, 28.0, 36.0]:
		var t := Node3D.new()
		t.name = "Tree_%d" % int(tx)
		t.position = Vector3(tx, 0, 17.0)
		_add(view, t)
		_deco(t, "Trunk", Vector3(0, 1.2, 0), Vector3(0.35, 2.4, 0.35), Color(0.4, 0.28, 0.18))
		_deco(t, "Crown", Vector3(0, 3.2, 0), Vector3(2.2, 2.0, 2.2), Color(0.28, 0.55, 0.25))
	# Buildings across the road.
	var heights := [9.0, 14.0, 7.0, 12.0, 10.0, 16.0, 8.0, 13.0, 11.0]
	var tints := [Color(0.82, 0.7, 0.58), Color(0.7, 0.74, 0.8), Color(0.85, 0.8, 0.7), Color(0.65, 0.5, 0.45), Color(0.78, 0.78, 0.74), Color(0.6, 0.66, 0.7)]
	for i in heights.size():
		var bx := -64.0 + i * 16.0
		_deco(view, "Building%d" % i, Vector3(bx, heights[i] / 2.0, 44.0), Vector3(14.0, heights[i], 10.0), tints[i % tints.size()])
		for row in int(heights[i] / 3.5):
			for col in 3:
				_deco(view, "Win%d_%d_%d" % [i, row, col], Vector3(bx - 4.0 + col * 4.0, 2.0 + row * 3.5, 38.95),
					Vector3(1.8, 1.6, 0.1), Color(0.35, 0.5, 0.65))


## What the two exits look out on: a delivery yard behind the east and the north wall, with a
## boundary wall, bins, a lorry, trees and houses beyond. Visual only, like the street.
func _add_back_lots() -> void:
	var view := Node3D.new()
	view.name = "BackLots"
	_add(_level, view)
	var asphalt := Color(0.3, 0.31, 0.33)
	var brick := Color(0.62, 0.42, 0.34)
	var line := Color(0.9, 0.9, 0.86)
	_deco(view, "Ground", Vector3(0, -0.4, 0), Vector3(400, 0.2, 400), Color(0.45, 0.55, 0.36))
	_deco(view, "EastYard", Vector3(51.2, -0.1, -18.2), Vector3(22.0, 0.14, 64.4), asphalt)
	_deco(view, "NorthYard", Vector3(-1.0, -0.1, -40.3), Vector3(82.4, 0.14, 20.2), asphalt)
	_deco(view, "EastFence", Vector3(62.2, 1.2, -18.2), Vector3(0.3, 2.4, 64.4), brick)
	_deco(view, "NorthFence", Vector3(10.0, 1.2, -50.4), Vector3(104.4, 2.4, 0.3), brick)
	_deco(view, "WestFence", Vector3(-42.2, 1.2, -40.3), Vector3(0.3, 2.4, 20.4), brick)
	for i in 6:
		_deco(view, "EastBay%d" % i, Vector3(58.5, -0.02, -22.0 + i * 3.4), Vector3(5.0, 0.02, 0.12), line)
		_deco(view, "NorthBay%d" % i, Vector3(-36.0 + i * 3.4, -0.02, -46.8), Vector3(0.12, 0.02, 5.0), line)
	for car in [[Vector3(58.6, 0, -17.0), 0.0, Color(0.2, 0.4, 0.7)], [Vector3(58.6, 0, -10.2), 0.0, Color(0.8, 0.8, 0.78)],
			[Vector3(-30.9, 0, -46.8), 90.0, Color(0.7, 0.2, 0.18)], [Vector3(-20.7, 0, -46.8), 90.0, Color(0.25, 0.45, 0.35)]]:
		_parked_car(view, "YardCar%d" % view.get_child_count(), car[0], car[1], car[2])
	# A delivery lorry by each door, and the bins.
	for lorry in [[Vector3(49.0, 0, -22.0), 90.0], [Vector3(-13.0, 0, -37.0), 0.0]]:
		var l := Node3D.new()
		l.name = "Lorry%d" % view.get_child_count()
		l.position = lorry[0]
		l.rotation_degrees.y = lorry[1]
		_add(view, l)
		_deco(l, "Load", Vector3(0.6, 1.9, 0), Vector3(5.6, 2.5, 2.3), Color(0.94, 0.94, 0.92))
		_deco(l, "Stripe", Vector3(0.6, 1.5, 0), Vector3(5.62, 0.4, 2.32), C_CANOPY)
		_deco(l, "Cab", Vector3(-3.1, 1.35, 0), Vector3(1.6, 1.9, 2.1), C_CANOPY)
		_deco(l, "Screen", Vector3(-3.5, 1.75, 0), Vector3(0.84, 0.7, 1.9), Color(0.6, 0.75, 0.85))
		for wx in [-2.9, 1.4, 2.5]:
			for wz in [-1.0, 1.0]:
				_deco(l, "Wheel", Vector3(wx, 0.42, wz), Vector3(0.84, 0.84, 0.3), Color(0.05, 0.05, 0.06))
	for i in 3:
		_deco(view, "BinEast%d" % i, Vector3(41.2, 0.65, -5.5 + i * 1.6), Vector3(1.2, 1.3, 1.4), Color(0.16, 0.36, 0.24))
		_deco(view, "BinNorth%d" % i, Vector3(-33.0 + i * 1.6, 0.65, -31.2), Vector3(1.4, 1.3, 1.2), Color(0.16, 0.36, 0.24))
	for i in 7:
		_yard_tree(view, Vector3(65.5, 0, -46.0 + i * 9.0))
		_yard_tree(view, Vector3(-40.0 + i * 9.0, 0, -53.5))
	var walls := [Color(0.82, 0.7, 0.58), Color(0.7, 0.74, 0.8), Color(0.78, 0.78, 0.74), Color(0.65, 0.5, 0.45)]
	for i in 6:
		var h := 8.0 + (i * 5) % 7
		_deco(view, "EastHouse%d" % i, Vector3(76.0, h / 2.0, -52.0 + i * 13.0), Vector3(10.0, h, 11.0), walls[i % 4])
		_deco(view, "NorthHouse%d" % i, Vector3(-48.0 + i * 13.0, h / 2.0, -64.0), Vector3(11.0, h, 10.0), walls[(i + 1) % 4])
		for row in int(h / 3.5):
			for col in 2:
				_deco(view, "EastPane%d_%d_%d" % [i, row, col], Vector3(70.95, 2.6 + row * 3.0, -54.4 + i * 13.0 + col * 4.8), Vector3(0.1, 1.5, 1.8), Color(0.35, 0.5, 0.65))
				_deco(view, "NorthPane%d_%d_%d" % [i, row, col], Vector3(-50.4 + i * 13.0 + col * 4.8, 2.6 + row * 3.0, -58.95), Vector3(1.8, 1.5, 0.1), Color(0.35, 0.5, 0.65))


func _parked_car(view: Node3D, car_name: String, at: Vector3, yaw: float, colour: Color) -> void:
	var c := Node3D.new()
	c.name = car_name
	c.position = at
	c.rotation_degrees.y = yaw
	_add(view, c)
	_deco(c, "Body", Vector3(0, 0.55, 0), Vector3(4.2, 0.8, 1.8), colour)
	_deco(c, "Cabin", Vector3(-0.2, 1.15, 0), Vector3(2.2, 0.6, 1.6), Color(0.7, 0.82, 0.9, 0.6))
	for wx in [-1.3, 1.3]:
		for wz in [-0.9, 0.9]:
			_deco(c, "Wheel", Vector3(wx, 0.3, wz), Vector3(0.6, 0.6, 0.25), Color(0.05, 0.05, 0.06))


func _yard_tree(view: Node3D, at: Vector3) -> void:
	_deco(view, "Trunk%d" % view.get_child_count(), at + Vector3(0, 1.2, 0), Vector3(0.35, 2.4, 0.35), Color(0.4, 0.28, 0.18))
	_deco(view, "Crown%d" % view.get_child_count(), at + Vector3(0, 3.6, 0), Vector3(2.8, 2.8, 2.8), Color(0.28, 0.55, 0.25))


# --- Roof and ceiling light panels --------------------------------------------------------------

## A flat roof over the shop (z -30..14) with a canopy over the street side, a low parapet, the
## shop sign and rows of glowing ceiling panels. Outside the NavigationRegion3D.
func _add_roof() -> void:
	var roof := Node3D.new()
	roof.name = "Roof"
	_add(_level, roof)
	var width := X_MAX - X_MIN + 2 * WALL_T
	var span := FRONT_Z - Z_MIN
	var mid := (Z_MIN + FRONT_Z) / 2.0
	_box(roof, "RoofSlab", Vector3(0, WALL_H + ROOF_T / 2.0, mid), Vector3(width, ROOF_T, span + 2 * WALL_T), C_ROOF)
	_box(roof, "Canopy", Vector3(0, WALL_H - 0.45, FRONT_Z + 0.9), Vector3(width, 0.18, 1.8), C_CANOPY)
	var top := WALL_H + ROOF_T + 0.25
	_box(roof, "ParapetNorth", Vector3(0, top, Z_MIN - WALL_T / 2.0), Vector3(width, 0.5, 0.25), C_ROOF_TRIM)
	_box(roof, "ParapetSouth", Vector3(0, top, FRONT_Z + WALL_T / 2.0), Vector3(width, 0.5, 0.25), C_ROOF_TRIM)
	_box(roof, "ParapetWest", Vector3(X_MIN - WALL_T / 2.0, top, mid), Vector3(0.25, 0.5, span + 2 * WALL_T), C_ROOF_TRIM)
	_box(roof, "ParapetEast", Vector3(X_MAX + WALL_T / 2.0, top, mid), Vector3(0.25, 0.5, span + 2 * WALL_T), C_ROOF_TRIM)
	_deco(roof, "SignBoard", Vector3(0, WALL_H - 1.4, FRONT_Z + 1.95), Vector3(14.0, 1.4, 0.12), Color(0.15, 0.45, 0.3))
	_label(roof, "SignText", "MORNING GROCERY", Vector3(0, WALL_H - 1.4, FRONT_Z + 2.03), 128, 0.008)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.98, 0.92)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.97, 0.88)
	glow.emission_energy_multiplier = 1.6
	for x in [-32.0, -24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0, 32.0]:
		for z in [-24.0, -16.0, -8.0, 0.0, 8.0]:
			var panel := MeshInstance3D.new()
			panel.name = "LightPanel_%d_%d" % [int(x), int(z)]
			var mesh := BoxMesh.new()
			mesh.size = Vector3(3.0, 0.06, 0.6)
			panel.mesh = mesh
			panel.material_override = glow
			panel.position = Vector3(x, WALL_H - 0.04, z)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add(roof, panel)
