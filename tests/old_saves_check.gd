extends Node
## Loads saves written by version 0.12 (tests/old_saves), from before the Vaelmonts existed, and checks that the game can go on.
## Extra files can be named behind "--". Run: godot --headless --path . --fixed-fps 60 res://tests/old_saves_check.tscn

var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.path = "user://old_save_check.json"
	Settings.path = "user://old_save_check.cfg"
	await get_tree().process_frame
	get_tree().current_scene = null
	var files: Array[String] = []
	for file in ResourceLoader.list_directory("res://tests/old_saves"):
		files.append("res://tests/old_saves/" + file)
	for file in DirAccess.get_files_at("res://tests/old_saves"):
		if not "res://tests/old_saves/" + file in files:
			files.append("res://tests/old_saves/" + file)
	for argument in OS.get_cmdline_user_args():
		files.append(argument)
	for file in files:
		await _try(file)
	for ending: String in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + ending))
	print("OLD SAVES %s" % ("OK" if failures == 0 else "%d wrong" % failures))
	get_tree().quit(failures)


func _check(ok: bool, what: String) -> void:
	failures += 0 if ok else 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


func _try(file: String) -> void:
	var writer := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	writer.store_string(FileAccess.get_file_as_string(file))
	writer.close()
	print("-- ", file.get_file())
	var data := SaveGame.read()
	_check(not data.is_empty(), "is readable")
	if data.is_empty():
		return
	get_tree().set_meta("load_save", true)
	get_tree().change_scene_to_file("res://world/main.tscn")
	for i in 90:
		await get_tree().physics_frame
	var level := get_tree().current_scene.get("level") as Node
	var player := get_tree().current_scene.get("player") as Player
	var owned := player.abilities.owned.map(func(a: Ability) -> String: return a.resource_path.get_file().get_basename())
	_check(level.scene_file_path == data.level and not player.controls_locked and player.is_on_floor(), "stands in %s with %s" % [level.name, ", ".join(owned)])
	if level is City:
		var city := level as City
		var night := city.night
		var met := is_instance_valid(night.corvin) and not night.corvin.is_queued_for_deletion()
		_check(met == (city.stage <= City.Stage.REVEALED), "Corvin waits only for those who have not passed him (stage %d)" % city.stage)
		_check(met or "ward" in owned, "whoever has passed owns the iron")
		_check((night.twins.phase == Twins.Phase.DONE) == (city.stage == City.Stage.OPEN), "the twins stand where the gate is closed")
		_check(city.stage != City.Stage.OPEN or ("feather" in owned and "anchor" in owned), "an open gate comes with feather and anchor")
	elif level is Crown:
		var crown := level as Crown
		_check(["ward", "feather", "anchor", "telekinesis"].all(func(a: String) -> bool: return a in owned or a == "telekinesis"), "all facets so far")
		_check(crown.ysolde.visible == (crown.stage in [Crown.Stage.FOYER, Crown.Stage.TRIAL]), "Ysolde sits on her chair until the verdict (stage %d)" % crown.stage)
		_check(crown.guards.all(func(e: Variant) -> bool: return is_instance_valid(e)), "the last guard has not been lost")
		_check(crown.ysolde.left == 3 or crown.stage == Crown.Stage.VERDICT, "three anchors")
	elif level is WeatherStation:
		_check("telekinesis" in owned, "knows the own power")
