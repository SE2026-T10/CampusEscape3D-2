@tool
extends Node3D

## One batch per strip keeps the other aisles independently culled.
func _ready() -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.98, 0.92)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.97, 0.88)
	glow.emission_energy_multiplier = 1.6
	var mesh := BoxMesh.new()
	mesh.size = Vector3(3.0, 0.06, 0.6)
	var strip := MultiMesh.new()
	strip.transform_format = MultiMesh.TRANSFORM_3D
	strip.mesh = mesh
	strip.instance_count = 5
	for i in strip.instance_count:
		strip.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0, -24 + 8 * i)))
	for x in range(-32, 33, 8):
		var panels := MultiMeshInstance3D.new()
		panels.name = "CeilingStrip_%d" % x
		panels.multimesh = strip
		panels.material_override = glow
		panels.position.x = x
		panels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panels)
