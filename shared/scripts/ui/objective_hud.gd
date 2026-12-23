class_name ObjectiveHud
extends CanvasLayer

## Player-facing objective UI (a production HUD, not a debug tool):
##   - Panel (top right): the current objective and its hint, then a checklist
##     of every objective: [x] done, [>] current, [ ] still locked
##   - Interaction prompt under the crosshair, e.g. "[E] Take the access card",
##     drawn as a key cap and the action; it fades in and out
##   - Short messages: objective done, checkpoint reached, exit locked
##   - The panel header counts progress ("NHIỆM VỤ 2/5") and the panel flashes
##     when a new objective starts
##   - Levels whose objectives form a graph (prerequisites, optional ones; the
##     Expanded Library): the header counts mandatory objectives done
##     ("NHIỆM VỤ 3/8"), several may be current ([>]), and discovered optional
##     objectives are listed apart, under OPTIONAL
##   - In levels with an inventory (PlayerInventory enabled): the carried slots
##     (bottom centre, the selected one highlighted), item messages, and the
##     journal (left), opened with J or by reading a document: only clues and
##     documents (expansion Phase 7; the objectives are in the panel)
##   - Expanded Library (expansion Phase 7), a second panel (top left, hidden
##     while the journal is open): WAYS OUT, the
##     escape routes the player knows with the requirements they know, each
##     [x] met / [ ] not yet (the map provider); POWER, the circuits, once the
##     electrical room's switches have been seen; the checkpoint you return to
## The end-of-level screen and restarting belong to GameMenus / GameFlow.
## Everything shown comes from ObjectiveManager, CheckpointManager, the exit
## door and the player's PlayerInteractor.

const COLOUR_DONE := Color(0.45, 0.85, 0.55)
const COLOUR_CURRENT := Color(1, 1, 1)
const COLOUR_LOCKED := Color(0.6, 0.62, 0.66)
const COLOUR_WARNING := Color(1.0, 0.45, 0.35)
const COLOUR_GOOD := Color(0.45, 0.95, 0.6)
## Seconds a message stays on screen (it fades during the last second).
const MESSAGE_TIME := 3.5

## The mission panel as a note on paper (PaperNote; the Expanded Library, requested by the
## owner on 2026-11-02). Off: the dark panel (the tutorial). Only the look changes: the
## header, the current objective and get_lines() are the same.
@export var paper_note := false

var _panel: PanelContainer
var _paper: PaperNote
## The note folded away (K; the paper note only), and whether the note is open.
var _folded: FoldedNote
var mission_open := true
var _current: Label
var _hint: Label
var _list: RichTextLabel
var _prompt: Label
var _prompt_box: PanelContainer
var _prompt_key: Label
var _hold_bar: ProgressBar
var _prompt_alpha := 0.0
var _header: Label
const GameplayText := preload("res://shared/scripts/ui/gameplay_text.gd")
var _prompt_source := ""
var _notice_source := ""
var _message: Label
var _message_left := 0.0
var _flash := 0.0
var _last_objective := &""
var _slots: Control
var _journal: PanelContainer
## Expansion Phase 7: WAYS OUT / POWER / checkpoint (top left).
var _status_panel: PanelContainer
var _status_text: RichTextLabel
var _journal_text: RichTextLabel
## Document shown first in the journal (the one just read).
var _journal_focus := &""
var _journal_page := 0
## True when the journal was opened by reading a document: J then closes it.
var _journal_from_read := false
## Journal clue paging: the first clue on this page, whether it is a clues-only
## page, the first clue that did not fit (-1: all shown), the view it was laid out for.
var _clue_start := 0
var _clues_only := false
var _clue_next := -1
var _journal_view := Vector2.ZERO
var _prompt_colour := Color(0, 0, 0, 0)

## Space kept free under the journal (captions, stamina, stance), in pixels.
const JOURNAL_BOTTOM_CLEARANCE := 250.0
## Carried slot size, in pixels.
const SLOT_SIZE := Vector2(184, 44)
## Scene-local wording; other maps keep the default controls hint.
@export var inventory_hint_format := "1–3 Chọn  ·  F Dùng hoặc ném  ·  J Nhật ký (%d)"
## Keeps the interaction prompt available while hiding the mission panel during preparation.
@export var mission_visible := true


