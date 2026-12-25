class_name CityNightBuilder
extends CityArchive
## Everything the city needs after the revelation: enemies, supplies, the melting scales, named memories, navigation.

var night: CityNight


func _night() -> void:
	kit.chunk = "night"
	night = _add(CityNight.new(), "Night") as CityNight
	city.night = night
	night.archive = _circuit("NightArchive", false)
	night.gardens = _circuit("NightGardens", false)
	night.avenue = _circuit("NightAvenue", false)
	night.gate = _circuit("NightGate", false)
	night.iron = _circuit("NightIron", false)
	_new(night.iron)
	var rising := RisingCity.new()
	rising.name = "Rising"
	level.add_child(rising)
	rising.clouds = level.get_node("CloudSea") as Node3D
	city.rising = rising
	night.wings = crown_wings
	var music := CombatMusic.new()
	music.name = "CombatMusic"
	night.add_child(music)
	night.music = music
	_night_archive()
	_night_gardens()
	_night_avenue()
	_family()
	_faithful()


## Did not exist in saves of version 3: such a save must not remove it.
func _new(thing: Node) -> void:
	thing.set_meta("since", 4)


func _vaelmont(node_name: String, model: String, p: Vector3, yaw: float, tint: Color, speaker: String, lines: Array, pose := "idle") -> Vaelmont:
	var who := Vaelmont.new()
	_citizen(level, node_name, "citizen_" + model, p, yaw, tint, speaker, PackedStringArray(lines), who)
	who.pose = pose
	who.bows = false
	return who


## Corvin on the terrace of the archive, the twins on the square in front of the Crown.
func _family() -> void:
	var y := A.y + 0.05
	var corvin := Corvin.new()
	corvin.name = "Corvin"
	level.add_child(corvin)
	corvin.transform = MeshKit.at(Vector3(A.x, y, HALL_Z0 + 9.0), Vector3(0, 0, 0))
	corvin.data = load("res://data/enemies/corvin.tres")
	corvin.loot_type = "shells"
	corvin.loot_rounds = 8
	corvin.wake_circuit = night.iron
	corvin.helpers = _circuit("NightIronHelp", false)
	_new(corvin.helpers)
	_new(corvin)
	night.corvin = corvin
	_new(_enemy("NightCollectorIron", "collector", Vector3(A.x + 9.0, y, HALL_Z0 + 5.0), 0.0, corvin.helpers, true, "shells", 4))
	night.corvin_zone = _zone("CorvinZone", Vector3(A.x, A.y + 1.5, HALL_Z0 - 5.0), Vector3(7.0, 3.0, 4.0), &"ReverbHall", 0.3)
	night.corvin_left = _vaelmont("CorvinLeft", "worker", Vector3(A.x - 6.2, y, HALL_Z0 + 4.4), 150.0, Color(0.5, 0.42, 0.36), "CORVIN",
			["Sieh dir die Hände an. Die linke ist aus Messing, die rechte aus Kupfer. Ich weiß nicht mehr, wann ich die erste abgelegt habe.",
			"Wir haben alle keine eigene Kraft. Wir zapfen sie aus ihr. Aus deiner Mutter. Heute hat sie zweimal ausgesetzt.",
			"Du nicht. Deine kommt aus dir. Weißt du, was Ysolde daraus macht? Hundert Jahre macht sie daraus.",
			"Nimm die Kabine. Ich halte nichts mehr fest."])
	night.corvin_left.fights = false
	night.corvin_left.trembles = true
	night.corvin_left.scale = Vector3.ONE * 0.88
	var lyra := _vaelmont("Lyra", "lady", Vector3(151.0, 0.05, 6.0), 90.0, Color(0.95, 0.86, 0.66), "LYRA", [])
	var lucan := _vaelmont("Lucan", "man", Vector3(141.0, 0.05, -6.0), 90.0, Color(0.2, 0.24, 0.38), "LUCAN", [])
	var twins := _add(Twins.new(), "Twins", MeshKit.at(Vector3(147.0, 0.05, 0.0))) as Twins
	twins.lyra = lyra
	twins.lucan = lucan
	twins.helpers = night.gate
	_new(twins)
	night.twins = twins
	for s: float in [-1.0, 1.0]:
		_new(_enemy("NightGateLight%d" % int(s + 1.0), "light", Vector3(153.0, 0.05, 11.0 * s), 90.0, night.gate, true, "shells", 4))


