extends Node3D

## Scene-local authoring mode; inherited editing scene enables it at startup.
@export var disable_guards_for_editing: bool = false

## Map-only progress flags; escape is the sole mandatory objective.
const OBJECTIVES := [
	{"id": &"take_key", "title": "Tìm chìa K cho phòng B",
	 "hint": "E mở cửa phòng nhân viên tầng 1; chìa treo ngoài tủ D. Cúi sau bàn A và chờ bảo vệ nhìn sang hướng khác.",
	 "done": "Đã lấy chìa K — có thể mở cửa phòng B ở tầng 2", "requires": []},
	{"id": &"take_t1", "title": "Lấy vật phẩm",
	 "hint": "Phòng A phía tây tầng 2. Quan sát G6 kiểm tra tranh trước khi lấy T1.",
	 "done": "Đã lấy tác phẩm T1", "requires": []},
	{"id": &"take_t2", "title": "Mang tranh lớn T2 tới điểm tập kết",
	 "hint": "E nhấc T2 trong phòng B; Q đặt xuống. Đi qua hành lang và phòng đệm phía nam, nhấn E để dựng tranh trên gờ gỗ cạnh cửa sổ thoát.",
	 "done": "T2 đã được vận chuyển tới điểm tập kết trong kho", "requires": [&"take_key"]},
	{"id": &"take_t3", "title": "Lấy tác phẩm T3",
	 "hint": "Phòng tranh C, phía bắc tầng 2.", "done": "Đã lấy tác phẩm T3", "requires": []},
	{"id": &"take_rope", "title": "Tìm dây thoát",
	 "hint": "Kho phụ phía đông tầng 1. Lịch C và giấy G trong phòng nhân viên gợi ý mã cửa; E lấy dây trên giá.",
	 "done": "Đã lấy dây thoát", "requires": []},
	{"id": &"escape", "title": "Buộc dây và thoát",
	 "hint": "Cắt đuôi bảo vệ rồi dùng cửa sổ phía đông khu tập kết T2, tầng 2.",
	 "done": "Đã thoát khỏi bảo tàng!",
	 "requires": []},
]

const RECOVERY := &"isg_catch_recovery"
var _restarting := false
var _caught_pending := false
var _navigation_world: World3D


func _enter_tree() -> void:
	_navigation_world = get_world_3d()
	var users := int(_navigation_world.get_meta(&"isg_navigation_users", 0))
	if users == 0:
		# The previous scene may have queued a restore in this very frame.
		if not _navigation_world.has_meta(&"isg_previous_cell_size"):
			_navigation_world.set_meta(&"isg_previous_cell_size",
				NavigationServer3D.map_get_cell_size(_navigation_world.navigation_map))
		NavigationServer3D.map_set_cell_size(_navigation_world.navigation_map, 0.1)
	_navigation_world.set_meta(&"isg_navigation_users", users + 1)
	# Parent enters first: remove actors synchronously before their AI, perception
	# and noise listeners can enter/ready. This non-tool script leaves editor nodes.
	if disable_guards_for_editing:
		_remove_runtime_guards_for_editing()
	# Configure before the manager's _ready(), avoiding the library defaults.
	var definitions: Array[Dictionary] = []
	for entry in OBJECTIVES:
		var item: Dictionary = entry.duplicate(true)
		item.requires = []
		if item.id != &"escape":
			item.optional = true
		if item.id == &"take_t2":
			item.requires = [&"take_key"]
		definitions.append(item)
	for id in preload("res://maps/isg_museum/scripts/museum_contract.gd").CATALOG:
		var info: Dictionary = preload("res://maps/isg_museum/scripts/museum_contract.gd").CATALOG[id]
		if id in ["t1","t2","t3"]:
			continue
		definitions.append({"id":StringName(info.objective),"title":info.name,"hint":info.room,"requires":[],"optional":true})
	definitions.append({"id":&"accept_contract","title":"Nhận hợp đồng từ N0","requires":[],"optional":true})
	definitions.append({"id":&"get_ticket","title":"Nhận vé lên tầng 2","requires":[],"optional":true})
	$ObjectiveManager.objectives.assign(definitions)


func _exit_tree() -> void:
	var users := int(_navigation_world.get_meta(&"isg_navigation_users"))
	if users == 1:
		NavigationServer3D.map_set_cell_size(_navigation_world.navigation_map,
			float(_navigation_world.get_meta(&"isg_previous_cell_size")))
		_navigation_world.remove_meta(&"isg_navigation_users")
		# NavigationServer3D applies changes during its next sync, after scene exit.
		var finish := _finish_navigation_restore.bind(_navigation_world)
		if not get_tree().physics_frame.is_connected(finish):
			get_tree().physics_frame.connect(finish, CONNECT_ONE_SHOT)
	else:
		_navigation_world.set_meta(&"isg_navigation_users", users - 1)
	_navigation_world = null


