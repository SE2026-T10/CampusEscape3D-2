class_name MainMenu
extends Control

## The title screen: choose a map (LevelCatalog), Quit, and the controls. The
## game's main scene. The mouse cursor is visible here; the level captures it
## when play starts.
##
## Keep the catalog stable for save data and test fixtures. The menu groups its entries by use.

## The tutorial: what start_game() loads (kept for existing callers and tests).
const LEVEL_SCENE := "res://maps/tutorial/scenes/library_graybox.tscn"

var guide_button: Button
var guide_back_button: Button
## The Expanded Library's button.
var expanded_button: Button
var quit_button: Button
## Expansion Phase 7: the settings screen (SettingsPanel) and its button.
var settings_button: Button
var settings_panel: SettingsPanel
## Map id → its button, for every map in the catalog.
var level_buttons := {}
## How the level is loaded and how the game quits. Tests replace these.
var change_scene: Callable
var quit_game: Callable
## Scene changes requested so far (at most one).
var scene_requests: Array[String] = []


func _init() -> void:
	change_scene = func(path: String):
		var transition = get_node("/root/SceneTransition")
		if not transition.request(path, transition.Mode.START_MISSION):
			scene_requests.clear()
	quit_game = func(): get_tree().quit()


var play_button: Button
var launch_button: Button
var _home: ScrollContainer
var _missions: ScrollContainer
var _guide_page: ScrollContainer
var _preview_image: TextureRect
var _preview_box: VBoxContainer
var _preview_heading: HBoxContainer
var _preview_title: Label
var _preview_description: Label
var _background_index := 0
var _selected := LevelCatalog.EXPANDED
var _mission_group := ButtonGroup.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameSettings.apply(get_tree())
	theme = preload("res://shared/resources/ui/campus_theme.tres")
	var background := ColorRect.new()
	background.color = Color("#0D1420")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var cover := TextureRect.new()
	var ids := LevelCatalog.ids().slice(1)
	var previous: StringName = get_node("/root/SceneTransition").last_mission
	_background_index = maxi(0, ids.find(previous))
	cover.texture = _preview(ids[_background_index])
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.modulate.a = 0.4
	background.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var rotation := Timer.new()
	rotation.wait_time = 9.0
	add_child(rotation)
	rotation.timeout.connect(func(): _rotate_background(background, cover, ids))
	rotation.start()
	_home = _page("Home")
	var home := _page_content(_home)
	home.add_child(MenuStyle.title("CAMPUS ESCAPE 3D", 42, MenuStyle.ACCENT))
	play_button = _button(home, tr("Chơi ngay"), open_missions)
	guide_button = _button(home, tr("Hướng dẫn"), open_guide)
	settings_button = _button(home, tr("Settings"), open_settings)
	quit_button = _button(home, tr("Quit"), quit)
	quit_button.visible = not OS.has_feature("web")
	var version := MenuStyle.label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 14)
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(version)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_home.visibility_changed.connect(func(): version.visible = _home.visible)

	_missions = _page("MapScroll")
	var missions := _page_content(_missions)
	missions.add_child(MenuStyle.title(tr("Chọn nhiệm vụ"), 32))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	missions.add_child(columns)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	columns.add_child(list)
	var preview_box := VBoxContainer.new()
	_preview_box = preview_box
	preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(preview_box)
	_preview_image = TextureRect.new()
	_preview_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview_image.custom_minimum_size = Vector2(0, 0)
	var aspect := AspectRatioContainer.new()
	aspect.ratio = 16.0 / 9.0
	aspect.custom_minimum_size = Vector2(310, 175)
	preview_box.custom_minimum_size.x = clampf(get_viewport_rect().size.x - 420.0, 310.0, 480.0)
	preview_box.add_child(aspect)
	aspect.add_child(_preview_image)
	get_viewport().size_changed.connect(func():
		var width := clampf(get_viewport_rect().size.x - 420.0, 310.0, 480.0)
		preview_box.custom_minimum_size.x = width
		aspect.custom_minimum_size = Vector2(width, width * 9.0 / 16.0))
	aspect.custom_minimum_size = Vector2(preview_box.custom_minimum_size.x,
		preview_box.custom_minimum_size.x * 9.0 / 16.0)
	_preview_heading = HBoxContainer.new()
	_preview_heading.add_theme_constant_override("separation", 12)
	preview_box.add_child(_preview_heading)
	_preview_title = MenuStyle.title("", 22, MenuStyle.ACCENT)
	_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_preview_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_heading.add_child(_preview_title)
	_build_rating()
	_preview_image.resized.connect(_layout_rating)
	_preview_description = MenuStyle.title("", 16, Color("#c9d0db"))
	_preview_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_preview_description.add_theme_constant_override("outline_size", 0)
	_preview_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_description.custom_minimum_size.y = 52
	preview_box.add_child(_preview_description)
	launch_button = _button(preview_box, tr("Bắt đầu"), func(): start_level(_selected))
	for entry in LevelCatalog.LEVELS:
		var id: StringName = entry.id
		if id == LevelCatalog.TUTORIAL:
			continue
		var button := _button(list, tr(entry.get("short_title", entry.title)), func(): _select_mission(id))
		button.toggle_mode = true
		button.button_group = _mission_group
		button.focus_entered.connect(func(): _select_mission(id))
		level_buttons[id] = button
	expanded_button = level_buttons[LevelCatalog.EXPANDED]
	_button(list, tr("Back"), _show_home)

	_guide_page = _page("Guide")
	var guide := _page_content(_guide_page)
	guide.add_child(MenuStyle.title(tr("HƯỚNG DẪN"), 32, MenuStyle.ACCENT))
	load("res://shared/scripts/ui/guide_panel.gd").add_tabs(guide, GameMenus.base_controls_text(), true, true)
	var hint := PanelContainer.new()
	var hint_style := StyleBoxFlat.new()
	hint_style.bg_color = Color("#524524")
	hint_style.set_content_margin_all(8)
	hint_style.set_corner_radius_all(5)
	hint.add_theme_stylebox_override("panel", hint_style)
	guide.add_child(hint)
	var message := MenuStyle.label(tr("Khi chơi, giữ Tab để xem thêm phím của từng nhiệm vụ."), 15)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_child(message)
	guide_back_button = _button(guide, tr("Back"), _close_guide)

	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	settings_panel.closed.connect(func():
		_home.show()
		settings_button.grab_focus())
	_show_home()


