extends CityNightBuilder
## Bakes world/city.scn: Abendallee, Hanging Gardens, Archive. Each district lives in its own file
## (city_avenue.gd, city_gardens.gd, city_archive.gd), the night after the revelation in city_night_builder.gd; this one adds sky, sound and the player's start.
## Same coordinates as world/ascent.scn, so the skyline and the gate line up between both levels.
## Run: godot --headless --path . res://tools/build_city.tscn

const OUT := "res://world/city.scn"


func _ready() -> void:
	_all_materials()
	load_district_materials()
	city = City.new()
	city.name = "City"
	level = city
	city_root = city
	kit = MeshKit.new(city, mats)
	c = CityFacades.new(kit, 505)
	_environment()
	moon.visible = false
	bolt.visible = false
	sun.light_energy = 4.0
	city.sun = sun
	city.environment = world_environment
	var e := world_environment.environment
	(e.sky.sky_material as ShaderMaterial).set_shader_parameter("dawn", 1.0)
	e.fog_density = 0.00016
	e.fog_light_color = Color(0.86, 0.8, 0.76)
	e.fog_sky_affect = 0.1
	e.ambient_light_energy = 0.75
	e.volumetric_fog_enabled = false
	e.sdfgi_enabled = true  # Light that bounces between the house fronts.
	e.sdfgi_cascades = 5
	e.sdfgi_min_cell_size = 0.35
	e.sdfgi_use_occlusion = false
	e.sdfgi_energy = 3.7
	e.tonemap_exposure = 1.35
	e.sdfgi_bounce_feedback = 0.4
	_skyline()
	_cloud_sea()
	_avenue()
	_gardens()
	_archive()
	_night()
	_trams()
	_tracks()
	city.spawn = _add(Marker3D.new(), "Spawn", MeshKit.at(Vector3(71.5, 0.05, 0), Vector3(0, -90, 0))) as Marker3D
	_city_navigation()
	kit.flush()
	_finish(OUT)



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
