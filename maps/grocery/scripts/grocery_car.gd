@tool
class_name GroceryCar
extends Node3D

## A parked car (assets/props/car.tscn) in any colour.

@export var colour := Color(0.75, 0.15, 0.15):
	set(value):
		colour = value
		_paint()


func _ready() -> void:
	_paint()


func _paint() -> void:
	var body := get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.85
	body.set_surface_override_material(0, material)
	body.material_override = null
