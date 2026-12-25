class_name MenuStepper
extends Control
## Picks one of several words with the arrows beside it. A click on the left third goes back, anywhere else goes on.

signal picked(index: int)

var options: PackedStringArray
var selected := 0:
	set(value):
		selected = value
		queue_redraw()


func _init(words: PackedStringArray, index: int) -> void:
	options = words
	selected = index


func step(by: int) -> void:
	selected = posmod(selected + by, options.size())
	Sfx.play_ui("paper", -18.0)
	picked.emit(selected)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		step(-1 if (event as InputEventMouseButton).position.x < size.x / 3.0 else 1)
		accept_event()
	elif event.is_action_pressed("ui_left"):
		step(-1)
		accept_event()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		step(1)
		accept_event()


func _draw() -> void:
	var middle := size.y * 0.5
	var color := MenuBoard.RED if has_focus() else MenuBoard.INK
	for s: float in [-1.0, 1.0]:
		arrow(self, Vector2(size.x * 0.5 + s * (size.x * 0.5 - 16), middle), s, color)
	draw_string(MenuBoard.FONT, Vector2(40, middle + 10), options[selected], HORIZONTAL_ALIGNMENT_CENTER, size.x - 80, 27, color)


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


## Thin arrow with its tip at `tip`, pointing left (-1) or right (1).
static func arrow(on: CanvasItem, tip: Vector2, way: float, color: Color) -> void:
	on.draw_line(tip - Vector2(way * 30, 0), tip - Vector2(way * 4, 0), color, 1.5, true)
	on.draw_colored_polygon([tip, tip + Vector2(-way * 13, -6), tip + Vector2(-way * 9, 0), tip + Vector2(-way * 13, 6)], color)
