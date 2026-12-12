class_name GameStateMachine
extends RefCounted

## Game-level state: whether the game is being played, the player has just
## been caught, the game is paused, or the player has won. This is separate
## from the guards' AI states (GuardStateMachine: PATROL / INVESTIGATE / CHASE)
## and never touches them.
##
## Only the transitions in ALLOWED can happen, and requesting the state the
## machine is already in is refused, so no transition happens twice.

signal state_changed(from: State, to: State)

enum State { PLAYING, CAUGHT, PAUSED, WIN, FAILED, PREPARATION }

## Which states each state may go to.
##   PLAYING → CAUGHT (a guard caught the player), PAUSED, WIN (escaped)
##   CAUGHT  → PLAYING (respawned at the checkpoint) or PREPARATION (map reset)
##   PREPARATION → PLAYING (door opens), PAUSED
##   PAUSED  → PLAYING / PREPARATION (resumed)
##   WIN     → nothing: restarting loads the level again, with a fresh machine
## FAILED freezes a mission until the player retries its checkpoint or leaves.
## Pausing during the short CAUGHT screen is not allowed.
const ALLOWED := {
	State.PLAYING: [State.CAUGHT, State.PAUSED, State.WIN, State.FAILED],
	State.CAUGHT: [State.PLAYING, State.PREPARATION],
	State.PAUSED: [State.PLAYING, State.PREPARATION],
	State.WIN: [],
	State.FAILED: [State.PLAYING],
	State.PREPARATION: [State.PLAYING, State.PAUSED],
}

var current: State = State.PLAYING
## Every state entered, in order, starting with PLAYING.
var history: Array[State] = [State.PLAYING]
## Requests that were refused (duplicates or not allowed).
var rejected_count := 0


## Sets the scene's starting state before the first transition.
func set_initial_state(state: State) -> bool:
	if history != [State.PLAYING]:
		return false
	current = state
	history = [state]
	return true


func can_transition(to: State) -> bool:
	return to != current and to in ALLOWED[current]


## Moves to `to` if allowed. Returns false, and changes nothing, otherwise.
func request(to: State) -> bool:
	if not can_transition(to):
		rejected_count += 1
		return false
	var from := current
	current = to
	history.append(to)
	state_changed.emit(from, to)
	return true


static func name_of(state: State) -> String:
	return State.keys()[state]
