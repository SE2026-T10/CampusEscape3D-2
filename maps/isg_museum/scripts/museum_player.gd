extends FirstPersonPlayer

## Museum-only carrying rules. Other maps keep the shared player unchanged.
signal carry_changed(painting: Node3D)
signal tools_changed

@export var carry_walk_speed := 2.0
@export var carry_crouch_speed := 1.1

var carried_painting: Node3D
var keypad_active := false
var modal_active := false

enum Tool { NONE, KEY, ROPE }
var selected_tool := Tool.NONE
var tool_slots: Array[Tool] = []


func sync_tool(id: StringName, state: ObjectiveManager.State) -> void:
	var tool := Tool.KEY if id == &"take_key" else (Tool.ROPE if id == &"take_rope" else Tool.NONE)
	if tool == Tool.NONE:
		return
	if state == ObjectiveManager.State.COMPLETED:
		if tool in tool_slots:
			return
		tool_slots.append(tool)
		if tool_slots.size() == 1:
			selected_tool = tool
	elif tool in tool_slots:
		tool_slots.erase(tool)
		if selected_tool == tool:
			selected_tool = Tool.NONE
	else:
		return
	tools_changed.emit()


func slot_number(tool: Tool) -> int:
	return tool_slots.find(tool) + 1


func select_slot(number: int) -> void:
	if number < 1 or number > tool_slots.size():
		_notice("Ô trống")
		return
	select_tool(tool_slots[number - 1])



@onready var gallery_door = get_node("../NavigationRegion3D/Doors/GalleryB")
@onready var escape_window = get_node("../Interactables/EscapeWindow")


func has_tool(tool: Tool) -> bool:
	var objectives := ObjectiveManager.find(self)
	return tool != Tool.NONE and objectives != null and objectives.is_completed(&"take_key" if tool == Tool.KEY else &"take_rope")


func tool_used(tool: Tool) -> bool:
	return gallery_door.unlocked if tool == Tool.KEY else escape_window.rope_attached


func _notice(text: String) -> void:
	get_parent().get_node("ObjectiveHud").tool_notice(text)


func select_tool(tool: Tool) -> void:
	if not has_tool(tool):
		_notice("Chưa có chìa khóa" if tool == Tool.KEY else "Chưa có dây")
	elif tool_used(tool):
		_notice("Phòng B đã mở khóa" if tool == Tool.KEY else "Dây đã buộc")
	elif selected_tool != tool:
		selected_tool = tool
		tools_changed.emit()


func use_tool() -> bool:
	if not _is_playing() or modal_active or keypad_active or get_tree().paused:
		return false
	if is_carrying():
		_notice("Q đặt tranh xuống hoặc E giao tranh trước")
		return false
	if not has_tool(selected_tool):
		_notice("Chưa chọn vật phẩm")
		return false
	var target = $Interactor.find_target()
	var expected = gallery_door if selected_tool == Tool.KEY else escape_window
	if target != expected or not expected.can_interact(self) or tool_used(selected_tool):
		_notice("Chìa khóa dùng tại cửa phòng B" if selected_tool == Tool.KEY else "Dùng dây tại cửa sổ thoát")
		return false
	if selected_tool == Tool.KEY:
		if not gallery_door.unlock_with_key(self):
			return false
	else:
		if not escape_window.attach_rope(self):
			return false
		_notice("Đã buộc dây")
	selected_tool = Tool.NONE
	tools_changed.emit()
	return true



func is_carrying() -> bool:
	return is_instance_valid(carried_painting)


func begin_carry(painting: Node3D) -> bool:
	if not is_instance_valid(painting) or is_carrying() or not _is_playing():
		return false
	carried_painting = painting
	_clamp_carry_velocity()
	if stamina:
		stamina.is_sprinting = false
	carry_changed.emit(carried_painting)
	return true


func end_carry(painting: Node3D) -> void:
	if carried_painting != painting:
		return
	carried_painting = null
	carry_changed.emit(null)


func get_target_velocity(input_dir: Vector2, sprinting: bool) -> Vector3:
	if not is_carrying():
		return super(input_dir, sprinting)
	var direction := global_basis * Vector3(input_dir.x, 0.0, input_dir.y)
	direction.y = 0.0
	return direction.limit_length(1.0) * _carry_speed()


func _physics_process(delta: float) -> void:
	if keypad_active or modal_active:
		velocity.x = 0
		velocity.z = 0
		if not is_on_floor():
			velocity.y -= gravity*delta
		move_and_slide()
		return
	if not is_carrying():
		super(delta)
		return
	# The shared controller passes the sprint key to stamina before choosing its
	# velocity. Carrying has its own short branch so Shift never consumes stamina.
	if global_position.y < fall_limit_y:
		respawn()
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	_update_crouch(delta)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if stamina:
		stamina.update(false, input_dir.length_squared() > 0.01 and not is_crouching, delta)
	_clamp_carry_velocity()
	var target := get_target_velocity(input_dir, false)
	var horizontal := calculate_horizontal_velocity(Vector3(velocity.x, 0.0, velocity.z), target, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if keypad_active or modal_active:
		return
	if _is_playing() and not event.is_echo():
		if event.is_action_pressed("item_slot_1"):
			select_slot(1)
		elif event.is_action_pressed("item_slot_2"):
			select_slot(2)
		elif event.is_action_pressed("use_item"):
			use_tool()
		else:
			_handle_other_input(event)
			return
		get_viewport().set_input_as_handled()
		return
	_handle_other_input(event)


func _handle_other_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_Q or event.keycode == KEY_Q) \
			and is_carrying() and _is_playing():
		if carried_painting.has_method("try_drop"):
			carried_painting.call("try_drop")
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)


func _carry_speed() -> float:
	return maxf(0.0, carry_crouch_speed if is_crouching else carry_walk_speed)


func _clamp_carry_velocity() -> void:
	var horizontal := Vector2(velocity.x, velocity.z).limit_length(_carry_speed())
	velocity.x = horizontal.x
	velocity.z = horizontal.y


func _is_playing() -> bool:
	var flow := GameFlow.find(self)
	return flow != null and flow.state == GameStateMachine.State.PLAYING and not flow.is_leaving()
