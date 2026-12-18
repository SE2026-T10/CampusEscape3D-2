@tool
class_name GroceryMeshes
extends RefCounted

## The meshes and materials GroceryFixture builds the shop's displays from: the files in
## assets/meshes and assets/materials. Replace a file there to change how it looks everywhere.
## Every mesh fits a 1 x 1 x 1 box: an instance is scaled to its size. All but "box" (centred)
## stand on y = 0. Sides carry UVs (v = 0 at the top) for the labels of assets/shaders/product;
## tops and bottoms have v = -1, which the shader leaves plain.

const MESHES := {
	&"box": preload("res://maps/grocery/assets/meshes/box.tres"),
	&"pack": preload("res://maps/grocery/assets/meshes/pack.tres"),
	&"carton": preload("res://maps/grocery/assets/meshes/carton.tres"),
	&"bag": preload("res://maps/grocery/assets/meshes/bag.tres"),
	&"can": preload("res://maps/grocery/assets/meshes/can.tres"),
	&"bottle": preload("res://maps/grocery/assets/meshes/bottle.tres"),
	&"jug": preload("res://maps/grocery/assets/meshes/jug.tres"),
	&"ball": preload("res://maps/grocery/assets/meshes/ball.tres"),
	&"ham": preload("res://maps/grocery/assets/meshes/ham.tres"),
	&"steak": preload("res://maps/grocery/assets/meshes/steak.tres"),
	&"roll": preload("res://maps/grocery/assets/meshes/roll.tres"),
	&"cone": preload("res://maps/grocery/assets/meshes/cone.tres"),
	&"crescent": preload("res://maps/grocery/assets/meshes/crescent.tres"),
	&"fish": preload("res://maps/grocery/assets/meshes/fish.tres"),
}
## "product" (opaque, patterned), "glass", "water", "lamp" (glowing) or "lit" (a lit inner wall).
const MATERIALS := {
	&"product": preload("res://maps/grocery/assets/materials/product.tres"),
	&"glass": preload("res://maps/grocery/assets/materials/glass.tres"),
	&"water": preload("res://maps/grocery/assets/materials/water.tres"),
	&"lamp": preload("res://maps/grocery/assets/materials/lamp.tres"),
	&"lit": preload("res://maps/grocery/assets/materials/lit.tres"),
}


static func mesh(id: StringName) -> Mesh:
	return MESHES[id]


static func material(id: StringName) -> Material:
	return MATERIALS[id]
