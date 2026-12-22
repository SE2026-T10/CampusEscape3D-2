extends StealthHud


func _alert_text(director: StealthDirector, key: String) -> String:
	if key == "ALARM — guards are on their way":
		var mission := MapHudProvider.find_for(self) as K17MissionController
		# The extraction timer already explains lockdown after file pickup.
		if mission and mission.has_file:
			return ""
	if director and director.status == StealthDirector.Status.SPOTTED:
		var source: String = director.get("sight_source")
		if source.begins_with("Camera"):
			return tr("hud.camera") % source
	return super(director, key)
