class_name StealthHud
extends CanvasLayer

## Common stealth feedback. Map-specific objectives and inventories live in ObjectiveHud.
const PANEL := Color(0.063, 0.094, 0.125, 0.86)
const TEXT := Color("#f5f5f5")
const BLUE := Color("#70d6ff")
const AMBER := Color("#ffd166")
const RED := Color("#ff5146")
const LOW := Color("#ffab5c")
const BANNERS := {
	StealthDirector.Status.HIDDEN: ["HIDDEN", BLUE],
	StealthDirector.Status.INVESTIGATING: ["SUSPICIOUS — guard is investigating", AMBER],
	StealthDirector.Status.SPOTTED: ["DETECTED — being seen", Color("#ffe8a2")],
	StealthDirector.Status.CHASE: ["DETECTED — break line of sight!", RED],
}
const NOISE := {
	"SILENT": [0, "Silent", Color("#c6d0dd")],
	"QUIET": [1, "Quiet", Color("#8de2a5")],
	"NORMAL": [2, "Audible", AMBER],
	"LOUD": [3, "Loud!", LOW],
}

var _alert: Panel
var _banner: Label
var _meter: ProgressBar
var _card: Panel
var _stance: Label
var _noise: Label
var _bars: Control
var _noise_level := ""
var _stamina_text: Label
var _stamina_bar: ProgressBar
var _crosshair: Control
var _caught: ColorRect
var _caught_label: Label
var _caught_bar: ProgressBar
var captions: SoundCaptions


func _ready() -> void:
	layer = 5
	_crosshair = Control.new()
	add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(func():
		_crosshair.draw_circle(Vector2.ZERO, 3.0, Color(0, 0, 0, 0.55))
		_crosshair.draw_circle(Vector2.ZERO, 2.0, TEXT))
	_build_alert()
	_build_card()
	captions = SoundCaptions.new()
	captions.name = "SoundCaptions"
	add_child(captions)
	_build_recovery()


func _build_alert() -> void:
	_alert = Panel.new()
	_alert.name = "Alert"
	_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _flat(PANEL)
	style.set_corner_radius_all(9)
	_alert.add_theme_stylebox_override("panel", style)
	add_child(_alert)
	_banner = _label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.position = Vector2(10, 8)
	_alert.add_child(_banner)
	_banner.resized.connect(_layout_alert_meter, CONNECT_DEFERRED)
	_meter = _bar(10)
	_alert.add_child(_meter)
	_alert.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_alert.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_alert.grow_vertical = Control.GROW_DIRECTION_END
	get_viewport().size_changed.connect(_layout_alert)
	_layout_alert()
	_alert.hide()


func _layout_alert() -> void:
	# Reserve both upper corners for the map panels. Measure text at its actual
	# width, even on first reveal, before positioning the single shared meter.
	var view := get_viewport().get_visible_rect().size
	var width := clampf(view.x - 800.0, 210.0, 348.0)
	_banner.size = Vector2(width - 20, 0)
	_layout_alert_meter()


func _layout_alert_meter() -> void:
	var view := get_viewport().get_visible_rect().size
	var width := _banner.size.x + 20
	var bottom := _banner.position.y + maxf(_banner.size.y, _banner.get_combined_minimum_size().y)
	var track := minf(280.0, width - 24.0)
	_meter.position = Vector2((width - track) * 0.5, bottom + 6)
	_meter.size = Vector2(track, 10)
	_alert.size = Vector2(width, bottom + (26 if _meter.visible else 8))
	_alert.position = Vector2(roundf((view.x - width) * 0.5), 20)


func _build_card() -> void:
	_card = Panel.new()
	_card.name = "PlayerStatus"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _flat(PANEL)
	style.set_corner_radius_all(9)
	style.border_color = Color(1, 1, 1, 0.14)
	style.set_border_width_all(1)
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_card.offset_left = 18
	_card.offset_right = 222
	_card.offset_bottom = -18
	_stance = _label(16)
	_stance.position = Vector2(31, 8)
	_card.draw.connect(_draw_posture)
	_card.add_child(_stance)
	_noise = _label(15, HORIZONTAL_ALIGNMENT_RIGHT)
	_noise.position = Vector2(65, 9)
	_noise.size.x = 100
	_card.add_child(_noise)
	_bars = Control.new()
	_bars.position = Vector2(171, 11)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_noise)
	_card.add_child(_bars)
	_stamina_text = _label(15)
	_stamina_text.position = Vector2(12, 32)
	_card.add_child(_stamina_text)
	_stamina_bar = _bar(8)
	_stamina_bar.position = Vector2(12, 56)
	_stamina_bar.size = Vector2(180, 8)
	_card.add_child(_stamina_bar)
	_card.offset_top = -94


func _build_recovery() -> void:
	_caught = ColorRect.new()
	_caught.color = Color(0.02, 0.04, 0.07, 0.65)
	_caught.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caught.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caught.hide()
	add_child(_caught)
	var card := MenuStyle.centred_panel(_caught)
	card.custom_minimum_size.x = 360
	_caught_label = MissionResultPanel.text("", 22)
	card.add_child(_caught_label)
	_caught_bar = ProgressBar.new()
	_caught_bar.show_percentage = false
	_caught_bar.custom_minimum_size.y = 8
	_caught_bar.max_value = 1.0
	_caught_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caught_bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))
	_caught_bar.add_theme_stylebox_override("fill", _flat(MenuStyle.ACCENT))
	card.add_child(_caught_bar)


