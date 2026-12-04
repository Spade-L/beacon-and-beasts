extends SubViewportContainer
class_name CreaturePreview

@export var interactive := true
@onready var viewport: SubViewport = $SubViewport
@onready var animal: CreatureController = $SubViewport/Creature
@onready var camera: Camera3D = $SubViewport/Camera
@onready var stand: MeshInstance3D = $SubViewport/Stand

var _dragging := false
var _pitch := 0.16
var _distance := 3.8

func _ready() -> void:
	animal.species_label.hide()
	animal.get_node("GroundShadow").visible = interactive
	stand.visible = interactive
	mouse_filter = MOUSE_FILTER_STOP if interactive else MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = CURSOR_DRAG if interactive else CURSOR_ARROW
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if interactive else SubViewport.UPDATE_DISABLED
	set_process(interactive)
	visibility_changed.connect(_refresh_render)
	_update_camera()

func set_species(species_index: int, body_color: Color = Color.TRANSPARENT) -> void:
	animal.set_kind(species_index)
	if body_color.a > 0.0:
		animal.apply_colors(body_color, LevelData.SPECIES[species_index]["accent"])
	animal.scale = Vector3.ONE * (1.0 if interactive else 0.88)
	animal.rotation.y = -0.55
	_dragging = false
	_refresh_render()

func _refresh_render() -> void:
	_dragging = false
	if not interactive and is_visible_in_tree():
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _process(delta: float) -> void:
	if is_visible_in_tree():
		animal.animate_idle(delta)
		if not _dragging:
			animal.rotate_y(delta * 0.48)

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = event.pressed
				accept_event()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var multiplier := 0.88 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14
					_distance = clampf(_distance * multiplier, 2.5, 6.2)
					_update_camera()
					accept_event()
	elif event is InputEventMouseMotion:
		_dragging = _dragging and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if _dragging:
			animal.rotate_y(event.relative.x * 0.012)
			_pitch = clampf(_pitch - event.relative.y * 0.009, -0.04, 0.70)
			_update_camera()
			accept_event()

func _update_camera() -> void:
	var target := Vector3(0, 0.93 if interactive else 0.78, 0)
	camera.position = target + Vector3(0, sin(_pitch), -cos(_pitch)) * _distance
	camera.look_at(target)
