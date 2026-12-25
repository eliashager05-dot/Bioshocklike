extends Node
## Visits every district of the sky city and saves pictures to user://capture.
## Run: godot --path . res://tests/capture_city.tscn -- [name prefix ...]   (no prefix = everything)

const SHOTS := [
	# name, feet, target
	["c01_street", Vector3(71.5, 0.1, 0.5), Vector3(130, 5, -0.5)],
	["c02_gate_back", Vector3(84, 0.1, 1), Vector3(66, 5.5, -0.5)],
	["c03_mask_front", Vector3(88, 0.1, 0.5), Vector3(92, 3.0, -9)],
	["c04_mask_inside", Vector3(91.5, 0.1, -10.6), Vector3(91.5, 1.9, -18)],
	["c05_faces", Vector3(91.2, 0.1, -13.2), Vector3(91.4, 1.35, -14.6)],
	["c06_workbench", Vector3(94.6, 0.1, -13.2), Vector3(97, 0.9, -15.8)],
	["c07_cafe_front", Vector3(101.6, 0.1, 1.2), Vector3(107.6, 3.0, 9)],
	["c08_cafe_inside", Vector3(110, 0.1, 10.6), Vector3(104.5, 1.4, 17)],
	["c09_nine", Vector3(76.4, 0.1, 10.4), Vector3(76.4, 1.5, 15.5)],
	["c10_nursery", Vector3(78.4, 0.1, 16.4), Vector3(74.4, 1.0, 17.8)],
	["c11_weeper", Vector3(97.0, 0.1, -4.6), Vector3(97.6, 1.4, -7.4)],
	["c12_square", Vector3(107, 0.1, -8), Vector3(107, 5, -80)],
	["c13_plums", Vector3(119.0, 0.1, -0.6), Vector3(120.8, 1.2, -4)],
	["c14_belvedere", Vector3(146, 0.1, 4), Vector3(160, 5.5, -12)],
	["c15_organ", Vector3(146.0, 0.1, -8.6), Vector3(148.6, 1.3, -12.8)],
	["c16_street_back", Vector3(146, 0.1, -1), Vector3(80, 5, 0)],
	["c17_stall", Vector3(104.6, 0.1, -5.6), Vector3(100.8, 1.9, -11.4)],
	["c18_shop", Vector3(80.6, 0.1, -6.5), Vector3(78.4, 1.5, -9.4)],
	["c19_monument", Vector3(97.5, 0.1, 3.2), Vector3(107, 6.5, -0.6)],
	["c20_chairs", Vector3(94.6, 0.1, -10.8), Vector3(87, 1.8, -14.6)],
	["c21_menu", Vector3(110.6, 0.1, 14.2), Vector3(102, 2.2, 13.4)],
	["c22_fountain", Vector3(144.4, 0.1, 9.4), Vector3(151, 2.6, 14)],
	["c23_column", Vector3(110.4, 0.1, -7.6), Vector3(116, 2.4, -7.2)],
	["g01_bridge", Vector3(107, 1.6, -44), Vector3(107, 9, -100)],
	["g02_garden", Vector3(100, 2.1, -66), Vector3(110, 7, -100)],
	["g03_palms", Vector3(107, 2.1, -89.2), Vector3(107, 5.4, -100)],
	["g04_tree", Vector3(112.8, 2.1, -95.6), Vector3(106, 7.2, -100.5)],
	["g05_grove", Vector3(92, 2.1, -84), Vector3(80, 4.0, -101)],
	["g06_pond", Vector3(121, 2.1, -80), Vector3(131, 2.6, -91)],
	["g07_shed", Vector3(134, 2.1, -103), Vector3(142, 3.0, -99.6)],
	["g08_stairs", Vector3(148.4, 2.1, -100), Vector3(148.0, -4, -84)],
	["g09_under", Vector3(148.2, -5.1, -85.8), Vector3(145.0, -4.6, -78)],
	["g10_shoes", Vector3(146.4, -5.1, -83.6), Vector3(145.4, -5.1, -86.2)],
	["g11_station", Vector3(108, 2.1, -135.6), Vector3(106, 4.0, -148)],
	["g12_scale", Vector3(103.6, 2.1, -139.4), Vector3(102.1, 3.6, -143.6)],
	["g13_weights", Vector3(110.8, 2.1, -140.6), Vector3(111.9, 3.0, -143.2)],
	["g14_head", Vector3(112.2, 2.1, -72.5), Vector3(121, 3.4, -79)],
	["g15_clock", Vector3(116.5, 2.1, -116.0), Vector3(121, 2.6, -121)],
	["g16_pavilion", Vector3(100.0, 2.1, -115.0), Vector3(93.5, 4.2, -121.6)],
	["g17_roses", Vector3(107, 2.1, -65.0), Vector3(107, 5, -80)],
	["r01_landing", Vector3(107, 12.1, -247.2), Vector3(107, 21, -264)],
	["r02_hall", Vector3(107, 12.1, -266.5), Vector3(107, 18.5, -300)],
	["r03_rows", Vector3(104.4, 12.1, -279), Vector3(96, 15.5, -288)],
	["r04_desk", Vector3(104, 12.1, -266.8), Vector3(101.2, 13.2, -269.4)],
	["r05_machine", Vector3(107.6, 12.7, -305.0), Vector3(106.8, 15.4, -314)],
	["r06_drums", Vector3(106.8, 12.9, -308.8), Vector3(106.8, 13.7, -310)],
	["r07_watcher", Vector3(108.4, 12.1, -279), Vector3(110.4, 13.9, -280)],
	["r08_back", Vector3(107, 12.1, -300), Vector3(107, 17, -264)],
]