func _rotate_background(background: ColorRect, cover: TextureRect, ids: Array) -> void:
	if not _home.visible or not scene_requests.is_empty():
		return
	_background_index = (_background_index + 1) % ids.size()
	var next := _preview(ids[_background_index])
	if next == null:
		return
	var incoming := TextureRect.new()
	incoming.texture = next
	incoming.expand_mode = cover.expand_mode
	incoming.stretch_mode = cover.stretch_mode
	incoming.mouse_filter = Control.MOUSE_FILTER_IGNORE
	incoming.modulate.a = 0.0
	background.add_child(incoming)
	incoming.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := create_tween().set_parallel()
	fade.tween_property(incoming, "modulate:a", 0.4, 1.0)
	fade.tween_property(cover, "modulate:a", 0.0, 1.0)
	await fade.finished
	cover.texture = next
	cover.modulate.a = 0.4
	incoming.queue_free()
	cover.scale = Vector2.ONE
	if GameSettings.graphics_quality != "low":
		cover.pivot_offset = cover.size / 2.0
		create_tween().tween_property(cover, "scale", Vector2(1.03, 1.03), 8.0)


func _page(page_name: String) -> ScrollContainer:
	var page := ScrollContainer.new()
	page.name = page_name
	page.follow_focus = true
	page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return page


func _page_content(page: ScrollContainer) -> VBoxContainer:
	var box := MenuStyle.centred_panel(page)
	var center := box.get_parent().get_parent() as CenterContainer
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return box


func _button(box: VBoxContainer, caption: String, action: Callable) -> Button:
	var button := MenuStyle.button(caption)
	button.pressed.connect(action)
	box.add_child(button)
	return button


func _show_home() -> void:
	_home.show()
	_missions.hide()
	if _guide_page:
		_guide_page.hide()
	play_button.grab_focus()


func open_missions() -> void:
	var previous: StringName = get_node("/root/SceneTransition").last_mission
	if level_buttons.has(previous):
		_selected = previous
	_home.hide()
	_missions.show()
	_select_mission(_selected)
	(level_buttons[_selected] as Button).grab_focus()


