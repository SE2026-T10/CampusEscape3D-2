extends Node
## Scene-local, finite dispatch. Never supplies the player's position to AI.
const L := preload("res://maps/intelligence/resources/layout/k17_layout.gd")
const Appearance := preload("res://maps/intelligence/scripts/military_appearance.gd")
const GUARD := preload("res://shared/scenes/npc/guard.tscn")
@export var wave_times := Vector2(10,45)
@export var spawn_grace := 8.0
const EXPOSURE_TIMES := Vector2(5,18)
var spawned_count := 0
var waves := [false,false,false,false]
var expired := [false,false,false,false]
var exposure_time := -1.0
var _actors: Array[Node] = []
var _routes: Array[Node] = []
var _cancelled := false

func _ready() -> void:
	add_to_group("checkpoint_state")
	_connect.call_deferred()

func _connect() -> void:
	var flow:=GameFlow.find(self)
	if flow: flow.state_changed.connect(func(_from,to):
		if to in [GameStateMachine.State.CAUGHT,GameStateMachine.State.WIN,GameStateMachine.State.FAILED]: _cancelled=true)

func report_uniform_exposure() -> void:
	if exposure_time < 0.0:
		exposure_time = 0.0

func capacity() -> int:
	return 8 if exposure_time >= 0.0 else 4

func _physics_process(delta: float) -> void:
	var mission:=get_parent().get_node("Mission") as K17MissionController
	var flow:=GameFlow.find(self)
	if mission.is_test_mode() or mission.escaped or _cancelled or flow==null or flow.is_leaving() or flow.state!=GameStateMachine.State.PLAYING: return
	if exposure_time >= 0.0:
		exposure_time += delta
		_dispatch(mission, exposure_time, EXPOSURE_TIMES, 2)
	if mission.has_file:
		_dispatch(mission, mission.escape_duration - mission.time_left, wave_times, 0)

func _dispatch(mission: K17MissionController, elapsed: float, times: Vector2, first_wave: int) -> void:
	for offset in 2:
		var wave := first_wave + offset
		var start: float=times[offset]
		if elapsed<start or waves[wave] or expired[wave]: continue
		for index in range(wave*2,wave*2+2):
			if get_parent().get_parent().get_node("Guards").has_node("Reinforcement%d"%index): continue
			var pos: Vector3=_path(index)[0]
			if _safe_position(pos): _spawn(index,pos)
		waves[wave]=_wave_count(wave)==2
		if waves[wave]: mission.queue_radio("Loa K17: Đội phản ứng %d đã vào vị trí. Lam: Tìm vật che, tiếp tục về điểm tập kết!"%(wave+1),7,"wave_"+str(wave))
		elif elapsed>=start+spawn_grace:
			expired[wave]=true
			mission.queue_radio("Loa K17: Chốt tiếp viện đang bị cản. Đội còn lại tiếp tục kiểm tra.",5,"wave_blocked_"+str(wave))

func _wave_count(wave: int) -> int:
	var count:=0
	for index in range(wave*2,wave*2+2):
		if get_parent().get_parent().get_node("Guards").has_node("Reinforcement%d"%index): count+=1
	return count

func _safe_position(pos: Vector3) -> bool:
	var player:=get_tree().get_first_node_in_group("player") as FirstPersonPlayer
	if player==null or player.global_position.distance_to(pos)<12: return false
	var world:=player.get_world_3d()
	var nav:=NavigationServer3D.map_get_closest_point(world.navigation_map,pos)
	if Vector2(nav.x-pos.x,nav.z-pos.z).length()>1: return false
	var offset:=pos+Vector3(0,1.4,0)-player.camera.global_position
	if player.camera.global_basis.z.dot(-offset.normalized())>.4:
		var sight:=PhysicsRayQueryParameters3D.create(player.camera.global_position,pos+Vector3(0,1.4,0),1)
		if world.direct_space_state.intersect_ray(sight).is_empty(): return false
	for actor in get_tree().get_nodes_in_group("guards"):
		if actor.global_position.distance_to(pos)<1.4: return false
	var shape:=SphereShape3D.new()
	shape.radius=.45
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(Basis.IDENTITY,pos+Vector3(0,1,0))
	query.collision_mask=17
	return world.direct_space_state.intersect_shape(query,1).is_empty()

func _spawn(index: int,pos: Vector3) -> void:
	var route:=PatrolRoute.new()
	route.name="DispatchRoute%d"%index
	add_child(route)
	_routes.append(route)
	for p in _path(index):
		var point:=PatrolPoint.new()
		point.position=p
		point.wait_time=1.2
		route.add_child(point)
	var guard:=GUARD.instantiate() as Guard
	guard.set_script(preload("res://maps/intelligence/scripts/projection_guard.gd"))
	guard.name="Reinforcement%d"%index
	guard.position=pos+Vector3(0,.05,0)
	guard.patrol_route=route
	guard.collision_mask|=16
	guard.checkpoint_snapshot=false
	preload("res://maps/intelligence/resources/layout/k17_v4.gd").configure_guard(guard)
	var level := get_parent().get_parent()
	level.get_node("Guards").add_child(guard)
	if guard.debug_label:
		var overlay := level.get_node_or_null("NavigationDebug") as Node3D
		guard.debug_label.visible = overlay != null and overlay.visible
	Appearance.apply(guard)
	level.get_node("Disguise").register_guard(guard)
	_actors.append(guard)
	spawned_count+=1
	print("[K17 dispatch] wave=",index/2+1," actor=",guard.name," origin=",pos)

func _path(index: int) -> Array:
	return L.REINFORCEMENT_ROUTES[index] if index < 4 else L.EXPOSURE_ROUTES[index - 4]

func get_checkpoint_state() -> Dictionary:
	var dispatch := {}
	for guard: Guard in _actors:
		dispatch[int(String(guard.name).trim_prefix("Reinforcement"))] = guard.global_transform
	return {"waves":waves.duplicate(),"expired":expired.duplicate(),"exposure_time":exposure_time,"dispatch":dispatch}

func restore_checkpoint_state(saved: Dictionary) -> void:
	var level := get_parent().get_parent()
	for actor in _actors:
		if is_instance_valid(actor):
			level.get_node("Disguise").unregister_guard(actor)
	for node in _actors+_routes:
		if is_instance_valid(node):
			if node.get_parent(): node.get_parent().remove_child(node)
			node.queue_free()
	_actors.clear()
	_routes.clear()
	spawned_count=0
	waves=saved.get("waves",[false,false,false,false]).duplicate()
	expired=saved.get("expired",[false,false,false,false]).duplicate()
	exposure_time = saved.get("exposure_time", -1.0)
	_cancelled=false
	var dispatch: Dictionary = saved.get("dispatch", {})
	for index: int in dispatch:
		var pose: Transform3D = dispatch[index]
		var pos: Vector3 = pose.origin if _safe_position(pose.origin) else _path(index)[0]
		_spawn(index, pos)
		var guard := _actors.back() as Guard
		guard.global_basis = pose.basis