static func _finish_navigation_restore(world: World3D) -> void:
	if not world.has_meta(&"isg_navigation_users") and world.has_meta(&"isg_previous_cell_size"):
		world.remove_meta(&"isg_previous_cell_size")


func _remove_runtime_guards_for_editing() -> int:
	var removed := 0
	for child in get_children():
		if child is Guard:
			remove_child(child)
			child.free()
			removed += 1
	return removed


func _hide_debug_visuals(source: Node) -> void:
	for visual in source.get_children():
		if visual.is_in_group("debug_visuals"):
			visual.remove_from_group("debug_visuals")
			visual.hide()


func _ready() -> void:
	preload("res://maps/isg_museum/scripts/museum_displays.gd").new().install(self)
	$NavigationRegion3D/Doors/Storage.rejected.connect(_on_guard_notice)
	$ObjectiveManager.level_completed.connect($StealthDirector.finish_level)
	for child in get_children():
		if child is PatrolRoute or child is NoiseSystem:
			_hide_debug_visuals(child)
		if child is Guard:
			for label_name in ["GuardId", "DebugLabel", "AlertIcon", "Speech"]:
				var label := child.get_node_or_null(label_name)
				if label:
					label.hide()
					label.remove_from_group("debug_visuals")
			child.alert_icon = null
			for sensor in [child.vision, child.hearing]:
				_hide_debug_visuals(sensor)
			var indicator := preload("res://maps/isg_museum/scripts/museum_guard_indicator.gd").new()
			indicator.name = "GuardIndicator"
			child.add_child(indicator)
	$Interactables/Painting_T2.notice.connect(_on_carry_notice)
	_restore_recovery()
	$StealthDirector.player_caught.connect(_hide_guard_indicators)
	# Reload scene-owned objects after the countdown so pickups and locks reset.
	$StealthDirector.level_reset.connect(_restart_demo)


func _on_guard_notice(message: String) -> void:
	$ObjectiveHud.show_message(message, Color(1,0.7,0.3))


func _on_carry_notice(message: String) -> void:
	$ObjectiveHud.show_message(message, Color(0.7,0.9,1))


func _hide_guard_indicators(_guard: Guard) -> void:
	_caught_pending = true
	for guard in get_tree().get_nodes_in_group("guards"):
		var indicator := guard.get_node_or_null("GuardIndicator") as Node3D
		if indicator:
			indicator.hide()


func _restart_demo() -> void:
	if _restarting or $GameFlow.is_leaving():
		return
	_restarting = true
	_reload_after_catch.call_deferred()


func _reload_after_catch() -> void:
	var flow := $GameFlow as GameFlow
	if flow.is_leaving():
		return
	if not _caught_pending:
		flow.restart()
		return
	var contract := $MuseumContract
	var service := get_tree().get_first_node_in_group("museum_service_ui")
	var tree := get_tree()
	tree.set_meta(RECOVERY, {
		"path": scene_file_path,
		"contract": contract.contract_info.duplicate(true),
		"ticket": contract.ticket_number,
		"accepted": contract.accepted,
		"map": service.saved_map,
		"catches": $StealthDirector.catches,
		"time": flow.play_time,
	})
	tree.scene_changed.connect(func():
		if tree.has_meta(RECOVERY):
			tree.remove_meta(RECOVERY), CONNECT_ONE_SHOT)
	flow.restart()


func _restore_recovery() -> void:
	var tree := get_tree()
	if not tree.has_meta(RECOVERY):
		return
	var data: Dictionary = tree.get_meta(RECOVERY)
	if data.path != scene_file_path:
		return
	tree.remove_meta(RECOVERY)
	var contract := $MuseumContract
	contract.contract_info = data.contract
	contract.selected_ids.assign(data.contract.targets)
	contract.ticket_number = data.ticket
	$StealthDirector.catches = data.catches
	$GameFlow.play_time = data.time
	tree.get_first_node_in_group("museum_service_ui").saved_map = data.map
	if data.accepted:
		contract.accept_contract()
		$ObjectiveHud.show_message("Hợp đồng được giữ lại. Bạn cần thu thập lại vật phẩm.", Color("#ffdc99"))
