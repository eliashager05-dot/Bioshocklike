extends Node
## Loads a save at the worst moments: while the next level is still loading, in mid-flight, in cutscenes, during both endings.
## Uses the saves that tests/full_run.tscn leaves behind, so that one has to run first.
## Run: godot --headless --path . --fixed-fps 60 res://tests/load_check.tscn

const FOLDER := "user://full_run"
const JOURNEYS := ["ascent", "city", "crown"]

var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.path = "user://load_check_save.json"
	Settings.path = "user://load_check_settings.cfg"
	await get_tree().process_frame
	get_tree().current_scene = null
	_put("silo")
	get_tree().set_meta("load_save", true)
	get_tree().change_scene_to_file("res://world/main.tscn")
	await _ticks(40)
	await _journeys()
	await _flight()
	await _cutscenes()
	print("LOAD %s" % ("OK" if failures == 0 else "%d wrong" % failures))
	get_tree().quit(failures)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _level() -> Node:
	return get_tree().current_scene.get("level")


func _player() -> Player:
	return get_tree().current_scene.get("player")


func _put(chapter: String) -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path("%s/%s.json" % [FOLDER, chapter]), ProjectSettings.globalize_path(SaveGame.path))


func _load(after: String) -> void:
	var expected: String = SaveGame.read().level
	for child in get_tree().current_scene.get_children():
		if child is Hud:
			child.call("_load_save")
	await _ticks(50)
	var player := _player()
	var ok := _level().scene_file_path == expected and not player.controls_locked and not get_tree().paused and not player.is_seated()
	failures += 0 if ok else 1
	print("%s  loads %s" % ["ok  " if ok else "FAIL", after])


func _start(chapter: String) -> void:
	_put(chapter)
	await _load("chapter " + chapter)


func _journeys() -> void:
	for i in 12:
		if i % 4 == 0:
			_put("silo")
		await _ticks(30)
		Events.travel_requested.emit("res://world/%s.scn" % JOURNEYS[i % 3])
		await _ticks([20, 61, 64, 70, 80, 100][i % 6])
		await _load("%d ticks after leaving for %s" % [[20, 61, 64, 70, 80, 100][i % 6], JOURNEYS[i % 3]])
	for title: String in JOURNEYS:
		Events.travel_requested.emit("res://world/%s.scn" % title)
		var end := Time.get_ticks_msec() + 40000
		while Time.get_ticks_msec() < end and not (_level() and _level().scene_file_path.contains(title)):
			await get_tree().physics_frame
		await _ticks(120)
		if not _level().scene_file_path.contains(title) or _player().controls_locked:
			failures += 1
			print("FAIL  %s cannot be reached any more" % title)


func _flight() -> void:
	await _start("journey")
	for ticks: int in [120, 700, 1500, 2600]:
		var ascent := _level() as Ascent
		ascent.call("_on_seat", _player())
		await _ticks(100)
		ascent.call("_on_ignition")
		for i in ticks / 10:
			await _ticks(10)
			if ascent.phase == Ascent.Phase.HEAVY and ascent.ballast.interactable.enabled:
				ascent.ballast.interactable.interact(_player())
		await _load("in flight phase %d" % ascent.phase)


func _cutscenes() -> void:
	await _start("city")
	(_level() as City).faces[0].interact(_player())
	await _ticks(60)
	await _load("while the face is put on")
	await _start("archive")
	for ticks: int in [300, 1750]:
		(_level() as City).call("_on_vessel")
		await _ticks(ticks)
		await _load("%d ticks into the memory" % ticks)
		await _start("archive")
	await _start("verdict")
	for answer: int in [0, 2]:
		(_level() as Crown).call("_on_answer", answer)
		await _ticks(500)
		await _load("during ending %d" % answer)
