extends GutTest
## Sonidos: que todo lo que pide el código exista (si no, sale mudo sin avisar).


func _scripts(folder: String, found: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		_scripts(folder.path_join(sub), found)


func test_every_sound_used_exists() -> void:
	var files: Array[String] = []
	_scripts("res://scripts", files)
	var regex := RegEx.new()
	regex.compile(r'Sound\.play\("([a-z_0-9]+)"')
	var names: Array[String] = []
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		for match: RegExMatch in regex.search_all(text):
			if not names.has(match.get_string(1)):
				names.append(match.get_string(1))
	assert_gt(names.size(), 20, "Encuentra los sonidos del código")
	for sfx: String in names:
		assert_true(ResourceLoader.exists(Sound.SFX_PATH % sfx), "Falta el sonido %s" % sfx)
	for options: Variant in Sound.VARIANTS.values():
		for sfx: String in options:
			assert_true(ResourceLoader.exists(Sound.SFX_PATH % sfx), "Falta la variante %s" % sfx)


func test_each_scenario_has_its_music() -> void:
	for scenario: int in 3:
		var track: String = Sound.scenario_track(scenario)
		assert_true(ResourceLoader.exists(Sound.MUSIC_PATH % track), "Falta %s" % track)
	assert_ne(Sound.scenario_track(0), Sound.scenario_track(2), "Cada escenario suena distinto")