var main: Node
var player: Player
var level: City


func _ready() -> void:
	get_tree().set_meta("automation", true)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("quality="):
			Settings.quality = int(argument.trim_prefix("quality="))
	get_tree().set_meta("start_level", "res://world/city.scn")
	DirAccess.make_dir_recursive_absolute("user://capture")
	AudioServer.set_bus_mute(0, true)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _seconds(1.5)
	player = main.player
	level = main.level
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("quality="))
	for shot: Array in SHOTS:
		if only.is_empty() or only.any(func(prefix: String) -> bool: return (shot[0] as String).begins_with(prefix)):
			await _shot(shot[0], shot[1], shot[2])
	if only.is_empty() or "mask" in only:
		await _masked()
	get_tree().quit()


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _shot(title: String, feet: Vector3, target: Vector3) -> void:
	player.teleport(Transform3D(Basis.IDENTITY, feet))
	await _seconds(0.35)
	var way := target - player.view.camera.global_position
	player.view.yaw = atan2(-way.x, -way.z)
	player.view.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	await _seconds(3.0 if title in ["g04_tree", "g03_palms"] else 0.9)
	var started := Time.get_ticks_usec()
	for i in 20:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - started) / 20000.0
	get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % title)
	print("%s  %.1f ms/frame  %d draw calls  %.1fM triangles" % [title, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])


## Street through the evening face, whole and cracked; run with "-- mask".
func _masked() -> void:
	for state: Array in [["m1_worn", 1.0, 0.0], ["m2_cracked", 1.0, 1.0]]:
		Events.mask_changed.emit(state[1], state[2])
		await _shot(state[0], Vector3(107, 0.1, -6), Vector3(107, 5, -80))
	Events.mask_changed.emit(0.0, 0.0)
	level.car.riding = false
	player.sit(level.car.seat)
	level.car.position = level.car.stops[0].lerp(level.car.stops[1], 0.5) + Vector3.DOWN * 5.0
	await _seconds(1.5)
	get_viewport().get_texture().get_image().save_png("user://capture/m3_ride.png")
