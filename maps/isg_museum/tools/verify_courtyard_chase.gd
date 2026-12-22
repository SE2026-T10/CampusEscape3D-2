extends "res://maps/isg_museum/tools/verify_blockout.gd"

const CourtyardChase = preload("res://maps/isg_museum/scripts/museum_courtyard_chase.gd")


func _run() -> void:
	level = load(SCENE).instantiate()
	var map := root.world_3d.navigation_map
	var original_cell_size := NavigationServer3D.map_get_cell_size(map)
	root.add_child(level)
	current_scene = level
	var player := level.get_node("Player") as FirstPersonPlayer
	var director := level.get_node("StealthDirector") as StealthDirector
	var guard := level.get_node("Guard_G4") as Guard
	player.set_physics_process(false)
	director.set_physics_process(false)
	for other: Guard in get_nodes_in_group("guards"):
		if other != guard:
			other.process_mode = Node.PROCESS_MODE_DISABLED
	await frames(12)
	for x in [12.8, 23.2]:
		for z in [9.8, 20.2]:
			var target := Vector3(x, 0, z)
			var base := CourtyardChase.corner(target)
			for start in CourtyardChase.approaches(base):
				var route := path(start, target)
				var local := not route.is_empty()
				for point in route:
					local = local and point.x > 12 and point.x < 24 and point.z > 9 and point.z < 21
				check(local and route[-1].distance_to(target) < 0.55, "Local approach %s -> %s" % [start, target])
				guard.reset_to_start()
				guard.global_position = start
				guard.rotation.y = atan2(start.x - x, start.z - z)
				guard.velocity = Vector3.ZERO
				player.global_position = target
				await frames(2)
				guard.machine.request_transition(GuardStateMachine.CHASE, "verify contact", target)
				var reached := false
				for tick in 240:
					await physics_frame
					if director.is_catching(guard, player):
						reached = true
						break
				check(reached, "Guard reaches capture range %s -> %s" % [start, target])
	var partner := level.get_node("Guard_G1") as Guard
	partner.process_mode = Node.PROCESS_MODE_INHERIT
	for x in [12.8, 23.2]:
		for z in [9.8, 20.2]:
			var target := Vector3(x, 0, z)
			var entries := CourtyardChase.approaches(CourtyardChase.corner(target))
			player.global_position = target
			for pursuer: Guard in [guard, partner]:
				pursuer.reset_to_start()
				pursuer.global_position = entries[0] if pursuer == guard else entries[1]
				pursuer.rotation.y = atan2(pursuer.position.x - x, pursuer.position.z - z)
				pursuer.velocity = Vector3.ZERO
			await frames(2)
			for pursuer: Guard in [guard, partner]:
				pursuer.machine.request_transition(GuardStateMachine.CHASE, "verify paired pursuit", target)
			var caught := false
			for tick in 240:
				await physics_frame
				if director.is_catching(guard, player) or director.is_catching(partner, player):
					caught = true
					break
			check(caught, "Two guards can close in at %s" % target)
	current_scene = null
	level.free()
	await frames(3)
	check(is_equal_approx(NavigationServer3D.map_get_cell_size(map), original_cell_size), "Leaving ISG restores the shared world navigation cell size")
	print("%d courtyard checks, %d failures" % [checks, failures])
	await preload("res://tests/test_utils.gd").settle_async_audio(self)
	quit(1 if failures else 0)
