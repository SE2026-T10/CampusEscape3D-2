class_name GameFlow
extends Node

## Runs the game-level state machine (PREPARATION / PLAYING / CAUGHT / PAUSED / WIN / FAILED) for a
## level, and everything that depends on it:
##   - pausing: the whole scene tree pauses (guards, navigation, physics, noise,
##     timers), except this node and the menus, which run with PROCESS_MODE_ALWAYS
##   - the mouse: captured while playing (and on the short caught screen),
##     visible in the pause menu and on the win screen
##   - caught and respawn: follows StealthDirector (player_caught, level_reset)
##   - victory: follows ObjectiveManager.level_completed
##   - restart and return to the main menu (scene changes)
## The pause action is Escape (or P). Losing window focus during play/preparation pauses too.

signal state_changed(from: GameStateMachine.State, to: GameStateMachine.State)

const MAIN_MENU_SCENE := "res://shared/scenes/ui/main_menu.tscn"

## Level loaded by restart() when this node's scene has no file path.
@export_file("*.tscn") var fallback_level_scene := "res://maps/tutorial/scenes/library_graybox.tscn"
## Maps can defer gameplay until a scene-local preparation step is complete.
@export var initial_state: GameStateMachine.State = GameStateMachine.State.PLAYING
## State after a caught respawn. Museum Heist resets the attempt through PREPARATION.
@export var caught_reset_state: GameStateMachine.State = GameStateMachine.State.PLAYING

var machine := GameStateMachine.new()
## Active seconds in the current run, including preparation and recovered attempts.
var play_time := 0.0
## A map may end an attempt without pretending that a guard caught the player.
var failure_reason := ""
## The mouse mode this node last set (Input.mouse_mode can't be read back in a headless run).
var applied_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
## How scenes are changed. Tests replace it to record requests instead.
var change_scene: Callable
## Scene changes requested so far (at most one: the level is being left after it).
var scene_requests: Array[String] = []
var _respawning := false
var _resume_state := GameStateMachine.State.PLAYING

var state: GameStateMachine.State:
	get:
		return machine.current


func _init() -> void:
	change_scene = _change_scene


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game_flow")
	if initial_state != GameStateMachine.State.PLAYING:
		machine.set_initial_state(initial_state)
	machine.state_changed.connect(_on_machine_state_changed)
	get_tree().paused = false
	GameSettings.apply(get_tree())   # expansion Phase 7: interface size, volume, captions
	_apply_mouse(mouse_mode_for(state))
	_connect_systems.call_deferred()


static func find(node: Node) -> GameFlow:
	if not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group("game_flow") as GameFlow


func _connect_systems() -> void:
	var director := StealthDirector.find(self)
	if director:
		director.player_caught.connect(_on_player_caught)
		director.level_reset.connect(_on_level_reset)
	var objectives := ObjectiveManager.find(self)
	if objectives:
		objectives.level_completed.connect(_on_level_completed)


func _process(delta: float) -> void:
	# The new mission is already PLAYING while the loading screen owns input.
	if get_tree().paused or get_node("/root/SceneTransition").busy:
		return
	if state in [GameStateMachine.State.PREPARATION, GameStateMachine.State.PLAYING] and not is_leaving():
		play_time += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		# An open settings screen takes Escape first (it closes itself).
		if get_tree().get_nodes_in_group("settings_panels").any(func(p): return p.visible):
			return
		toggle_pause()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() \
			and not get_node("/root/SceneTransition").busy \
			and state in [GameStateMachine.State.PLAYING, GameStateMachine.State.PREPARATION]:
		pause()


# --- Requests -------------------------------------------------------------------------

func pause() -> bool:
	if state not in [GameStateMachine.State.PLAYING, GameStateMachine.State.PREPARATION]:
		return false
	_resume_state = state
	return machine.request(GameStateMachine.State.PAUSED)


