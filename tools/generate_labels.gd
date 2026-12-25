extends Node
## Prints the paper labels, clock faces and portraits of the shop goods: sixteen in one picture, assets/textures/ware_labels.png.
## Needs a window, because the renderer sets the type. Run: godot --path . res://tools/generate_labels.tscn

const CELL := 256.0
const INK := Color(0.13, 0.08, 0.06)
const PAPER := Color(0.93, 0.87, 0.72)
const RED := Color(0.5, 0.08, 0.07)
const GREEN := Color(0.09, 0.27, 0.21)
const BLUE := Color(0.1, 0.17, 0.34)
const OCHRE := Color(0.78, 0.5, 0.18)
const GOLD := Color(0.8, 0.6, 0.28)

var _sheet := Control.new()
var _serif := SystemFont.new()


func _ready() -> void:
	_serif.font_names = ["Constantia", "Georgia", "Times New Roman", "serif"]
	_serif.font_weight = 700
	var view := SubViewport.new()
	view.size = Vector2i(1024, 1024)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_2d = Viewport.MSAA_8X
	add_child(view)
	_sheet.size = view.size
	_sheet.draw.connect(_print)
	view.add_child(_sheet)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png("res://assets/textures/ware_labels.png")
	get_tree().quit()


func _print() -> void:
	_label(0, GREEN, "TEE", "& TROST", "Erste Pflückung", "leaf")
	_label(1, RED, "TEE", "ABENDROT", "ohne Bitterkeit", "sun")
	_label(2, BLUE, "KAFFEE", "WOLKENFELD", "leicht geröstet", "cup")
	_label(3, OCHRE, "ZUCKER", "von oben", "1 Pfund, wiegt nichts", "star")
	_label(4, BLUE, "SEIFE", "REUE", "wäscht alles", "drop")
	_label(5, GREEN, "SCHLAF", "tropfen", "20 vor dem Vergessen", "moon")
	_label(6, RED, "ZAHN", "pulver", "Dr. Ohm, Abendallee", "star")
	_label(7, OCHRE, "VERGISS", "mein", "feinste Dragees", "drop")
	_clock(8, false)
	_clock(9, true)
	_portrait(10, Color(0.3, 0.26, 0.22), false)
	_portrait(11, Color(0.24, 0.28, 0.3), true)
	_label(12, GREEN, "SPARKASSE", "für Kummer", "Einlage auf Lebenszeit", "scale")
	_label(13, RED, "WEHR", "Hutmacherei", "Vesperine 1931", "hat")
	_address(14)
	_label(15, BLUE, "STILLE", "½ Pfund", "kühl und dunkel lagern", "moon")


