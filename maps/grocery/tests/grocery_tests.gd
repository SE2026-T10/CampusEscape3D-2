extends RefCounted

## Morning Grocery: the draw, the mission from the street to both exits, the exits' refusal, the
## safe, the alarm before the theft, being caught. Called from tests/test_scene.gd.

const LEVEL_SCENE := "res://maps/grocery/scenes/grocery_morning.tscn"
const EXITS := {"BackDoor": Vector3(37.0, 0.05, -12.0), "StockRoomDoor": Vector3(-25.0, 0.05, -27.5)}

var failures: Array[String] = []
var _host: Node
var _level: Node
var _player: FirstPersonPlayer
var _heist: GroceryHeist
var _manager: ObjectiveManager


func run(host: Node) -> Array[String]:
	_host = host
	var was_paused := host.get_tree().paused
	_check_draw()
	await _check_targets()
	await _check_safe()
	await _check_alarm_before_theft()
	await _check_caught()
	for exit in EXITS:
		await _check_exit(exit)
	await _unload()
	host.get_tree().paused = was_paused
	return failures


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append("[grocery] " + message)


func _frames(count: int) -> void:
	for i in count:
		await _host.get_tree().physics_frame


func _unload() -> void:
	if _level:
		_level.queue_free()
		_level = null
		await _frames(3)


## A fresh level with the same draw every time, the player in the store and the walkers asleep.
func _load(vault: int) -> void:
	await _unload()
	_level = (load(LEVEL_SCENE) as PackedScene).instantiate()
	_heist = _level.get_node("Gameplay/GroceryHeist")
	_heist.seed_value = 5
	_heist.forced_vault = vault
	var menus := _level.get_node("GameMenus") as GameMenus
	_expect(not menus.win_message.contains("library"), "The win screen shows another map's text.")
	_level.remove_child(menus)
	menus.free()
	_host.add_child(_level)
	await _frames(5)
	_host.get_tree().paused = false
	_player = _level.get_node("Player")
	_manager = _level.get_node("Gameplay/ObjectiveManager")
	for walker in _level.get_node("Walkers").get_children():
		if walker is Guard:
			walker.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = Vector3(3, 0.05, 8)
	_manager.complete(GroceryHeist.ENTER)
	await _frames(5)


func _take_all() -> void:
	for loot in _heist.loots:
		loot.set_available(true)
		loot.interact(_player)


func _check_draw() -> void:
	for item in GroceryHeist.ITEMS:
		var model := (item.model as PackedScene).instantiate() as Node3D
		var box := AABB()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
			box = box.merge(part.transform * part.get_aabb())
		_expect(box.size.x > 0.05 and box.size.x < 0.4 and box.size.y < 0.45 and box.position.y > -0.05, "%s does not fit its place on the shelf (%s)." % [item.name, box])
		model.free()
	var spots := []
	for i in 15:
		spots.append(Vector3(i * 6.0, 0, 0))
	for draw_seed in range(1, 200):
		var pick := GroceryHeist.choose(draw_seed, GroceryHeist.ITEMS.size(), spots, 3, [], [], 14.0)
		var out: Array = pick.spots.filter(func(s: int) -> bool: return s >= 0)
		_expect(pick.items[0] != pick.items[1] and pick.items[1] != pick.items[2] and pick.items[0] != pick.items[2], "Seed %d draws an item twice." % draw_seed)
		_expect(out.size() == (2 if pick.vault else 3), "Seed %d: wrong number of spots in the store." % draw_seed)
		for i in out.size():
			for j in range(i + 1, out.size()):
				_expect(spots[out[i]].distance_to(spots[out[j]]) >= 14.0, "Seed %d: two targets lie close together." % draw_seed)


## Every spot can be aimed at from the open side, and the markers show the way.
func _check_targets() -> void:
	await _load(0)
	var loot := _heist.loots[0]
	for other in _heist.loots:
		if other != loot:
			other.position.y = -30.0
	_player.set_physics_process(false)
	var interactor := _player.get_node("Interactor")
	for spot: Node3D in _host.get_tree().get_nodes_in_group("loot_spots"):
		loot.place_at(spot)
		var at := spot.global_position + spot.global_basis.z * 1.2
		_player.global_position = Vector3(at.x, 0.03, at.z)
		await _frames(2)
		_player.camera.look_at(spot.global_position + Vector3(0, 0.15, 0))
		await _frames(2)
		_expect(interactor.find_target() == loot, "The target on %s cannot be picked up from in front." % spot.name)
	for i in 20:
		await _host.get_tree().process_frame
	await _host.get_tree().create_timer(0.4).timeout
	_expect((loot.get_node("GroceryMarker") as Node3D).is_visible_in_tree(), "A target has no marker while it is wanted.")
	_player.set_physics_process(true)


