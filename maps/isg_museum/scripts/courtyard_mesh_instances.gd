@tool
extends MeshInstance3D

## Save the shared mesh and transforms instead of baking a copy of its vertices
## at each position. Recreate the original static batch when the scene enters
## the tree, keeping its draw and culling behavior in the Web renderer.
@export var shared_mesh: Mesh
@export var placements: Array[Transform3D]


func _validate_property(property: Dictionary) -> void:
	if property.name == &"mesh":
		# An editor save must retain the recipe, not the temporary baked mesh.
		property.usage &= ~PROPERTY_USAGE_STORAGE


func _ready() -> void:
	if shared_mesh == null or placements.is_empty():
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for placement in placements:
		surface.append_from(shared_mesh, 0, placement)
	mesh = surface.commit()
