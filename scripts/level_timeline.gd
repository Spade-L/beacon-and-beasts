extends Control
class_name LevelTimeline

signal chapter_changed(index: int)
signal selection_interacted

const TRACK_INSET := 44.0
const QUARTERS := ["第一季度", "第二季度", "第三季度", "第四季度"]
const QUARTER_PARTS := ["上", "中", "下"]
const SEASON_COLORS: Array[Color] = [
	Color("#83be8b"), Color("#eac46c"), Color("#d88959"), Color("#83b6d2")
]

var chapter := 0
var interactive := true
var _dragging := false

func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	visibility_changed.connect(func() -> void: _dragging = false)

func set_chapter(index: int) -> void:
	chapter = clampi(index, 0, LevelData.LEVELS.size() - 1)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		_dragging = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			grab_focus()
			_select_at(event.position.x, true)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_dragging = (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if _dragging:
			_select_at(event.position.x)
			accept_event()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: _select(chapter - 1)
			KEY_RIGHT: _select(chapter + 1)
			KEY_HOME: _select(0)
			KEY_END: _select(LevelData.LEVELS.size() - 1)
			_: return
		accept_event()

func _select_at(x: float, clicked := false) -> void:
	var progress := (x - TRACK_INSET) / maxf(size.x - TRACK_INSET * 2.0, 1.0)
	_select(roundi(progress * (LevelData.LEVELS.size() - 1)), clicked)

func _select(index: int, clicked := false) -> void:
	var previous := chapter
	set_chapter(index)
	if chapter != previous:
		chapter_changed.emit(chapter)
	if clicked or chapter != previous:
		selection_interacted.emit()

func _track_x(progress: float) -> float:
	return lerpf(TRACK_INSET, size.x - TRACK_INSET, progress)

func _draw() -> void:
	var stops := LevelData.LEVELS.size()
	var y := 19.0
	var font := get_theme_default_font()
	for group in range(SEASON_COLORS.size()):
		var start := _track_x(float(group) / SEASON_COLORS.size())
		var finish := _track_x(float(group + 1) / SEASON_COLORS.size())
		draw_line(Vector2(start, y), Vector2(finish, y), SEASON_COLORS[group], 7.0, true)
	for index in range(stops):
		var x := _track_x(float(index) / (stops - 1))
		var point := Vector2(x, y)
		if index == chapter:
			var radius := 12.0 if has_focus() else 10.0
			var diamond := PackedVector2Array([point + Vector2.UP * radius, point + Vector2.RIGHT * radius, point + Vector2.DOWN * radius, point + Vector2.LEFT * radius])
			draw_colored_polygon(diamond, Color("#f4956c"))
		else:
			draw_circle(point, 4.0, Color("#234881"), true, -1.0, true)
		var color := Color("#923f21") if index == chapter else Color("#234881")
		@warning_ignore("integer_division")
		var quarter_index := index / QUARTER_PARTS.size()
		var label := "%s·%s" % [tr(QUARTERS[quarter_index]), tr(QUARTER_PARTS[index % QUARTER_PARTS.size()])]
		var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, Vector2(x - label_width * 0.5, 48), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)
