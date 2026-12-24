extends RefCounted

## Offline authoring only. Generated nodes have stable names and unit-scale roots.
## Imported geometry is flattened with ALL ancestor transforms before fitting.
const BASE := "res://maps/isg_museum/"
const MODELS := BASE + "assets/models/"
const DISPLAY_CASE := "res://shared/assets/models/museum/small_museum_display_case/small_museum_display_case.glb"
const LAYOUT := BASE + "resources/environment_art_layout.json"
const STONE := preload("res://maps/isg_museum/assets/materials/presets/marble.tres")
const COURTYARD_STONE := preload("res://maps/isg_museum/assets/materials/presets/courtyard_stone_cream.tres")
const STATUE_STONE := preload("res://maps/isg_museum/assets/materials/presets/courtyard_statue_stone.tres")
const Gardner := preload("res://maps/isg_museum/tools/courtyard_palette.gd")
var sources: Dictionary = {}
var stone_meshes: Dictionary = {}
var hedge_material: StandardMaterial3D
const DERIVED := {
	"vegetation/shrub_04/shrub_04_2k.gltf":"derived/shrub_04.scn",
	"vegetation/potted_plant_01/potted_plant_01_2k.gltf":"derived/potted_plant_01.scn",
	"exhibits/terpsichore_lyran/terpsichore_lyran_by_canova.glb":"derived/terpsichore.scn",
	"vegetation/tree_small_02/tree_small_02_2k.gltf":"derived/tree_small_02_near.scn"}

func load_layout() -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	assert(data is Dictionary and data.schema_version == 1, "Invalid environment art layout")
	for entry in data.geometry_props:
		assert(entry.id is String and entry.position.size() == 3 and entry.size.size() == 3)
		assert(ResourceLoader.exists(MODELS + entry.source), "Missing art source: " + entry.source)
	assert(data.visual_feedback.stair_steps == 15 and data.visual_feedback.wood_offset-data.visual_feedback.paint_offset >= .015)
	assert(data.vegetation.hedge_foliage_depth <= .4 and data.vegetation.hedge_foliage_height <= .3)
	assert(data.quality.shadows is bool and data.quality.tree_near_triangle_budget > 0)
	assert(data.quality.tree_lods.size() == 3 and data.courtyard.tree.preserve_aspect)
	var previous_end := 0.0
	var ids := {}
	for lod in data.quality.tree_lods:
		assert(lod.id is String and not ids.has(lod.id) and lod.budget > 0)
		assert(lod.foliage_fraction > 0 and lod.foliage_fraction < 1)
		assert(is_equal_approx(lod.begin,previous_end) and (lod.end == 0 or lod.end > lod.begin))
		ids[lod.id] = true
		previous_end = lod.end
	assert(previous_end == 0, "Last tree LOD must cover the far distance")
	for light in [data.lighting.ambient,data.lighting.sun,data.lighting.courtyard]:
		assert(light.energy >= 0 and light.color.size() == 3)
	assert(data.lighting.sun.rotation_degrees.size() == 3)
	assert(data.post_b.spandrel_top_y == [4.198,9.12])
	return data

func vec(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])

func rgb(values: Array) -> Color:
	return Color(values[0],values[1],values[2])

func visual_fit(bounds: AABB, size: Vector3, options: Dictionary) -> Vector3:
	if not options.get("preserve_aspect",false):
		return size/bounds.size
	var height: float = options.get("target_height",size.y)
	var width: float = options.get("max_canopy_width",size.x)
	var depth: float = options.get("max_canopy_depth",size.z)
	return Vector3.ONE*minf(height/bounds.size.y,minf(width/bounds.size.x,depth/bounds.size.z))

func add(parent: Node, child: Node, id: String) -> void:
	child.name = id
	parent.add_child(child)
	child.owner = parent.owner if parent.owner else parent

func group(parent: Node, id: String) -> Node3D:
	var result := Node3D.new()
	add(parent, result, id)
	return result

func replace_owned_visual(parent: Node, id: String) -> Node3D:
	var old := parent.get_node_or_null(id)
	if old:
		assert(old.get_meta("environment_art", false), "Refuse to replace unowned node")
		old.free()
	var result := group(parent, id)
	result.set_meta("environment_art", true)
	result.set_meta("preserve_source_material", true)
	return result

func compute_visual_bounds(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var bounds: AABB = relative_transform(root, mesh) * mesh.get_aabb()
		result = bounds if first else result.merge(bounds)
		first = false
	return result

func relative_transform(root: Node3D, child: Node3D) -> Transform3D:
	var result := child.transform
	var parent := child.get_parent()
	while parent != root:
		if parent is Node3D:
			result = parent.transform * result
		parent = parent.get_parent()
	return result

func extract_visual_parts(source: String, selectors: Array = [], use_derived := true) -> Node3D:
	var path: String = DERIVED.get(source,source) if use_derived else source
	var imported := (load(path if path.begins_with("res://") else MODELS + path) as PackedScene).instantiate()
	var result := Node3D.new()
	for original in imported.find_children("*", "MeshInstance3D", true, false):
		var surface_selection := not selectors.is_empty() and str(selectors[0]).begins_with("material:")
		if not selectors.is_empty() and not surface_selection and not str(original.name) in selectors:
			continue
		var visual := MeshInstance3D.new()
		visual.mesh = original.mesh
		if surface_selection:
			var extracted := ArrayMesh.new()
			for surface in original.mesh.get_surface_count():
				var material: Material = original.mesh.surface_get_material(surface)
				if material and ("material:"+material.resource_name) in selectors:
					extracted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,original.mesh.surface_get_arrays(surface))
					extracted.surface_set_material(extracted.get_surface_count()-1,material)
			visual.mesh = extracted
		visual.transform = relative_transform(imported, original)
		visual.material_override = original.material_override
		result.add_child(visual)
		visual.name = original.name
	imported.free()
	return result

func prepare_visual(source: String, size: Vector3, yaw := 0.0, selectors: Array = [],
		mat: Material = null, options: Dictionary = {}) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("preserve_source_material", true)
	wrapper.set_meta("source", source)
	var pivot := extract_visual_parts(source, selectors)
	pivot.name = "VisualPivot"
	wrapper.add_child(pivot)
	# Rotate before measuring, so target dimensions describe the map axes.
	pivot.rotation.y = deg_to_rad(yaw)
	var bounds := compute_visual_bounds(wrapper)
	var fit_options := options.duplicate()
	if source.begins_with("vegetation/"):
		fit_options["preserve_aspect"] = true
	if source.contains("tree_small_02"):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MODELS+"derived/tree_lod_manifest.json"))
		bounds = AABB(vec(data.reference_bounds.position),vec(data.reference_bounds.size))
		fit_options.merge(load_layout().courtyard.tree,false)
	assert(bounds.size.x > 0 and bounds.size.y > 0 and bounds.size.z > 0)
	var fit := visual_fit(bounds,size,fit_options)
	pivot.transform = Transform3D(Basis.from_scale(fit), Vector3.ZERO) * pivot.transform
	pivot.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * fit
	wrapper.set_meta("fit_scale",fit)
	wrapper.set_meta("fit_anchor",Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z))
	wrapper.set_meta("fit_reference_bounds",bounds)
	if mat:
		for mesh in pivot.get_children():
			# Drop unused original texture references on lit stone adaptations.
			var key: String = source+str(mesh.name)
			if not stone_meshes.has(key):
				var adapted: ArrayMesh = mesh.mesh.duplicate()
				for surface in adapted.get_surface_count():
					adapted.surface_set_material(surface,null)
				stone_meshes[key] = adapted
			mesh.mesh = stone_meshes[key]
			mesh.material_override = mat
	_record_source(source, pivot)
	return wrapper

func place(parent: Node3D, id: String, source: String, size: Vector3, at: Vector3,
		yaw := 0.0, selectors: Array = [], mat: Material = null, options: Dictionary = {}) -> Node3D:
	var module := ""
	if selectors == ["Object_4"] and size.is_equal_approx(Vector3(.55,3.05,.55)):
		module = "gothic_column"
	var wrapper: Node3D
	if not module.is_empty():
		wrapper = load(BASE+"scenes/art/modules/"+module+".tscn").instantiate()
		_record_source(source,wrapper.get_node("VisualPivot"))
	else:
		wrapper = prepare_visual(source, size, yaw, selectors, mat,options)
	add(parent, wrapper, id)
	wrapper.position = at
	if module.is_empty():
		assign_owners(wrapper, parent.owner if parent.owner else parent)
	return wrapper

func assign_owners(node: Node, owner_root: Node) -> void:
	for child in node.get_children():
		child.owner = owner_root
		assign_owners(child, owner_root)

