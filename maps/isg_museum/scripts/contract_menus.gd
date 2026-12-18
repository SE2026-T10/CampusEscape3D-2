extends GameMenus

func refresh() -> void:
	# Skip the shared result panels, including their focus grabs and victory tween.
	var flow := GameFlow.find(self)
	if flow and flow.state in [GameStateMachine.State.WIN, GameStateMachine.State.FAILED]:
		pause_panel.hide()
		return
	super()
