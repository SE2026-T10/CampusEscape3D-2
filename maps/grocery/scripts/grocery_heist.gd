class_name GroceryHeist
extends MapHudProvider

## The Morning Grocery mission: which items must be stolen this run, and where they are.
##
## COUNT different ITEMS and as many "loot_spots" markers are drawn when the scene loads (one per
## Loot node, group "grocery_loot"), so every Restart is a new heist. Being caught and respawning
## does not redraw (the scene is not reloaded) but puts everything back. `seed_value` (0 = random)
## and `forced_items` / `forced_spots` make a draw reproducible for tests and level design.
##
## Each round is one of two kinds, drawn at random: all COUNT items out in the store, or COUNT - 1 out
## in the store and the last one in the manager's office safe. The safe needs the staff card (lying
## on one of the "card_spots" markers), opens with a four-digit code, and the code is on a note
## lying on one of the "note_spots" markers. Without the vault the card and note do not exist.
## `forced_vault` (-1 random, 0 no, 1 yes) fixes the kind for tests.
##
## It also is the map's MapHudProvider: the HUD shows the targets and which are in hand. STEAL
## completes when the last one is taken.

const STEAL := &"steal_item"
const ENTER := &"enter_store"
const REACH_EXIT := &"reach_exit"
const ESCAPE := &"escape"

## How many items must be stolen.
const COUNT := 3

## id -> what the target is. Looks are built from boxes/cylinders by make_model() ("look").
const ITEMS := [
	{"id": &"saffron", "name": "Premium saffron tin", "size": Vector3(0.2, 0.17, 0.2), "colour": Color(0.9, 0.42, 0.08), "look": "tin"},
	{"id": &"whisky", "name": "Aged whisky bottle", "size": Vector3(0.14, 0.38, 0.14), "colour": Color(0.6, 0.3, 0.08), "look": "bottle"},
	{"id": &"cigars", "name": "Box of cigars", "size": Vector3(0.3, 0.12, 0.2), "colour": Color(0.42, 0.2, 0.1), "look": "box"},
	{"id": &"formula", "name": "Imported baby formula", "size": Vector3(0.2, 0.27, 0.2), "colour": Color(0.25, 0.55, 0.92), "look": "can"},
	{"id": &"caviar", "name": "Jar of caviar", "size": Vector3(0.2, 0.15, 0.2), "colour": Color(0.09, 0.09, 0.14), "look": "jar"},
]

## 0 draws randomly; any other value gives the same draw every time.
@export var seed_value := 0
## Indices into ITEMS / the loot_spots group, in the order of the loot nodes; empty leaves it to the draw.
@export var forced_items: Array[int] = []
@export var forced_spots: Array[int] = []
## The drawn spots lie at least this far apart (metres), so the targets are not all in one place.
@export var min_spot_gap := 14.0
@export_range(-1, 1) var forced_vault := -1
@export var vault_chance := 0.5
@export var spots_group := &"loot_spots"

## The drawn ITEMS entries and spot indices, one per Loot node (set in _ready).
var items: Array[Dictionary] = []
var spot_indices: Array[int] = []
var loots: Array[Loot] = []
## True when the last item is in the manager's safe this round, and its four-digit code.
var vault_mode := false
var vault_code := ""
var vault_loot: Loot
var vault_lock: CodeLock
var vault_card: ItemPickup
var vault_note: DocumentPickup


func _ready() -> void:
	super()
	add_to_group("grocery_heist")
	var spots := get_tree().get_nodes_in_group(spots_group)
	var positions: Array[Vector3] = []
	for spot in spots:
		positions.append((spot as Node3D).global_position)
	for node in get_tree().get_nodes_in_group("grocery_loot"):
		loots.append(node as Loot)
	loots.sort_custom(func(a: Loot, b: Loot) -> bool: return a.name < b.name)
	var card_spots := get_tree().get_nodes_in_group("card_spots")
	var note_spots := get_tree().get_nodes_in_group("note_spots")
	var vault_spots := get_tree().get_nodes_in_group("vault_spot")
	var pick := choose(seed_value, ITEMS.size(), positions, loots.size(), forced_items, forced_spots, min_spot_gap,
		forced_vault if not vault_spots.is_empty() else 0, vault_chance, card_spots.size(), note_spots.size())
	vault_mode = pick.vault
	vault_code = pick.code
	var names: Array[String] = []
	var vault_name := ""
	for i in loots.size():
		var entry: Dictionary = ITEMS[pick.items[i]]
		items.append(entry)
		spot_indices.append(pick.spots[i])
		names.append(entry.name)
		if vault_mode and i == loots.size() - 1:
			vault_loot = loots[i]
			vault_name = entry.name
			loots[i].global_position = (vault_spots[0] as Node3D).global_position
		elif pick.spots[i] >= 0:
			loots[i].place_at(spots[pick.spots[i]] as Node3D)
		loots[i].set_item(entry)
		loots[i].taken.connect(_on_loot_taken)
	_setup_vault(pick, card_spots, note_spots)
	var manager := ObjectiveManager.find(self)
	if manager:
		manager.setup(build_objectives(names, vault_name))
	var checkpoints := CheckpointManager.find(self)
	if checkpoints:
		checkpoints.respawned.connect(_on_respawned)


