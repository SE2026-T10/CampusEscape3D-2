extends RefCounted

## Map selection tests (Expanded Library Phase 2). Called from tests/test_scene.gd.
##
##   A. The catalog: both maps, unique ids, scenes that load, the tutorial first.
##   B. The main menu: one button per map in catalog order, Library Tutorial
##      focused, Up/Down reach every button, each button requests its own scene
##      once, start_game() still means the tutorial, Quit still quits.
##   C. Each map, loaded twice: exactly one of each level system, Restart
##      requests the same map, Main menu requests the menu, each signal
##      connection made once, and everything freed when the map is left.
## Scene changes are stubbed here (a real change would end the test runner);
## tools/map_flow.gd repeats the transitions with real scene changes.

const MAIN_MENU := "res://shared/scenes/ui/main_menu.tscn"
const TestUtils := preload("res://tests/test_utils.gd")
const SceneChecks := preload("res://tests/map_scene_checks.gd")
const LEVEL_SYSTEMS := ["game_flow", "stealth_director", "noise_system", "audio_director", "player"]
const MISSION_SYSTEMS := ["objective_manager", "checkpoint_manager"]
## A point on each map's navmesh, to wait for navigation (the spawn).
const NAV_PROBE := {
	&"library_tutorial": Vector3(0, 0, 18),
	&"expanded_library": Vector3(0, 0.05, 32),
	&"intelligence_k17": Vector3(-36, 0.05, 51),
	&"isg_museum": Vector3(18, 0.05, 35),
	&"museum": Vector3(0, 0.05, 0),
	&"grocery_morning": Vector3(0, 0, 10),
}

var failures: Array[String] = []
var _host: Node


func run(host: Node) -> Array[String]:
	_host = host
	_check_catalog()
	await _check_menu()
	await _check_scaled_menu()
	for level in LevelCatalog.LEVELS:
		var first := await _check_level(level)
		var second := await _check_level(level)
		_expect(first == second, "%s: the second load made different connections %s than the first %s (repeated connections?)." % [
			level.title, second, first])
		print("  [maps] %s: one of each system, Restart → %s, Main menu → menu, connections %s, all freed on leaving (loaded twice)" % [
			level.title, String(level.scene).get_file(), first])
		if level.get("test_scene","")!="":
			var variant: Dictionary = level.duplicate()
			variant.scene = level.test_scene
			variant.title = level.test_title
			var test_first := await _check_level(variant)
			var test_second := await _check_level(variant)
			_expect(test_first==test_second,"%s: repeated test-scene loads must preserve connection counts." % variant.title)
	return failures


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append("[maps] " + message)


# --- A. Catalog --------------------------------------------------------------------------------

func _check_catalog() -> void:
	var ids := LevelCatalog.ids()
	_expect(ids.size() >= 2 and ids.has(LevelCatalog.TUTORIAL) and ids.has(LevelCatalog.EXPANDED), "The catalog must offer both maps.")
	_expect(ids[0] == LevelCatalog.TUTORIAL, "The Library Tutorial must stay the first (default) map.")
	var unique := {}
	for level in LevelCatalog.LEVELS:
		unique[level.id] = true
		_expect(level.title != "" and level.description != "", "Map %s needs a title and a description." % level.id)
		_expect(load(level.scene) is PackedScene, "Map %s: its scene %s must load." % [level.id, level.scene])
		if level.get("test_scene", "") != "":
			_expect(load(level.test_scene) is PackedScene, "Map %s: its test scene must load." % level.id)
		_expect(LevelCatalog.id_of_scene(level.scene) == level.id, "Map %s: id_of_scene must find it again." % level.id)
	_expect(unique.size() == LevelCatalog.LEVELS.size(), "Map ids must be unique.")
	_expect(ids.has(LevelCatalog.MUSEUM) and ids.find(LevelCatalog.MUSEUM)==ids.find(LevelCatalog.INTELLIGENCE)+1,
		"ISG Museum must follow K17 in the catalog.")
	_expect(LevelCatalog.scene_of(LevelCatalog.MUSEUM_HEIST) == "res://maps/museum/scenes/museum_heist.tscn",
		"Museum Heist must be registered with its playable scene.")
	_expect(LevelCatalog.scene_of(LevelCatalog.TUTORIAL) == MainMenu.LEVEL_SCENE, "The tutorial entry must be the scene the menu always started.")
	_expect(LevelCatalog.scene_of(&"no_such_map") == "", "An unknown map has no scene.")
	_expect(LevelCatalog.test_scene_of(&"no_such_map") == "" and LevelCatalog.test_scene_of(LevelCatalog.TUTORIAL) == "", "Unknown maps and maps without a test variant have no test scene.")
	print("  [maps] catalog: %s, tutorial first" % [ids])