func _ready() -> void:
	layer = 6
	_build_panel()
	mission_open = not paper_note
	_panel.visible = mission_visible and mission_open
	_build_prompt()

	_message = _make_label(26, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_message.position = Vector2(-450, -200)
	_message.size = Vector2(900, 40)
	add_child(_message)

	_build_slots()
	_build_status_panel()
	_build_journal()
	_connect_signals.call_deferred()


func _connect_signals() -> void:
	var inventory := get_inventory()
	if inventory:
		inventory.notice.connect(func(text: String, good: bool): show_message(text, COLOUR_GOOD if good else COLOUR_WARNING))
		inventory.document_opened.connect(open_journal)
	var objectives := ObjectiveManager.find(self)
	if objectives:
		objectives.objective_completed.connect(_on_objective_completed)
		objectives.objective_discovered.connect(func(id: StringName):
			show_message(tr("New optional objective: %s") % tr(objectives.get_title(id)), COLOUR_GOOD))
	var checkpoints := CheckpointManager.find(self)
	if checkpoints:
		checkpoints.checkpoint_activated.connect(func(cp: Checkpoint): show_message("Checkpoint reached: %s" % cp.checkpoint_name, COLOUR_GOOD))
	# The security alarm says why it sounds (cameras); a puzzle's own message follows it.
	var alarm := get_tree().get_first_node_in_group("security_alarm")
	if alarm:
		alarm.alarm_raised.connect(func(_at: Vector3, reason: String): show_message("ALARM: %s" % reason, COLOUR_WARNING))
	# Puzzles explain every attempt (Expanded Library).
	for node in get_tree().get_nodes_in_group("puzzles"):
		node.feedback.connect(func(text: String, good: bool): show_message(text, COLOUR_GOOD if good else COLOUR_WARNING))
	# Doors that refuse the player (the exit, and any access door) explain why.
	for node in get_tree().get_nodes_in_group("interactables"):
		if node.has_signal("rejected"):
			node.rejected.connect(func(reason: String): show_message(reason, COLOUR_WARNING))
		if node.has_signal("opened"):
			node.opened.connect(func(): show_message("%s opened" % node.get("door_name"), COLOUR_GOOD))


## K: folds the mission note away into a small folded sheet, or opens it again (the paper
## note only).
func toggle_mission(open := not mission_open) -> void:
	if _paper == null or open == mission_open:
		return
	mission_open = open
	var show_note: Control = _panel if open else _folded
	show_note.scale = Vector2(0.6, 0.6)
	show_note.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(show_note, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(show_note, "modulate:a", 1.0, 0.12)


func clear_mission_messages() -> void:
	_notice_source = ""
	_message.text = ""
	_message_left = 0.0
	_flash = 0.0
	_last_objective = &""
	if _panel:
		_panel.self_modulate = Color.WHITE


func _process(delta: float) -> void:
	var objectives := ObjectiveManager.find(self)
	var finished := objectives != null and objectives.is_finished()
	_update_panel(objectives)
	_update_prompt(delta)
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		_panel.self_modulate = Color.WHITE.lerp(Color(1.6, 1.4, 0.8), _flash / 0.8)
	if _message_left > 0.0:
		_message_left -= delta
		_message.modulate.a = clampf(_message_left, 0.0, 1.0)
		if _message_left <= 0.0:
			_notice_source = ""
			_message.text = ""
	_panel.visible = mission_visible and not finished and (mission_open or _paper == null)
	if _folded:
		_folded.visible = mission_visible and not finished and not mission_open
		if _folded.visible:
			_folded.show_mission(get_header_text().trim_prefix("NHIỆM VỤ "), get_current_text())
	_prompt_box.visible = not finished
	_message.visible = not finished
	var inventory := get_inventory()
	_slots.visible = inventory != null and not finished
	if _slots.visible:
		_slots.queue_redraw()
	if _journal.visible and (inventory == null or finished):
		_journal.visible = false
	if _journal.visible and get_viewport().get_visible_rect().size != _journal_view:
		_show_journal_page()   # the interface size changed: re-page


func _unhandled_input(event: InputEvent) -> void:
	if _paper and InputMap.has_action("toggle_mission") and event.is_action_pressed("toggle_mission"):
		toggle_mission()
		get_viewport().set_input_as_handled()
		return
	if InputMap.has_action("journal") and event.is_action_pressed("journal") and get_inventory() != null:
		if not _journal.visible:
			open_journal(&"")
		else:
			next_journal_page()
		get_viewport().set_input_as_handled()


## J while the journal is open: the clues that did not fit, then the next
## document, then close.
func next_journal_page() -> void:
	if _clue_next >= 0:
		_clue_start = _clue_next
		_clues_only = true
		_show_journal_page()
	elif not _journal_from_read and _journal_page < get_journal_documents().size() - 1:
		_journal_page += 1
		_clue_start = 0
		_clues_only = false
		_show_journal_page()
	else:
		close_journal()


func _set_text(control: Control, text: String) -> void:
	if control.get("text") != text:
		control.set("text", text)


## The player's inventory if this level uses one, else null.
func get_inventory() -> PlayerInventory:
	var player := get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	var inventory := player.get_node_or_null("Inventory") as PlayerInventory if player else null
	return inventory if inventory and inventory.enabled else null


## Text per carried slot, e.g. ["1 Tool kit", "2 —", "3 —"].
func get_slot_texts() -> Array[String]:
	var texts: Array[String] = []
	var inventory := get_inventory()
	if inventory == null:
		return texts
	for i in inventory.slot_count:
		var id := inventory.get_item(i)
		texts.append("%d %s" % [i + 1, ItemCatalog.item_name(id) if id != &"" else "—"])
	return texts


func is_journal_open() -> bool:
	return _journal.visible


## Opens the journal. It shows every clue found and one document in full
## (expansion Phase 7: the objectives are in the panel, not here):
## `focus` (the one just read), else the newest. J shows the next document,
## and closes the journal after the last one.
func open_journal(focus: StringName) -> void:
	var inventory := get_inventory()
	if inventory == null:
		return
	_journal_from_read = focus != &""
	if focus != &"":
		_journal_focus = focus
	_journal_page = 0
	_clue_start = 0
	_clues_only = false
	_show_journal_page()
	_journal.visible = true


## The documents in journal page order: the focused one, then newest first.
func get_journal_documents() -> Array:
	var inventory := get_inventory()
	if inventory == null:
		return []
	var docs := inventory.documents.filter(func(d): return d.get("kind", "document") == "document")
	docs.reverse()  # newest first
	for i in docs.size():
		if docs[i].id == _journal_focus:
			docs.push_front(docs.pop_at(i))
			break
	return docs


## The journal's text as shown (for tests and the screenshot tool).
func get_journal_text() -> String:
	return _journal_text.text if _journal.visible else ""


func _show_journal_page() -> void:
	var inventory := get_inventory()
	var docs := get_journal_documents()
	var clues := inventory.documents.filter(func(d): return d.get("kind", "document") == "clue")
	clues.reverse()  # newest first
	_fit_journal()
	var max_height := _journal_max_height()
	# Expansion Phase 7: the document first, then as many clues (newest first)
	# as fit above the captions and stamina; the rest are on the next J page.
	# A clue page shows at least one clue; a document page may show none.
	var least := 1 if _clues_only else 0
	var shown := clues.size() - _clue_start
	while true:
		_journal_text.text = _journal_page_text(docs, clues, shown)
		if shown <= least or _journal_text.get_content_height() <= max_height:
			break
		shown -= 1
	_clue_next = _clue_start + shown if _clue_start + shown < clues.size() else -1
	_journal_text.text = _journal_page_text(docs, clues, shown)
	_fit_journal()


## One journal page: header, the current document (unless a clue page), and
## `shown` clues from _clue_start.
func _journal_page_text(docs: Array, clues: Array, shown: int) -> String:
	var rest := clues.size() - _clue_start - shown
	var more := "J để đóng"
	if rest > 0:
		more = "J xem tiếp manh mối"
	elif _journal_page < docs.size() - 1 and not _journal_from_read:
		more = "J xem tiếp (%d/%d)" % [_journal_page + 2, docs.size()]
	if _journal is JournalClipboard:
		return _journal_clipboard_text(docs, clues, shown, more, rest)
	var text := "[b]NHẬT KÝ[/b]  [color=#9aa3ad]%s[/color]\n" % more
	if not _clues_only:
		text += "\n[color=#ffd36b]TÀI LIỆU (%d)[/color]\n" % docs.size()
		if docs.is_empty():
			text += "[color=#9aa3ad]Chưa có tài liệu. Đọc ghi chú để lưu vào đây.[/color]\n"
		else:
			var d: Dictionary = docs[clampi(_journal_page, 0, docs.size() - 1)]
			text += "[b]%s[/b]\n%s\n" % [tr(d.title), tr(d.text)]
	if not clues.is_empty() and (shown > 0 or _clues_only):
		text += "\n[color=#ffd36b]MANH MỐI (%d)%s[/color]\n" % [clues.size(), ", tiếp" if _clue_start > 0 else ""]
		for i in shown:
			var c: Dictionary = clues[_clue_start + i]
			text += "· %s: %s\n" % [tr(c.title), tr(c.text)]
	if rest > 0:
		text += "[color=#9aa3ad]… Còn %d manh mối · Nhấn J[/color]\n" % rest
	return text.strip_edges()


## The same page on the clipboard's sheet, the same words in ink: headings handwritten in
## red, the document typed, the clues handwritten in blue.
func _journal_clipboard_text(docs: Array, clues: Array, shown: int, more: String, rest: int) -> String:
	var hand := "res://shared/assets/fonts/kalam/Kalam-Regular.ttf"
	var hand_bold := "res://shared/assets/fonts/kalam/Kalam-Bold.ttf"
	var red := PaperNote.INK_RED.to_html(false)
	var soft := Color(0.45, 0.46, 0.52).to_html(false)
	var blue := PaperNote.INK.to_html(false)
	var heading := func(t: String) -> String: return "[font=%s][font_size=18][color=#%s]%s[/color][/font_size][/font]" % [hand_bold, red, t]
	var text := "%s  [color=#%s]%s[/color]\n" % [heading.call("NHẬT KÝ"), soft, more]
	if not _clues_only:
		text += "%s\n" % heading.call("TÀI LIỆU (%d)" % docs.size())
		if docs.is_empty():
			text += "[color=#%s]Chưa có tài liệu. Đọc ghi chú để lưu vào đây.[/color]\n" % soft
		else:
			var d: Dictionary = docs[clampi(_journal_page, 0, docs.size() - 1)]
			text += "[b]%s[/b]\n%s\n" % [tr(d.title), tr(d.text)]
	if not clues.is_empty() and (shown > 0 or _clues_only):
		text += "\n%s\n" % heading.call("MANH MỐI (%d)%s" % [clues.size(), ", tiếp" if _clue_start > 0 else ""])
		for i in shown:
			var c: Dictionary = clues[_clue_start + i]
			text += "[font_size=16][color=#%s][font=%s]· %s:[/font] [font=%s]%s[/font][/color][/font_size]\n" % [blue, hand_bold, tr(c.title), hand, tr(c.text)]
	if rest > 0:
		text += "[color=#%s]… Còn %d manh mối · Nhấn J[/color]\n" % [soft, rest]
	return text.strip_edges()


## Expansion Phase 7: the journal keeps clear of the objective panel (right) and
## the captions, stamina and stance (bottom left) at every interface size: it
## widens into the free space (up to 600 px); clues that do not fit go on the
## next page, and only a single over-long entry is cut at the bottom.
func _fit_journal() -> void:
	var view := _journal_view_size()
	_journal_view = view
	var width := clampf(view.x - 364.0 - 20.0 - 20.0 - 20.0, 420.0, 600.0)
	var max_height := _journal_max_height()
	var chrome := _journal_chrome()
	# The clipboard is a page: narrow and long (JournalClipboard.WIDTH, up to PAGE_RATIO times
	# as tall as wide, as far as the space above the captions allows).
	var least_height := 0.0
	if _journal is JournalClipboard:
		width = JournalClipboard.WIDTH
		least_height = minf(width * JournalClipboard.PAGE_RATIO - chrome.y, max_height)
	_journal.custom_minimum_size = Vector2(width, 0)
	_journal_text.custom_minimum_size = Vector2(width - chrome.x, least_height)
	_journal_text.fit_content = true
	_journal.size = Vector2(width, 0)
	var height := _journal_text.get_content_height()
	if height > max_height:
		_journal_text.fit_content = false
		_journal_text.custom_minimum_size = Vector2(width - chrome.x, max_height)
		_journal_text.size = _journal_text.custom_minimum_size
	_journal.size = Vector2(width, 0)


func _journal_view_size() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)


func _journal_max_height() -> float:
	return maxf(_journal_view_size().y - 20.0 - JOURNAL_BOTTOM_CLEARANCE - _journal_chrome().y, 120.0)


## The width and height the journal panel adds round its text (the clipboard and its sheet
## for the paper-note levels).
func _journal_chrome() -> Vector2:
	return JournalClipboard.CHROME if _journal is JournalClipboard else Vector2(32, 32)


func close_journal() -> void:
	_journal.visible = false


func _build_slots() -> void:
	_slots = Control.new()
	_slots.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_slots.position = Vector2(-(SLOT_SIZE.x * 3 + 16) / 2.0, -96)
	_slots.size = Vector2(SLOT_SIZE.x * 3 + 16, SLOT_SIZE.y + 26)
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.visible = false
	_slots.draw.connect(_draw_slots)
	add_child(_slots)


func _draw_slots() -> void:
	var inventory := get_inventory()
	if inventory == null:
		return
	var font := ThemeDB.fallback_font
	var texts := get_slot_texts()
	if paper_note:
		_draw_slot_tags(inventory, texts)
	for i in (0 if paper_note else texts.size()):
		var rect := Rect2(Vector2(i * (SLOT_SIZE.x + 8), 0), SLOT_SIZE)
		var chosen := i == inventory.selected
		_slots.draw_rect(rect, Color(0.03, 0.04, 0.06, 0.72 if chosen else 0.55))
		_slots.draw_rect(rect, Color(1.0, 0.82, 0.3) if chosen else Color(1, 1, 1, 0.25), false, 2.0 if chosen else 1.0)
		var id := inventory.get_item(i)
		if id != &"":
			var info: Dictionary = ItemCatalog.ITEMS[id]
			_slots.draw_rect(Rect2(rect.position + Vector2(8, 14), Vector2(14, 14)), info.colour)
		# Expansion Phase 7: a long name gets a smaller font instead of being cut.
		var label := tr(texts[i].substr(2))
		var font_size := 15
		while font_size > 11 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > SLOT_SIZE.x - 36:
			font_size -= 1
		_slots.draw_string(font, rect.position + Vector2(30, 27), label, HORIZONTAL_ALIGNMENT_LEFT, SLOT_SIZE.x - 36, font_size,
			Color.WHITE if id != &"" else Color(1, 1, 1, 0.4))
		_slots.draw_string(font, rect.position + Vector2(4, 12), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.6))
	var hint := inventory_help_text(inventory.documents.size())
	_slots.draw_string_outline(font, Vector2(0, SLOT_SIZE.y + 20), hint, HORIZONTAL_ALIGNMENT_CENTER, _slots.size.x, 13, 4, Color.BLACK)
	_slots.draw_string(font, Vector2(0, SLOT_SIZE.y + 20), hint, HORIZONTAL_ALIGNMENT_CENTER, _slots.size.x, 13, Color(1, 1, 1, 0.75))