func open_guide() -> void:
	_home.hide()
	_guide_page.show()
	_guide_page.modulate.a = 0.0
	create_tween().tween_property(_guide_page, "modulate:a", 1.0, 0.2)
	guide_back_button.grab_focus()


func _close_guide() -> void:
	_show_home()
	guide_button.grab_focus()


var _rating: HBoxContainer
var _rating_text: Label
var _segments: Array[StyleBoxFlat] = []


func _build_rating() -> void:
	_rating = HBoxContainer.new()
	_rating.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rating.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rating.add_theme_constant_override("separation", 8)
	_preview_heading.add_child(_rating)
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 3)
	bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rating.add_child(bars)
	for height in [5, 8, 11, 14, 17]:
		var bar := Panel.new()
		bar.custom_minimum_size = Vector2(5, height)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		var style := StyleBoxFlat.new()
		style.corner_radius_top_left = 2
		style.corner_radius_top_right = 2
		bar.add_theme_stylebox_override("panel", style)
		bars.add_child(bar)
		_segments.append(style)
	_rating_text = MenuStyle.title("", 15, Color("#f4efe3"))
	_rating_text.add_theme_constant_override("outline_size", 0)
	_rating_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rating.add_child(_rating_text)

func _show_rating(value: int) -> void:
	var labels := [tr("Chưa đánh giá"), tr("Rất dễ"), tr("Dễ"), tr("Trung bình"), tr("Khó"), tr("Rất khó")]
	var colors := ["#485464", "#40d783", "#59cbb2", "#ebc15a", "#ffa34d", "#ff6363"]
	var level := value if value >= 1 and value <= 5 else 0
	for i in 5:
		_segments[i].bg_color = Color(colors[level] if i < level else colors[0])
	_rating_text.text = labels[level]
	_layout_rating()


func _layout_rating() -> void:
	var font := _preview_title.get_theme_font("font")
	var title_width := font.get_string_size(_preview_title.text, HORIZONTAL_ALIGNMENT_LEFT,
		-1, _preview_title.get_theme_font_size("font_size")).x
	var fits := title_width + _rating.get_combined_minimum_size().x + 12 <= _preview_image.size.x
	var parent: Container = _preview_heading if fits else _preview_box
	if _rating.get_parent() != parent:
		_rating.reparent(parent, false)
		if not fits:
			_preview_box.move_child(_rating, _preview_heading.get_index() + 1)

func _select_mission(id: StringName) -> void:
	_selected = id
	for key in level_buttons:
		(level_buttons[key] as Button).set_pressed_no_signal(key == id)
	var entry := LevelCatalog.get_level(id)
	_preview_image.texture = _preview(id)
	_preview_title.text = tr(entry.subtitle)
	_show_rating(entry.get("difficulty", 0))
	_preview_description.text = tr(entry.description)


func _preview(id: StringName) -> Texture2D:
	var path := "res://shared/assets/textures/mission_previews/%s.webp" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _input(event: InputEvent) -> void:
	if not scene_requests.is_empty():
		return
	if _missions and _missions.visible and event.is_action_pressed("ui_accept") and not event.is_echo():
		if level_buttons.values().has(get_viewport().gui_get_focus_owner()):
			start_level(_selected)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_missions.visible or _guide_page.visible):
		if _guide_page.visible:
			_close_guide()
		else:
			_show_home()
		get_viewport().set_input_as_handled()


func open_settings() -> void:
	_home.hide()
	settings_panel.open()

## Loads the tutorial. Returns false if a map was already requested.
func start_game() -> bool:
	return start_level(LevelCatalog.TUTORIAL)


## Loads the map `id` from the catalog. Returns false if it is unknown or a map
## was already requested (a second press while the scene changes is ignored).
func start_level(id: StringName) -> bool:
	return _start_scene(LevelCatalog.scene_of(id))


## Test mode is encoded by its scene, so Restart never loses the selection.
func start_test_level(id: StringName) -> bool:
	return OS.is_debug_build() and _start_scene(LevelCatalog.test_scene_of(id))


func _start_scene(path: String) -> bool:
	if path == "" or not scene_requests.is_empty():
		return false
	scene_requests.append(path)
	change_scene.call(path)
	return true


func quit() -> void:
	quit_game.call()
