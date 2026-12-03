extends Node
## K17's authored meshes on the shared animated joints. No changes to AI or motion.
const BASE := "res://maps/intelligence/assets/models/"
const SHADOW_CASTERS := &"k17_soldier_shadow_casters"
const SHADOW_BAND := &"k17_soldier_shadow_band"
static var _distant_meshes := {}
static var _distant_material: StandardMaterial3D
const PARTS := {
	"Model/Hips/Pelvis": "soldier_pelvis", "Model/Hips/Torso/Chest": "soldier_torso",
	"Model/Hips/Torso/Head/Face": "soldier_head",
	"Model/Hips/Torso/ArmL/Sleeve": "soldier_arm", "Model/Hips/Torso/ArmR/Sleeve": "soldier_arm",
	"Model/Hips/Torso/ArmL/Hand": "soldier_hand", "Model/Hips/Torso/ArmR/Hand": "soldier_hand",
	"Model/Hips/LegL/Trouser": "soldier_leg", "Model/Hips/LegR/Trouser": "soldier_leg",
	"Model/Hips/LegL/Shoe": "soldier_boot", "Model/Hips/LegR/Shoe": "soldier_boot"}

func _ready() -> void:
	for guard in get_parent().get_node("Guards").get_children():
		apply(guard)


class YardPoseSampling extends Node:
	var _animation: AnimationPlayer
	var _original_mode: AnimationMixer.AnimationCallbackModeProcess
	var _elapsed := 0.0
	var _period := .05

	func _init(animation: AnimationPlayer) -> void:
		_animation = animation
		_original_mode = animation.callback_mode_process

	func _ready() -> void:
		set_process(false)

	func set_band(band: int) -> void:
		if band == 0:
			if _elapsed > 0.0:
				_animation.advance(_elapsed)
			_elapsed = 0.0
			_animation.callback_mode_process = _original_mode
			set_process(false)
			return
		_period = .05 if band == 1 else .10
		_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		set_process(true)

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= _period:
			_animation.advance(_elapsed)
			_elapsed = 0.0

static func apply(guard: Node3D) -> void:
	if guard.has_meta("military_applied"): return
	guard.set_meta("military_applied",true)
	var casters: Array[Array] = []
	for mesh in guard.get_node("Model").find_children("*","MeshInstance3D",true,false): mesh.visible=false
	for path in PARTS:
		var original:=guard.get_node(path) as Node3D
		var part: Node3D=(load(BASE+PARTS[path]+".glb") as PackedScene).instantiate()
		part.name="Military"+str(original.name)
		part.position=original.position
		original.get_parent().add_child(part)
		var instances := part.find_children("*","MeshInstance3D",true,false)
		if part is MeshInstance3D:
			instances.push_front(part)
		for mesh: MeshInstance3D in instances:
			mesh.gi_mode=GeometryInstance3D.GI_MODE_DYNAMIC
			mesh.layers=2 # Excluded only from the empty-corridor projection camera.
			var detail := original.name in [&"Hand", &"Shoe"]
			casters.append([mesh, mesh.cast_shadow, detail, mesh.mesh, _distant_mesh(mesh.mesh)])
	guard.set_meta(SHADOW_CASTERS, casters)
	var animation := guard.get_node_or_null("Presentation/AnimationPlayer") as AnimationPlayer
	if animation != null:
		var sampler := YardPoseSampling.new(animation)
		sampler.name = "YardPoseSampling"
		guard.add_child(sampler)

static func shadow_band(guard: Node3D) -> int:
	return guard.get_meta(SHADOW_BAND, 0)

static func set_shadow_band(guard: Node3D, band: int) -> void:
	if band == shadow_band(guard) or not guard.has_meta(SHADOW_CASTERS):
		return
	for caster in guard.get_meta(SHADOW_CASTERS):
		var off: bool = band == 2 or (band == 1 and caster[2])
		caster[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if off else caster[1]
		if caster[4] != null:
			caster[0].mesh = caster[3] if band == 0 else caster[4]
	var sampler := guard.get_node_or_null("YardPoseSampling") as YardPoseSampling
	if sampler != null:
		sampler.set_band(band)
	guard.set_meta(SHADOW_BAND, band)

## The soldier assets use opaque, flat-color materials. Combine the surfaces for
## each articulated part so distant guards keep their silhouette and animation
## with one draw per part. Near guards keep the original materials.
static func _distant_mesh(source: Mesh) -> ArrayMesh:
	if source == null or source.get_surface_count() <= 1:
		return null
	if _distant_meshes.has(source):
		return _distant_meshes[source]
	_distant_meshes[source] = null
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in source.get_surface_count():
		var material := source.surface_get_material(i) as StandardMaterial3D
		if material == null or material.albedo_texture or material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return null
		if source.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var arrays := source.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var directions: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if directions.size() != points.size():
			return null
		var offset := vertices.size()
		vertices.append_array(points)
		normals.append_array(directions)
		var surface_colors := PackedColorArray()
		surface_colors.resize(points.size())
		surface_colors.fill(material.albedo_color)
		colors.append_array(surface_colors)
		var surface_indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		if surface_indices.is_empty():
			for index in points.size():
				indices.append(offset + index)
		else:
			for index in surface_indices:
				indices.append(offset + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var distant := ArrayMesh.new()
	distant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _distant_material == null:
		_distant_material = StandardMaterial3D.new()
		_distant_material.vertex_color_use_as_albedo = true
		_distant_material.vertex_color_is_srgb = true
		_distant_material.roughness = .85
	distant.surface_set_material(0, _distant_material)
	_distant_meshes[source] = distant
	return distant
