extends Node

var _mission_started := false
var _capture_reset_pending := false
var _resetting := false
var _initial_player_transform: Transform3D
var _initial_card_transform: Transform3D


func _ready() -> void:
	var player := get_node("../Player") as FirstPersonPlayer
	var card := get_node("../MuseumAccessCard") as AccessCard
	_initial_player_transform = player.global_transform
	_initial_card_transform = card.global_transform
	_connect_flow.call_deferred()


func _connect_flow() -> void:
	var flow := GameFlow.find(self)
	if flow == null:
		push_error("Museum mission start controller requires a GameFlow.")
		return
	flow.state_changed.connect(_on_game_state_changed)
	_apply_state(flow.state)


func _on_game_state_changed(_from: GameStateMachine.State, to: GameStateMachine.State) -> void:
	_apply_state(to)


func _apply_state(state: GameStateMachine.State) -> void:
	if state == GameStateMachine.State.PREPARATION:
		if _capture_reset_pending or _mission_started:
			_reset_to_preparation()
		else:
			_set_systems_active(false)
	elif state == GameStateMachine.State.CAUGHT:
		_capture_reset_pending = true
		_stop_mission_progression()
	elif state == GameStateMachine.State.PLAYING and not _mission_started:
		_mission_started = true
		_set_systems_active(true)


func _stop_mission_progression() -> void:
	get_node("../Guards").process_mode = Node.PROCESS_MODE_DISABLED
	get_node("../NoiseSystem").process_mode = Node.PROCESS_MODE_DISABLED
	var objectives := ObjectiveManager.find(self)
	if objectives:
		objectives.deactivate()
	else:
		push_error("Museum mission reset requires an ObjectiveManager.")
	var objective_hud := get_node("../ObjectiveHud") as ObjectiveHud
	objective_hud.mission_visible = false
	objective_hud.clear_mission_messages()
	var door := get_node("../StartingDoor") as StartingDoor
	if door.is_opening:
		door.reset_to_closed()


func _reset_to_preparation() -> void:
	if _resetting:
		return
	_resetting = true
	var player := get_node("../Player") as FirstPersonPlayer
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.set_spawn_transform(_initial_player_transform)
	player.respawn()

	var starting_door := get_node("../StartingDoor") as StartingDoor
	starting_door.reset_to_closed()

	var objectives := ObjectiveManager.find(self)
	if objectives:
		objectives.deactivate()
	else:
		push_error("Museum mission reset requires an ObjectiveManager.")

	var card := get_node("../MuseumAccessCard") as AccessCard
	card.global_transform = _initial_card_transform
	card.visible = true
	card.enabled = true
	(get_node("../StaffDoor") as AccessDoor).restore_checkpoint_state({"open": false})
	(get_node("../ExitDoor") as ExitDoor).restore_checkpoint_state({
		"unlocked": false,
		"hand_opened": false,
	})
	var noise := get_node("../NoiseSystem") as NoiseSystem
	noise.clear_events()

	_mission_started = false
	_capture_reset_pending = false
	_resetting = false
	_set_systems_active(false)


func _set_systems_active(active: bool) -> void:
	var process_mode := Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	get_node("../Guards").process_mode = process_mode
	get_node("../StealthDirector").process_mode = process_mode
	get_node("../NoiseSystem").process_mode = process_mode
	var objectives := ObjectiveManager.find(self)
	if objectives == null:
		push_error("Museum mission start controller requires an ObjectiveManager.")
	elif active:
		objectives.activate()
	else:
		objectives.deactivate()
	var objective_hud := get_node("../ObjectiveHud") as ObjectiveHud
	objective_hud.mission_visible = active
	if not active:
		objective_hud.clear_mission_messages()
	var stealth_hud := get_node("../StealthHud") as CanvasLayer
	stealth_hud.visible = active
