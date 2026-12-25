class_name MenuSlider
extends HSlider
## A value on a thin line with a jewel to drag, and the figure beside it.

var _as_text: Callable


func _init(low: float, high: float, by: float, now: float, as_text: Callable) -> void:
	min_value = low
	max_value = high
	step = by
	value = now
	_as_text = as_text
	var nothing := ImageTexture.create_from_image(Image.create_empty(14, 14, false, Image.FORMAT_RGBA8))
	for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(icon, nothing)
	for box: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	value_changed.connect(func(_v: float) -> void: queue_redraw())


func _draw() -> void:
	var color := MenuBoard.RED if has_focus() else MenuBoard.INK
	var middle := size.y * 0.5
	var x := 7.0 + get_as_ratio() * (size.x - 14.0)
	draw_line(Vector2(0, middle), Vector2(size.x, middle), Color(color, 0.55), 1.2, true)
	draw_line(Vector2(0, middle), Vector2(x, middle), color, 3.0, true)
	for end: float in [0.0, size.x]:
		draw_line(Vector2(end, middle - 6), Vector2(end, middle + 6), color, 1.5, true)
	MenuBoard.jewel(self, Vector2(x, middle), 9.0, color)


func text() -> String:
	return _as_text.call(value)


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()
