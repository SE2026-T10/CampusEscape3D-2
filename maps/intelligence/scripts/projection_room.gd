extends Area3D
## Static, truthful guidance on entering the room; no live enemy telemetry.
func _ready() -> void:
	collision_layer=0
	collision_mask=2
	body_entered.connect(_entered)

func _entered(body: Node3D) -> void:
	if not body.is_in_group("player"): return
	var mission := MapHudProvider.find_for(self) as K17MissionController
	if mission and not mission.has_file:
		var surveillance := get_tree().get_first_node_in_group("k17_b1_surveillance")
		if surveillance: surveillance.hide_feed()
		var cue := "04-B nằm ở ngăn cạnh bàn, giữ E thêm 3 giây nếu cần."
		mission.queue_radio("Lam: Lấy bản chính sẽ bắt đầu %d giây rút lui. " % ceili(mission.escape_duration) + cue,5,"projection_file_room")
