extends Node

signal changed
signal ended(summary: Dictionary)

const CATALOG := {
	"s1": {"objective":"take_s1","name":"Tượng chim đồng","room":"Điêu khắc · tầng 1","detail":"Chim có cánh xòe, kim loại màu đồng.","icon":"bird"},
	"s2": {"objective":"take_s2","name":"Tượng bán thân","room":"Điêu khắc · tầng 1","detail":"Tượng đầu người bằng đá sáng màu.","icon":"bust"},
	"h1": {"objective":"take_h1","name":"Huy chương bạc","room":"Lịch sử · tầng 1","detail":"Huy chương tròn màu bạc, dải ruy băng xanh.","icon":"medal"},
	"h2": {"objective":"take_h2","name":"Đồng hồ bỏ túi","room":"Lịch sử · tầng 1","detail":"Đồng hồ nhỏ màu vàng.","icon":"watch"},
	"t1": {"objective":"take_t1","name":"Tranh T1","room":"Phòng A · tầng 2","detail":"Tranh trên tường tây.","icon":"painting"},
	"a2": {"objective":"take_a2","name":"Phác thảo A2","room":"Phòng A · tầng 2","detail":"Tranh nhỏ phía nam T1.","icon":"painting"},
	"t2": {"objective":"take_t2","name":"Tranh lớn T2","room":"Phòng B · tầng 2","detail":"Tranh lớn trên tường đông.","icon":"painting"},
	"b2": {"objective":"take_b2","name":"Tranh cuộn B2","room":"Phòng B · tầng 2","detail":"Bản phác thảo dạng cuộn.","icon":"scroll"},
	"t3": {"objective":"take_t3","name":"Tranh T3","room":"Phòng C · tầng 2","detail":"Tranh trên tường bắc, có niêm phong báo động.","icon":"painting"},
	"c2": {"objective":"take_c2","name":"Tĩnh vật C2","room":"Phòng C · tầng 2","detail":"Tranh phụ có niêm phong báo động.","icon":"painting"},
}

var catalog: Dictionary = CATALOG.duplicate(true)
const CONTRACTS := [
	{"number":1,"event":"Đêm di sản","appointment":"21:30","registrant":"Lê An","targets":["s1","h1","t1"]},
	{"number":2,"event":"Dấu ấn thời gian","appointment":"20:45","registrant":"Trần Minh","targets":["s2","h2","t3"]},
	{"number":3,"event":"Sắc màu cổ điển","appointment":"22:15","registrant":"Mai Lan","targets":["h1","a2","b2"]},
	{"number":4,"event":"Kiệt tác trở về","appointment":"23:00","registrant":"Hoàng Nam","targets":["h2","t2","c2"]},
]
## Test/capture fixture only. Production scenes leave this at -1.
@export_range(-1,3) var contract_index_override := -1
var contract_info: Dictionary
var ticket_number := ""
var selected_ids: Array[String] = []
var accepted := false
var has_ticket := false
var ticket_scanned := false
var alarms := 0
var detections := 0
var glass_broken := 0
var last_report: Dictionary = {}
var _finished := false


func _enter_tree() -> void:
	add_to_group("museum_contract")
	var index := contract_index_override if contract_index_override >= 0 else sample_contract_index()
	contract_info = CONTRACTS[index].duplicate(true)
	selected_ids.assign(contract_info.targets)
	ticket_number = str(randi_range(1000, 9999))


static func sample_contract_index() -> int:
	# Independent uniform draw. Deliberately no previous-contract exclusion.
	return randi_range(0,CONTRACTS.size()-1)


func _ready() -> void:
	_connect.call_deferred()


func _connect() -> void:
	ObjectiveManager.find(self).objective_completed.connect(_completed)
	var flow := GameFlow.find(self)
	flow.state_changed.connect(_on_game_state)
	StealthDirector.find(self).player_caught.connect(_caught)
	for guard: Guard in get_tree().get_nodes_in_group("guards"):
		guard.ai_state_changed.connect(_on_guard_state.bind(guard))


func _on_guard_state(_from: int, to: int, _reason: String, actor: Guard) -> void:
	if _finished or to != GuardStateMachine.CHASE:
		return
	# A second guard joining an ongoing pursuit is still the same encounter.
	for other: Guard in get_tree().get_nodes_in_group("guards"):
		if other != actor and other.machine and other.machine.current == GuardStateMachine.CHASE:
			return
	detections += 1
	changed.emit()


func _caught(_guard: Guard) -> void:
	# The result stays on screen until the player restarts or leaves.
	StealthDirector.find(self).set_physics_process(false)
	_finish(false, "Bạn đã bị bảo vệ bắt.")


func _on_game_state(_from: int, to: int) -> void:
	if to == GameStateMachine.State.FAILED:
		_finish(false, GameFlow.find(self).failure_reason)
	elif to == GameStateMachine.State.WIN:
		var reason := exit_failure()
		_finish(reason.is_empty(), reason)


func _finish(success: bool, reason: String) -> void:
	if _finished:
		return
	_finished = true
	last_report = report()
	last_report.success = success
	last_report.reason = reason
	ended.emit(last_report)


func accept_contract() -> void:
	if accepted or _finished:
		return
	accepted = true
	ObjectiveManager.find(self).complete(&"accept_contract")
	changed.emit()


func grant_ticket() -> void:
	if not accepted or has_ticket or _finished:
		return
	has_ticket = true
	ObjectiveManager.find(self).complete(&"get_ticket")
	changed.emit()


func scan_ticket() -> bool:
	if not has_ticket or _finished:
		return false
	ticket_scanned = true
	changed.emit()
	return true


func collected_ids() -> Array[String]:
	var found: Array[String] = []
	var manager := ObjectiveManager.find(self)
	for id in catalog:
		if manager.is_completed(StringName(catalog[id].objective)):
			found.append(id)
	return found


func report() -> Dictionary:
	var found := collected_ids()
	var required: Array[String] = []
	var missing: Array[String] = []
	if accepted:
		required.assign(selected_ids)
		for id in required:
			if id not in found:
				missing.append(id)
	return {"required": required, "collected": found, "missing": missing,
		"alarms": alarms, "detections": detections, "time": GameFlow.find(self).play_time}


func exit_failure() -> String:
	if not accepted or selected_ids.is_empty():
		return "Bạn chưa nhận nhiệm vụ."
	if not report().missing.is_empty():
		return "Chưa thu thập đủ hiện vật."
	return ""


func record_alarm(_source: String) -> void:
	if _finished:
		return
	alarms += 1
	changed.emit()


func record_glass_break() -> void:
	glass_broken += 1
	changed.emit()


func show_message(text: String) -> void:
	var hud := get_parent().get_node_or_null("ObjectiveHud")
	if hud:
		hud.show_message(text,Color(1,.85,.5))


func _completed(id: StringName) -> void:
	if id in [&"take_t3",&"take_c2"]:
		var alarm := get_tree().get_first_node_in_group("museum_gallery_alarm")
		if alarm:
			alarm.artwork_taken(id)
	changed.emit()