# --- B. Main menu ------------------------------------------------------------------------------

func _check_menu() -> void:
	for level in LevelCatalog.LEVELS:
		var menu := await _open_menu()
		var requests: Array = menu.get_meta("requests")
		_expect(menu.level_buttons.size() == LevelCatalog.LEVELS.size(), "The menu needs one button per map.")
		_expect(menu.start_button == menu.level_buttons[LevelCatalog.TUTORIAL] and menu.start_button.text == "Hướng dẫn chơi",
			"start_button must be the Library Tutorial button.")
		_expect(menu.expanded_button == menu.level_buttons[LevelCatalog.EXPANDED] and menu.expanded_button.text == "Expanded Library",
			"expanded_button must be the Expanded Library button.")
		_expect(menu.expanded_button.has_focus(), "The Expanded Library button should have keyboard focus.")
		_expect(menu.level_buttons[LevelCatalog.MUSEUM].text=="ISG Museum — Phi vụ bảo tàng"
			and menu.test_buttons[LevelCatalog.MUSEUM].text=="ISG Museum — Chỉnh sửa không bảo vệ",
			"Both museum titles must match the catalog's playable modes.")
		_expect(menu.level_buttons[LevelCatalog.MUSEUM_HEIST].text == "Museum Heist",
			"Museum Heist must have a playable button in the main menu.")
		# Derive keyboard navigation from the catalog, including newly added maps.
		var ordered: Array[Button] = []
		for entry in LevelCatalog.LEVELS:
			if entry.id != LevelCatalog.TUTORIAL:
				ordered.append(menu.level_buttons[entry.id])
			var normal_button: Button = menu.level_buttons[entry.id]
			var description := normal_button.get_parent().get_child(normal_button.get_index()+1) as Label
			_expect(description!=null and description.text==entry.description,"Map description must match the catalog: "+String(entry.id))
			if menu.test_buttons.has(entry.id):
				var test_button: Button = menu.test_buttons[entry.id]
				var test_description := test_button.get_parent().get_child(test_button.get_index()+1) as Label
				_expect(test_description!=null and test_description.text==entry.test_description,"Test description must match the catalog: "+String(entry.id))
		_expect(ordered.size() == 5 and ordered.front() == menu.expanded_button, "Five missions, starting with Expanded Library.")
		ordered.append(menu.start_button)
		for entry in LevelCatalog.LEVELS:
			if menu.test_buttons.has(entry.id):
				ordered.append(menu.test_buttons[entry.id])
		ordered.append(menu.settings_button)
		ordered.append(menu.quit_button)
		for i in range(ordered.size() - 1):
			_expect(ordered[i].find_valid_focus_neighbor(SIDE_BOTTOM) == ordered[i + 1]
				and ordered[i + 1].find_valid_focus_neighbor(SIDE_TOP) == ordered[i],
				"Up/Down must visit each catalog map, test variant, Settings and Quit in order.")
		var button: Button = menu.level_buttons[level.id]
		button.pressed.emit()
		button.pressed.emit()
		menu.start_button.pressed.emit()
		for test_button in menu.test_buttons.values(): test_button.pressed.emit()
		_expect(requests == [level.scene], "%s should request %s once, even with more presses (got %s)." % [level.title, level.scene, requests])
		_expect(not _host.get_tree().paused, "The menu must not leave the game paused.")
		await _close(menu)
	for level in LevelCatalog.LEVELS:
		if level.get("test_scene", "") == "": continue
		var test_menu := await _open_menu()
		var test_requests: Array = test_menu.get_meta("requests")
		test_menu.test_buttons[level.id].pressed.emit()
		test_menu.test_buttons[level.id].pressed.emit()
		test_menu.level_buttons[level.id].pressed.emit()
		_expect(test_requests == [level.test_scene], "A test button loads its variant once and cannot switch modes during the scene change.")
		await _close(test_menu)
	# The old entry point still starts the tutorial, unknown maps are refused, Quit still quits.
	var menu := await _open_menu()
	var requests: Array = menu.get_meta("requests")
	_expect(not menu.start_level(&"no_such_map") and requests.is_empty(), "An unknown map must not load anything.")
	_expect(not menu.start_test_level(&"no_such_map") and not menu.start_test_level(LevelCatalog.TUTORIAL) and requests.is_empty(), "A missing test variant must not load anything.")
	_expect(menu.start_game() and requests == [MainMenu.LEVEL_SCENE], "start_game() must still start the tutorial.")
	menu.quit_button.pressed.emit()
	_expect(menu.get_meta("quits")[0] == 1, "Quit should quit the game.")
	await _close(menu)
	print("  [maps] menu: %d map buttons in catalog order, Expanded Library focused, Up/Down reach every button, each button loads its map once, Quit quits" % LevelCatalog.LEVELS.size())


