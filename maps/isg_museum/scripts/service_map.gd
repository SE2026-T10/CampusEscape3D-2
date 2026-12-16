extends Interactable

func can_interact(by: Node) -> bool:
	var flow := GameFlow.find(self)
	return super(by) and flow != null and flow.state == GameStateMachine.State.PLAYING and not flow.is_leaving()


func _on_interact(by: Node) -> bool:
	var ui := get_tree().get_first_node_in_group("museum_service_ui")
	return ui != null and ui.open_map(self,by)


func _ready() -> void:
	super._ready()
	var canvas := SubViewport.new()
	canvas.size = Vector2i(1024, 640)
	canvas.disable_3d = true
	canvas.world_2d = World2D.new()
	canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(canvas)

	var trim := ColorRect.new()
	trim.size = Vector2(canvas.size)
	trim.color = Color("#a47b43")
	canvas.add_child(trim)
	var paper := ColorRect.new()
	paper.position = Vector2(6, 6)
	paper.size = trim.size - Vector2(12, 12)
	paper.color = Color("#e9d9b0")
	trim.add_child(paper)
	_print_label(paper, "SƠ ĐỒ BẢO TÀNG", Rect2(0, 32, paper.size.x, 54), 46)
	for floor_index in 2:
		var left := 34.0 + floor_index * 498.0
		var plan := preload("res://maps/isg_museum/scripts/service_map_canvas.gd").new()
		plan.floor_index = floor_index
		plan.position = Vector2(left, 103)
		plan.size = Vector2(450, 426)
		paper.add_child(plan)
		_print_label(paper, "TẦNG %d" % (floor_index + 1), Rect2(left, 533, 450, 55), 35)

	var surface := MeshInstance3D.new()
	surface.name = "PrintedMap"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.15, 1.35)
	surface.mesh = quad
	surface.position.z = 0.115
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = canvas.get_texture()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.material_override = ink
	add_child(surface)
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE


func _print_label(parent: Control, value: String, area: Rect2, font_size: int) -> void:
	var label := Label.new()
	label.text = value
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#352b23"))
	parent.add_child(label)