func _check_safe() -> void:
	await _load(1)
	var lock := _heist.vault_lock
	_expect(not _heist.vault_loot.can_interact(_player), "The safe's item can be taken while the safe is shut.")
	_expect(_heist.vault_note.text.contains(_heist.vault_code), "The memo does not say the safe's code.")
	lock.set_entry(_heist.vault_code)
	lock.submit()
	await _frames(3)
	_expect(lock.is_solved and _heist.vault_loot.can_interact(_player), "The right code does not free the safe's item.")
	# Full hands: refused, and the advice fits this map.
	var inventory := _player.inventory
	while not inventory.is_full():
		inventory.add(ItemCatalog.BOTTLE)
	var notes: Array[String] = []
	inventory.notice.connect(func(text: String, _good: bool) -> void: notes.append(text))
	_heist.vault_card.interact(_player)
	_expect(not _heist.vault_card.taken, "The card was taken with full hands.")
	_expect(notes.size() == 1 and not notes[0].contains("shelf"), "Full hands: wrong advice %s." % [notes])


## Before the theft staff ignore the player, but a wrong safe code brings them.
func _check_alarm_before_theft() -> void:
	await _load(1)
	var staff := _level.get_node("Walkers/StockStaffA") as GroceryStaff
	staff.process_mode = Node.PROCESS_MODE_INHERIT
	staff.global_position = Vector3(-36, 0.05, -25.8)   # the far end of the beat
	_player.global_position = Vector3(-9.5, 0.05, -27.0)
	await _frames(3)
	staff.hear_noise(_player.global_position)
	await _frames(5)
	_expect(staff.machine.current == GuardStateMachine.PATROL, "Staff follow an ordinary noise before the theft.")
	_heist.vault_lock.set_entry("0001" if _heist.vault_code != "0001" else "0002")
	_heist.vault_lock.submit()
	await _frames(10)
	_expect(staff.machine.current == GuardStateMachine.INVESTIGATE, "A wrong safe code does not bring the stock-room staff.")


func _check_caught() -> void:
	await _load(1)
	_heist.loots[0].interact(_player)
	_expect(_heist.has_loot() and GroceryHeist.is_watching(_player), "Taking an item does not alert the store.")
	var director := _level.get_node("StealthDirector") as StealthDirector
	director.reset_level()
	await _frames(5)
	_expect(_heist.taken_count() == 0 and not _manager.is_completed(GroceryHeist.ENTER), "Being caught does not restart the heist.")
	_expect(not (_level.get_node("FrontDoor") as GroceryFrontDoor).closed, "The front doors stay shut after being caught.")


## Walks at the exit empty-handed (refused, and told so), then with everything (escapes).
func _check_exit(exit: String) -> void:
	await _load(0)
	var door := _level.get_node(exit) as GroceryExitDoor
	var out := (_level.get_node("%sOut" % exit) as Node3D).global_position
	await _walk_out(exit)
	_expect(not _manager.is_finished(), "%s lets the player out empty-handed." % exit)
	_expect(_player.global_position.distance_to(out) < 2.5 and door.rejections > 0, "%s: the player was not turned back at the door (at %s)." % [exit, _player.global_position])
	_expect((door.get_node("Sign") as Label3D).text == door.locked_sign, "%s: the sign does not say what is missing." % exit)
	_expect(not door.get_prompt(_player).contains("manuscript"), "%s: the prompt is another map's." % exit)
	_take_all()
	await _frames(5)
	for i in 3:
		await _host.get_tree().process_frame
	_expect((door.get_node("Sign") as Label3D).text == door.open_sign, "%s: the sign does not say the way is open." % exit)
	await _walk_out(exit)
	_expect(_manager.is_finished(), "%s: walking out with everything does not escape." % exit)


func _walk_out(exit: String) -> void:
	_player.global_position = EXITS[exit]
	_player.velocity = Vector3.ZERO
	_player.rotation.y = -PI / 2.0 if exit == "BackDoor" else 0.0
	await _frames(3)
	Input.action_press("move_forward")
	await _frames(110)
	Input.action_release("move_forward")
	await _frames(2)
