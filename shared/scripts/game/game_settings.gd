class_name GameSettings
extends RefCounted

## Shared player preferences persisted in user://settings.cfg.
## The menu and GameFlow apply the current preferences when they enter the tree.
## Tests can redirect the file through path.

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "settings"
const HUD_SCALES := [0.9, 1.0, 1.1, 1.25]
const DEFAULTS := {"hud_scale": 1.0, "master_volume": 1.0, "captions": true}
const _SHADOW_RESTORE := &"_gameplay_shadow_distance"
const _WEB_SUN_RANGE := {"high": 45.0, "medium": 32.0, "low": 24.0}
const _WEB_SPOT_RANGE := {"high": 23.0, "medium": 16.0, "low": 10.0}

## The file in use (tests point it elsewhere).
static var path := DEFAULT_PATH
static var hud_scale := 1.0
static var master_volume := 1.0
static var captions := true
static var mouse_sensitivity_multiplier := 1.0
static var fullscreen := false
static var graphics_quality := "high"
static var fps_limit := 0
static var music_volume := 1.0
static var effects_volume := 1.0
static var _display_initialized := false
static var _loaded := false


## Reads the file once (again with `force`). Unknown or out-of-range values fall back to the defaults.
static func load_settings(force := false) -> void:
	if _loaded and not force:
		return
	_loaded = true
	hud_scale = DEFAULTS.hud_scale
	master_volume = DEFAULTS.master_volume
	captions = DEFAULTS.captions
	mouse_sensitivity_multiplier = 1.0
	fullscreen = false
	graphics_quality = "high"
	fps_limit = 0
	music_volume = 1.0
	effects_volume = 1.0
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	var scale = file.get_value(SECTION, "hud_scale", DEFAULTS.hud_scale)
	if (scale is float or scale is int) and HUD_SCALES.has(snappedf(float(scale), 0.01)):
		hud_scale = snappedf(float(scale), 0.01)
	var volume = file.get_value(SECTION, "master_volume", DEFAULTS.master_volume)
	if volume is float or volume is int:
		master_volume = clampf(float(volume), 0.0, 1.0)
	var on = file.get_value(SECTION, "captions", DEFAULTS.captions)
	if on is bool:
		captions = on

	var mouse_sensitivity_multiplier_value: Variant = file.get_value(SECTION, "mouse_sensitivity_multiplier", 1.0)
	if mouse_sensitivity_multiplier_value is float or mouse_sensitivity_multiplier_value is int:
		mouse_sensitivity_multiplier = clampf(float(mouse_sensitivity_multiplier_value), 0.25, 2.0)
	var fullscreen_value: Variant = file.get_value(SECTION, "fullscreen", false)
	if fullscreen_value is bool:
		fullscreen = fullscreen_value
	var graphics_quality_value: Variant = file.get_value(SECTION, "graphics_quality", "high")
	if graphics_quality_value in ["low", "medium", "high"]:
		graphics_quality = graphics_quality_value
	var fps_limit_value: Variant = file.get_value(SECTION, "fps_limit", 0)
	if fps_limit_value is int and fps_limit_value in [0, 30, 60, 120]:
		fps_limit = fps_limit_value
	var music_volume_value: Variant = file.get_value(SECTION, "music_volume", 1.0)
	if music_volume_value is float or music_volume_value is int:
		music_volume = clampf(float(music_volume_value), 0.0, 1.0)
	var effects_volume_value: Variant = file.get_value(SECTION, "effects_volume", 1.0)
	if effects_volume_value is float or effects_volume_value is int:
		effects_volume = clampf(float(effects_volume_value), 0.0, 1.0)


## Writes the current values. Returns false if the file could not be written.
static func save() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, "hud_scale", hud_scale)
	file.set_value(SECTION, "master_volume", master_volume)
	file.set_value(SECTION, "captions", captions)
	file.set_value(SECTION, "mouse_sensitivity_multiplier", mouse_sensitivity_multiplier)
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "graphics_quality", graphics_quality)
	file.set_value(SECTION, "fps_limit", fps_limit)
	file.set_value(SECTION, "music_volume", music_volume)
	file.set_value(SECTION, "effects_volume", effects_volume)
	var pending := path + ".tmp"
	if file.save(pending) != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(pending), ProjectSettings.globalize_path(path)) == OK