## The vault's parts: with the vault the card and note lie on their drawn spots, the keypad takes
## the drawn code and opens the safe's item; without it the card and note are gone.
func _setup_vault(pick: Dictionary, card_spots: Array, note_spots: Array) -> void:
	vault_card = get_tree().get_first_node_in_group("vault_card") as ItemPickup
	vault_note = get_tree().get_first_node_in_group("vault_note") as DocumentPickup
	vault_lock = get_tree().get_first_node_in_group("vault_lock") as CodeLock
	if vault_card:
		vault_card.set_available(vault_mode)
		if vault_mode and pick.card >= 0:
			vault_card.global_position = (card_spots[pick.card] as Node3D).global_position
	if vault_note:
		vault_note.set_available(vault_mode)
		if vault_mode:
			if pick.note >= 0:
				vault_note.global_position = (note_spots[pick.note] as Node3D).global_position
			vault_note.text = "MANAGER'S MEMO\nI keep changing the safe code and forgetting it, so here it is: %s.\nThe safe is in my office. Staff card, please do not leave it lying around.\nBurn after reading." % vault_code
	if vault_lock and vault_mode and vault_loot:
		vault_lock.code = vault_code
		vault_lock.reveal_paths = [vault_lock.get_path_to(vault_loot)]
	if vault_mode:
		_mark_vault()


## Blue markers on the staff card and the code until the player has them, then on the safe until it
## is open. (The card's parent node hides its marker once taken.)
func _mark_vault() -> void:
	if vault_card:
		vault_card.add_child(GroceryMarker.new("Staff card", GroceryMarker.BLUE, Vector3(0, 0.3, 0), _is_stealing))
	if vault_note:
		vault_note.add_child(GroceryMarker.new("Safe code", GroceryMarker.BLUE, Vector3(0, 0.45, 0),
			func() -> bool: return _is_stealing() and not get_safe_steps()[1][1]))
	if vault_lock:
		vault_lock.add_child(GroceryMarker.new("Manager's safe", GroceryMarker.BLUE, Vector3(0, 0.6, 0.1),
			func() -> bool:
				var steps := get_safe_steps()
				return _is_stealing() and steps[0][1] and steps[1][1] and not steps[2][1]))


func _is_stealing() -> bool:
	var manager := ObjectiveManager.find(self)
	return manager != null and manager.get_state(STEAL) == ObjectiveManager.State.ACTIVE


static func find(node: Node) -> GroceryHeist:
	if not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group("grocery_heist") as GroceryHeist


