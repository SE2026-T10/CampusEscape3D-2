extends GuardVision


func player_sample_heights(player: FirstPersonPlayer) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	for point in player.get_visibility_points():
		heights.append(point.y - player.global_position.y)
	if player.is_crouching and get_parent().phase in [&"seated_watch", &"settling", &"rising"]:
		heights.append(player.crouch_eye_height)
	return heights


func _target_points() -> PackedVector3Array:
	var player := _target as FirstPersonPlayer
	if not player:
		return super()
	var points := PackedVector3Array()
	for height in player_sample_heights(player):
		points.append(player.global_position + Vector3.UP * height)
	return points