func colour(value: Color, metallic := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = value
	mat.roughness = 0.78
	mat.metallic = metallic
	return mat

func box(parent: Node3D, id: String, size: Vector3, at: Vector3, mat: Material,
		collision := false) -> Node3D:
	var holder: Node3D = StaticBody3D.new() if collision else Node3D.new()
	add(parent, holder, id)
	holder.position = at
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat
	add(holder, mesh, "Mesh")
	if collision:
		holder.collision_layer = 1
		holder.collision_mask = 0
		var collider := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = size
		collider.shape = form
		add(holder, collider, "Collision")
	return holder

func hide_legacy(root: Node, path: String) -> void:
	var old := root.get_node_or_null(path)
	if old is GeometryInstance3D:
		old.hide()
		old.set_meta("art_hidden", true)

func apply_to_geometry(scene: Node3D, layout: Dictionary) -> void:
	var art := replace_owned_visual(scene, "EnvironmentArt")
	build_courtyard(scene, art, layout.courtyard,layout)
	build_stair_finishes(scene, art, int(layout.visual_feedback.stair_steps))
	var props := group(art, "Interiors")
	for entry in layout.geometry_props:
		place(props, entry.id, entry.source, vec(entry.size), vec(entry.position), entry.yaw)
		for path in entry.get("hide", []):
			hide_legacy(scene, path)
	# Keep original solid desk cover and locker/key anchors; only visuals change.
	for i in 2:
		var id := "WestNorth0" if i == 0 else "WestSouth0"
		hide_legacy(scene,"Cover/"+id+"/Mesh")
		place(props,"DisplayBase%d" % i,"derived/display_case_base.scn",Vector3(2.2,1.2,3),
			Vector3(4.3,0,11.5 if i == 0 else 18))
	for child in scene.get_node("StaffInterior").get_children():
		if str(child.name).begins_with("ChairLeg") or str(child.name).begins_with("Radio"):
			hide_legacy(scene, "StaffInterior/" + str(child.name))
	for child in scene.get_node("StorageInterior").get_children():
		if str(child.name).begins_with("Shelf") or str(child.name).begins_with("ToolBox"):
			hide_legacy(scene, "StorageInterior/" + str(child.name))
	var ceilings := group(art, "Ceilings")
	# No collision/navigation above the existing walkable volume.
	for r in [Rect2(0,0,36,9), Rect2(0,21,36,9), Rect2(0,9,12,12), Rect2(24,9,12,12)]:
		box(ceilings, "Ceiling%d" % ceilings.get_child_count(), Vector3(r.size.x,.15,r.size.y),
			Vector3(r.get_center().x,9.12,r.get_center().y), colour(Color(.71,.68,.59)))
	var gardner := Gardner.new()
	gardner.assign_architecture_roles(scene)
	batch_visuals(art.get_node("Arcade"))
	batch_visuals(art.get_node("Balustrades"))
	gardner.apply_geometry_palette(scene)
	build_interior_finishes(scene,art,layout)

func build_interior_finishes(scene: Node3D, art: Node3D, layout: Dictionary) -> void:
	var palette = load(BASE+"tools/material_palette.gd")
	var finishes := group(art,"InteriorFinishes")
	var gardner := Gardner.new()
	var wood := gardner.material_for_role("walnut_wood")
	var trim := palette.WOOD.duplicate() as StandardMaterial3D
	trim.albedo_color = Color("#e3c5a2")
	# The old A/C overlays are generated by apply_materials. The production room
	# layer replaces their visible faces and shares the original wall colliders.
	scene.get_node("WallFinishes").hide()
	var sculpture_floor := palette.CONCRETE.duplicate() as StandardMaterial3D
	sculpture_floor.albedo_color = Color("#979a9b")
	scene.get_node("FloorFinishes/SculptureWood").material_override = sculpture_floor
	for entry in layout.interior_finishes.rooms:
		var bounds := Rect2(entry.bounds[0],entry.bounds[1],entry.bounds[2],entry.bounds[3])
		var base: float = (entry.floor-1)*4.5
		var room := group(finishes,entry.id)
		var walls := group(room,"Walls")
		var paint := palette.PLASTER.duplicate() as StandardMaterial3D
		paint.albedo_color = Color(entry.wall)
		var gallery: bool = entry.has("wood")
		var panels := group(room,"Wainscot") if gallery else null
		var moulding := group(room,"Moulding") if gallery else null
		for wall_group in ["Exterior","Floor%dRooms" % int(entry.floor)]:
			for body in scene.get_node(wall_group).get_children():
				var visual := body.get_node_or_null("Mesh") as MeshInstance3D
				if not visual or not visual.mesh is BoxMesh:
					continue
				var wall: AABB = body.transform*visual.transform*visual.get_aabb()
				var id := str(body.name)
				palette._room_wall_faces(walls,id,wall,bounds,paint,.008,base,base+4.5)
				if gallery:
					palette._room_wall_faces(panels,id,wall,bounds,wood,.02,base+.008,base+.85)
					palette._room_wall_faces(moulding,id,wall,bounds,trim,.025,base+.824,base+.85)
		if gallery:
			var parquet := palette.WOOD_FLOOR.duplicate() as StandardMaterial3D
			parquet.albedo_color = Color(entry.wood)
			# Stop at the room-side face of each jamb. The Gardner layer owns the threshold.
			palette._floor(room,"Parquet",bounds.grow(-.02),base+.002,parquet)

func build_stair_finishes(scene: Node3D, art: Node3D, step_count: int) -> void:
	var palette := Gardner.new()
	var stone := palette.material_for_role("architectural_stone")
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nosing := BoxMesh.new()
	for stair_id in ["StairA", "StairB"]:
		var stair := scene.get_node(stair_id)
		for flight in 2:
			var ramp_name := "LowerRamp" if flight == 0 else "UpperRamp"
			var ramp := stair.get_node(ramp_name) as Node3D
			var ramp_size: Vector3 = ramp.get_node("Collision").shape.size
			var steps := stair.get_node(ramp_name+"Steps") as MeshInstance3D
			var bounds := steps.get_aabb()
			var direction := 1.0 if ramp.rotation.z>0 else -1.0
			var run := bounds.size.x/step_count
			nosing.size = Vector3(.045,.012,ramp_size.z-.05)
			for index in step_count:
				var x := bounds.position.x+(index*run+.025 if direction>0 else bounds.size.x-index*run-.025)
				var y := bounds.position.y+.15+index*absf(sin(ramp.rotation.z))*ramp_size.x/step_count
				trim.append_from(nosing,0,Transform3D(Basis.IDENTITY,Vector3(x,y+.005,bounds.get_center().z)))
	var mesh := MeshInstance3D.new()
	mesh.mesh = trim.commit()
	mesh.material_override = stone
	add(art,mesh,"StairNosings")

func batch_visuals(parent: Node3D) -> void:
	# Batch small and nonidentical pieces. Large repeated courtyard pieces save
	# their shared mesh and placements, then recreate the static batch on load.
	# Collision bodies remain separate so the real gaps still pass sight rays.
	var batches := {}
	for visual in parent.find_children("*","MeshInstance3D",true,false):
		if not visual.visible:
			continue
		# A batch has one override. Preserve multi-surface materials independently.
		if visual.mesh.get_surface_count()!=1: continue
		var material: Material = visual.material_override if visual.material_override else visual.mesh.surface_get_material(0)
		var material_key := str(material.get_rid()) if material else "null"
		var key := str(visual.mesh.get_rid())+str(visual.material_override.get_rid() if visual.material_override else "")
		if visual.mesh is BoxMesh:
			key = "box:"+str(visual.mesh.size)+":"+material_key+":"+str(visual.get_meta("material_role",""))
		# Identical primitive spindles are created separately by box().
		if visual.get_parent().get_meta("rail_spindle",false):
			key = "spindles:"+material_key+str(visual.mesh.get_aabb())+str(visual.get_meta("material_role",""))
		if visual.get_meta("arch_spandrel",false): key = "spandrels:"+material_key
		if visual.get_meta("door_detail",false): key = "door-role:"+material_key
		if not batches.has(key):
			batches[key] = []
		batches[key].append(visual)
	for key in batches:
		var members: Array = batches[key]
		if members.size() < 2:
			continue
		var first := members[0] as MeshInstance3D
		var shared := first.mesh as ArrayMesh
		var share_mesh: bool = parent.name in [&"Arcade", &"Balustrades"] and shared != null \
			and not first.get_meta("arch_spandrel", false) \
			and (shared.surface_get_array_len(0) >= 1024 or first.get_parent().get_meta("rail_spindle",false)) \
			and members.all(func(member: MeshInstance3D) -> bool: return member.mesh == shared)
		var batch: GeometryInstance3D
		var placements: Array[Transform3D] = []
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in members.size():
			var relative := relative_transform(parent,members[i])
			if share_mesh:
				placements.append(relative)
			else:
				surface.append_from(members[i].mesh,0,relative)
			var hidden_root: Node3D = members[i]
			var ancestor: Node = members[i].get_parent()
			while ancestor != parent:
				if ancestor is Node3D and not ancestor.scene_file_path.is_empty():
					hidden_root = ancestor
				ancestor = ancestor.get_parent()
			hidden_root.hide()
			hidden_root.set_meta("art_hidden",true)
		if share_mesh:
			var shared_batch := preload("res://maps/isg_museum/scripts/courtyard_mesh_instances.gd").new()
			shared_batch.shared_mesh = shared
			shared_batch.placements = placements
			batch = shared_batch
		else:
			var static_batch := MeshInstance3D.new()
			static_batch.mesh = surface.commit()
			batch = static_batch
		if first.get_meta("arch_spandrel",false):
			# Different rotated bay transforms produced sub-micrometre gaps/overlaps
			# at 13.72/16.28 m, visible as bright raster seams. Weld their final X/Z
			# coordinates after transformation; keep the shared arch profile's Y.
			var static_batch := batch as MeshInstance3D
			var arrays := static_batch.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices.size():
				vertices[vertex].x = snappedf(vertices[vertex].x,.00001)
				vertices[vertex].z = snappedf(vertices[vertex].z,.00001)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			var welded := ArrayMesh.new()
			welded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			static_batch.mesh = welded
		batch.material_override = members[0].material_override
		batch.set_meta("art_batch",true)
		if members[0].has_meta("material_role"): batch.set_meta("material_role",members[0].get_meta("material_role"))
		add(parent,batch,"Batch%d" % parent.get_child_count())

func arch_profile(width: float, config: Dictionary) -> Array[Vector3]:
	var path: Array[Vector3] = []
	var n: int = config.arch_segments
	for i in n+1:
		var t := float(i)/n
		var half := t*2 if t <= .5 else (1-t)*2
		var x := -width/2+width/2*half*half
		if t > .5:
			x = -x
		path.append(Vector3(x,config.arch_rise*(.65*half+.35*half*half),0))
	return path

func build_pointed_arch(width: float, config: Dictionary) -> Node3D:
	var root := Node3D.new()
	var path := arch_profile(width,config)
	var n := path.size()-1
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := path[i]
		var b := path[i+1]
		# Closed voussoir ribbon, with an exact shared apex and spring points.
		var corners: Array[Vector3] = []
		for p in [a,b]:
			for offset in [Vector3(0,0,-config.arch_depth/2),Vector3(0,config.arch_thickness,-config.arch_depth/2),
				Vector3(0,config.arch_thickness,config.arch_depth/2),Vector3(0,0,config.arch_depth/2)]:
				corners.append(p+offset)
		for j in 4:
			for index in [j,(j+1)%4,4+(j+1)%4,j,4+(j+1)%4,4+j]:
				surface.add_vertex(corners[index])
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = COURTYARD_STONE
	add(root,mesh,"Ribbon")
	for side in [-1,1]:
		var joint := Marker3D.new()
		add(root,joint,"Left" if side < 0 else "Right")
		joint.position.x = side*width/2
	return root

func _spandrel_face(tool: SurfaceTool, polygon: Array, planes: Array[Plane]) -> void:
	# Miter the four perimeter walls into disjoint sectors at the courtyard corners.
	for plane in planes:
		var clipped := []
		if polygon.is_empty(): return
		var previous: Vector3 = polygon[-1]
		var before := plane.distance_to(previous)
		for current: Vector3 in polygon:
			var distance := plane.distance_to(current)
			if (distance>=0)!=(before>=0): clipped.append(previous.lerp(current,before/(before-distance)))
			if distance>=0: clipped.append(current)
			previous = current
			before = distance
		polygon = clipped
	if polygon.size()<3: return
	for i in range(1,polygon.size()-1):
		if (polygon[i]-polygon[0]).cross(polygon[i+1]-polygon[0]).length()<.000001: continue
		for p: Vector3 in [polygon[0],polygon[i],polygon[i+1]]:
			tool.set_uv(Vector2(p.x+p.z,p.y+p.z))
			tool.add_vertex(p)

func build_arch_spandrel(width: float, path: Array[Vector3], top_y: float,
		config: Dictionary, placement: Transform3D, side: int, first: bool, last: bool) -> Node3D:
	top_y = snappedf(top_y,.00001)
	var root := Node3D.new()
	var depth: float = config.arch_depth
	var outer: Array[Vector3] = []
	for point in path: outer.append(point+Vector3.UP*config.arch_thickness)
	assert(top_y>config.arch_rise+config.arch_thickness)
	# Extend only the perimeter ends, then clip to the exact 45-degree corner seam.
	if (first and side<2) or (last and side>=2): outer.push_front(outer[0]-Vector3.RIGHT*depth/2)
	if (last and side<2) or (first and side>=2): outer.append(outer[-1]+Vector3.RIGHT*depth/2)
	var sectors := [[Vector3(1,0,-1),3.0,Vector3(-1,0,-1),-33.0],
		[Vector3(1,0,1),33.0,Vector3(-1,0,1),-3.0],
		[Vector3(-1,0,1),-3.0,Vector3(-1,0,-1),-33.0],
		[Vector3(1,0,1),33.0,Vector3(1,0,-1),3.0]]
	var planes: Array[Plane] = []
	for i in [0,2]:
		var normal: Vector3 = sectors[side][i].normalized()
		var d: float = sectors[side][i+1]/sqrt(2)
		planes.append(Plane(placement.basis.transposed()*normal,d-normal.dot(placement.origin)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Plaster faces meet their horizontal cap at a hard masonry edge. Smoothing
	# only the cap's endpoint vertices creates bright slivers down each bay end.
	tool.set_smooth_group(-1)
	var contact := SurfaceTool.new()
	contact.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outer.size()-1:
		var a := outer[i]
		var b := outer[i+1]
		for face in [-1,1]:
			var z: float = face*depth/2
			var polygon := [Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),Vector3(b.x,top_y,z),Vector3(a.x,top_y,z)]
			if face==1: polygon.reverse()
			_spandrel_face(tool,polygon,planes)
		# Internal stone/plaster contact is collision-only, never a duplicate render face.
		_spandrel_face(contact,[a+Vector3(0,0,depth/2),b+Vector3(0,0,depth/2),b-Vector3(0,0,depth/2),a-Vector3(0,0,depth/2)],planes)
	var cap := [Vector3(outer[0].x,top_y,-depth/2),Vector3(outer[-1].x,top_y,-depth/2),Vector3(outer[-1].x,top_y,depth/2),Vector3(outer[0].x,top_y,depth/2)]
	var cap_planes := planes.duplicate()
	if placement.origin.y<4:
		# The real upper floor owns the corridor half of this horizontal interface.
		for edge in [[Vector3.RIGHT,12.0],[Vector3.LEFT,-24.0],[Vector3.BACK,9.0],[Vector3.FORWARD,-21.0]]:
			var normal: Vector3 = edge[0]
			cap_planes.append(Plane(placement.basis.transposed()*normal,edge[1]-normal.dot(placement.origin)))
	_spandrel_face(tool,cap,cap_planes)
	_spandrel_face(contact,cap,planes)
	for end in [0,outer.size()-1]:
		var p := outer[end]
		var polygon := [p-Vector3(0,0,depth/2),p+Vector3(0,0,depth/2),Vector3(p.x,top_y,depth/2),Vector3(p.x,top_y,-depth/2)]
		if end==0: polygon.reverse()
		# Adjacent bays meet here. An internal render cap would smooth the front
		# normal toward its end face and expose a bright seam at grazing angles.
		_spandrel_face(contact,polygon,planes)
	tool.generate_normals()
	tool.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = Gardner.new().material_for_role("courtyard_plaster")
	mesh.set_meta("material_role","courtyard_plaster")
	mesh.set_meta("arch_spandrel",true)
	add(root,mesh,"Masonry")
	root.set_meta("outer_profile",outer)
	root.set_meta("top_y",top_y)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("arch_spandrel_collision",true)
	add(root,body,"World")
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	var faces := mesh.mesh.get_faces()
	faces.append_array(contact.commit().get_faces())
	shape.set_faces(faces)
	shape.backface_collision = true
	collision.shape = shape
	add(body,collision,"Collision")
	return root

func validate_arcade_joints(root: Node3D, tolerance := .005) -> Array[String]:
	var errors: Array[String] = []
	for arch in root.get_children():
		if not str(arch.name).begins_with("Arch"):
			continue
		for id in ["Left","Right"]:
			var at := relative_transform(root,arch.get_node(id)).origin
			var joined := false
			for column in root.get_children():
				if str(column.name).begins_with("Column") and not column is StaticBody3D:
					joined = joined or at.distance_to(column.position+Vector3.UP*3.05) <= tolerance
			if not joined:
				errors.append(str(arch.name)+"/"+id)
	return errors

func build_hedge_segments(at: Vector3, size: Vector3, arcade: Node3D, clearance: float) -> Array:
	var along_x := size.x > size.z
	var length := maxf(size.x,size.z)
	var origin := at.x if along_x else at.z
	var intervals: Array = [Vector2(origin-length/2,origin+length/2)]
	for column in arcade.get_children():
		if not str(column.name).begins_with("Column") or column is StaticBody3D or column.position.y > .1:
			continue
		var cross_distance := absf(column.position.z-at.z) if along_x else absf(column.position.x-at.x)
		if cross_distance > .3:
			continue
		var bounds := AABB(column.position-Vector3(.15,0,.15),Vector3(.3,1.2,.3))
		var cut := Vector2(bounds.position.x-clearance,bounds.end.x+clearance) if along_x else Vector2(bounds.position.z-clearance,bounds.end.z+clearance)
		var next: Array = []
		for interval: Vector2 in intervals:
			if cut.y <= interval.x or cut.x >= interval.y:
				next.append(interval)
			else:
				if cut.x > interval.x:
					next.append(Vector2(interval.x,cut.x))
				if cut.y < interval.y:
					next.append(Vector2(cut.y,interval.y))
		intervals = next
	var result: Array = []
	for interval: Vector2 in intervals:
		if interval.y-interval.x < .1:
			continue
		var p := at
		var s := size
		if along_x:
			p.x = (interval.x+interval.y)/2
			s.x = interval.y-interval.x
		else:
			p.z = (interval.x+interval.y)/2
			s.z = interval.y-interval.x
		result.append({"position":p,"size":s})
	return result

func build_courtyard(scene: Node3D, art: Node3D, config: Dictionary, layout: Dictionary) -> void:
	var stone: Material = COURTYARD_STONE
	var statue_mat: Material = STATUE_STONE
	var leaves := colour(Color(.12,.24,.065))
	var metal := colour(Color(.16,.19,.19), .55)
	var garden := scene.get_node("Courtyard")
	var arcade := group(art, "Arcade")
	var gothic := "architecture/gothic_architectural_structures/gothic_architectural_structures.glb"
	var mouldings := SurfaceTool.new()
	mouldings.begin(Mesh.PRIMITIVE_TRIANGLES)
	var column_collars := SurfaceTool.new()
	column_collars.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collar := CylinderMesh.new()
	collar.top_radius = .205
	collar.bottom_radius = .205
	collar.height = .045
	collar.radial_segments = 12
	collar.rings = 0
	var arch_trim_profiles := {}
	var lower_profile: Dictionary = layout.visual_feedback.duplicate()
	lower_profile.arch_rise = layout.visual_feedback.lower_arch_rise
	var trim_config: Dictionary = layout.visual_feedback.duplicate()
	trim_config.arch_thickness = .038
	trim_config.arch_depth = .018
	var occupied_columns := {}
	# The central 2 m opening is bounded at 17/19 or 14/16, never filled by a post.
	for side in 4:
		for base_y in [0.0, 4.5]:
			for offset in [0.0, 2.5, 5.0, 7.0, 9.5, 12.0]:
				var p := Vector3(12+offset,base_y,9 if side == 0 else 21)
				if side >= 2:
					p = Vector3(12 if side == 2 else 24,base_y,9+offset)
				# Posts touching an entrance sit OUTSIDE its clear width.
				if offset == 5.0:
					p.x -= .28 if side < 2 else 0.0
					p.z -= .28 if side >= 2 else 0.0
				if offset == 7.0:
					p.x += .28 if side < 2 else 0.0
					p.z += .28 if side >= 2 else 0.0
				# The two neighbouring arcades share a single corner column.
				if occupied_columns.has(p):
					continue
				occupied_columns[p] = true
				for height in [.23,2.94]:
					column_collars.append_from(collar,0,Transform3D(Basis.IDENTITY,p+Vector3.UP*height))
				place(arcade,"Column%d" % arcade.get_child_count(),gothic,Vector3(.55,3.05,.55),p,
					0,["Object_4"],stone)
				var body := StaticBody3D.new()
				add(arcade,body,"ColumnBody%d" % arcade.get_child_count())
				body.position = p
				body.collision_layer = 1
				body.collision_mask = 0
				var shaft := CollisionShape3D.new()
				var form := CylinderShape3D.new()
				form.radius = .15
				form.height = 2.85
				shaft.shape = form
				shaft.position.y = 1.625
				add(body,shaft,"Shaft")
				var foot := CollisionShape3D.new()
				var foot_shape := BoxShape3D.new()
				foot_shape.size = Vector3(.55,.2,.55)
				foot.shape = foot_shape
				foot.position.y = .1
				add(body,foot,"Foot")
			for pair in [[.0,2.5],[2.5,4.72],[4.72,7.28],[7.28,9.5],[9.5,12.0]]:
				var width: float = pair[1]-pair[0]
				var arch_config: Dictionary = lower_profile if base_y == 0 else layout.visual_feedback
				var arch := build_pointed_arch(width,arch_config)
				add(arcade,arch,"Arch%d" % arcade.get_child_count())
				assign_owners(arch,art.owner)
				arch.position = Vector3(12+(pair[0]+pair[1])/2,base_y+3.05,9 if side == 0 else 21)
				if side >= 2:
					arch.position = Vector3(12 if side == 2 else 24,base_y+3.05,9+(pair[0]+pair[1])/2)
					arch.rotation.y = PI/2
				var trim_key := Vector2(width,arch_config.arch_rise)
				if not arch_trim_profiles.has(trim_key):
					trim_config.arch_rise = arch_config.arch_rise
					var profile := build_pointed_arch(width,trim_config)
					arch_trim_profiles[trim_key] = profile.get_node("Ribbon").mesh
					profile.free()
				var inward := 1 if side in [0,2] else -1
				var trim_transform := arch.transform
				trim_transform.origin += arch.basis*Vector3(0,.038,inward*(layout.visual_feedback.arch_depth/2+.008))
				trim_transform.basis.x *= .96
				mouldings.append_from(arch_trim_profiles[trim_key],0,trim_transform)
				var top: float = layout.post_b.spandrel_top_y[0 if base_y==0 else 1]
				var spandrel := build_arch_spandrel(width,arch_profile(width,arch_config),top-arch.position.y,
					arch_config,arch.transform,side,pair[0]==0,pair[1]==12)
				add(arch,spandrel,"Spandrel")
				assign_owners(arch,art.owner)
	var trim_mesh := MeshInstance3D.new()
	trim_mesh.mesh = mouldings.commit()
	trim_mesh.material_override = Gardner.new().material_for_role("architectural_stone")
	trim_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add(art,trim_mesh,"ArcadeMouldings")
	var collar_mesh := MeshInstance3D.new()
	collar_mesh.mesh = column_collars.commit()
	collar_mesh.material_override = trim_mesh.material_override
	collar_mesh.cast_shadow = trim_mesh.cast_shadow
	add(art,collar_mesh,"ColumnCollars")
	# A small stone junction caps each unchanged column and closes the outer miter.
	for base_y in [0.0,4.5]:
		for corner in [Vector3(12,0,9),Vector3(24,0,9),Vector3(12,0,21),Vector3(24,0,21)]:
			var cap := box(arcade,"SpandrelCorner%d" % arcade.get_child_count(),
				Vector3(layout.visual_feedback.arch_depth,layout.visual_feedback.arch_thickness,layout.visual_feedback.arch_depth),
				corner+Vector3.UP*(base_y+3.05+layout.visual_feedback.arch_thickness/2),stone,true)
			cap.set_meta("arch_spandrel_collision",true)
			# This box stays inside the visible masonry union, above the curved opening.
			# It seals numerical ray leaks exactly on cross-body triangle-edge miters.
			var core := CollisionShape3D.new()
			var core_shape := BoxShape3D.new()
			var bottom: float = base_y+layout.post_b.corner_core_bottom
			var top: float = layout.post_b.spandrel_top_y[0 if base_y==0 else 1]
			core_shape.size = Vector3(layout.post_b.corner_core_depth,top-bottom,layout.post_b.corner_core_depth)
			core.shape = core_shape
			core.position.y = (bottom+top)/2-cap.position.y
			add(cap,core,"MasonryCore")
	# Existing cover colliders remain exactly 1.3 x 1.2 x 1.3 m.
	for index in config.statues.size():
		var at := vec(config.statues[index])
		var pedestal := garden.get_node("Planter%d" % index)
		pedestal.get_node("Mesh").material_override = stone
		box(art,"PedestalCap%d" % index,Vector3(1.3,.08,1.3),at+Vector3(0,1.16,0),stone)
		place(art,"Statue%d" % index,"exhibits/terpsichore_lyran/terpsichore_lyran_by_canova.glb",
			Vector3(.72,1.27,.64),at+Vector3(0,1.2,0),rad_to_deg(atan2(18-at.x,15-at.z)),[],statue_mat)
	for child in garden.get_children():
		var id := str(child.name)
		if id.begins_with("Ground") and child is StaticBody3D:
			var mesh := child.get_node("Mesh") as MeshInstance3D
			mesh.mesh = mesh.mesh.duplicate()
			mesh.mesh.size.y = .9
			mesh.position.y = -.15
			mesh.material_override = stone
			var size: Vector3 = child.get_node("Collision").shape.size
			mesh.hide()
			mesh.set_meta("art_hidden",true)
			for segment in build_hedge_segments(child.position,size,arcade,-.005):
				var span: Vector3 = segment.size
				span.y = .9
				box(art,"Masonry"+str(art.get_child_count()),span,segment.position-Vector3.UP*.15,Gardner.new().material_for_role("garden_wall_stone"))
			# Dense visible foliage core matches the top 0.3 m of solid sight cover.
			var core := box(art,"HedgeCore"+id,Vector3(size.x,.3,size.z),child.position+Vector3(0,.45,0),leaves)
			core.hide() # Collision remains in Ground*; visible leafy shell replaces cube.
			core.set_meta("art_hidden",true)
			for segment in build_hedge_segments(child.position,size,arcade,-.003):
				build_hedge_shell(art,segment.position,segment.size,id+"_%d" % art.get_child_count(),layout.vegetation)
		elif id.begins_with("UpperRail"):
			# Replace solid wall with real bars and spindles. Rays pass the visible gaps.
			child.get_node("Mesh").hide()
			child.get_node("Mesh").set_meta("art_hidden",true)
			child.get_node("Collision").disabled = true
	build_railings(art, stone)
	# Extract basin only, preserving its vertical proportions. Upper tiers omitted.
	var fountain := garden.get_node("FountainBase")
	fountain.get_node("Mesh").hide()
	fountain.get_node("Mesh").set_meta("art_hidden",true)
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.5
	cylinder.height = .6
	fountain.get_node("Collision").shape = cylinder
	place(art,"FountainBasin","architecture/italian_fountain/fountain.glb",Vector3(3,.48,3),
		Vector3(18,0,15),0,["Object002_Material #2_0"],stone)
	var water := colour(Color(.17,.4,.42,.62), .2)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var surface := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.27
	disc.bottom_radius = 1.27
	disc.height = .025
	surface.mesh = disc
	surface.material_override = preload("res://maps/isg_museum/resources/courtyard_water.tres")
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add(art,surface,"Water")
	surface.position = Vector3(18,.29,15)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.40
	ring.outer_radius = 1.49
	ring.rings = 48
	ring.ring_segments = 8
	rim.mesh = ring
	rim.material_override = Gardner.new().material_for_role("architectural_stone")
	rim.position = Vector3(18,.445,15)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add(art,rim,"FountainRim")
	var jet := MeshInstance3D.new()
	var nozzle := CylinderMesh.new()
	nozzle.top_radius = .025
	nozzle.bottom_radius = .06
	nozzle.height = .55
	jet.mesh = nozzle
	jet.material_override = water
	add(art,jet,"SmallJet")
	jet.position = Vector3(18,.57,15)
	build_roof(art,config,metal)
	var lighting: Dictionary = layout.lighting.courtyard
	for fixture in lighting.fixtures:
		var light := OmniLight3D.new()
		add(art,light,"CourtyardLight_"+fixture.id)
		light.position = vec(fixture.position)
		light.light_color = rgb(lighting.color)
		light.light_energy = lighting.energy
		light.omni_range = lighting.range
		light.shadow_enabled = layout.quality.shadows and lighting.shadows
		build_lantern(art,fixture.id,light.position,light.light_color,metal)

func build_railings(art: Node3D, stone: Material) -> void:
	var rails := group(art,"Balustrades")
	var palette := Gardner.new()
	var plaster := palette.material_for_role("courtyard_plaster")
	# The spindles use the full honey oak colour. Share its grain with both rails.
	var oak := palette.material_for_role("railing_oak") as StandardMaterial3D
	var base := oak.duplicate() as StandardMaterial3D
	var handrail := oak.duplicate() as StandardMaterial3D
	base.albedo_color = Color("#ae7f52") / Color("#c99a68")
	handrail.albedo_color = Color("#a57245") / Color("#c99a68")
	var lathe := SurfaceTool.new()
	lathe.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Exact axes keep vertex bytes stable across math libraries, including the UV seam.
	const C := 0.8660254037844386 # cos(30 degrees)
	const RING := [
		Vector3(1,0,0), Vector3(C,0,.5), Vector3(.5,0,C),
		Vector3(0,0,1), Vector3(-.5,0,C), Vector3(-C,0,.5),
		Vector3(-1,0,0), Vector3(-C,0,-.5), Vector3(-.5,0,-C),
		Vector3(0,0,-1), Vector3(.5,0,-C), Vector3(C,0,-.5),
	]
	var profile := [Vector2(.055,-.36),Vector2(.055,-.30),Vector2(.034,-.26),Vector2(.065,-.14),Vector2(.052,-.07),Vector2(.029,.16),Vector2(.045,.25),Vector2(.055,.30),Vector2(.055,.36)]
	for j in range(profile.size()-1):
		for k in RING.size():
			for idx in [0,1,2,2,1,3]:
				var p: Vector2 = profile[j+(idx>>1)]
				var step: int = k + (idx & 1)
				var u := float(step) / RING.size()
				var direction: Vector3 = RING[step % RING.size()]
				lathe.set_uv(Vector2(u,p.y+.36))
				lathe.set_normal(direction)
				lathe.add_vertex(direction*p.x+Vector3.UP*p.y)
	lathe.index()
	var turned := lathe.commit()
	var offsets := [0.0,2.5,4.72,7.28,9.5,12.0]
	for side in 4:
		var rail := group(rails,"Side%d" % side)
		rail.position = Vector3(12,4.5,9 if side == 0 else 21)
		if side >= 2:
			rail.position = Vector3(12 if side == 2 else 24,4.5,21)
			rail.rotation.y = PI/2
		# The slab owns the corridor side of the edge. Trim ends butt into the cross pieces.
		var inward := 1.0 if side in [0, 2] else -1.0
		var fascia_length := 12.0 if side < 2 else 11.45
		var lip_length := 12.0 if side < 2 else 11.43
		box(rail,"Fascia",Vector3(fascia_length,.300,.275),Vector3(6,-.152,inward*.1375),plaster)
		box(rail,"Lip",Vector3(lip_length,.035,.285),Vector3(6,-.024,inward*.1425),stone)
		for i in 5:
			var width: float = offsets[i+1]-offsets[i]
			var mid: float = offsets[i]+width*.5
			box(rail,"Base%d"%i,Vector3(width-.46,.24,.24),Vector3(mid,.12,0),base,true)
			box(rail,"Bar%d"%i,Vector3(width-.28,.24,.24),Vector3(mid,1.08,0),handrail,true)
			var count := roundi((width-.44)/.25)
			for j in count:
				var x: float = offsets[i]+.22+(j+.5)*(width-.44)/count
				var spindle := box(rail,"Spindle%d_%d"%[i,j],Vector3(.12,.72,.12),Vector3(x,.6,0),oak,true)
				spindle.get_node("Mesh").mesh = turned
				spindle.set_meta("rail_spindle",true)

func build_hedge_shell(parent: Node3D, at: Vector3, size: Vector3, id: String, config: Dictionary) -> void:
	if hedge_material == null:
		hedge_material = colour(Color.WHITE)
		hedge_material.vertex_color_use_as_albedo = true
		hedge_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		hedge_material.albedo_texture = load(MODELS+"vegetation/shrub_04/textures/shrub_04_diff_2k.jpg")
	var along_x := size.x > size.z
	var length := maxf(size.x,size.z)
	var depth: float = config.hedge_foliage_depth
	var height: float = config.hedge_foliage_height
	var center := at+Vector3(0,.3,0)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(ceil(length/.075))
	# Closed leafy volume with shallow bevels; the world collider is unchanged.
	var profile := [Vector2(-.45,0),Vector2(-.45,.22),Vector2(-.4,.235),Vector2(0,.24),
		Vector2(.4,.235),Vector2(.45,.22),Vector2(.45,0)]
	for i in steps:
		for j in profile.size()-1:
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var t := -length/2+float(i+corner.x)/steps*length
				var cross: Vector2 = profile[j+corner.y]
				var variation := .015*sin(t*19+j*2)
				var point := Vector3(t,clampf(cross.y+variation,0,.3),cross.x*depth)
				if not along_x:
					point = Vector3(point.z,point.y,point.x)
				# Sample the green interior of the source leaf for the recessed fill.
				surface.set_uv(Vector2(.17,.21)+Vector2(float(corner.x)*.02,float(corner.y)*.03))
				surface.set_color(Color(.25,.42,.2))
				point.y *= height/.3
				surface.add_vertex(center+point)
	# Close both ends using the same profile as the leafy shell.
	for end in [-1, 1]:
		for j in range(1, profile.size()-1):
			var indices := [0, j, j+1] if end == 1 else [0, j+1, j]
			for index in indices:
				var cross: Vector2 = profile[index]
				var t: float = end*length*.5
				var p := Vector3(t,clampf(cross.y+.015*sin(t*19+index*2),0,.3)*height/.3,cross.x*depth)
				if not along_x:
					p = Vector3(p.z,p.y,p.x)
				surface.set_uv(Vector2(.17,.21))
				surface.set_color(Color(.25,.42,.2))
				surface.add_vertex(center+p)
	# Dense individual folded leaves cover the top and both visible vertical faces.
	for i in steps:
		for j in 13:
			var t := -length/2+(i+.5+.18*sin(i*3+j*2))/steps*length
			var side := j >= 5
			var sign_side := -1.0 if j < 9 else 1.0
			var y := .275+.01*sin(i+j) if not side else .035+float((j-5)%4)*.075
			var across := (float(j-2)/2*.46 if not side else sign_side*.49)*depth
			var c := Vector3(t,y,across)
			var axis := Vector3(.072,.008*sin(i+j),.018*sin(i*2+j))
			var other := Vector3(.014,.062,.004) if side else Vector3(.014,.008,.069)
			var fold := Vector3(0,0,sign_side*.02) if side else Vector3(0,.026,0)
			# Eight-sided folded leaves use the actual Shrub 04 leaf UV island.
			for k in 8:
				for uv: Vector2 in [Vector2(cos(k*TAU/8),sin(k*TAU/8)),Vector2(cos((k+1)*TAU/8),sin((k+1)*TAU/8)),Vector2.ZERO]:
					var offset := axis*uv.x+other*uv.y+(fold if uv == Vector2.ZERO else Vector3.ZERO)
					var point: Vector3 = c+offset
					point.x = clampf(point.x,-length/2,length/2)
					point.y = clampf(point.y,0,.3)
					if not along_x:
						point = Vector3(point.z,point.y,point.x)
					surface.set_uv(Vector2(.17,.215)+Vector2(uv.x*.059,uv.y*.105))
					surface.set_color(Color(.52,.72,.4).darkened(.025*((i+j)%5)))
					point.z = clampf(point.z,-depth/2,depth/2) if along_x else point.z
					point.x = point.x if along_x else clampf(point.x,-depth/2,depth/2)
					point.y *= height/.3
					surface.add_vertex(center+point)
	surface.generate_normals()
	var visual := MeshInstance3D.new()
	visual.mesh = surface.commit()
	visual.material_override = hedge_material
	add(parent,visual,"HedgeLeaves_"+id)

func build_lantern(parent: Node3D, id: String, at: Vector3, tint: Color, metal: Material, mount := Vector3.ZERO) -> void:
	var fixture := group(parent,"Lantern_"+id)
	fixture.position = at
	var glass := colour(tint)
	glass.emission_enabled = true
	glass.emission = tint
	glass.emission_energy_multiplier = 1.4
	box(fixture,"GlowingPane",Vector3(.16,.32,.16),Vector3.ZERO,glass)
	for y in [-.19,.19]:
		box(fixture,"Rim%d" % fixture.get_child_count(),Vector3(.25,.04,.25),Vector3(0,y,0),metal)
	for x in [-.11,.11]:
		for z in [-.11,.11]:
			box(fixture,"Bar%d" % fixture.get_child_count(),Vector3(.025,.36,.025),Vector3(x,0,z),metal)
	if mount == Vector3.ZERO:
		mount = Vector3(-.35 if at.x < 18 else .35,0,0)
	if mount.y < 0:
		box(fixture,"Post",Vector3(.065,-mount.y,.065),mount*.5,metal)
		box(fixture,"Foot",Vector3(.23,.05,.23),mount+Vector3.UP*.025,metal)
	else:
		var arm := mount.abs()+Vector3(.045,.045,.045)
		box(fixture,"Bracket",arm,mount*.5+Vector3.UP*.05,metal)
		var plate := Vector3(.06,.28,.17) if mount.x != 0 else Vector3(.17,.28,.06)
		box(fixture,"Plate",plate,mount*.9+Vector3.UP*.05,metal)

func build_roof(art: Node3D, config: Dictionary, metal: Material) -> void:
	var roof := group(art,"Roof")
	var glass := colour(Color(.55,.74,.84,.16))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = .16
	var rise: float = config.roof_ridge-config.roof_eave
	var slope := atan2(rise,6)
	for side in [-1,1]:
		var pane := box(roof,"Glass%d" % side,Vector3(sqrt(36+rise*rise),.025,12),
			Vector3(18+side*3,config.roof_eave+rise/2,15),glass)
		pane.rotation.z = -side*slope
		for z in range(9,22,2):
			var beam := box(roof,"Rafter%d" % roof.get_child_count(),Vector3(sqrt(36+rise*rise),.1,.1),
				Vector3(18+side*3,config.roof_eave+rise/2,z),metal)
			beam.rotation.z = -side*slope
		for x in ([0.0,2.0,4.0,6.0] if side == 1 else [2.0,4.0,6.0]):
			box(roof,"Purlin%d" % roof.get_child_count(),Vector3(.08,.1,12),
				Vector3(18+side*x,config.roof_ridge-rise*x/6,15),metal)

func apply_to_exhibits(scene: Node3D, _layout: Dictionary) -> void:
	var ivory := Gardner.new().material_for_role("architectural_stone")
	for id in ["S1","S2"]:
		scene.get_node(id+"/BasePlate").material_override = ivory
	var velvet := colour(Color("#54262c"))
	velvet.roughness = 1.0
	for id in ["H1","H2"]:
		var drawer := scene.get_node(id)
		var lining := replace_owned_visual(drawer,"InteriorLining")
		box(lining,"Velvet",Vector3(1.32,.008,.80),Vector3(0,-.036,0),velvet)
	var bird := replace_owned_visual(scene.get_node("S1/Artifact"),"EnvironmentArt")
	var bronze := colour(Color(.36,.22,.08),.72)
	for side in [-1,1]:
		for i in 7:
			var feather := MeshInstance3D.new()
			var shape := SphereMesh.new()
			shape.radius = .05
			shape.height = .4
			shape.radial_segments = 8
			shape.rings = 4
			feather.mesh = shape
			feather.material_override = bronze
			add(bird,feather,"Feather%d" % bird.get_child_count())
			feather.position = Vector3(side*(.18+i*.055),.08+i*.015,.07)
			feather.rotation.z = side*(.45+i*.13)
			feather.scale.z = .42
	var bust := replace_owned_visual(scene.get_node("S2/Artifact"),"EnvironmentArt")
	for id in ["BustBase","Shoulders","Neck","Head"]:
		hide_legacy(scene,"S2/Artifact/"+id)
	place(bust,"Bust","exhibits/modern_abstract_bust/modern-abstract-bust.glb",
		Vector3(.58,.78,.42),Vector3(0,-.3,0))
	var watch := replace_owned_visual(scene.get_node("H2/Artifact"),"EnvironmentArt")
	for id in ["Watch","Face","HourHand","MinuteHand"]:
		hide_legacy(scene,"H2/Artifact/"+id)
	place(watch,"PocketWatch","exhibits/pocket_watch/pocket_watch_2k.gltf",
		Vector3(.4,.12,.44),Vector3(0,0,0))
	var alarm := replace_owned_visual(scene.get_node("GalleryAlarmSwitch"),"EnvironmentArt")
	place(alarm,"PowerBox","security/power_box_01/power_box_01_2k.gltf",Vector3(.6,.55,.12),Vector3(0,-.275,0))
	hide_legacy(scene,"GalleryAlarmSwitch/Panel")
	for id in ["A2","C2"]:
		apply_painting(scene.get_node(id))

func apply_painting(scene: Node3D) -> void:
	if scene.name == &"PaintingT1":
		var label := scene.get_node("Label3D") as Label3D
		# A camera-facing label rotates one edge into the nearby gallery wall.
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		label.position.z = .03
	# Preserve Canvas as the script's visibility target, and preserve T2's Visual.
	var visual := scene.get_node_or_null("Visual")
	if visual == null:
		visual = scene
	var large := visual != scene
	var frame_parent: Node = visual
	if not large and scene.has_node("Frame"):
		frame_parent = scene.get_node("Frame")
		var previous := scene.get_node_or_null("EnvironmentArt")
		if previous and previous.get_meta("environment_art",false):
			previous.free()
	var frame := replace_owned_visual(frame_parent,"EnvironmentArt")
	var size := Vector3(1.54,1.18,.07) if large else Vector3(1.14,.92,.07)
	var small := str(scene.name) in ["A2","C2"]
	var fitted_frame := place(frame,"Frame","frames/hanging_picture_frame_01/hanging_picture_frame_01_2k.gltf" if small else
		"frames/fancy_picture_frame_01/fancy_picture_frame_01_2k.gltf",size,
		Vector3(0,-size.y/2,0),0,["material:hanging_picture_frame_01"] if small else ["fancy_picture_frame_01"])
	# T1's anchor is 3 cm off the wall. Keep the deeper imported frame in front
	# of its backing, rather than allowing 5 mm of stone-wall penetration.
	fitted_frame.position.z = .015
	# Legacy frame nodes remain named, but no longer render duplicate geometry.
	for mesh in visual.find_children("*","MeshInstance3D",true,false):
		if mesh.get_parent() == visual and str(mesh.name).begins_with("Frame"):
			mesh.hide()
	var old_frame := scene.get_node_or_null("Frame")
	if old_frame:
		for child in old_frame.get_children():
			if child is MeshInstance3D:
				child.hide()
	var canvas := visual.get_node_or_null("Canvas")
	if canvas is MeshInstance3D:
		var mat := colour(Color.WHITE)
		mat.albedo_texture = load(BASE+"assets/images/artworks/turner_venice/turner_venice_original.jpg")
		canvas.material_override = mat
		for child in canvas.get_children():
			if child is GeometryInstance3D:
				child.hide()
	elif canvas:
		var picture := replace_owned_visual(canvas,"EnvironmentArt")
		var image := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(.98,.76)
		image.mesh = quad
		var mat := colour(Color.WHITE)
		mat.albedo_texture = load(BASE+"assets/images/artworks/turner_venice/turner_venice_original.jpg")
		image.material_override = mat
		add(picture,image,"Artwork")
		image.position.z = .035
		for child in canvas.get_children():
			if child is GeometryInstance3D:
				child.hide()
	if large:
		for id in ["Hill","Moon"]:
			hide_legacy(visual,id)
	if canvas == null:
		var image := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(.99,.77)
		image.mesh = quad
		var mat := colour(Color.WHITE)
		mat.albedo_texture = load(BASE+"assets/images/artworks/turner_venice/turner_venice_original.jpg")
		image.material_override = mat
		add(frame,image,"Artwork")
		image.position.z = .06

func apply_to_service(scene: Node3D, layout: Dictionary) -> void:
	var art := replace_owned_visual(scene,"EnvironmentArt")
	var palette := Gardner.new()
	var walnut := palette.material_for_role("walnut_wood")
	scene.get_node("ReceptionCounter/Visual").material_override = walnut
	scene.get_node("CounterTop").material_override = walnut
	var inlay: Dictionary = layout.interior_finishes.reception_inlay
	box(art,"CounterInlay",vec(inlay.size),vec(inlay.position),palette.material_for_role("door_brass"))
	place(art,"Chair","furniture/dining_chair_02/dining_chair_02_2k.gltf",Vector3(.7,1.2,.7),Vector3(33.05,0,27),-90)
	hide_legacy(scene,"ReceptionChair/Visual")
	hide_legacy(scene,"ChairBack")
	var map_art := replace_owned_visual(scene.get_node("WallMap"),"EnvironmentArt")
	place(map_art,"MapFrame","frames/hanging_picture_frame_01/hanging_picture_frame_01_2k.gltf",
		Vector3(2.3,1.5,.1),Vector3(0,-.75,0),0,["material:hanging_picture_frame_01"])
	hide_legacy(scene,"WallMap/Frame")

func apply_to_main(scene: Node3D, layout: Dictionary) -> void:
	var rope := scene.get_node("Interactables/Rope")
	var visual := replace_owned_visual(rope,"EnvironmentArt")
	for id in ["MeshInstance3D","Coil2","Coil3"]:
		hide_legacy(rope,id)
	place(visual,"RopeCoil","storage/rope_coil/rope-coil.glb",Vector3(.16,.65,.65),Vector3(0,-.32,0),90)
	var environment: Environment = scene.get_node("WorldEnvironment").environment.duplicate()
	var lighting: Dictionary = layout.lighting
	environment.background_color = rgb(lighting.sky.horizon)
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = rgb(lighting.sky.top)
	sky_material.sky_horizon_color = rgb(lighting.sky.horizon)
	sky_material.ground_horizon_color = rgb(lighting.sky.ground_horizon)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_color = rgb(lighting.ambient.color)
	environment.ambient_light_energy = lighting.ambient.energy
	scene.get_node("WorldEnvironment").environment = environment
	var sunlight := scene.get_node("DirectionalLight3D") as DirectionalLight3D
	sunlight.light_energy = lighting.sun.energy
	sunlight.light_color = rgb(lighting.sun.color)
	sunlight.rotation_degrees = vec(lighting.sun.rotation_degrees)
	sunlight.shadow_enabled = layout.quality.shadows and lighting.sun.shadows
	var accents: Dictionary = lighting.courtyard_accents
	var lights := replace_owned_visual(scene, "CourtyardAccents")
	var metal := colour(Color(.16,.19,.19), .55)
	var tilt := deg_to_rad(float(accents.tilt_degrees))
	for index in accents.positions.size():
		var fixture_center := vec(accents.positions[index])
		var mount := vec(accents.mounts[index])
		# The bracket points back to the wall. Aim away from it, just below the lower rim.
		var direction := Vector3.DOWN * cos(tilt) - mount.normalized() * sin(tilt)
		var lamp := SpotLight3D.new()
		lamp.position = fixture_center + Vector3.DOWN * float(accents.source_drop)
		lamp.basis = Basis.looking_at(direction, Vector3.UP)
		lamp.light_color = Color(accents.color)
		lamp.light_energy = accents.energy
		lamp.spot_range = accents.range
		lamp.spot_angle = accents.angle
		lamp.light_cull_mask = Gardner.UPPER_CORRIDOR_MASK
		lamp.shadow_enabled = false
		add(lights, lamp, "Accent%d" % index)
		build_lantern(lights,"Accent%d" % index,fixture_center,lamp.light_color,metal,mount)

	var interiors := replace_owned_visual(scene, "InteriorLighting")
	for fixture in lighting.route_lights:
		var spot := SpotLight3D.new()
		var origin := vec(fixture.position)
		var direction := vec(fixture.target)-origin
		spot.transform = Transform3D(Basis.looking_at(direction,Vector3.UP),origin)
		spot.light_color = Color(fixture.color)
		spot.light_energy = fixture.energy
		spot.spot_range = fixture.range
		spot.spot_angle = fixture.angle
		# Local pools keep the existing directional shadow budget.
		spot.shadow_enabled = false
		add(interiors,spot,fixture.id)
		if fixture.has("mount"):
			build_lantern(interiors,fixture.id,origin,spot.light_color,metal,vec(fixture.mount))
	var warm_glass := colour(Color("#ffe0b7"))
	warm_glass.emission_enabled = true
	warm_glass.emission = warm_glass.albedo_color
	warm_glass.emission_energy_multiplier = 1.35
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://maps/isg_museum/resources/ceiling_lamp_glass.gdshader")
	for fixture in lighting.ceiling_lamps:
		build_ceiling_lamp(interiors, fixture, shade, warm_glass)
	for fixture in lighting.chandeliers:
		build_chandelier(interiors,fixture,metal,warm_glass)

func build_ceiling_lamp(parent: Node3D, config: Dictionary, shade: Material, bulb: StandardMaterial3D) -> void:
	const SOURCE := "lighting/modern_ceiling_lamp_01/modern_ceiling_lamp_01_2k.gltf"
	const SIZE := Vector3(.8, .35, .8)
	# The fitted model's origin is at the bottom of the shade.
	var fixture := place(parent, config.id, SOURCE, SIZE, vec(config.ceiling) - Vector3.UP * SIZE.y)
	var visual := fixture.get_node("VisualPivot/modern_ceiling_lamp_01") as MeshInstance3D
	for index in visual.mesh.get_surface_count():
		match visual.mesh.surface_get_material(index).resource_name:
			"modern_ceiling_lamp_01_glass":
				visual.set_surface_override_material(index, shade)
			"modern_ceiling_globe":
				visual.set_surface_override_material(index, bulb)
	var light := SpotLight3D.new()
	light.position.y = -.04
	light.rotation.x = -PI / 2
	light.light_color = bulb.emission
	light.light_energy = config.energy
	light.spot_range = config.range
	light.spot_angle = config.angle
	light.light_specular = .35
	light.shadow_enabled = false
	add(fixture, light, "Light")

func build_chandelier(parent: Node3D, config: Dictionary, metal: Material, glass: StandardMaterial3D) -> void:
	var fixture := group(parent,"Chandelier_"+config.id)
	fixture.position = vec(config.position)
	box(fixture,"CeilingPlate",Vector3(.3,.06,.3),Vector3(0,.705,0),metal)
	box(fixture,"Stem",Vector3(.055,.72,.055),Vector3(0,.36,0),metal)
	box(fixture,"Hub",Vector3(.23,.14,.23),Vector3.ZERO,metal)
	for index in 6:
		var arm := group(fixture,"Arm%d" % index)
		arm.rotation.y = index*TAU/6.0
		box(arm,"Support",Vector3(.42,.04,.045),Vector3(.21,0,0),metal)
		box(arm,"Socket",Vector3(.11,.05,.11),Vector3(.42,.045,0),metal)
		box(arm,"Glass",Vector3(.095,.15,.095),Vector3(.42,.14,0),glass)
	var light := OmniLight3D.new()
	light.position.y = .12
	light.light_color = glass.albedo_color
	light.light_energy = config.energy
	light.omni_range = config.range
	light.omni_attenuation = 1.5
	light.light_specular = .35
	light.shadow_enabled = false
	add(fixture,light,"Light")


func apply_to_door(scene: Node3D, _layout: Dictionary) -> void:
	var panel := scene.get_node("Panel") as Node3D
	var art := replace_owned_visual(panel,"EnvironmentArt")
	var mesh := panel.get_node("MeshInstance3D") as MeshInstance3D
	var size: Vector3 = mesh.mesh.size
	var palette := Gardner.new()
	var wood := palette.material_for_role("door_wood")
	var trim := palette.material_for_role("door_trim")
	var brass := palette.material_for_role("door_brass")
	# Decorations inherit Panel rotation and opening state; no additional collider.
	for y in [-size.y*.22,size.y*.22]:
		for face in [-1,1]:
			var p := mesh.position+Vector3(0,y,face*(size.z/2+.015))
			_door_box(art,"Inset%d" % art.get_child_count(),Vector3(size.x*.72,size.y*.32,.025),p,wood)
			for x in [-1,1]:
				_door_box(art,"Stile%d" % art.get_child_count(),Vector3(.055,size.y*.32+.055,.035),
					p+Vector3(x*size.x*.36,0,face*.013),trim)
			for edge in [-1,1]:
				_door_box(art,"Rail%d" % art.get_child_count(),Vector3(size.x*.72,.055,.035),
					p+Vector3(0,edge*size.y*.16,face*.013),trim)
	for face in [-1,1]:
		var lock := mesh.position+Vector3(size.x*.32,-.06,face*(size.z/2+.018))
		_door_box(art,"Escutcheon%d" % art.get_child_count(),Vector3(.105,.27,.025),lock,brass)
		_door_cylinder(art,"HandleStem%d" % art.get_child_count(),.027,.075,
			lock+Vector3(0,.04,face*.04),Vector3(PI/2,0,0),brass)
		_door_cylinder(art,"HandleLever%d" % art.get_child_count(),.023,.17,
			lock+Vector3(-.065,.04,face*.076),Vector3(0,0,PI/2),brass)
	# These map-local templates are used only by the six scoped museum doors.
	Gardner.new().apply_door_palette(scene)
	batch_visuals(art)

func _door_box(parent: Node3D, id: String, size: Vector3, at: Vector3, material: Material) -> void:
	var wrapper := box(parent,id,size,at,material)
	wrapper.get_node("Mesh").set_meta("material_role",material.get_meta("material_role"))
	wrapper.get_node("Mesh").set_meta("door_detail",true)

func _door_cylinder(parent: Node3D, id: String, radius: float, length: float, at: Vector3, angles: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.radial_segments = 12
	mesh.mesh = cylinder
	mesh.material_override = material
	mesh.position = at
	mesh.rotation = angles
	mesh.set_meta("material_role",material.get_meta("material_role"))
	mesh.set_meta("door_detail",true)
	add(parent,mesh,id)

func validate_clearances(geometry: Node3D) -> Array[String]:
	var errors: Array[String] = []
	var openings := [AABB(Vector3(17,.05,8.7),Vector3(2,2.45,.6)),
		AABB(Vector3(17,.05,20.7),Vector3(2,2.45,.6)),
		AABB(Vector3(11.7,.05,14),Vector3(.6,2.45,2)),
		AABB(Vector3(23.7,.05,14),Vector3(.6,2.45,2))]
	for collider in geometry.find_children("*","CollisionShape3D",true,false):
		if collider.disabled or not collider.get_parent() is StaticBody3D:
			continue
		var shape: Shape3D = collider.shape
		var bounds := AABB()
		if shape is BoxShape3D:
			bounds = AABB(-shape.size/2,shape.size)
		elif shape is CylinderShape3D:
			var size := Vector3(shape.radius*2,shape.height,shape.radius*2)
			bounds = AABB(-size/2,size)
		else:
			continue
		bounds = relative_transform(geometry,collider)*bounds
		for opening in openings:
			if bounds.intersects(opening):
				errors.append("Blocked courtyard entrance: "+str(geometry.get_path_to(collider)))
	return errors

func _record_source(source: String, pivot: Node3D) -> void:
	var canonical := DISPLAY_CASE if source == "derived/display_case_base.scn" else source
	if source.begins_with("derived/tree_small_02_"):
		canonical = "vegetation/tree_small_02/tree_small_02_2k.gltf"
	var triangles := 0
	for instance in pivot.get_children():
		for i in instance.mesh.get_surface_count():
			var count: int = instance.mesh.surface_get_array_index_len(i)
			triangles += (count if count > 0 else instance.mesh.surface_get_array_len(i))/3
	if not sources.has(canonical):
		var path := canonical if canonical.begins_with("res://") else MODELS + canonical
		sources[canonical] = {"selected_triangles_total":0, "instances":0,"variants":{},
			"source_metadata": path.get_base_dir()+"/source.json"}
	var key := str(triangles)+":"+str(DERIVED.get(source,source))
	if not sources[canonical].variants.has(key):
		sources[canonical].variants[key] = {"triangles":triangles,"instances":0,
			"runtime_source":MODELS+DERIVED.get(source,source)}
	sources[canonical].variants[key].instances += 1
	sources[canonical].instances += 1
	sources[canonical].selected_triangles_total += triangles

func write_manifest() -> void:
	var file := FileAccess.open(BASE+"resources/environment_art_manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema_version":1,"sources":sources,
		"post_b_fixes":load_layout().post_b,
		"courtyard_palette":JSON.parse_string(FileAccess.get_file_as_string(Gardner.CONFIG)),
		"tree_lod0_instanced":false,"derived":DERIVED,
		"tree_reduction":JSON.parse_string(FileAccess.get_file_as_string(MODELS+"derived/tree_lod_manifest.json")),
		"prop_reduction":JSON.parse_string(FileAccess.get_file_as_string(MODELS+"derived/prop_lod_manifest.json")),
		"notes":["Ancestor transforms baked into VisualPivot; source files unchanged.",
		"Gothic stone and honey oak balustrades; Terpsichore lit stone adaptation CC BY-SA 4.0.",
		"Fountain basin extracted without upper tiers. No automatic trimesh colliders.",
		"Trees use independently budgeted wood LODs and curved source leaf clusters; runtime never instances original tree LOD0.",
		"Gardner role registry is baked offline: plaster, paving, ivory architecture, garden wall, sculpture stone and railing oak.",
		"Hedge shell and folded source-UV leaves are visual-only; v1 world cover colliders remain unchanged."]},"\t"))