func _check_scaled_menu() -> void:
	var tree := _host.get_tree()
	var old_size := tree.root.size
	var old_scale := GameSettings.hud_scale
	for window_size in [Vector2i(1280, 720), Vector2i(1024, 768)]:
		tree.root.size = window_size
		for scale in GameSettings.HUD_SCALES:
			GameSettings.hud_scale = scale
			var menu := await _open_menu()
			var scroll := menu.get_node("MapScroll") as ScrollContainer
			var buttons: Array[Button] = []
			for entry in LevelCatalog.LEVELS:
				buttons.append(menu.level_buttons[entry.id])
				if menu.test_buttons.has(entry.id): buttons.append(menu.test_buttons[entry.id])
			buttons.append(menu.settings_button)
			buttons.append(menu.quit_button)
			for button in buttons:
				button.grab_focus()
				await _frames(4)
				var view := menu.get_viewport_rect().intersection(scroll.get_global_rect())
				_expect(view.encloses(button.get_global_rect().grow(-0.5)),
					"Menu focus must reveal %s at %s, scale %.2f (view %s; button %s)." % [
						button.text, window_size, scale, view, button.get_global_rect()])
			# A live scale change must also reveal the currently focused button.
			GameSettings.hud_scale = 0.9 if scale == 1.25 else 1.25
			GameSettings.apply(tree)
			await _frames(6)
			var changed_view := menu.get_viewport_rect().intersection(scroll.get_global_rect())
			_expect(changed_view.encloses(menu.quit_button.get_global_rect().grow(-0.5)),
				"Changing UI scale while Quit has focus must keep it reachable.")
			await _close(menu)
	GameSettings.hud_scale = old_scale
	tree.root.size = old_size
	GameSettings.apply(tree)
	await _frames(3)
	print("  [maps] scroll/focus: all map buttons, Settings and Quit reachable at 2 window sizes x 4 UI scales")


func _open_menu() -> MainMenu:
	var menu: MainMenu = (load(MAIN_MENU) as PackedScene).instantiate()
	var requests: Array[String] = []
	var quits := [0]
	menu.change_scene = func(path: String): requests.append(path)
	menu.quit_game = func(): quits[0] += 1
	menu.set_meta("requests", requests)
	menu.set_meta("quits", quits)
	_host.add_child(menu)
	await _frames(2)
	return menu