## Maps call this for a terminal mission failure (for example, a deadline).
func fail(reason: String) -> bool:
	if state != GameStateMachine.State.PLAYING or is_leaving():
		return false
	failure_reason = reason
	return machine.request(GameStateMachine.State.FAILED)


func retry_checkpoint() -> bool:
	if state != GameStateMachine.State.FAILED or is_leaving():
		return false
	var director := StealthDirector.find(self)
	if director == null or CheckpointManager.find(self) == null:
		return false
	failure_reason = ""
	# The same reset path restores actor positions, mission state and objectives.
	return director.recover_at_checkpoint()


func resume() -> bool:
	return state == GameStateMachine.State.PAUSED and machine.request(_resume_state)


## Starts a prepared mission once its map-specific entrance sequence is complete.
func start_mission() -> bool:
	return state == GameStateMachine.State.PREPARATION and not is_leaving() \
		and machine.request(GameStateMachine.State.PLAYING)


func toggle_pause() -> bool:
	if state in [GameStateMachine.State.PLAYING, GameStateMachine.State.PREPARATION]:
		return pause()
	if state == GameStateMachine.State.PAUSED:
		return resume()
	return false


## Loads the level again from the start. Returns false if a scene change is already under way.
func restart(after_capture := false) -> bool:
	var path := owner.scene_file_path if owner and owner.scene_file_path != "" else fallback_level_scene
	_respawning = after_capture
	return _leave_to(path)


func go_to_main_menu() -> bool:
	return _leave_to(MAIN_MENU_SCENE)


func is_leaving() -> bool:
	return not scene_requests.is_empty()


# --- Reactions --------------------------------------------------------------------------

func _on_player_caught(_by: Node) -> void:
	machine.request(GameStateMachine.State.CAUGHT)


func _on_level_reset() -> void:
	if state == GameStateMachine.State.CAUGHT:
		if caught_reset_state not in [GameStateMachine.State.PLAYING, GameStateMachine.State.PREPARATION]:
			push_error("Caught reset state must be PLAYING or PREPARATION.")
			return
		if caught_reset_state == GameStateMachine.State.PREPARATION:
			failure_reason = ""
		machine.request(caught_reset_state)
	elif state == GameStateMachine.State.FAILED:
		machine.request(GameStateMachine.State.PLAYING)


func _on_level_completed() -> void:
	machine.request(GameStateMachine.State.WIN)


func _on_machine_state_changed(from: GameStateMachine.State, to: GameStateMachine.State) -> void:
	get_tree().paused = to in [GameStateMachine.State.PAUSED, GameStateMachine.State.FAILED]
	_apply_mouse(mouse_mode_for(to))
	state_changed.emit(from, to)


static func mouse_mode_for(game_state: GameStateMachine.State) -> Input.MouseMode:
	if game_state in [GameStateMachine.State.PAUSED, GameStateMachine.State.WIN, GameStateMachine.State.FAILED]:
		return Input.MOUSE_MODE_VISIBLE
	return Input.MOUSE_MODE_CAPTURED


func _apply_mouse(mode: Input.MouseMode) -> void:
	applied_mouse_mode = mode
	# Browsers require a click in the active canvas. FirstPersonPlayer handles
	# that click; requesting a lock while loading a scene can reject the promise.
	if OS.has_feature("web") and mode == Input.MOUSE_MODE_CAPTURED:
		return
	Input.mouse_mode = mode


func _leave_to(path: String) -> bool:
	if is_leaving():
		return false
	scene_requests.append(path)
	get_tree().paused = false
	_apply_mouse(Input.MOUSE_MODE_VISIBLE)
	change_scene.call(path)
	return true


func _change_scene(path: String) -> void:
	var transition = get_node("/root/SceneTransition")
	var mode: int = transition.Mode.RESTART
	if path == MAIN_MENU_SCENE:
		mode = transition.Mode.RETURN_MENU
	elif _respawning:
		mode = transition.Mode.RESPAWN
	if not transition.request(path, mode):
		scene_requests.clear()