func _text(at: Vector2, words: String, size: int, color: Color, width := 212.0) -> void:
	while size > 8 and _serif.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	_sheet.draw_string(_serif, at - Vector2(width * 0.5, 0), words, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


func _corner(cell: int) -> Vector2:
	return Vector2(cell % 4, cell / 4) * CELL


func _label(cell: int, color: Color, first: String, second: String, small: String, sign_name: String) -> void:
	var o := _corner(cell)
	var middle := o.x + CELL * 0.5
	_sheet.draw_rect(Rect2(o, Vector2(CELL, CELL)), PAPER)
	_sheet.draw_rect(Rect2(o + Vector2(7, 7), Vector2(CELL - 14, CELL - 14)), color, false, 7.0)
	_sheet.draw_rect(Rect2(o + Vector2(16, 16), Vector2(CELL - 32, CELL - 32)), GOLD, false, 2.5)
	for c: Vector2 in [Vector2(16, 16), Vector2(CELL - 16, 16), Vector2(16, CELL - 16), Vector2(CELL - 16, CELL - 16)]:
		_sheet.draw_circle(o + c, 9.0, color)
		_sheet.draw_circle(o + c, 4.5, GOLD)
	_emblem(Vector2(middle, o.y + 66), sign_name, color)
	_sheet.draw_rect(Rect2(o + Vector2(20, 108), Vector2(CELL - 40, 58)), color)
	_text(Vector2(middle, o.y + 153), first, 50, PAPER, 200.0)
	_text(Vector2(middle, o.y + 196), second, 30, color, 200.0)
	_sheet.draw_line(o + Vector2(70, 206), o + Vector2(CELL - 70, 206), GOLD, 2.5)
	_text(Vector2(middle, o.y + 228), small, 18, INK, 196.0)


func _emblem(p: Vector2, sign_name: String, color: Color) -> void:
	_sheet.draw_arc(p, 35.0, 0, TAU, 48, GOLD, 3.0, true)
	match sign_name:
		"leaf":
			for a: float in [-0.7, 0.0, 0.7]:
				var way := Vector2(sin(a), -cos(a))
				var side := way.orthogonal() * 7.5
				_sheet.draw_colored_polygon([p + Vector2(0, 20), p + way * 8 + side, p + way * 30, p + way * 8 - side], color)
		"sun":
			for i in 12:
				var way := Vector2.from_angle(TAU * i / 12.0)
				_sheet.draw_line(p + way * 16, p + way * 28, color, 4.0, true)
			_sheet.draw_circle(p, 12.0, OCHRE)
		"cup":
			_sheet.draw_arc(p + Vector2(0, -4), 18.0, 0, PI, 24, color, 5.0, true)
			_sheet.draw_line(p + Vector2(-20, -4), p + Vector2(20, -4), color, 5.0)
			_sheet.draw_arc(p + Vector2(21, 3), 7.0, -PI * 0.5, PI * 0.5, 12, color, 4.0, true)
			_sheet.draw_line(p + Vector2(-16, 21), p + Vector2(16, 21), color, 4.0)
		"star":
			var points := PackedVector2Array()
			for i in 10:
				points.append(p + Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * (25.0 if i % 2 == 0 else 11.0))
			_sheet.draw_colored_polygon(points, color)
		"drop":
			_sheet.draw_circle(p + Vector2(0, 8), 14.0, color)
			_sheet.draw_colored_polygon([p + Vector2(-12.5, 2), p + Vector2(0, -26), p + Vector2(12.5, 2)], color)
		"moon":
			_sheet.draw_circle(p, 22.0, color)
			_sheet.draw_circle(p + Vector2(10, -6), 18.0, PAPER)
		"scale":
			_sheet.draw_line(p + Vector2(0, -22), p + Vector2(0, 22), color, 4.0)
			_sheet.draw_line(p + Vector2(-22, -14), p + Vector2(22, -14), color, 4.0)
			for x: float in [-20, 20]:
				_sheet.draw_arc(p + Vector2(x, 2), 10.0, 0, PI, 16, color, 4.0, true)
		"hat":
			_sheet.draw_line(p + Vector2(-25, 14), p + Vector2(25, 14), color, 6.0)
			_sheet.draw_rect(Rect2(p + Vector2(-15, -20), Vector2(30, 34)), color)
			_sheet.draw_rect(Rect2(p + Vector2(-15, 2), Vector2(30, 7)), GOLD)


func _clock(cell: int, dark: bool) -> void:
	var o := _corner(cell)
	var p := o + Vector2(CELL, CELL) * 0.5
	var ground := Color(0.12, 0.13, 0.16) if dark else Color(0.94, 0.9, 0.8)
	var ink := GOLD if dark else INK
	_sheet.draw_rect(Rect2(o, Vector2(CELL, CELL)), GOLD.darkened(0.25))
	_sheet.draw_circle(p, 126.0, ground)
	_sheet.draw_arc(p, 116.0, 0, TAU, 96, ink, 3.0, true)
	_sheet.draw_arc(p, 104.0, 0, TAU, 96, ink, 1.5, true)
	for i in 60:
		var way := Vector2.from_angle(TAU * i / 60.0)
		_sheet.draw_line(p + way * 104, p + way * 116, ink, 5.0 if i % 5 == 0 else 1.6, true)
	const HOURS: PackedStringArray = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i in 12:
		var a := TAU * i / 12.0
		_sheet.draw_set_transform(p + Vector2(sin(a), -cos(a)) * 72.0, a)
		_text(Vector2.ZERO, HOURS[i], 31, ink, 80.0)
	_sheet.draw_set_transform(Vector2.ZERO)
	_text(p + Vector2(0, 38), "VESPERINE", 13, ink, 100.0)
	for i in 8:
		_sheet.draw_arc(p + Vector2.from_angle(TAU * i / 8.0) * 14.0, 14.0, 0, TAU, 20, Color(ink, 0.35), 1.2, true)


## Everyone in the photographs of Vesperine is blank.
func _portrait(cell: int, tone: Color, hat: bool) -> void:
	var o := _corner(cell)
	_sheet.draw_rect(Rect2(o, Vector2(CELL, CELL)), Color(0.88, 0.82, 0.68))
	for i in 24:  # Vignette of an old studio.
		var u := i / 23.0
		_sheet.draw_rect(Rect2(o + Vector2(18 + u * 34, 18 + u * 34), Vector2(CELL - 36 - u * 68, CELL - 36 - u * 68)), tone.lerp(Color(0.72, 0.64, 0.5), u * u * 0.85))
	var p := o + Vector2(CELL * 0.5, 104)
	var coat := Color(0.1, 0.085, 0.075)
	_sheet.draw_colored_polygon([p + Vector2(-72, 134), p + Vector2(-64, 78), p + Vector2(-20, 48), p + Vector2(20, 48), p + Vector2(64, 78), p + Vector2(72, 134)], coat)
	_sheet.draw_colored_polygon([p + Vector2(-13, 48), p + Vector2(13, 48), p + Vector2(0, 92)], Color(0.85, 0.79, 0.68))
	_sheet.draw_rect(Rect2(p + Vector2(-11, 26), Vector2(22, 28)), Color(0.72, 0.63, 0.5))
	_sheet.draw_set_transform(p, 0.0, Vector2(0.8, 1.0))
	_sheet.draw_circle(Vector2(0, -6), 47.0, Color(0.16, 0.11, 0.085))
	_sheet.draw_circle(Vector2(0, 0), 41.0, Color(0.84, 0.76, 0.63))
	_sheet.draw_circle(Vector2(8, -4), 31.0, Color(0.89, 0.82, 0.7))
	_sheet.draw_set_transform(Vector2.ZERO)
	if hat:
		_sheet.draw_rect(Rect2(p + Vector2(-60, -36), Vector2(120, 9)), coat)
		_sheet.draw_rect(Rect2(p + Vector2(-34, -78), Vector2(68, 44)), coat)


func _address(cell: int) -> void:
	var o := _corner(cell)
	_sheet.draw_rect(Rect2(o, Vector2(CELL, CELL)), Color(0.9, 0.85, 0.72))
	_sheet.draw_rect(Rect2(o + Vector2(8, 8), Vector2(CELL - 16, CELL - 16)), RED, false, 3.0)
	_text(o + Vector2(100, 46), "VON OBEN", 24, RED, 170.0)
	for i in 4:
		var points := PackedVector2Array()
		var long := [150.0, 190.0, 120.0, 170.0][i] as float
		for x in int(long / 4.0):
			points.append(o + Vector2(24 + x * 4.0, 104 + i * 32 + sin(x * 1.7 + i) * 6.0 * absf(sin(x * 0.61 + i * 2.0))))
		_sheet.draw_polyline(points, Color(0.1, 0.1, 0.25), 3.0, true)
	_sheet.draw_rect(Rect2(o + Vector2(186, 20), Vector2(50, 58)), GREEN)
	_sheet.draw_rect(Rect2(o + Vector2(191, 25), Vector2(40, 48)), PAPER, false, 2.0)
	_sheet.draw_circle(o + Vector2(211, 48), 13.0, PAPER)
	_sheet.draw_arc(o + Vector2(172, 60), 27.0, 0, TAU, 32, Color(0.1, 0.09, 0.1, 0.8), 3.0, true)
	_sheet.draw_arc(o + Vector2(172, 60), 18.0, 0, TAU, 32, Color(0.1, 0.09, 0.1, 0.8), 2.0, true)
