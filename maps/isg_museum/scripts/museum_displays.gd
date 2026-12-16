extends RefCounted

const Catalog := preload("res://maps/isg_museum/scripts/museum_contract.gd")
const Reader := preload("res://maps/isg_museum/scripts/service_ticket_reader.gd")

func install(level: Node3D) -> void:
	var region := level.get_node("NavigationRegion3D")
	var geometry := region.get_node("Geometry")
	for path in ["Signs", "FrontYard/EntranceSign", "FrontYard/GateSign", "StorageInterior/StorageSign"]:
		geometry.get_node(path).hide()
	for name in ["A", "B"]:
		var stair := geometry.get_node_or_null("Stair" + name)
		if stair:
			for child in ["StairSign", "Plaque"]:
				var sign := stair.get_node_or_null(child)
				if sign:
					sign.hide()
	var objects := level.get_node("Interactables")
	var exhibits := region.get_node("ExhibitsExpansion")
	for id in Catalog.CATALOG:
		var node_name: String = "Painting_" + id.to_upper() if id in ["t1", "t2", "t3"] else id.to_upper()
		var exhibit: Node3D = objects.get_node_or_null(node_name)
		if not exhibit:
			exhibit = exhibits.get_node(node_name)
		var old := exhibit.get_node("Label3D") as Label3D
		old.hide()
		var at := exhibit.transform * old.transform
		if id.begins_with("t") or id in ["a2", "b2", "c2"]:
			at.basis = exhibit.basis
		if id.begins_with("s"):
			at = exhibit.transform * Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, -0.35), Vector3(1.08, -0.67, 0))
		elif id.begins_with("h"):
			at = exhibit.transform * Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(1.12 if id == "h1" else -1.12, -0.09, 0.28))
		_plaque(exhibit.get_parent(), at, Catalog.CATALOG[id].name)
	for path in ["Rope/Label3D", "Key/Label3D", "T2Depot/Label3D"]:
		var label := objects.get_node_or_null(path) as Label3D
		if label:
			label.hide()
	objects.get_node("Rope/EnvironmentArt/RopeCoil").rotate_y(PI / 2.0)
	var rope := geometry.get_node("StorageInterior/RopeSign") as Label3D
	rope.hide()
	_plaque(rope.get_parent(), rope.transform, "DÂY THOÁT HIỂM")
	var staff := geometry.get_node("StaffInterior")
	for path in ["EnvironmentArt/Interiors/cassette", "EnvironmentArt/Interiors/desk_photo", "StaffInterior/Radio", "StaffInterior/RadioAntenna", "StaffInterior/LampStem", "StaffInterior/LampShade", "StaffInterior/LampBase"]:
		geometry.get_node(path).hide()
	geometry.get_node("EnvironmentArt/Interiors/desk_lamp").position.z = 10.9
	staff.get_node("DeskLight").position.z = 11.05
	_box(staff, Vector3(0.25, 0.035, 0.22), Vector3(32.2, 1.118, 10.93), Color("#5d3c20"))
	var note := staff.get_node("CodeNote") as Node3D
	note.position.z = 11.04
	note.rotate_y(deg_to_rad(7))
	note.title = "Ghi chú nội bộ"
	note.prompt = "Đọc ghi chú"
	note.content = "Mã kho phụ thay đổi mỗi ngày.\nNhập ngày trước, tháng sau (DDMM)."
	var service := region.get_node("ServiceExpansion")
	region.get_node("Teammate/Label").visibility_range_end = 4.0
	service.get_node("Receptionist/Name").visibility_range_end = 4.0
	exhibits.get_node("GalleryAlarmSwitch/Label3D").hide()
	var frame := exhibits.get_node("A2/Frame/EnvironmentArt")
	frame.hide()
	exhibits.get_node("A2/Frame").add_child(objects.get_node("Painting_T1/Frame/EnvironmentArt").duplicate())
	var service_panel := region.get_node("Doors/Service/Panel") as Node3D
	_gate(service.get_node("TicketGate_A"), -1, service_panel)
	_gate(service.get_node("TicketGate_B"), 1, service_panel)

func _plaque(parent: Node3D, pose: Transform3D, caption: String) -> void:
	var plate := _box(parent, Vector3(0.75, 0.20, 0.014), Vector3.ZERO, Color("#dfbd83"))
	plate.transform = pose
	var text := Label3D.new()
	text.text = caption
	text.font_size = 48
	text.pixel_size = minf(0.0020, 0.027 / caption.length())
	text.outline_size = 0
	text.modulate = Color("#302318")
	text.shaded = false
	text.position.z = 0.012
	plate.add_child(text)

func _gate(door: Node3D, side: float, service_panel: Node3D) -> void:
	door.get_node("Label").hide()
	door.get_node("Reader").hide()
	var panel := door.get_node("Panel/MeshInstance3D") as MeshInstance3D
	var size: Vector3 = panel.mesh.size
	var source_mesh := service_panel.get_node("MeshInstance3D") as MeshInstance3D
	panel.material_override = source_mesh.material_override
	var details := service_panel.get_node("EnvironmentArt").duplicate() as Node3D
	details.scale = size / (source_mesh.mesh as BoxMesh).size
	panel.get_parent().add_child(details)
	var reader := Reader.new()
	reader.name = "WallReader"
	reader.position = Vector3(size.x / 2.0 + 0.27, 1.4, side * 0.27)
	if side < 0:
		reader.rotation.y = PI
	door.add_child(reader)
	var shape := CollisionShape3D.new()
	var body := BoxShape3D.new()
	body.size = Vector3(0.27, 0.40, 0.11)
	shape.shape = body
	reader.add_child(shape)
	_box(reader, body.size, Vector3.ZERO, Color("#282d30"))
	var indicator := _box(reader, Vector3(0.15, 0.055, 0.015), Vector3(0, 0.13, 0.064), Color("#b84942"))
	indicator.name = "Indicator"
	indicator.material_override.emission_enabled = true
	indicator.material_override.emission = Color("#b84942")
	for row in 4:
		for col in 3:
			_box(reader, Vector3(0.044, 0.037, 0.012), Vector3((col - 1) * 0.061, 0.058 - row * 0.058, 0.064), Color("#758084"))

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.69
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