func inventory_help_text(document_count: int) -> String:
	var hint := tr(inventory_hint_format) % document_count
	if _paper:
		hint += "  " + tr(GameMenus.MISSION_CONTROLS).strip_edges()
	return hint


func _build_status_panel() -> void:
	_status_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.06, 0.62)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	if paper_note:
		# The paper-note levels (2026-11-03): an index card held by a paper clip.
		style.bg_color = PaperNote.PAPER
		style.set_corner_radius_all(2)
		style.shadow_color = Color(0, 0, 0, 0.4)
		style.shadow_size = 5
		style.shadow_offset = Vector2(2, 4)
		style.content_margin_top = 16
	_status_panel.add_theme_stylebox_override("panel", style)
	_status_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_status_panel.position = Vector2(20, 20)
	_status_panel.custom_minimum_size = Vector2(330, 0)
	_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_panel.visible = false
	add_child(_status_panel)
	_status_text = RichTextLabel.new()
	_status_text.bbcode_enabled = true
	_status_text.fit_content = true
	_status_text.scroll_active = false
	_status_text.custom_minimum_size = Vector2(306, 0)
	_status_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_text.add_theme_font_size_override("normal_font_size", 14)
	_status_text.add_theme_constant_override("outline_size", 5)
	_status_text.add_theme_color_override("font_outline_color", Color.BLACK)
	if paper_note:
		var card := Control.new()
		card.name = "Card"
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.draw.connect(_draw_status_card.bind(card))
		_status_panel.add_child(card)
		_status_panel.rotation_degrees = -0.6
		_status_text.add_theme_constant_override("outline_size", 0)
		_status_text.add_theme_color_override("default_color", PaperNote.INK)
		_status_text.add_theme_font_override("normal_font", PaperNote.FONT)
		_status_text.add_theme_font_size_override("normal_font_size", 15)
		_status_text.add_theme_constant_override("line_separation", -3)
	_status_panel.add_child(_status_text)


