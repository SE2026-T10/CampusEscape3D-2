extends Node

var _mission_started := false


func _ready() -> void:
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
		_set_systems_active(false)
	elif state == GameStateMachine.State.PLAYING and not _mission_started:
		_mission_started = true
		_set_systems_active(true)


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
	var objective_hud := get_node("../ObjectiveHud") as ObjectiveHud
	objective_hud.mission_visible = active
	var stealth_hud := get_node("../StealthHud") as CanvasLayer
	stealth_hud.visible = active
