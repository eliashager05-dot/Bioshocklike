extends "res://tests/run_tests.gd"
## How hard are the fights of milestone 6? A plain bot (no abilities, no healing, no cover) fights every group once per
## difficulty. Numbers are for comparison, not a verdict. Run: godot --headless --fixed-fps 60 --path . res://tests/balance.tscn

const FIGHTS := [
	["res://world/city.scn", "archive", Vector3(107, 12.1, -304), 180.0, ["NightWeigherA", "NightWeigherB", "NightLightA"]],
	["res://world/city.scn", "avenue", Vector3(107, 0.1, -4), -90.0, ["NightCollectorB", "NightCollectorC", "NightLightD"]],
	["res://world/city.scn", "gate", Vector3(136, 0.1, 0), -90.0, ["NightGateLight0", "NightGateLight2"]],
	["res://world/crown.scn", "ambush", Vector3(8.0, 0.1, -13), 0.0, ["AmbushLightA", "AmbushLightB", "AmbushWeigher", "AmbushCollector"]],
	["res://world/crown.scn", "trial", Vector3(0, 0.1, -46), 0.0, ["FirstBearer"]],
]


func _ready() -> void:
	get_tree().set_meta("automation", true)
	_busy = true
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	for grade in 3:
		Settings.difficulty = grade
		for fight: Array in FIGHTS:
			await _measure(fight)
	Settings.difficulty = 1
	get_tree().quit()


func _measure(fight: Array) -> void:
	get_tree().set_meta("start_level", fight[0])
	await _restart()
	var place := main.get("level") as Node3D
	if place is City:
		(place as City).stage = City.Stage.ALLEY
		(place as City).night.fall()
	player.weapons.add_ammo("shells", 60)
	player.weapons.equip(load("res://data/weapons/shotgun.tres"))
	player.health.maximum = 5000.0  # Keeps standing, so the damage can be counted.
	player.health.current = 5000.0
	await _place(fight[2], fight[3])
	for enemy_name: String in fight[4]:
		var enemy := _enemy(enemy_name)
		enemy.wake_circuit.energize()
	var start := Engine.get_physics_frames()
	var before: int = player.weapons.reserve["shells"]
	var won := await _fight(fight[4], 90.0, true)
	print("%-6s %-8s %s after %2.0f s, damage taken %4.0f, shells used %d" % [["easy", "normal", "hard"][Settings.difficulty], fight[1], "won " if won else "open",
			(Engine.get_physics_frames() - start) / 60.0, 5000.0 - player.health.current, before - player.weapons.reserve["shells"]])
