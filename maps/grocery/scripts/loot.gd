class_name Loot
extends Interactable

## One of the items to steal this run (GroceryHeist picks which item it is and where it lies).
## It can only be taken while the STEAL objective is ACTIVE; taking it hides it and tells the
## heist, which completes STEAL when the last one is gone. GroceryHeist puts them back when the
## player is caught.

signal taken(loot: Loot)

@export var objective_id: StringName = GroceryHeist.STEAL
@export var waiting_prompt := "Shelf item (not yet)"
@export var spin_speed := 45.0
@export var marker_offset := Vector3(0, 0.5, 0.1)
## The beam over the item (metres tall): rises above the shelves so it is seen down the aisles.
@export var beam_height := 4.2

var item: Dictionary = {}
## False while it is locked away (the safe's item until the code is right; the safe's keypad
## sets it through reveal_paths).
var available := true
var _taken := false
var _model: Node3D
var _marker: GroceryMarker


func _ready() -> void:
	super()
	add_to_group("grocery_loot")
	if _find_shape() == null:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.5, 0.5, 0.5)
		shape.shape = box
		shape.position.y = 0.25
		add_child(shape)
	_add_highlight()
	_connect_manager.call_deferred()


## A "!" with the item's name that shows through shelves (GroceryMarker, once the player is in the
## store), a golden beam and a glowing ring on the shelf,
## all hidden with the item once it is taken (they are its children).
func _add_highlight() -> void:
	_marker = GroceryMarker.new("", GroceryMarker.GOLD, marker_offset, _is_wanted)
	add_child(_marker)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.82, 0.1, 0.45)
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.04
	cylinder.bottom_radius = 0.07
	cylinder.height = beam_height
	cylinder.radial_segments = 8
	beam.mesh = cylinder
	beam.material_override = glow
	beam.position = Vector3(0, beam_height / 2.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.2
	ring.mesh = torus
	ring.material_override = glow
	ring.position = Vector3(0, 0.02, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)


## Puts the item on a "loot_spots" marker, inside a piece of furniture whose open side is the
## marker's +z (meta "open" = "front": a shelf) or its top ("top": a chest, a crate). Furniture is
## solid to the interaction ray, so the shape reaches out through that side.
func place_at(spot: Node3D) -> void:
	global_transform = spot.global_transform
	var shape := _find_shape()
	if shape == null:
		return
	var from_top: bool = spot.get_meta("open", "front") == "top"
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.6, 0.5) if from_top else Vector3(0.5, 0.5, 0.62)
	shape.shape = box
	shape.position = Vector3(0, 0.2, 0) if from_top else Vector3(0, 0.2, 0.12)


## Builds the model for `entry` (a GroceryHeist.ITEMS dictionary) and the prompt.
func set_item(entry: Dictionary) -> void:
	item = entry
	if _model:
		_model.queue_free()
	_model = (entry.model as PackedScene).instantiate() as Node3D
	add_child(_model)
	prompt = "Take the %s" % String(entry.name).to_lower()
	_marker.title = entry.name
	_update()


func _connect_manager() -> void:
	var manager := ObjectiveManager.find(self)
	if manager and not manager.objective_changed.is_connected(_on_objective_changed):
		manager.objective_changed.connect(_on_objective_changed)
	_update()


func _process(delta: float) -> void:
	if _model and visible:
		_model.rotate_y(deg_to_rad(spin_speed) * delta)


## True while the player is after it: the STEAL objective is the current one.
func _is_wanted() -> bool:
	var manager := ObjectiveManager.find(self)
	return manager != null and manager.get_state(objective_id) == ObjectiveManager.State.ACTIVE


func can_interact(by: Node) -> bool:
	return super(by) and available and not _taken and _is_wanted()


func get_prompt(by: Node) -> String:
	return prompt if can_interact(by) else waiting_prompt


func is_taken() -> bool:
	return _taken


func set_taken(value: bool) -> void:
	_taken = value
	_update()


func _on_interact(_by: Node) -> bool:
	var manager := ObjectiveManager.find(self)
	if manager == null or _taken or manager.get_state(objective_id) != ObjectiveManager.State.ACTIVE:
		return false
	set_taken(true)
	taken.emit(self)
	return true


func _on_objective_changed(id: StringName, _state: ObjectiveManager.State) -> void:
	if id == objective_id:
		_update()


func set_available(on: bool) -> void:
	available = on
	_update()


func _update() -> void:
	visible = available and not _taken
	enabled = available and not _taken


func _find_shape() -> CollisionShape3D:
	for child in get_children():
		if child is CollisionShape3D:
			return child
	return null