## Whoever saw the city rise kneels at the roadside.
func _faithful() -> void:
	var words: Array[Array] = [
		["Die Sieben. Darf ich Ihren Ärmel berühren? Nur den Ärmel.", "Mein Schwindel ist weg, seit Sie kämpfen. Hören Sie nicht auf."],
		["Lady Ysolde hat uns hundert Jahre versprochen. Jetzt sehe ich, wovon."],
		["Heb uns. Bitte. Unten ist es so schwer."], ["Ich habe meiner Tochter gesagt, sie soll sich Ihr Gesicht merken."],
		["Früher haben wir vor der Glocke gekniet. Sie sind lauter."], ["Sagen Sie, was wir abgeben sollen. Irgendetwas. Wir geben es ab."],
		["Sie kommen von unten? Das darf niemand wissen. Götter kommen nicht von unten."]]
	var at: Array[Array] = [["woman", Vector3(100.6, 2.02, -76.0), 200.0], ["man", Vector3(113.6, 2.02, -75.4), 160.0], ["lady", Vector3(96.0, 0.08, -7.6), 180.0], ["man", Vector3(110.0, 0.08, 7.6), 0.0],
		["worker", Vector3(121.0, 0.08, -7.6), 180.0], ["woman", Vector3(128.6, 0.08, 7.6), 0.0], ["worker", Vector3(129.8, 0.08, 7.9), 20.0]]
	for i in at.size():
		var who := _citizen(level, "Faithful%d" % i, "citizen_" + (at[i][0] as String), at[i][1], at[i][2], [Color(0.6, 0.5, 0.42), Color(0.36, 0.4, 0.5), Color(0.62, 0.44, 0.4)][i % 3],
				"GLÄUBIGE" if at[i][0] != "man" and at[i][0] != "worker" else "GLÄUBIGER", PackedStringArray(words[i]))
		who.kneels = true
		who.bows = false
		night.faithful.append(who)


func _dark(thing: Node3D) -> void:
	night.only_at_night.append(thing)


func _dark_ammo(p: Vector3, type: String, count: int) -> void:
	_ammo(p, type, count, {"revolver": "cloth_red", "shells": "book_b", "flares": "book_c"}[type])
	_dark(level.get_child(level.get_child_count() - 1) as Node3D)


func _dark_bandages(p: Vector3) -> void:
	_bandages(p)
	_dark(level.get_child(level.get_child_count() - 1) as Node3D)


## Low stand for things that must not lie on the ground.
func _stand(p: Vector3) -> void:
	kit.lathe("copper", MeshKit.at(p), [Vector2(0.32, 0), Vector2(0.26, 0.08), Vector2(0.08, 0.2), Vector2(0.07, 0.8), Vector2(0.3, 0.88), Vector2(0.3, 0.92), Vector2(0, 0.92)], 20)
	kit.solid("metal", MeshKit.at(p + Vector3.UP * 0.46), Vector3(0.5, 0.92, 0.5))


func _night_archive() -> void:
	var y := A.y + 0.05
	# Two of the figures were never figures.
	for watcher: Node in city.find_children("Watcher*", "", false, false):
		var p := (watcher as Node3D).position
		if (p.z > HALL_Z0 - 17.0 and p.x < A.x) or (p.z < HALL_Z0 - 30.0 and p.z > HALL_Z0 - 36.0 and p.x > A.x):
			night.watchers.append(watcher as Watcher)
	_enemy("NightWeigherA", "weigher", Vector3(A.x - 1.6, y, HALL_Z0 - 16.0), 0.0, night.archive, true, "shells", 4)
	_enemy("NightWeigherB", "weigher", Vector3(A.x + 1.2, y, HALL_Z0 - 27.0), 0.0, night.archive, true, "revolver", 6)
	_enemy("NightLightA", "light", Vector3(A.x - 3.0, y, HALL_Z0 - 7.0), 0.0, night.archive, true, "revolver", 0)
	var m := Vector3(A.x, y, HALL_Z0 - 46.0)
	_stand(m + Vector3(-4.6, 0.36, 1.6))
	_vessel("WillVessel", m + Vector3(-4.6, 1.28, 1.6), "will", "glow_blue", Color(0.35, 1.0, 0.65), "Residuum: Eine Predigt in Graz, 1898", "[Q] Kraft wechseln. Ein Gegner kämpft für dich.")
	_dark(level.get_node("WillVessel") as Node3D)
	_dark_ammo(m + Vector3(4.4, 0.54, 1.4), "shells", 6)
	_dark_ammo(m + Vector3(4.0, 0.54, 1.8), "revolver", 12)
	_dark_bandages(m + Vector3(3.2, 0.54, 1.5))
	_stand(Vector3(A.x + 9.6, y, HALL_Z0 - 25.0))
	_dark(_memory(Vector3(A.x + 9.6, y + 0.92, HALL_Z0 - 25.0), -90.0, "plum", "Pflaumenfrau",
			"Ein Junge, jeden Abend, mit nassen Händen. Pflaumensaft bis zu den Ellbogen. Er hieß Matteo, und eines Abends kam er nicht mehr. Sie hat ihn abgegeben, weil sie weiter Pflaumen verkaufen musste."))
	_shards(Vector3(A.x - 10.8, y, HALL_Z0 - 48.5), 3)
	_shards(Vector3(A.x + 11.0, y, HALL_Z0 - 4.0), 2)