## Loads (once) and applies the settings to the running game.
static func apply(tree: SceneTree) -> void:
	load_settings()
	# The Web template has no OS font to supply directional arrows, the
	# keypad symbols and the checkboxes used by several missions.
	const SYMBOLS := preload("res://shared/assets/fonts/CampusUISymbols.ttf")
	var font := ThemeDB.fallback_font
	if not font.fallbacks.has(SYMBOLS):
		font.fallbacks = font.fallbacks + [SYMBOLS]
	if tree and tree.root:
		tree.root.content_scale_factor = hud_scale
		tree.root.scaling_3d_scale = {"low": 0.70, "medium": 0.85, "high": 1.0}[graphics_quality]
		if OS.has_feature("web"):
			var flow := tree.get_first_node_in_group(&"game_flow")
			if flow:
				_apply_web_shadows(flow.get_parent(), graphics_quality)
	Engine.max_fps = fps_limit
	if not _display_initialized:
		_display_initialized = true
		if fullscreen and OS.has_feature("windows") and DisplayServer.get_name() != "headless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_apply_bus(&"Music", music_volume, -3.0)
	_apply_bus(&"SFX", effects_volume, 0.0)
	_apply_bus(&"Ambience", effects_volume, -2.0)
	_apply_bus(&"UI", effects_volume, -2.0)
	var master := AudioServer.get_bus_index(&"Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, master_volume <= 0.001)
		AudioServer.set_bus_volume_db(master, linear_to_db(maxf(master_volume, 0.001)))


## A cutscene may temporarily cap the sun while pause settings are still editable.
static func limit_shot_shadows(sun: DirectionalLight3D, distance: float) -> void:
	if not sun.has_meta(_SHADOW_RESTORE):
		sun.set_meta(_SHADOW_RESTORE, sun.directional_shadow_max_distance)
	sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, distance)


static func restore_shot_shadows(sun: DirectionalLight3D) -> void:
	if sun.has_meta(_SHADOW_RESTORE):
		sun.directional_shadow_max_distance = sun.get_meta(_SHADOW_RESTORE)
		sun.remove_meta(_SHADOW_RESTORE)


## Limit shadow passes on WebGL. Keep the authored lights, shadow casters and
## light energy intact. Only touch the active level, never the menu viewport.
static func _apply_web_shadows(level: Node, quality: String) -> void:
	const SUN_PATHS := {
		LevelCatalog.INTELLIGENCE: ^"K17Environment/Moon",
		LevelCatalog.MUSEUM: ^"DirectionalLight3D",
		LevelCatalog.MUSEUM_HEIST: ^"KeyLight",
		LevelCatalog.GROCERY: ^"Sun",
	}
	var mission := LevelCatalog.id_of_scene(level.scene_file_path)
	if not SUN_PATHS.has(mission):
		return
	var sun := level.get_node_or_null(SUN_PATHS[mission]) as DirectionalLight3D
	if not sun or not sun.shadow_enabled:
		return
	# One directional pass, with a bounded frustum to preserve nearby detail.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	if sun.has_meta(_SHADOW_RESTORE):
		# The workshop shot is capped at the shortest available gameplay range.
		sun.set_meta(_SHADOW_RESTORE, _WEB_SUN_RANGE[quality])
	else:
		sun.directional_shadow_max_distance = _WEB_SUN_RANGE[quality]
	if mission != LevelCatalog.INTELLIGENCE and mission != LevelCatalog.MUSEUM_HEIST:
		return
	var lamps := level.get_node_or_null("K17Environment" if mission == LevelCatalog.INTELLIGENCE else "MuseumLighting")
	if lamps:
		for lamp in lamps.get_children():
			if lamp is SpotLight3D and lamp.shadow_enabled:
				# Fade only distant spot shadows. K17 already fades its yard lights.
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 150.0
				lamp.distance_fade_length = 6.0
				lamp.distance_fade_shadow = _WEB_SPOT_RANGE[quality]


static func _apply_bus(bus_name: StringName, gain: float, base_db: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_mute(index, gain <= 0.0)
		AudioServer.set_bus_volume_db(index, base_db + linear_to_db(maxf(gain, 0.001)))


static func set_hud_scale(tree: SceneTree, value: float) -> void:
	load_settings()
	var snapped := snappedf(value, 0.01)
	hud_scale = snapped if HUD_SCALES.has(snapped) else DEFAULTS.hud_scale
	apply(tree)
	save()


static func set_master_volume(tree: SceneTree, value: float) -> void:
	load_settings()
	master_volume = clampf(value, 0.0, 1.0)
	apply(tree)
	save()


static func set_captions(tree: SceneTree, on: bool) -> void:
	load_settings()
	captions = on
	apply(tree)
	save()


## Back to the defaults (tests), without touching the file.
static func reset_to_defaults() -> void:
	hud_scale = DEFAULTS.hud_scale
	master_volume = DEFAULTS.master_volume
	captions = DEFAULTS.captions
	_loaded = true
	mouse_sensitivity_multiplier = 1.0
	fullscreen = false
	graphics_quality = "high"
	fps_limit = 0
	music_volume = 1.0
	effects_volume = 1.0
