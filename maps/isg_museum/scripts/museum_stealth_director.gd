extends StealthDirector


func is_catching(guard: Guard, player: Node3D) -> bool:
	if not super(guard, player) or absf(guard.global_position.y - player.global_position.y) > 0.7:
		return false
	var offset := Vector3.UP * 0.45
	var query := PhysicsRayQueryParameters3D.create(guard.global_position + offset, player.global_position + offset, 1)
	return guard.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