func _close(node: Node) -> void:
	node.queue_free()
	await _frames(2)


# --- C. Each map -------------------------------------------------------------------------------

## Loads the map, checks it, leaves it. Returns its signal connection counts.
func _check_level(level: Dictionary) -> Dictionary:
	var scene: Node3D = (load(level.scene) as PackedScene).instantiate()
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, scene, NAV_PROBE[level.id])
	_expect(ready, "%s: navigation never became ready." % level.title)
	await _frames(3)
	# Exactly one of each level system, and none left over from earlier loads.
	for g in LEVEL_SYSTEMS + MISSION_SYSTEMS:
		var expected := SceneChecks.expected_systems(scene,g)
		var all := _host.get_tree().get_nodes_in_group(g)
		var mine := all.filter(func(n): return scene.is_ancestor_of(n))
		_expect(mine.size() == expected and all.size() == expected, "%s: expected %d node(s) in group '%s', found %d (%d in the whole tree)." % [
			level.title, expected, g, mine.size(), all.size()])
	var flow := GameFlow.find(scene)
	var director := StealthDirector.find(scene)
	if SceneChecks.is_museum(scene):
		var expected_guards := 0 if level.scene==LevelCatalog.test_scene_of(LevelCatalog.MUSEUM) else 9
		_expect(_host.get_tree().get_nodes_in_group("guards").size()==expected_guards,"Museum mode must retain exactly %d guards." % expected_guards)
		_expect(scene.has_node("NavigationRegion3D/Teammate") and scene.has_node("NavigationRegion3D/ServiceExpansion/Receptionist"),
			"Both museum modes must retain N0 and the receptionist.")
	var connections := {}
	if flow and director:
		connections = {"player_caught": director.player_caught.get_connections().size(),
			"level_reset": director.level_reset.get_connections().size(),
			"state_changed": flow.state_changed.get_connections().size()}
		var museum := SceneChecks.is_museum(scene)
		_expect(connections.player_caught == (2 if museum else 1), "%s: player_caught must have exactly the map's required listeners." % level.title)
		var expected_resets := SceneChecks.expected_level_resets(scene)
		_expect(connections.level_reset == expected_resets, "%s: level_reset has %d listeners, expected %d." % [
			level.title, connections.level_reset, expected_resets])
		var callbacks := SceneChecks.required_callbacks(scene)
		for callback in callbacks:
			_expect(callbacks[callback]==1,"%s: callback %s must connect exactly once." % [level.title,callback])
		connections.required_callbacks = callbacks
		# Restart reloads this map; Main menu goes to the menu (scene changes recorded, not made).
		var requests: Array[String] = []
		flow.change_scene = func(path: String): requests.append(path)
		_expect(flow.restart() and requests == [level.scene], "%s: Restart should reload %s (got %s)." % [level.title, level.scene, requests])
		flow.scene_requests.clear()
		requests.clear()
		_expect(flow.go_to_main_menu() and requests == [MAIN_MENU], "%s: Main menu should load the menu (got %s)." % [level.title, requests])
		_expect(not _host.get_tree().paused, "%s: leaving must unpause the game." % level.title)
	else:
		_expect(false, "%s: GameFlow and StealthDirector must exist." % level.title)
	# Leave: the level and its systems are freed, no group keeps a reference.
	var refs: Array[WeakRef] = [weakref(scene), weakref(flow), weakref(director)]
	scene.queue_free()
	await _frames(3)
	for r in refs:
		_expect(r.get_ref() == null, "%s: %s was not freed when the map was left." % [level.title, r])
	for g in LEVEL_SYSTEMS + MISSION_SYSTEMS:
		_expect(_host.get_tree().get_nodes_in_group(g).is_empty(), "%s: group '%s' still has nodes after leaving." % [level.title, g])
	_expect(_host.get_tree().get_nodes_in_group("guards").is_empty(),"%s: guards must also be freed on leaving." % level.title)
	return connections


func _frames(count: int) -> void:
	for i in count:
		await _host.get_tree().physics_frame
