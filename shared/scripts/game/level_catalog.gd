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
		"description": "Làm quen với di chuyển, lấy thẻ và tìm lối thoát trong thư viện."},
	{"id": EXPANDED, "difficulty": 3, "subtitle": "Thư viện bí mật", "title": "Expanded Library", "scene": "res://maps/library/scenes/expanded_library.tscn",
		"description": "Đột nhập thư viện, giải mã các câu đố, tìm bản thảo quý và lựa chọn một trong ba đường thoát."},
	{"id": INTELLIGENCE, "short_title": "K17", "difficulty": 5, "subtitle": "120 giây cuối", "title": "K17 — 120 giây cuối", "scene": "res://maps/intelligence/scenes/intelligence_k17.tscn",
		"description": "Cải trang, thâm nhập kho mật và lấy tài liệu tình báo. Bạn có 120 giây để rút lui.",
		"test_scene": "res://maps/intelligence/scenes/intelligence_k17_test.tscn",
		"test_title": "K17 — Thử nghiệm không lính gác",
		"test_description": "Tự do kiểm tra đường đi và tương tác. Cảm biến, điểm lưu và đồng hồ vẫn hoạt động."},
	{"id": MUSEUM, "short_title": "ISG Museum", "difficulty": 5, "subtitle": "Phi vụ bảo tàng Gardner", "title": "ISG Museum — Phi vụ bảo tàng", "scene": "res://maps/isg_museum/scenes/museum.tscn",
		"description": "Nhận hợp đồng từ đồng đội, thu thập những hiện vật được chỉ định và tìm cách thoát khỏi bảo tàng.",
		"test_scene": "res://maps/isg_museum/scenes/museum_editing.tscn",
		"test_title": "ISG Museum — Chỉnh sửa không bảo vệ",
		"test_description": "Kiểm tra bố cục và tương tác; đồng đội và nhân viên tiếp đón vẫn hoạt động."},
	{"id": MUSEUM_HEIST, "difficulty": 4, "subtitle": "Đột nhập bảo tàng", "title": "Museum Heist", "scene": "res://maps/museum/scenes/museum_heist.tscn",
		"description": "Lẻn vào khu vực hạn chế, lấy thẻ nhân viên và tìm đường thoát qua cửa chính."},
	{"id": GROCERY, "difficulty": 4, "subtitle": "Phi vụ siêu thị", "title": "Morning Grocery", "scene": "res://maps/grocery/scenes/grocery_morning.tscn",
		"description": "Thu thập ba món hàng trong danh sách, tránh sự chú ý của nhân viên và camera giám sát."},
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
		if level.scene == path or (not path.is_empty() and level.get("test_scene", "") == path):
			return level.id
	return &""


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for level in LEVELS:
		out.append(level.id)
	return out