## The index card's rules, its red top line and the paper clip (the card's content area;
## drawn a little beyond it).
func _draw_status_card(c: Control) -> void:
	var w := c.size.x + 24.0
	var x0 := -12.0
	c.draw_line(Vector2(x0, -6), Vector2(x0 + w, -6), PaperNote.INK_RED, 1.5)
	var y := 16.0
	while y < c.size.y + 4.0:
		c.draw_line(Vector2(x0, y), Vector2(x0 + w, y), PaperNote.RULE, 1.0)
		y += 19.0
	# Keep the clip clear of the first line of text.
	var clip := Color(0.58, 0.6, 0.65)
	var at := Vector2(c.size.x - 24, -30)
	var loop := PackedVector2Array([at + Vector2(0, 40), at + Vector2(0, 6), at + Vector2(7, -1), at + Vector2(14, 6), at + Vector2(14, 34), at + Vector2(9, 39), at + Vector2(4, 34), at + Vector2(4, 12)])
	c.draw_polyline(loop, Color(0, 0, 0, 0.25), 3.0, true)
	c.draw_polyline(loop, clip, 2.2, true)


## The paper-note levels' slots (2026-11-03): three luggage tags on strings, the chosen one
## lifted and ringed in red ink; its number in red, the item's colour and its name in ink.
func _draw_slot_tags(inventory: PlayerInventory, texts: Array[String]) -> void:
	for i in texts.size():
		var chosen := i == inventory.selected
		var r := Rect2(Vector2(i * (SLOT_SIZE.x + 8), -4.0 if chosen else 0.0), SLOT_SIZE)
		var id := inventory.get_item(i)
		var tag := PackedVector2Array([r.position + Vector2(16, 0), Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x + 16, r.end.y), Vector2(r.position.x, r.end.y - 12), r.position + Vector2(0, 12)])
		var shadow := PackedVector2Array()
		for p in tag:
			shadow.append(p + Vector2(2, 3))
		_slots.draw_colored_polygon(shadow, Color(0, 0, 0, 0.35))
		_slots.draw_colored_polygon(tag, PaperNote.PAPER if id != &"" else PaperNote.PAPER.darkened(0.08))
		var outline := tag.duplicate()
		outline.append(tag[0])
		_slots.draw_polyline(outline, PaperNote.INK_RED if chosen else PaperNote.INK_SOFT, 2.0 if chosen else 1.0, true)
		var hole := r.position + Vector2(10, r.size.y / 2.0)
		_slots.draw_circle(hole, 5.0, Color(0.55, 0.48, 0.3))
		_slots.draw_circle(hole, 3.2, Color(0.12, 0.1, 0.08))
		_slots.draw_line(hole, hole + Vector2(-14, -16), Color(0.85, 0.82, 0.72), 1.5, true)
		_slots.draw_string(PaperNote.FONT_BOLD, r.position + Vector2(22, 17), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PaperNote.INK_RED)
		if id != &"":
			var info: Dictionary = ItemCatalog.ITEMS[id]
			_slots.draw_rect(Rect2(r.position + Vector2(24, 24), Vector2(10, 10)), info.colour)
			_slots.draw_rect(Rect2(r.position + Vector2(24, 24), Vector2(10, 10)), PaperNote.INK_SOFT, false, 1.0)
		var label := tr(texts[i].substr(2))
		var font_size := 17
		while font_size > 11 and PaperNote.FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > SLOT_SIZE.x - 48:
			font_size -= 1
		_slots.draw_string(PaperNote.FONT, r.position + Vector2(40, 29), label, HORIZONTAL_ALIGNMENT_LEFT, SLOT_SIZE.x - 44, font_size,
			PaperNote.INK if id != &"" else PaperNote.INK_DONE)


