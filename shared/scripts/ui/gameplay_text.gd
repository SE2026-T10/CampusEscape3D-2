extends RefCounted

## Older maps emit already-formatted prompts and notices. Translate only at
## the HUD boundary, since puzzles also use the original events as clues.
## Order specific formats before the generic control/value pairs.
const FORMATS := [
	"Take the %s",
	"Open the %s",
	"Close the %s",
	"Swap the %s for the %s",
	"Swapped the %s for the %s",
	"Leave the %s here (%s/%s stored)",
	"%s · %s/%s stored · you carry nothing",
	"%s · full",
	"%s is full.",
	"%s left on the %s",
	"%s taken",
	"%s opened",
	"%s (can't carry it)",
	"%s · hands full (%s/%s)",
	"Hands full (%s/%s). Leave something at a storage shelf, or throw a distraction.",
	"Nothing in slot %s.",
	"%s: look at a marked mechanism and press E to use it.",
	"%s: walk up to a staff door and press E.",
	"Read the %s again (in your journal)",
	"Read the %s",
	"Examine the %s again (in your journal)",
	"Examine the %s",
	"Added to your journal: %s  [J]",
	"Checkpoint reached: %s",
	"%s · locked (%s needed)",
	"%s · locked from this side",
	"%s is locked. You need the %s.",
	"%s only opens from the other side.",
	"%s: walk out to escape",
	"%s: take all the items first",
	"%s: open · walk through to escape",
	"%s: open (the rare manuscript first)",
	"%s is open: walk through to escape.",
	"The %s won't open yet. Look around it for a way.",
	"The exit won't open yet: %s first.",
	"%s: %s needed.",
	"%s: you need the %s.",
	"%s: it needs the %s.",
	"%s · overriding… stay here (%s s)",
	"%s: override the lockdown (%s s)",
	"Lockdown override started: stay at the reader for %s s.",
	"%s has no power.",
	"%s is locked out. Try again in %s s.",
	"%s: code accepted.",
	"%s: code rejected. %s try left.",
	"%s: code rejected. %s tries left.",
	"%s: code rejected. Locked out for %s s.",
	"%s: the security system is rebooting. Try again in %s s.",
	"%s · security system rebooting (%s s)",
	"%s · locked out (%s s)",
	"Reserve shelf, %s · empty",
	"Reserve shelf, %s: shelve a reserve book",
	"Reserve shelf, %s: a reserve book goes here.",
	"That call number doesn't belong under %s.",
	"%s shelved (%s of %s).",
	"%s shelved. The reserve shelf is complete: the cabinet below it unlocks.",
	"Camera (%s) spotted you",
	"%s: %s → %s",
	"%s: %s",
	"%s · %s",
]
static var _formats: Array[RegEx] = []


static func _term(source: String) -> String:
	var value := String(TranslationServer.translate(source))
	if value != source or source.is_empty():
		return value
	# Pickups and door prompts use a lowercase form of the catalog name.
	var original := source.left(1).to_upper() + source.substr(1)
	var translated := String(TranslationServer.translate(original))
	if original != translated:
		return translated.to_lower()
	var title := source.capitalize()
	translated = String(TranslationServer.translate(title))
	return translated.to_lower() if title != translated else source


static func render(source: String) -> String:
	var direct := _term(source)
	if direct != source or source.is_empty():
		return direct
	if source.begins_with("ALARM: "):
		return "BÁO ĐỘNG · " + render(source.substr(7))
	if source.ends_with(" The alarm is sounding!"):
		return render(source.trim_suffix(" The alarm is sounding!")) + " Có báo động!"
	if _formats.is_empty():
		for pattern: String in FORMATS:
			var escaped := pattern
			for symbol in [".", "(", ")", "[", "]"]:
				escaped = escaped.replace(symbol, "\\" + symbol)
			_formats.append(RegEx.create_from_string("^" + escaped.replace("%s", "(.+?)") + "$"))
	for i in _formats.size():
		var match_result := _formats[i].search(source)
		if match_result:
			var arguments := []
			for arg in match_result.strings.slice(1):
				arguments.append(_term(arg))
			return String(TranslationServer.translate(FORMATS[i])) % arguments
	return source
