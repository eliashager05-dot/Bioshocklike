extends CityArchive
## Bakes world/city.scn: Abendallee, Hanging Gardens, Archive. Each district lives in its own file
## (city_avenue.gd, city_gardens.gd, city_archive.gd); this one adds sky, sound and the player's start.
## Same coordinates as world/ascent.scn, so the skyline and the gate line up between both levels.
## Run: godot --headless --path . res://tools/build_city.tscn

const OUT := "res://world/city.scn"


func _ready() -> void:
	_all_materials()
	_district_materials()
	city = City.new()
	city.name = "City"
	level = city
	city_root = city
	kit = MeshKit.new(city, mats)
	c = CityKit.new(kit, 505)
	_environment()
	moon.visible = false
	bolt.visible = false
	sun.light_energy = 2.6
	city.sun = sun
	city.environment = world_environment
	var e := world_environment.environment
	(e.sky.sky_material as ShaderMaterial).set_shader_parameter("dawn", 1.0)
	e.fog_density = 0.00016
	e.fog_light_color = Color(0.95, 0.72, 0.52)
	e.fog_sky_affect = 0.1
	e.ambient_light_energy = 0.62
	e.volumetric_fog_enabled = false
	_skyline()
	_cloud_sea()
	_avenue()
	_gardens()
	_archive()
	_trams()
	_tracks()
	city.spawn = _add(Marker3D.new(), "Spawn", MeshKit.at(Vector3(71.5, 0.05, 0), Vector3(0, -90, 0))) as Marker3D
	kit.flush()
	_finish(OUT)


func _district_materials() -> void:
	mats["porcelain"] = mats["model/porcelain"]
	mats["lash"] = mats["model/hair"]
	mats["lips"] = mats["model/paint"]
	mats["linen_flat"] = _plain("linen_flat", Color(0.62, 0.55, 0.44), 0.9)
	var pond := _plain("pond", Color(0.015, 0.045, 0.035, 0.93), 0.1)
	pond.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pond.metallic_specular = 0.22
	pond.normal_enabled = true
	pond.normal_scale = 0.12
	pond.normal_texture = load("res://assets/textures/snow_normal.png")
	_store("pond", pond)
	_plain("plum", Color(0.13, 0.03, 0.12), 0.35)
	_plain("soil", Color(0.05, 0.033, 0.022), 0.95)
	_plain("violet", Color(0.34, 0.2, 0.55), 0.8)
	_plain("patina_dark", Color(0.02, 0.05, 0.045), 0.6)
	_tinted("bark", "wood", Color(0.55, 0.42, 0.34), 1.2)
	_tinted("night_marble", "stone", Color(0.3, 0.29, 0.38), 1.6)
	_tinted("night_floor", "tiles", Color(0.42, 0.4, 0.52), 1.4)
	_glowing("blossom", Color(0.72, 0.55, 1.0), 0.3)
	(mats["blossom"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_store("blossom", mats["blossom"])
	_glowing("shelf_amber", Color(1.0, 0.46, 0.13), 0.85)
	_glowing("shelf_violet", Color(0.5, 0.33, 0.95), 1.3)
	_glowing("green_lamp", Color(0.12, 0.42, 0.2), 0.8)
	var pane := _plain("green_glass", Color(0.55, 0.85, 0.6, 0.09), 0.05)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	_store("green_glass", pane)


## Traffic between the districts, so the sky is never empty.
func _trams() -> void:
	for tram: Array in [[Vector3(170, 14, -40), Vector3(262, 40, -262), 64.0, 0.0], [Vector3(60, -6, -60), Vector3(-150, -10, -330), 90.0, 0.3]]:
		var d := _drifter("Tram", Drifter.Mode.SHUTTLE, tram[2], tram[3])
		d.center = tram[0]
		d.target = tram[1]
		var k := kit.part(d)
		k.box("cloth_red", MeshKit.at(Vector3.ZERO), Vector3(3.0, 3.2, 6.0), 0.4)
		k.box("window_lit", MeshKit.at(Vector3(0, 0.5, 0)), Vector3(3.06, 1.2, 5.0))
		k.box("gold", MeshKit.at(Vector3(0, 1.7, 0)), Vector3(3.2, 0.3, 6.2), 0.1)
		k.tube("iron", [Vector3(0, 1.8, 0), Vector3(0, 5.0, 0)], 0.12, 6)
		k.flush()


func _tracks() -> void:
	for sound: String in ["city", "gardens", "archive"]:
		var player := AudioStreamPlayer.new()
		player.name = "Track" + sound.capitalize()
		player.stream = load("res://assets/audio/%s.res" % sound)
		player.volume_db = -60.0
		player.bus = &"Ambience"
		city.add_child(player)
		city.tracks.append(player)
