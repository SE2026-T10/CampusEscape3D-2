extends RefCounted

## Phase 13 performance checks. Called from tests/test_scene.gd.
##   - the measured rendering optimisation stays in place: the sun keeps its
##     shadows, with 2 cascades, and the directional shadow atlas is 2048
##   - the benchmark tool's scenarios and statistics are what the docs say

const LIBRARY_SCENE := "res://maps/tutorial/scenes/library_graybox.tscn"
const Benchmark := preload("res://tools/benchmark.gd")

var failures: Array[String] = []


func run(_host: Node) -> Array[String]:
	_check_shadow_settings()
	_check_web_shadows()
	_check_benchmark_tool()
	return failures


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append("[performance] " + message)


func _check_shadow_settings() -> void:
	var level := (load(LIBRARY_SCENE) as PackedScene).instantiate()
	var sun := level.get_node_or_null("KeyLight") as DirectionalLight3D
	_expect(sun != null and sun.shadow_enabled, "The sun (KeyLight) should keep its shadows.")
	if sun:
		_expect(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
			"The sun shadow should use 2 cascades (measured: 4 cascades cost about 22% of the frame on the test machine).")
	_expect(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")) == 2048,
		"The directional shadow atlas should be 2048 (measured in docs/phase-13-performance.md).")
	level.free()


func _check_web_shadows() -> void:
	for id in [LevelCatalog.INTELLIGENCE, LevelCatalog.MUSEUM, LevelCatalog.MUSEUM_HEIST,
			LevelCatalog.GROCERY, LevelCatalog.EXPANDED]:
		var level := (load(LevelCatalog.scene_of(id)) as PackedScene).instantiate()
		var lights := level.find_children("*", "DirectionalLight3D", true, false)
		_expect(not lights.is_empty(), "Missing sun for %s" % id)
		if lights.is_empty():
			level.free()
			continue
		var sun := lights[0] as DirectionalLight3D
		var mode := sun.directional_shadow_mode
		var distance := sun.directional_shadow_max_distance
		var energy := sun.light_energy
		var spot: SpotLight3D
		if id == LevelCatalog.INTELLIGENCE:
			spot = level.get_node("K17Environment/YardFlood4")
		elif id == LevelCatalog.MUSEUM_HEIST:
			spot = level.get_node("MuseumLighting/LobbySpot")
		var spot_energy := spot.light_energy if spot else 0.0
		for quality in ["high", "medium", "low", "high"]:
			GameSettings._apply_web_shadows(level, quality)
			if id == LevelCatalog.EXPANDED:
				_expect(sun.directional_shadow_mode == mode and sun.directional_shadow_max_distance == distance,
					"Expanded Library keeps its authored shadows.")
				continue
			_expect(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL,
				"%s should use one Web directional shadow pass." % id)
			_expect(sun.directional_shadow_max_distance == {"high": 45.0, "medium": 32.0, "low": 24.0}[quality]
				and sun.light_energy == energy, "Check Web shadow distance and energy for %s." % id)
			if spot:
				_expect(spot.distance_fade_enabled and spot.shadow_enabled and spot.light_energy == spot_energy
					and spot.distance_fade_shadow == {"high": 23.0, "medium": 16.0, "low": 10.0}[quality]
					and spot.distance_fade_begin > spot.spot_range, "Only distant spot shadows fade for %s." % id)
		if id == LevelCatalog.INTELLIGENCE:
			GameSettings.limit_shot_shadows(sun, 24.0)
			for quality in ["low", "high", "medium"]:
				GameSettings._apply_web_shadows(level, quality)
				_expect(sun.directional_shadow_max_distance == 24.0, "Keep K17's shot cap when paused.")
			GameSettings.restore_shot_shadows(sun)
			_expect(sun.directional_shadow_max_distance == 32.0, "Restore the latest gameplay quality.")
			GameSettings._apply_web_shadows(level, "high")
			_expect(sun.directional_shadow_max_distance == 45.0, "Release the shot override after the finale.")
		level.free()


func _check_benchmark_tool() -> void:
	_expect(Benchmark.LEVELS.tutorial.scenarios == {"normal": 3, "several": 8, "stress": 24}, "Benchmark scenarios (tutorial) should be 3, 8 and 24 guards.")
	_expect(Benchmark.LEVELS.expanded.scenarios == {"normal": 7, "several": 12, "stress": 24}, "Benchmark scenarios (Expanded Library) should be 7 (its own guards since expansion Phase 5), 12 and 24 guards.")
	for level_name in Benchmark.LEVELS:
		var level: Dictionary = Benchmark.LEVELS[level_name]
		_expect(ResourceLoader.exists(level.scene) and level.camera.size() >= 2 and not level.noise.is_empty(),
			"Benchmark level '%s' needs a scene, a camera loop and noise points." % level_name)
	_expect(Benchmark.COLUMNS.size() == 24 and Benchmark.COLUMNS[0] == "frame_ms", "Benchmark columns changed; update the docs and analyse.py.")
	var values := PackedFloat64Array([5, 1, 4, 2, 3, 10, 6, 7, 9, 8])
	_expect(Benchmark._percentile(values, 50.0) == 5.0 and Benchmark._percentile(values, 95.0) == 10.0
		and Benchmark._percentile(values, 10.0) == 1.0, "Benchmark percentiles are wrong.")
	_expect(is_equal_approx(Benchmark._mean(values), 5.5) and Benchmark._max(values) == 10.0 and Benchmark._sum(values) == 55.0,
		"Benchmark mean / max / sum are wrong.")
	_expect(Benchmark._percentile(PackedFloat64Array(), 50.0) == 0.0, "An empty sample should give 0.")