## The draw: {items, spots, vault, code, card, note}. `items` are `count` different ITEMS indices;
## `spots` are `count` different (and, when possible, `min_gap` metres apart) spot indices, the last
## being -1 when `vault` is true (that one lies in the safe); `code` is the safe's four digits and
## `card` / `note` the indices of their spots. Pure, so tests can check it without a scene.
## `forced_vault`: -1 draws it with `vault_chance`, 0 / 1 fixes it.
static func choose(seed_value: int, item_count: int, spot_positions: Array, count := COUNT,
		forced_items: Array = [], forced_spots: Array = [], min_gap := 0.0,
		forced_vault := -1, vault_chance := 0.5, card_spot_count := 0, note_spot_count := 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	var vault := rng.randf() < vault_chance
	if forced_vault >= 0:
		vault = forced_vault == 1
	var item_pool: Array[int] = []
	for i in item_count:
		item_pool.append(i)
	var picked_items: Array[int] = []
	var picked_spots: Array[int] = []
	for k in count:
		var item := -1
		if k < forced_items.size() and forced_items[k] >= 0:
			item = mini(forced_items[k], item_count - 1)
			item_pool.erase(item)
		elif not item_pool.is_empty():
			item = item_pool.pop_at(rng.randi_range(0, item_pool.size() - 1))
		else:
			item = rng.randi_range(0, item_count - 1)
		picked_items.append(item)
		var spot := -1
		var in_safe := vault and k == count - 1
		if not spot_positions.is_empty() and not in_safe:
			if k < forced_spots.size() and forced_spots[k] >= 0:
				spot = mini(forced_spots[k], spot_positions.size() - 1)
			else:
				spot = _draw_spot(rng, spot_positions, picked_spots, min_gap)
		picked_spots.append(spot)
	var code := "%04d" % rng.randi_range(0, 9999)
	var card := rng.randi_range(0, card_spot_count - 1) if card_spot_count > 0 else -1
	var note := rng.randi_range(0, note_spot_count - 1) if note_spot_count > 0 else -1
	return {"items": picked_items, "spots": picked_spots, "vault": vault, "code": code, "card": card, "note": note}


## A random spot not yet used and, if possible, `min_gap` from the used ones (the gap is dropped
## when no spot satisfies it).
static func _draw_spot(rng: RandomNumberGenerator, positions: Array, used: Array[int], min_gap: float) -> int:
	var far: Array[int] = []
	var free: Array[int] = []
	for i in positions.size():
		if used.has(i):
			continue
		free.append(i)
		var ok := true
		for u in used:
			if u >= 0 and (positions[i] as Vector3).distance_to(positions[u]) < min_gap:
				ok = false
		if ok:
			far.append(i)
	var pool := far if not far.is_empty() else free
	if pool.is_empty():
		return rng.randi_range(0, positions.size() - 1)
	return pool[rng.randi_range(0, pool.size() - 1)]


## The mission as ObjectiveManager objectives, with the targets' names in the steal step.
static func build_objectives(item_names: Array, vault_name := "") -> Array[Dictionary]:
	var list := ", ".join(PackedStringArray(item_names))
	var extra := ""
	if vault_name != "":
		extra = " The %s is in the manager's safe: get the staff card and the code (blue \"!\") first." % vault_name.to_lower()
	return [
		{"id": ENTER, "title": "Walk into the store",
			"hint": "Go through the front doors like any other customer.", "done": "You're inside"},
		{"id": STEAL, "title": "Steal %d items: %s" % [item_names.size(), list],
			"hint": "They stand on the shelves, each marked with a gold \"!\"." + extra,
			"done": "All %d items taken" % item_names.size()},
		{"id": REACH_EXIT, "title": "Get to an exit",
			"hint": "The back door (east wall) or the stock-room door (north wall). Staff will come if a customer sees you.", "done": "Exit reached"},
		{"id": ESCAPE, "title": "Slip out",
			"hint": "Walk out through the open exit.", "done": "Escaped with the goods"},
	]


func taken_count() -> int:
	var n := 0
	for loot in loots:
		if loot.is_taken():
			n += 1
	return n


## True once the staff and the cameras take notice: from the moment the first item is taken (the
## player walking around the store empty-handed is just a customer). Being caught resets it.
static func is_watching(node: Node) -> bool:
	var heist := find(node)
	return heist != null and heist.has_loot()


## True while any of the targets is in the player's hands.
func has_loot() -> bool:
	if taken_count() > 0:
		return true
	var manager := ObjectiveManager.find(self)
	return manager != null and manager.is_completed(STEAL)


func _on_loot_taken(_loot: Loot) -> void:
	if taken_count() >= loots.size():
		var manager := ObjectiveManager.find(self)
		if manager:
			manager.complete(STEAL)


## Being caught starts the heist again: the objectives went back to the start (the map has no
## checkpoints), and so does everything taken.
func _on_respawned(_checkpoint: Checkpoint) -> void:
	var manager := ObjectiveManager.find(self)
	var done := manager != null and manager.is_completed(STEAL)
	for loot in loots:
		loot.set_taken(done)


## The targets for the mission panel: [{name, colour, taken, safe}].
func get_targets() -> Array:
	var targets := []
	for i in items.size():
		targets.append({"name": items[i].name, "colour": items[i].colour, "taken": loots[i].is_taken(), "safe": loots[i] == vault_loot})
	return targets


## What the mission panel says about who is watching.
func get_watch_text() -> String:
	if not has_loot():
		return "Nobody suspects you yet"
	var power := PowerNetwork.find(self)
	if power and not power.is_powered(&"surveillance"):
		return "Staff are watching (cameras off)"
	return "Staff and cameras are watching"


## The safe's steps for the mission panel: [[label, done]]; empty in a round without it.
func get_safe_steps() -> Array:
	if not vault_mode:
		return []
	var inventory := PlayerInventory.find(self)
	var open := vault_lock != null and vault_lock.is_solved
	return [["Card", open or (inventory != null and inventory.has(ItemCatalog.STAFF_CARD))],
		["Code", open or (inventory != null and inventory.has_document(&"safe_code"))], ["Open", open]]


# --- MapHudProvider ----------------------------------------------------------------------------

func get_status_lines() -> Array[String]:
	var lines: Array[String] = []
	if items.is_empty():
		return lines
	lines.append("TARGETS: %d / %d" % [taken_count(), items.size()])
	for i in items.size():
		lines.append("%s %s%s" % ["[x]" if loots[i].is_taken() else "[ ]", items[i].name, "  (in the safe)" if loots[i] == vault_loot else ""])
	if vault_mode:
		var inventory := PlayerInventory.find(self)
		var have_card := inventory != null and inventory.has(ItemCatalog.STAFF_CARD)
		var have_code := inventory != null and inventory.has_document(&"safe_code")
		var open := vault_lock != null and vault_lock.is_solved
		lines.append("SAFE: card %s  code %s  open %s" % ["[x]" if have_card or open else "[ ]", "[x]" if have_code or open else "[ ]", "[x]" if open else "[ ]"])
	lines.append("STORE: %s" % ("staff and cameras are watching" if has_loot() else "relaxed - nobody is watching yet"))
	lines.append("IN HAND: %s" % ("yes - get out unseen" if has_loot() else "not yet"))
	return lines


func get_result_lines() -> Array[String]:
	var lines: Array[String] = []
	if not items.is_empty():
		var names: Array[String] = []
		for entry in items:
			names.append(entry.name)
		lines.append("Stolen: %s" % ", ".join(PackedStringArray(names)))
	return lines


# --- Models ------------------------------------------------------------------------------------

const GOLD := Color(0.95, 0.75, 0.2)
const CREAM := Color(0.97, 0.94, 0.84)
## How far the golden outline stands out round an item (metres).
const OUTLINE := 0.014

## A model of an ITEMS entry, resting on y = 0 and centred on x/z, in a node named "Model": a
## little larger than life and outlined in gold, so it stands out from the goods round it.
static func make_model(entry: Dictionary) -> Node3D:
	var model := Node3D.new()
	model.name = "Model"
	var size: Vector3 = entry.size
	var r := size.x / 2.0
	var h := size.y
	var colour: Color = entry.colour
	match entry.look:
		"bottle":
			_round(model, r, h * 0.62, 0.0, colour, true)
			_round(model, r * 0.4, h * 0.3, h * 0.62, colour, true)
			_round(model, r * 0.46, h * 0.08, h * 0.92, GOLD, true)
			_round(model, r * 1.02, h * 0.26, h * 0.16, CREAM)
		"can":
			_round(model, r, h * 0.9, 0.0, colour, true)
			_round(model, r * 1.03, h * 0.1, h * 0.9, CREAM, true)
			_round(model, r * 1.01, h * 0.36, h * 0.24, CREAM)
		"tin", "jar":
			_round(model, r, h * 0.76, 0.0, colour, true)
			_round(model, r * 1.04, h * 0.24, h * 0.76, GOLD, true)
			_round(model, r * 1.01, h * 0.3, h * 0.22, CREAM if entry.look == "jar" else GOLD)
		_:
			_block(model, Vector3(size.x, h * 0.62, size.z), 0.0, colour, true)
			_block(model, Vector3(size.x * 1.03, h * 0.38, size.z * 1.04), h * 0.62, colour.lightened(0.12), true)
			_block(model, Vector3(size.x * 0.4, h * 0.3, size.z * 1.07), h * 0.42, GOLD)
	return model


static func _round(model: Node3D, radius: float, height: float, y: float, colour: Color, outlined := false) -> void:
	var grow := func(by: float) -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius + by
		mesh.bottom_radius = radius + by
		mesh.height = height + by * 2.0
		mesh.radial_segments = 20
		mesh.rings = 1
		return mesh
	_piece(model, grow, y + height / 2.0, colour, outlined)


static func _block(model: Node3D, size: Vector3, y: float, colour: Color, outlined := false) -> void:
	var grow := func(by: float) -> Mesh:
		var mesh := BoxMesh.new()
		mesh.size = size + Vector3.ONE * by * 2.0
		return mesh
	_piece(model, grow, y + size.y / 2.0, colour, outlined)


## One piece and, if `outlined`, a slightly larger golden copy of which only the far side is drawn.
static func _piece(model: Node3D, grow: Callable, y: float, colour: Color, outlined: bool) -> void:
	for by in [0.0, OUTLINE] if outlined else [0.0]:
		var material := StandardMaterial3D.new()
		material.albedo_color = colour if by == 0.0 else Color(1.0, 0.85, 0.15)
		material.roughness = 0.4
		if by > 0.0:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.cull_mode = BaseMaterial3D.CULL_FRONT
		var mi := MeshInstance3D.new()
		mi.mesh = grow.call(by)
		mi.material_override = material
		mi.position.y = y
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(mi)
