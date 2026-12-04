extends Control

signal period_selected(period: int)
signal selection_interacted

const PERIOD_NAMES := LevelData.DAY_PERIOD_NAMES
const PERIOD_COLORS := LevelData.DAY_LIGHT_COLORS
const TRACK_TOP := 22.0
const TRACK_BOTTOM_MARGIN := 22.0

var period := 0
var _dragging := false

func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	visibility_changed.connect(func() -> void: _dragging = false)

func set_period(value: int) -> void:
	period = clampi(value, 0, PERIOD_NAMES.size() - 1)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			grab_focus()
			_select_at(event.position.y, true)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_dragging = (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if _dragging:
			_select_at(event.position.y)
			accept_event()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP, KEY_LEFT: _select(period - 1)
			KEY_DOWN, KEY_RIGHT: _select(period + 1)
			KEY_HOME: _select(0)
			KEY_END: _select(PERIOD_NAMES.size() - 1)
			_: return
		accept_event()

func _select_at(y: float, clicked := false) -> void:
	var progress := (y - TRACK_TOP) / maxf(size.y - TRACK_TOP - TRACK_BOTTOM_MARGIN, 1.0)
	_select(roundi(progress * float(PERIOD_NAMES.size() - 1)), clicked)

func _select(value: int, clicked := false) -> void:
	var previous := period
	set_period(value)
	if period != previous:
		period_selected.emit(period)
	if clicked or period != previous:
		selection_interacted.emit()

func _marker_y(index: int) -> float:
	return lerpf(TRACK_TOP, size.y - TRACK_BOTTOM_MARGIN, float(index) / float(PERIOD_NAMES.size() - 1))

func _draw() -> void:
	var font := get_theme_default_font()
	var x := 24.0
	var first := _marker_y(0)
	var last := _marker_y(PERIOD_NAMES.size() - 1)
	draw_line(Vector2(x, first), Vector2(x, last), Color("#93a2b8"), 8.0, true)
	for index in range(PERIOD_COLORS.size() - 1):
		var top := _marker_y(index)
		var bottom := _marker_y(index + 1)
		var points := PackedVector2Array([
			Vector2(x - 2.5, top), Vector2(x + 2.5, top),
			Vector2(x + 2.5, bottom), Vector2(x - 2.5, bottom),
		])
		var from := PERIOD_COLORS[index]
		var to := PERIOD_COLORS[index + 1]
		draw_polygon(points, PackedColorArray([from, from, to, to]))
	for index in range(PERIOD_NAMES.size()):
		var point := Vector2(x, _marker_y(index))
		var selected := index == period
		var color := PERIOD_COLORS[index]
		draw_circle(point, 11.0 if selected else 7.0, color, true, -1.0, true)
		draw_arc(point, 11.0 if selected else 7.0, 0.0, TAU, 32, Color("#234881") if selected else Color("#627a9a"), 2.0, true)
		if selected and has_focus():
			draw_arc(point, 15.0, 0.0, TAU, 32, Color("#234881"), 1.0, true)
		var label := tr(PERIOD_NAMES[index])
		draw_string(font, Vector2(46.0, point.y + 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("#923f21") if selected else Color("#234881"))
