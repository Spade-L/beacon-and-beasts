extends Control

signal camera_dragged(motion: Vector2)
signal stealth_pressed
signal tips_confirmed

const STICK_RADIUS := 70.0
const STICK_TRAVEL := 52.0
const STICK_ORIGINAL_INSET := Vector2(104.0, 103.0)
const STICK_DIAGONAL_SHIFT := STICK_RADIUS * sqrt(2.0)
const STICK_DEAD_ZONE := 0.15
const NO_POINTER := -2
const MOUSE_POINTER := -1

var movement := Vector2.ZERO
var _stick_pointer := NO_POINTER
var _camera_pointer := NO_POINTER
var _skill_pointer := NO_POINTER
var _tips_pointer := NO_POINTER
var _stick_offset := Vector2.ZERO

@onready var _stealth: Button = $Stealth
@onready var _confirm_tips: Button = $ConfirmTips

func set_active(active: bool) -> void:
	visible = active
	set_process_input(active)
	if not active:
		_stick_pointer = NO_POINTER
		_camera_pointer = NO_POINTER
		_skill_pointer = NO_POINTER
		_tips_pointer = NO_POINTER
		_set_stick_offset(Vector2.ZERO)

func set_tips_visible(show_tips: bool) -> void:
	_confirm_tips.visible = show_tips

func set_stealth_available(equipped: bool, usable: bool) -> void:
	_stealth.visible = equipped
	_stealth.disabled = not usable

func _draw() -> void:
	var center := _stick_center()
	draw_circle(center, STICK_RADIUS, Color(0.08, 0.15, 0.29, 0.38), true, -1.0, true)
	draw_circle(center, STICK_RADIUS, Color(0.95, 0.94, 0.91, 0.50), false, 2.0, true)
	draw_circle(center + _stick_offset, 25.0, Color(0.95, 0.94, 0.91, 0.74), true, -1.0, true)

func _stick_center() -> Vector2:
	return Vector2(STICK_ORIGINAL_INSET.x + STICK_DIAGONAL_SHIFT, size.y - STICK_ORIGINAL_INSET.y - STICK_DIAGONAL_SHIFT)

func _input(event: InputEvent) -> void:
	var handled := false
	if event is InputEventScreenTouch:
		var touch := make_input_local(event) as InputEventScreenTouch
		handled = _pointer_press(touch.index, touch.position) if touch.pressed and not touch.canceled else _pointer_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := make_input_local(event) as InputEventScreenDrag
		handled = _pointer_move(drag.index, drag.position, drag.relative)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var click := make_input_local(event) as InputEventMouseButton
			handled = _pointer_press(MOUSE_POINTER, click.position) if click.pressed else _pointer_release(MOUSE_POINTER)
		elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var motion := make_input_local(event) as InputEventMouseMotion
			handled = _pointer_move(MOUSE_POINTER, motion.position, motion.relative)
	if handled:
		get_viewport().set_input_as_handled()

func _pointer_press(pointer: int, point: Vector2) -> bool:
	if _confirm_tips.visible and _confirm_tips.get_rect().has_point(point):
		_tips_pointer = pointer
		tips_confirmed.emit()
		return true
	if _stealth.visible and _stealth.get_rect().has_point(point):
		if _skill_pointer == NO_POINTER:
			_skill_pointer = pointer
			if not _stealth.disabled:
				stealth_pressed.emit()
		return true
	if point.distance_to(_stick_center()) <= STICK_RADIUS + 12.0:
		if _stick_pointer == NO_POINTER:
			_stick_pointer = pointer
			_set_stick_offset(point - _stick_center())
		return true
	if point.y >= 106.0 and _camera_pointer == NO_POINTER:
		_camera_pointer = pointer
		return true
	return false

func _pointer_move(pointer: int, point: Vector2, relative: Vector2) -> bool:
	if pointer == _stick_pointer:
		_set_stick_offset(point - _stick_center())
	elif pointer == _camera_pointer:
		camera_dragged.emit(relative)
	elif pointer != _skill_pointer and pointer != _tips_pointer:
		return false
	return true

func _pointer_release(pointer: int) -> bool:
	if pointer == _stick_pointer:
		_stick_pointer = NO_POINTER
		_set_stick_offset(Vector2.ZERO)
	elif pointer == _camera_pointer:
		_camera_pointer = NO_POINTER
	elif pointer == _skill_pointer:
		_skill_pointer = NO_POINTER
	elif pointer == _tips_pointer:
		_tips_pointer = NO_POINTER
	else:
		return false
	return true

func _set_stick_offset(offset: Vector2) -> void:
	_stick_offset = offset.limit_length(STICK_TRAVEL)
	var strength := _stick_offset.length() / STICK_TRAVEL
	movement = _stick_offset.normalized() * maxf(0.0, (strength - STICK_DEAD_ZONE) / (1.0 - STICK_DEAD_ZONE))
	queue_redraw()
