class_name RisingCity
extends Node
## Aurelia climbs whenever the player spends great power in a fight: the clouds fall away below, everything hums, and
## somebody on the street sees it and draws the wrong conclusion.

const STEP := 3.0  ## Metres the clouds sink for every hand-width, so that it can be seen.
const LIMIT := 40  ## Hand-widths the clouds follow.
const VOICES: Array[Array] = [
	["STIMME VOM BALKON", "Hast du das gespürt? Wir steigen. Das war er."], ["STIMME AUS DEM FENSTER", "Die Sieben. Die Sieben hebt uns."],
	["STIMMEN", "Heb uns, Sieben. Heb uns höher."], ["EIN KIND", "Mama, warum kniest du?"],
	["STIMMEN", "Hundert Jahre. Hundert Jahre. Hundert Jahre."], ["STIMME VOM BALKON", "Lasst ihn kämpfen. Mit jedem Schlag werden wir leichter."]]

@export var clouds: Node3D

var _base := 0.0
var _said := 0


func _ready() -> void:
	_base = clouds.position.y
	Events.city_rose.connect(_on_rose)


## Without a show: the height the player has already earned.
func settle(total: int) -> void:
	clouds.position.y = _height(total)
	_said = total


func _height(total: int) -> float:
	return _base - STEP * mini(total, LIMIT)


func _on_rose(total: int, hands: int) -> void:
	create_tween().tween_property(clouds, "position:y", _height(total), 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sfx.play_ui("crane", -10.0)
	var player := get_tree().get_first_node_in_group("player") as Player
	player.view.add_trauma(0.25)
	Events.notice_requested.emit("Aurelia steigt um eine Handbreit." if hands == 1 else "Aurelia steigt um %d Handbreit." % hands)
	if get_tree().has_group("duel"):
		return  # Nobody shouts into a voice that kills.
	var voice: Array = VOICES[_said % VOICES.size()]
	_said += 1
	await get_tree().create_timer(3.0, false).timeout
	Sfx.play_ui("citizen_voice", -14.0)
	Events.subtitle_requested.emit(voice[0], voice[1], 3.6)
