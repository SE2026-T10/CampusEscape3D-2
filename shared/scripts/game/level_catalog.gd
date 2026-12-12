class_name LevelCatalog
extends RefCounted

## The maps the main menu offers, in menu order. Data only, not a manager:
## each map is a self-contained level scene with its own systems, and
## GameFlow restarts whichever level it belongs to, so nothing else needs this
## list. To add a map, add an entry here.

const TUTORIAL := &"library_tutorial"
const EXPANDED := &"expanded_library"
const INTELLIGENCE := &"intelligence_k17"
const MUSEUM := &"isg_museum"
const MUSEUM_HEIST := &"museum"
const GROCERY := &"grocery_morning"

const LEVELS := [
	{"id": TUTORIAL, "title": "Library Tutorial", "scene": "res://maps/tutorial/scenes/library_graybox.tscn",
		"description": "The original library: one floor, one access card. Learn the ropes."},
	{"id": EXPANDED, "title": "Expanded Library", "scene": "res://maps/library/scenes/expanded_library.tscn",
		"description": "Two floors and a basement, seven guards, puzzles and three ways out. Retrieve the rare manuscript."},
	{"id": INTELLIGENCE, "title": "K17 — 120 giây cuối", "scene": "res://maps/intelligence/scenes/intelligence_k17.tscn",
		"description": "Tổ hợp tình báo mở rộng, kho mật B1 và cảnh vệ tiếp viện trong 120 giây rút lui.",
		"test_scene": "res://maps/intelligence/scenes/intelligence_k17_test.tscn",
		"test_title": "K17 — Test map không lính gác",
		"test_description": "Tự do kiểm tra đường đi và tương tác. Cảm biến, checkpoint và đồng hồ vẫn hoạt động."},
	{"id": MUSEUM, "title": "ISG Museum — Phi vụ bảo tàng", "scene": "res://maps/isg_museum/scenes/museum.tscn",
		"description": "Nhận hợp đồng, lấy hiện vật và tìm dây thoát khỏi bảo tàng.",
		"test_scene": "res://maps/isg_museum/scenes/museum_editing.tscn",
		"test_title": "ISG Museum — Chỉnh map không bảo vệ",
		"test_description": "Kiểm tra bố cục và tương tác; đồng đội và nhân viên tiếp đón vẫn hoạt động."},
	{"id": MUSEUM_HEIST, "title": "Museum Heist", "scene": "res://maps/museum/scenes/museum_heist.tscn",
		"description": "Sneak through the museum, retrieve the staff card, and escape."},
	{"id": GROCERY, "title": "Morning Grocery", "scene": "res://maps/grocery/scenes/grocery_morning.tscn",
		"description": "Steal three items from a busy grocery store and slip out before staff catch you."},
]


## The entry for `id`, or {} if there is none.
static func get_level(id: StringName) -> Dictionary:
	for level in LEVELS:
		if level.id == id:
			return level
	return {}


## The scene path of `id`, or "" if there is none.
static func scene_of(id: StringName) -> String:
	return get_level(id).get("scene", "")


## An optional playable test variant of a map; empty for maps without one.
static func test_scene_of(id: StringName) -> String:
	return get_level(id).get("test_scene", "")


## The id of the map whose scene is `path`, or &"" if it is not in the catalog.
static func id_of_scene(path: String) -> StringName:
	for level in LEVELS:
		if level.scene == path:
			return level.id
	return &""


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for level in LEVELS:
		out.append(level.id)
	return out
