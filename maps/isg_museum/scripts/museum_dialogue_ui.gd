extends PanelContainer

## Lower third shared by the two museum conversations. The caller owns progression.
signal chosen(index: int)

@onready var speaker: Label = $Column/Header/Speaker
@onready var progress: Label = $Column/Header/Progress
@onready var line: Label = $Column/Line
@onready var answers: GridContainer = $Column/Answers
@onready var hint: Label = $Column/Hint

var _npc: Node3D
var _tag: Label3D
var _tag_visible := false
var _name := ""
var _speech_left := 0.0
var _captions: Control
var _caption_bottom: float


func _ready() -> void:
	for i in 4:
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 36
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 17)
		button.add_theme_color_override("font_color", Color("#fff0d2"))
		for state in ["normal", "hover", "pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#42362b") if state == "normal" else Color("#825534")
			style.set_corner_radius_all(4)
			button.add_theme_stylebox_override(state, style)
		button.pressed.connect(chosen.emit.bind(i))
		answers.add_child(button)
	get_viewport().size_changed.connect(_fit)
	$Column.minimum_size_changed.connect(_fit)


func begin(npc: Node3D, tag: Label3D, npc_name: String) -> void:
	_npc = npc
	_name = npc_name
	_tag = tag
	_tag_visible = tag.visible
	tag.hide()
	if not is_instance_valid(_captions):
		_captions = get_tree().get_first_node_in_group("sound_captions") as Control
		if _captions:
			_caption_bottom = _captions.offset_bottom
	show()


func say(text: String, player_line := false, controls := "[E] Tiếp tục     [Esc] Rời đi") -> void:
	speaker.text = tr("BẠN" if player_line else _name)
	progress.text = ""
	line.text = tr(text)
	hint.text = tr(controls)
	answers.hide()
	_npc.set_conversation_active(not player_line)
	_speech_left = 0.0 if player_line else clampf(text.length() * 0.055, 1.6, 6.0)
	_fit()


func ask(text: String, choices: Array, number: int, errors: int, feedback: String) -> void:
	say(text, false, tr(feedback) + tr("    [1–4] Chọn     [Esc] Rời quầy"))
	progress.text = tr("Câu %d/4     ·     Sai %d/3") % [number, errors]
	for i in choices.size():
		answers.get_child(i).text = "[%d]   %s" % [i + 1, tr(choices[i])]
	answers.show()
	_fit()


func finish() -> void:
	if is_instance_valid(_npc):
		_npc.set_conversation_active(false)
	if is_instance_valid(_tag):
		_tag.visible = _tag_visible
	_npc = null
	_tag = null
	_speech_left = 0.0
	hide()
	_restore_captions()


func _exit_tree() -> void:
	_restore_captions()


func _restore_captions() -> void:
	if is_instance_valid(_captions):
		_captions.position.y += _caption_bottom - _captions.offset_bottom
	_captions = null


func _fit() -> void:
	if not visible:
		return
	var view := get_viewport_rect().size
	var left := 24.0
	if is_instance_valid(_captions):
		var status := _captions.get_parent().get_node_or_null("PlayerStatus") as Control
		if status:
			left = status.get_global_rect().end.x + 12.0
	size = Vector2(minf(900, view.x - left - 24), get_combined_minimum_size().y)
	position = Vector2(maxf(left, (view.x - size.x) * 0.5), view.y - size.y - 52).round()
	if is_instance_valid(_captions):
		# Reserve space above the dialogue only when the two columns overlap.
		var bottom := view.y + _caption_bottom
		if _captions.get_global_rect().end.x > position.x:
			bottom = minf(bottom, position.y - 10.0)
		_captions.position.y = maxf(0, bottom - _captions.size.y)


func _process(delta: float) -> void:
	if _speech_left > 0:
		_speech_left -= delta
		if _speech_left <= 0 and is_instance_valid(_npc):
			_npc.set_conversation_active(false)