func _process(delta: float) -> void:
	var director := StealthDirector.find(self)
	var status := director.status if director else StealthDirector.Status.NONE
	var was_caught := _caught.visible
	_caught.visible = status == StealthDirector.Status.CAUGHT
	if _caught.visible:
		if not was_caught:
			_caught.modulate.a = 0.0
		_caught.modulate.a = minf(_caught.modulate.a + delta * 4.0, 1.0)
		_caught_label.text = get_caught_text()
		_caught_bar.value = director.recovery_fraction()
	var playing := status < StealthDirector.Status.CAUGHT
	_card.visible = playing
	_crosshair.visible = playing
	if not playing:
		_alert.hide()
		_stamina_bar.hide()
		return
	_update_alert(director, status)
	_update_card()


func _update_alert(director: StealthDirector, status: StealthDirector.Status) -> void:
	var level := get_detection_level()
	var banner: Array = BANNERS.get(status, ["", AMBER])
	var alarm := SecurityAlarm.find(self)
	if alarm and alarm.is_active() and status < StealthDirector.Status.SPOTTED:
		banner = ["ALARM — guards are on their way", RED]
	var message := _alert_text(director, banner[0])
	# After sight is broken, the remaining meter decays with the actual guard.
	if message.is_empty() and level > 0:
		message = tr("hud.attention")
	_alert.visible = not message.is_empty()
	if not _alert.visible:
		return
	if _banner.text != message or _meter.visible != (level > 0):
		_banner.text = message
		_meter.visible = level > 0
		_layout_alert()
	var colour: Color = banner[1]
	if _banner.get_theme_color("font_color") != colour:
		_banner.add_theme_color_override("font_color", colour)
	_meter.value = level
	_tint(_meter, colour)


func _alert_text(_director: StealthDirector, key: String) -> String:
	return tr(key) if not key.is_empty() else ""


func _update_card() -> void:
	var player := get_tree().get_first_node_in_group("player")
	var posture := get_stance_text()
	if _stance.text != posture:
		_stance.text = posture
		_card.queue_redraw()
	var level: String = player.get_noise_level() if player and player.has_method("get_noise_level") else "SILENT"
	if level != _noise_level:
		_noise_level = level
		var info: Array = NOISE[level]
		_noise.text = tr(info[1]) if info[0] == 0 else tr("hud.noise") % tr(info[1])
		_noise.add_theme_color_override("font_color", info[2])
		_bars.queue_redraw()
	var stamina := get_stamina()
	_card.offset_top = -94 if stamina else -56
	_stamina_text.visible = stamina != null
	_stamina_bar.visible = stamina != null
	if stamina:
		var colour := BLUE if stamina.can_start_sprint() else LOW
		_stamina_bar.value = stamina.get_ratio()
		_tint(_stamina_bar, colour)
		_stamina_text.text = tr("hud.exhausted") if stamina.is_exhausted() else tr("hud.stamina")
		if _stamina_text.get_theme_color("font_color") != colour:
			_stamina_text.add_theme_color_override("font_color", colour)


func _draw_posture() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return
	var low: bool = player.is_crouching
	_card.draw_circle(Vector2(21, 14) if low else Vector2(18, 11), 2.6, TEXT)
	var body := PackedVector2Array([Vector2(18, 15), Vector2(18, 22), Vector2(22, 29)])
	if low:
		body = PackedVector2Array([Vector2(18, 18), Vector2(13, 23), Vector2(22, 23), Vector2(19, 29)])
	else:
		_card.draw_line(Vector2(18, 22), Vector2(14, 29), TEXT, 2.2, true)
	_card.draw_polyline(body, TEXT, 2.2, true)
	_card.draw_line(Vector2(18, 18), Vector2(24, 20), TEXT, 2.2, true)


func _draw_noise() -> void:
	var info: Array = NOISE.get(_noise_level, NOISE.SILENT)
	for i in 3:
		var height := 6 + i * 4
		_bars.draw_rect(Rect2(8 * i, 15 - height, 5, height), info[2] if i < info[0] else Color("#516272"))


## How close the most aware guard is to catching on (0–1): its detection meter
## divided by 100, or 1 while any guard is chasing. 0 when no guard notices you.
func get_detection_level() -> float:
	var level := 0.0
	for guard in get_tree().get_nodes_in_group("guards"):
		if guard.machine == null or guard.vision == null or not guard.vision.can_process() or not guard.vision.is_physics_processing():
			continue
		if guard.machine.current == GuardStateMachine.CHASE:
			return 1.0
		level = maxf(level, clampf(guard.vision.detection / GuardVision.DETECTION_MAX, 0.0, 1.0))
	return level


## Caught overlay text, naming where the player will respawn.
func get_caught_text() -> String:
	var checkpoints := CheckpointManager.find(self)
	var where := tr(checkpoints.get_respawn_name()) if checkpoints else tr("the entrance")
	var flow := GameFlow.find(self)
	if flow and flow.caught_reset_state == GameStateMachine.State.PREPARATION:
		where = tr("khu vực chuẩn bị")
	return tr("CAUGHT\nBack to %s…") % where


func get_stance_text() -> String:
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return ""
	if player.get("is_hiding") == true:
		return tr("hud.hiding")
	return tr("hud.crouching") if player.is_crouching else tr("hud.standing")


## The player's stamina if this level uses it, else null.
func get_stamina() -> PlayerStamina:
	var player := get_tree().get_first_node_in_group("player")
	var stamina := player.get_node_or_null("Stamina") as PlayerStamina if player else null
	return stamina if stamina and stamina.enabled else null


static func _label(font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _bar(height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 1
	bar.step = 0.001
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("background", _flat(Color("#3a4858")))
	bar.add_theme_stylebox_override("fill", _flat(BLUE))
	return bar


static func _tint(bar: ProgressBar, colour: Color) -> void:
	var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill.bg_color != colour:
		fill.bg_color = colour


static func _flat(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(3)
	return box
