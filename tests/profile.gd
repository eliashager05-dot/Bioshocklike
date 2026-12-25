extends Node
## Frame times while a lot is going on: eight awake enemies, shots, fire, lightning, explosions, shields.
## Run windowed: godot --path . --resolution 1920x1080 --disable-vsync res://tests/profile.tscn [-- quality=0|1|2]
## "-- walk" runs through the day city instead, turning the head like a player does, and names the places of the long frames.

const PLACES := [
	["res://world/weather_station.scn", "station", Vector3(0, 0.1, 9), 0.0],
	["res://world/city.scn", "avenue", Vector3(112, 0.1, 0), -90.0],
	["res://world/city.scn", "gardens", Vector3(107, 2.1, -66), 0.0],
	["res://world/crown.scn", "round hall", Vector3(0, 0.1, -45), 0.0],
]

var main: Node
var player: Player
var _times: PackedFloat64Array = []
var _last := 0
var _recording := false


const KINDS: Array[String] = ["collector", "weigher", "light", "bearer"]
var _loaded: Array[Resource] = []


func _ready() -> void:
	get_tree().set_meta("automation", true)
	AudioServer.set_bus_mute(0, true)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("quality="):
			Settings.quality = int(argument.trim_prefix("quality="))
			Settings.apply()
	if "walk" in OS.get_cmdline_user_args():
		await _walk()
		get_tree().quit()
		return
	for place: Array in PLACES:
		await _measure(place)
	get_tree().quit()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _recording:
		_times.append((now - _last) / 1000.0)
	_last = now


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _measure(place: Array) -> void:
	if main:
		main.free()
	get_tree().set_meta("start_level", place[0])
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _seconds(2.0)
	player = main.get("player")
	var level := main.get("level") as Node3D
	if level is City:
		(level as City).stage = City.Stage.ALLEY
		(level as City).night.fall()
	# In the game the enemies are part of the level and loaded with it.
	for kind: String in KINDS:
		_loaded.append(load("res://data/enemies/%s.tres" % kind))
	player.health.maximum = 1e6
	player.health.current = 1e6
	for path: String in ["shotgun", "revolver", "flare_gun"]:
		player.weapons.give(load("res://data/weapons/%s.tres" % path), 200)
	for path: String in ["shock", "fire", "ward"]:
		player.abilities.learn(load("res://data/abilities/%s.tres" % path))
	player.teleport(Transform3D(Basis.IDENTITY, place[2]))
	player.view.yaw = deg_to_rad(place[3])
	await _seconds(1.5)
	_begin()
	await _seconds(3.0)
	_report(place[1] + ", calm")
	var ahead := Basis(Vector3.UP, deg_to_rad(place[3]))
	_begin()
	for i in 8:
		var enemy := Enemy.new()
		enemy.data = load("res://data/enemies/%s.tres" % KINDS[i % 4])
		level.add_child(enemy)
		enemy.global_position = place[2] + ahead * Vector3((i % 4) * 1.6 - 2.4, 0.1, -7.0 - 2.0 * floorf(i / 4.0))
		enemy.health.maximum = 1e5
		enemy.health.current = 1e5
		enemy.senses.alert(player.global_position)
		enemy.change_state(&"chase")
		await get_tree().process_frame
	_report(place[1] + ", arrival")
	for run in 2:  # The first round contains everything that is shown for the first time.
		_begin()
		for i in 24:
			player.abilities.energy = 100.0
			player.abilities.select(player.abilities.owned[i % 3])
			player.abilities.call("cast")
			player.weapons.equip(player.weapons.owned[i % 3])
			await _seconds(0.25)
			Input.action_press("fire")
			await _seconds(0.1)
			Input.action_release("fire")
			if i % 6 == 2:
				Fx.explosion(player.global_position + ahead * Vector3(1.0, 0.5, -6.0), 4.0)
			if i % 6 == 4:
				Fx.shock_ring(player.global_position + ahead * Vector3(-1.0, 0.05, -5.0), 4.0, 0.5, Color(1.0, 0.6, 0.3))
			await _seconds(0.1)
		_report(place[1] + (", fight 1" if run == 0 else ", fight 2"))


const WAY: Array[Vector3] = [Vector3(71.5, 0.1, 0.5), Vector3(97, 0.1, 3.5), Vector3(107, 0.1, -10), Vector3(107, 0.1, -24), Vector3(107, 2.1, -50), Vector3(107, 2.1, -66), Vector3(100, 2.1, -80), Vector3(107, 2.1, -92), Vector3(107, 2.1, -118)]


func _walk() -> void:
	get_tree().set_meta("start_level", "res://world/city.scn")
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	player = main.get("player")
	await _seconds(1.0)
	for round in 2:
		player.teleport(Transform3D(Basis.IDENTITY, WAY[0]))
		await _seconds(1.0)
		for i in WAY.size() - 1:
			_begin()
			var from := WAY[i]
			var long := from.distance_to(WAY[i + 1])
			var gone := 0.0
			var spots: Array = []
			while gone < long:
				await get_tree().process_frame
				gone += get_process_delta_time() * 5.0
				var at := from.lerp(WAY[i + 1], minf(gone / long, 1.0))
				player.global_position = at
				player.reset_physics_interpolation()
				var way := WAY[i + 1] - from
				player.view.yaw = atan2(-way.x, -way.z) + sin(gone * 0.45) * 1.1
				if not _times.is_empty() and _times[-1] > 20.0:
					spots.append("%.0f ms %v" % [_times[-1], at.snappedf(1.0)])
			_report("round %d, leg %d" % [round + 1, i + 1])
			if not spots.is_empty():
				print("      ", spots.slice(0, 12))


func _begin() -> void:
	_times.clear()
	_recording = true


func _report(title: String) -> void:
	_recording = false
	var sorted := _times.duplicate()
	sorted.sort()
	var worst := Array(_times).filter(func(t: float) -> bool: return t > 25.0).size()
	print("%-22s median %5.1f  p95 %5.1f  p99 %5.1f  max %6.1f ms   over 25 ms: %d of %d   cpu physics %.1f ms" % [title, sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.95)], sorted[int(sorted.size() * 0.99)],
			sorted[-1], worst, sorted.size(), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