## The status panel (WAYS OUT, POWER, checkpoint) and the objective panel, for layout tests.
func get_layout_controls() -> Dictionary:
	return {"objectives": _panel, "status": _status_panel, "journal": _journal, "slots": _slots, "prompt": _prompt_box, "message": _message,
		"mission_folded": _folded}


func _build_journal() -> void:
	if paper_note:
		_build_journal_board()
		return
	_journal = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.04, 0.86)
	style.border_color = Color(0.6, 0.5, 0.3, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	_journal.add_theme_stylebox_override("panel", style)
	_journal.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_journal.position = Vector2(20, 20)
	_journal.custom_minimum_size = Vector2(420, 0)
	_journal.size = Vector2(420, 0)
	_journal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal.visible = false
	add_child(_journal)
	_journal_text = RichTextLabel.new()
	_journal_text.bbcode_enabled = true
	_journal_text.fit_content = true
	_journal_text.scroll_active = false
	_journal_text.custom_minimum_size = Vector2(388, 0)
	_journal_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal_text.add_theme_font_size_override("normal_font_size", 13)
	_journal_text.add_theme_font_size_override("bold_font_size", 18)
	_journal.add_child(_journal_text)


## The paper-note levels' journal: a sheet on a clipboard (JournalClipboard).
func _build_journal_board() -> void:
	var board := JournalClipboard.new()
	_journal = board
	_journal.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_journal.position = Vector2(20, 20)
	_journal.custom_minimum_size = Vector2(JournalClipboard.WIDTH, 0)
	_journal.size = Vector2(JournalClipboard.WIDTH, 0)
	_journal.visible = false
	add_child(_journal)
	_journal_text = RichTextLabel.new()
	_journal_text.bbcode_enabled = true
	_journal_text.fit_content = true
	_journal_text.scroll_active = false
	_journal_text.custom_minimum_size = Vector2(JournalClipboard.WIDTH - JournalClipboard.CHROME.x, 0)
	_journal_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal_text.add_theme_font_size_override("normal_font_size", 14)
	_journal_text.add_theme_font_size_override("bold_font_size", 17)
	_journal_text.add_theme_color_override("default_color", Color(0.16, 0.16, 0.2))
	board.sheet.add_child(_journal_text)


## Current objective title, or "" when finished.
func get_current_text() -> String:
	var objectives := ObjectiveManager.find(self)
	if objectives == null or objectives.current() == &"":
		return ""
	return tr(objectives.get_title(objectives.current()))


## The checklist, one line per objective: "[x] …" done, "[>] …" current, "[ ] …" locked.
## Graph mode: the mandatory objectives in order, then the visible optional
## ones as "[x] (optional) …" (hidden ones stay out until discovered).
func get_lines() -> Array[String]:
	var lines: Array[String] = []
	var objectives := ObjectiveManager.find(self)
	if objectives == null:
		return lines
	for id in get_listed_ids():
		lines.append("%s %s%s" % [_mark(objectives, id), tr("(optional) ") if objectives.is_optional(id) else "", tr(objectives.get_title(id))])
	return lines


## The objectives the checklist shows, in its order (see get_lines()).
func get_listed_ids() -> Array[StringName]:
	var objectives := ObjectiveManager.find(self)
	var ids: Array[StringName] = []
	if objectives == null:
		return ids
	if not objectives.is_graph():
		return objectives.get_ids()
	ids.append_array(objectives.get_mandatory_ids())
	for id in objectives.get_optional_ids():
		if objectives.is_visible(id):
			ids.append(id)
	return ids


static func _mark(objectives: ObjectiveManager, id: StringName) -> String:
	match objectives.get_state(id):
		ObjectiveManager.State.COMPLETED:
			return "[x]"
		ObjectiveManager.State.ACTIVE:
			return "[>]"
	return "[ ]"


## "[E] …" for whatever the player is looking at, or "".
func get_prompt_text() -> String:
	var player := get_tree().get_first_node_in_group("player")
	var interactor := player.get_node_or_null("Interactor") as PlayerInteractor if player else null
	return interactor.get_prompt_text() if interactor else ""


## Splits a prompt into its key and action: "[E] Escape" → ["E", "Escape"].
static func split_prompt(text: String) -> PackedStringArray:
	if text.begins_with("[") and text.find("] ") > 1:
		var end := text.find("] ")
		return PackedStringArray([text.substr(1, end - 1), text.substr(end + 2)])
	return PackedStringArray(["", text])


## "NHIỆM VỤ 2/5": the current objective's number out of all of them.
func get_header_text() -> String:
	var objectives := ObjectiveManager.find(self)
	if objectives == null or objectives.get_ids().is_empty():
		return "NHIỆM VỤ"
	if objectives.is_graph():
		var mandatory := objectives.get_mandatory_ids()
		var done := mandatory.filter(func(id): return objectives.is_completed(id)).size()
		return "NHIỆM VỤ %d/%d" % [done, mandatory.size()]
	var ids := objectives.get_ids()
	var index := ids.find(objectives.current())
	return "NHIỆM VỤ %d/%d" % [(index + 1) if index >= 0 else ids.size(), ids.size()]


## Original notice for gameplay diagnostics. The label shows its localized text.
func get_message_text() -> String:
	return _notice_source


func show_message(text: String, colour := Color.WHITE) -> void:
	_notice_source = text
	_message.text = GameplayText.render(text)
	_message.add_theme_color_override("font_color", colour)
	_message.modulate.a = 1.0
	_message_left = MESSAGE_TIME


func _on_objective_completed(id: StringName) -> void:
	var objectives := ObjectiveManager.find(self)
	if objectives and not objectives.is_finished():
		show_message(objectives.get_done_message(id), COLOUR_GOOD)


func _update_panel(objectives: ObjectiveManager) -> void:
	if objectives == null:
		_panel.visible = false
		return
	var id := objectives.current()
	if id != _last_objective:
		if _last_objective != &"":
			_flash = 0.8
		_last_objective = id
	if _paper:
		_update_status(objectives)
		if not mission_open:
			return
		var rows := []
		for list_id in get_listed_ids():
			var state := objectives.get_state(list_id)
			var mark := PaperNote.Mark.DONE if state == ObjectiveManager.State.COMPLETED else (PaperNote.Mark.CURRENT if state == ObjectiveManager.State.ACTIVE else PaperNote.Mark.TODO)
			rows.append([tr(objectives.get_title(list_id)), mark, objectives.is_optional(list_id)])
		_paper.show_mission(get_header_text(), tr(objectives.get_title(id)), tr(objectives.get_hint(id)), rows)
		return
	# Expansion Phase 9: labels are only reassigned when their text changes (a
	# RichTextLabel re-parses and re-lays out its BBCode on every assignment).
	_set_text(_header, get_header_text())
	_set_text(_current, tr(objectives.get_title(id)))
	_set_text(_hint, tr(objectives.get_hint(id)))
	var colours := {ObjectiveManager.State.COMPLETED: COLOUR_DONE, ObjectiveManager.State.ACTIVE: COLOUR_CURRENT,
		ObjectiveManager.State.LOCKED: COLOUR_LOCKED}
	var lines := get_lines()
	var ids := get_listed_ids()
	var text := ""
	var optional_header := false
	for i in ids.size():
		if objectives.is_optional(ids[i]) and not optional_header:
			optional_header = true
			text += "[color=#%s]TÙY CHỌN[/color]\n" % Color(1.0, 0.82, 0.3).to_html(false)
		text += "[color=#%s]%s[/color]\n" % [colours[objectives.get_state(ids[i])].to_html(false), lines[i]]
	_set_text(_list, text.strip_edges())
	_update_status(objectives)


func _update_status(objectives: ObjectiveManager) -> void:
	var status := _status_bbcode() if objectives.is_graph() or MapHudProvider.find_for(self) != null else ""
	_set_text(_status_text, status.strip_edges())
	_status_panel.visible = mission_visible and status != "" and not _journal.visible and not objectives.is_finished()


## Map-specific status comes from the map's provider; checkpoint text stays shared.
func get_status_lines() -> Array[String]:
	var out: Array[String] = []
	var provider := MapHudProvider.find_for(self)
	if provider:
		out.append_array(provider.get_status_lines())
	var objectives := ObjectiveManager.find(self)
	var checkpoints := CheckpointManager.find(self)
	if checkpoints and objectives and objectives.is_graph():
		out.append("Checkpoint: %s" % checkpoints.get_respawn_name())
	return out


func _status_bbcode() -> String:
	var accent := Color(1.0, 0.82, 0.3)
	var done := COLOUR_DONE
	var locked := COLOUR_LOCKED
	var plain := Color.WHITE
	var warn := Color("ff8a70")
	if paper_note:   # ink on the index card
		accent = PaperNote.INK_RED
		done = Color(0.12, 0.45, 0.2)
		locked = PaperNote.INK_SOFT
		plain = PaperNote.INK
		warn = PaperNote.INK_RED
	var text := ""
	var provider := MapHudProvider.find_for(self)
	if provider:
		text = provider.get_status_bbcode(accent, done, locked, plain, warn)
		if text != "" and not text.ends_with("\n"):
			text += "\n"
	var checkpoints := CheckpointManager.find(self)
	if checkpoints:
		text += "[color=#%s]Điểm lưu[/color] %s\n" % [accent.to_html(false), tr(checkpoints.get_respawn_name())]
	return text


func _build_panel() -> void:
	if paper_note:
		_paper = PaperNote.new()
		_panel = _paper
		_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_panel.position = Vector2(-394, 30)
		_panel.custom_minimum_size = Vector2(364, 0)
		add_child(_panel)
		_folded = FoldedNote.new()
		_folded.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_folded.position = Vector2(-FoldedNote.SIZE.x - 22, 22)
		_folded.visible = false
		add_child(_folded)
		return
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.06, 0.62)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	style.set_border_width_all(1)
	style.border_color = Color(0.72, 0.62, 0.42, 0.48)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.position = Vector2(-384, 20)
	_panel.custom_minimum_size = Vector2(364, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	_header = _make_label(14, HORIZONTAL_ALIGNMENT_LEFT)
	_header.text = "NHIỆM VỤ"
	_header.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	box.add_child(_header)
	_current = _make_label(23, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(_current)
	_hint = _make_label(15, HORIZONTAL_ALIGNMENT_LEFT)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_color_override("font_color", Color(0.82, 0.85, 0.9))
	box.add_child(_hint)
	box.add_child(HSeparator.new())
	_list = RichTextLabel.new()
	_list.bbcode_enabled = true
	_list.fit_content = true
	_list.scroll_active = false
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_font_size_override("normal_font_size", 15)
	_list.add_theme_constant_override("outline_size", 5)
	_list.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_list)


func _update_prompt(delta: float) -> void:
	var text := get_prompt_text()
	var player := get_tree().get_first_node_in_group("player")
	var interactor := player.get_node_or_null("Interactor") as PlayerInteractor if player else null
	_hold_bar.visible = interactor != null and interactor.hold_target != null
	if _hold_bar.visible:
		_hold_bar.value = interactor.get_hold_progress() * 100.0
	if text != "":
		var parts := split_prompt(text)
		_set_text(_prompt_key, parts[0])
		_prompt_key.get_parent().visible = parts[0] != ""
		if _prompt_source != parts[1]:
			_prompt_source = parts[1]
			_set_text(_prompt, GameplayText.render(_prompt_source))
		var colour := COLOUR_WARNING if text.contains("locked") or text.contains("not yet") or text.contains("hands full") else Color.WHITE
		if colour != _prompt_colour:
			# Every override call sends a theme change through the control: only on change.
			_prompt_colour = colour
			_prompt.add_theme_color_override("font_color", colour)
	_prompt_alpha = move_toward(_prompt_alpha, 1.0 if text != "" else 0.0, delta * 8.0)
	_prompt_box.modulate.a = _prompt_alpha


func _build_prompt() -> void:
	# A centred row under the crosshair: [ E ] Take the access card
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_CENTER)
	centre.position = Vector2(-300, 34)
	centre.size = Vector2(600, 40)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_prompt_box = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.06, 0.6)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	_prompt_box.add_theme_stylebox_override("panel", style)
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_box.modulate.a = 0.0
	centre.add_child(_prompt_box)
	var prompt_column := VBoxContainer.new()
	_prompt_box.add_child(prompt_column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	prompt_column.add_child(row)
	_hold_bar = ProgressBar.new()
	_hold_bar.custom_minimum_size = Vector2(220, 7)
	_hold_bar.show_percentage = false
	_hold_bar.visible = false
	_hold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_column.add_child(_hold_bar)
	var cap := PanelContainer.new()
	var cap_style := StyleBoxFlat.new()
	cap_style.bg_color = Color(0.92, 0.92, 0.88)
	cap_style.border_color = Color(0.55, 0.55, 0.5)
	cap_style.border_width_bottom = 3
	cap_style.set_corner_radius_all(4)
	cap_style.content_margin_left = 8
	cap_style.content_margin_right = 8
	cap.add_theme_stylebox_override("panel", cap_style)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cap)
	_prompt_key = Label.new()
	_prompt_key.add_theme_font_size_override("font_size", 18)
	_prompt_key.add_theme_color_override("font_color", Color(0.08, 0.08, 0.1))
	_prompt_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(_prompt_key)
	_prompt = _make_label(18, HORIZONTAL_ALIGNMENT_LEFT)
	row.add_child(_prompt)


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
