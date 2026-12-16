extends StealthHud

func get_detection_level() -> float:
	return 0.0

func get_indicators() -> Array[Dictionary]:
	return []

func _process(delta: float) -> void:
	super(delta)
	_banner.hide()
	_meter.hide()