func _night_gardens() -> void:
	var y := 2.02
	_enemy("NightLightB", "light", Vector3(103.5, y, -122.0), 0.0, night.gardens, true, "shells", 2)
	_enemy("NightLightC", "light", Vector3(111.0, y, -84.0), 0.0, night.gardens, false, "revolver", 4, [Vector3(111, 2, -84), Vector3(124, 2, -92), Vector3(107, 2, -72)] as Array[Vector3])
	_enemy("NightCollectorA", "collector", Vector3(93.0, y, -88.5), 0.0, night.gardens, false, "revolver", 6, [Vector3(93, 2, -89), Vector3(107, 2, -83), Vector3(120, 2, -89)] as Array[Vector3])
	_enemy("NightWeigherC", "weigher", Vector3(107.0, y, -68.0), 180.0, night.gardens, false, "shells", 4, [Vector3(107, 2, -68), Vector3(100, 2, -73)] as Array[Vector3])
	_melting_scale(MeshKit.at(Vector3(101.6, 2, -130.2), Vector3(0, 180, 0)))
	_stand(Vector3(112.0, 2, -130.4))
	_tonic(Vector3(112.0, 2.92, -130.4), "residuum", 15.0, "glow_violet", "Quints Vorrat: mehr Residuum")
	level.get_child(-1).name = "WardVessel"
	_dark(level.get_node("WardVessel") as Node3D)
	_dark_ammo(Vector3(111.2, 2.02, -131.2), "shells", 4)
	_dark_ammo(Vector3(102.6, 2.02, -131.4), "revolver", 12)
	_dark_bandages(Vector3(110.6, 2.02, -130.6))
	_dark_bandages(Vector3(103.6, 2.02, -69.0))
	_stand(G + Vector3(-23.6, 0.05, -11.0))
	_dark(_memory(G + Vector3(-23.6, 0.97, -11.0), 90.0, "quint", "Quint, Obergärtner",
			"Eine Küche in Graz. Seine Mutter Anna singt falsch und laut, und auf dem Boden knarrt immer dasselbe Brett. Er hat sie Schluck für Schluck an den Baum gegossen, bis nur noch der Name übrig war."))
	_shards(G + Vector3(-27.0, 0.06, 7.0), 2)
	_shards(G + Vector3(29.0, 0.06, -9.0), 2)
	_shards(Vector3(145.2, -5.05, -82.4), 4)


func _night_avenue() -> void:
	_enemy("NightCollectorB", "collector", Vector3(118.0, 0.05, 2.0), 90.0, night.avenue, true, "revolver", 6)
	_enemy("NightCollectorC", "collector", Vector3(94.0, 0.05, 1.0), -90.0, night.avenue, true, "shells", 2)
	_enemy("NightLightD", "light", Vector3(125.0, 0.05, -3.0), 90.0, night.avenue, true, "revolver", 4)
	_enemy("NightWeigherD", "weigher", Vector3(134.0, 0.05, 0.0), 90.0, night.avenue, false, "shells", 4)
	night.crown_zone = _zone("CrownZone", Vector3(142.0, 1.5, 0), Vector3(4.0, 3.0, 40.0), &"ReverbHall", 0.02)
	night.exit_zone = _zone("CrownExit", Vector3(160.0, 1.5, 0), Vector3(3.0, 3.0, 7.0), &"ReverbHall", 0.02)
	_melting_scale(MeshKit.at(Vector3(136.0, 0.08, -7.2)))
	_dark_ammo(Vector3(135.0, 0.08, -6.8), "shells", 8)
	_dark_ammo(Vector3(137.1, 0.08, -6.9), "revolver", 12)
	_dark_bandages(Vector3(137.4, 0.08, -7.6))
	_dark_bandages(Vector3(104.9, 0.05, -16.4))
	_dark(_memory(Vector3(98.4, 0.08, -7.3), 180.0, "weeper", "Der Mann aus Nr. 14",
			"Marta. Sie hieß Marta, und sie hat ihn beim Tanzen immer geführt. Zwanzig Jahre Nummer vierzehn. Er wollte es nicht abgeben. Man hat es ihm abgenommen."))
	_shards(Vector3(79.8, 0.06, 17.6), 3)
	_shards(Vector3(149.4, 0.0, 19.6), 2)
	_shards(Vector3(112.6, 0.06, 16.8), 2)


func _city_navigation() -> void:
	kit.flush()
	var source := NavigationMeshSourceGeometryData3D.new()
	for body in level.get_children():
		if not (body is StaticBody3D and body.name.begins_with("Solid")):
			continue
		for node in body.get_children():
			source.add_faces((node as CollisionShape3D).shape.get_debug_mesh().get_faces(), (node as CollisionShape3D).transform)
	_bake(source, "NavigationCity", AABB(Vector3(66, -1, -147), Vector3(98, 6.5, 170)))
	_bake(source, "NavigationArchive", AABB(Vector3(70, 10.5, -326), Vector3(74, 4.5, 84)))


