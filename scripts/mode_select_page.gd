extends Control

signal mode_chosen(mode: String)
signal back_requested

const BAND_EDGE := 0.8660254
const FADE_TIME := 0.30
const LABEL_SIZE := Vector2(470.0, 124.0)
const BeaconPreview := preload("res://scripts/beacon_preview.gd")

@onready var _multi: BeaconPreview = $MultiplayerPreview
@onready var _solo: MenuChase = $SoloPreview/Viewport/Chase
@onready var _solo_viewport: SubViewport = $SoloPreview/Viewport
@onready var _back_button: Button = $BackButton
@onready var _multi_material: ShaderMaterial = $MultiplayerPreview.material
@onready var _solo_material: ShaderMaterial = $SoloPreview.material
@onready var _description: Control = $Description
@onready var _description_material: ShaderMaterial = $Description.material
@onready var _title: Label = $Description/Title
@onready var _body: Label = $Description/Body

var highlighted_mode := ""
var _pressed_mode := ""
var _transition: Tween

func _ready() -> void:
	_multi.field_camera.h_offset = 2.8
	_multi.field_camera.v_offset = -1.1
	_solo.camera.h_offset = -2.3
	_solo.camera.v_offset = 1.2
	_multi_material.set_shader_parameter("boundary", BAND_EDGE)
	_solo_material.set_shader_parameter("boundary", BAND_EDGE)
	resized.connect(_position_description)
	visibility_changed.connect(_update_visibility)
	_back_button.pressed.connect(back_requested.emit)
	_position_description()
	_update_visibility()

func _update_visibility() -> void:
	var active := is_visible_in_tree()
	_multi.set_active(active)
	_solo.set_active(active)
	_solo_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if _transition:
		_transition.kill()
	highlighted_mode = ""
	_pressed_mode = ""
	_title.text = ""
	_body.text = ""
	_description_material.set_shader_parameter("reveal", 0.0)
	_multi_material.set_shader_parameter("shade", 0.14)
	_solo_material.set_shader_parameter("shade", 0.14)
	mouse_default_cursor_shape = CURSOR_ARROW

func _position_description() -> void:
	_description.size = LABEL_SIZE
	_description.pivot_offset = LABEL_SIZE * 0.5
	_description.position = (size - LABEL_SIZE) * 0.5
	_description.rotation = atan2(-size.y, size.x)

func _mode_at(point: Vector2) -> String:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return ""
	var uv := point / size
	var diagonal := uv.x + uv.y
	if diagonal < BAND_EDGE:
		return "online"
	if diagonal > 2.0 - BAND_EDGE:
		return "solo"
	return ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mode := _mode_at(event.position)
		mouse_default_cursor_shape = CURSOR_ARROW if mode.is_empty() else CURSOR_POINTING_HAND
		if not mode.is_empty():
			_highlight(mode)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mode := _mode_at(event.position)
		if event.pressed:
			_pressed_mode = mode
			if not mode.is_empty():
				_highlight(mode)
		elif not mode.is_empty() and mode == _pressed_mode:
			mode_chosen.emit(mode)
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_LEFT, KEY_UP: _highlight("online")
		KEY_RIGHT, KEY_DOWN: _highlight("solo")
		KEY_ENTER, KEY_KP_ENTER:
			if highlighted_mode.is_empty():
				_highlight("solo")
			mode_chosen.emit(highlighted_mode)
		KEY_ESCAPE: back_requested.emit()
		_: return
	get_viewport().set_input_as_handled()

func handle_gamepad_button(button: JoyButton) -> bool:
	match button:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP: _highlight("online")
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN: _highlight("solo")
		JOY_BUTTON_A:
			mode_chosen.emit("solo" if highlighted_mode.is_empty() else highlighted_mode)
		JOY_BUTTON_B: back_requested.emit()
		_: return false
	return true

func _highlight(mode: String) -> void:
	if mode == highlighted_mode:
		return
	highlighted_mode = mode
	if _transition:
		_transition.kill()
	_transition = create_tween().set_parallel()
	var is_multi := mode == "online"
	_transition.tween_property(_multi_material, "shader_parameter/shade", 0.0 if is_multi else 0.62, FADE_TIME)
	_transition.tween_property(_solo_material, "shader_parameter/shade", 0.62 if is_multi else 0.0, FADE_TIME)
	if _title.text.is_empty():
		_set_description(mode)
		_transition.tween_property(_description_material, "shader_parameter/reveal", 1.0, FADE_TIME)
	else:
		_transition.tween_property(_description_material, "shader_parameter/reveal", 0.0, FADE_TIME * 0.65)
		_transition.chain().tween_callback(_set_description.bind(mode))
		_transition.chain().tween_property(_description_material, "shader_parameter/reveal", 1.0, FADE_TIME)

func _set_description(mode: String) -> void:
	if mode == "online":
		_title.text = "局域网联机"
		_body.text = "在同一局域网开房，支持 1–5 人。\n可分别操控灯塔与生物，空位由 AI 补齐。"
	else:
		_title.text = "单人游戏"
		_body.text = "独自选择灯塔或生物阵营。\n操控灯光守住农田，或带领小队躲避追光。"
