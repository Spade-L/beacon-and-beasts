extends Control
class_name FactionPage

signal faction_chosen(role: String)
signal back_requested

const ChaseScript := preload("res://scripts/menu_chase.gd")
const BeaconPreview := preload("res://scripts/beacon_preview.gd")

@onready var creature_chase: ChaseScript = $LeftPreview/SubViewport/Chase
@onready var beacon_preview: BeaconPreview = $RightPreview
@onready var left_viewport: SubViewport = $LeftPreview/SubViewport
@onready var left_dim: ColorRect = $LeftDim
@onready var right_dim: ColorRect = $RightDim
@onready var left_border: Panel = $LeftBorder
@onready var right_border: Panel = $RightBorder
@onready var left_button: Button = $LeftFooter/Select
@onready var right_button: Button = $RightFooter/Select

var selected_role := "creature"

func _ready() -> void:
	left_button.pressed.connect(func() -> void: faction_chosen.emit("creature"))
	right_button.pressed.connect(func() -> void: faction_chosen.emit("beacon"))
	$BackButton.pressed.connect(func() -> void: back_requested.emit())
	creature_chase.animal.set_kind(1)
	creature_chase.animal.apply_colors(Color("#eee4cd"), Color("#cf8353"))
	creature_chase.animal.scale = Vector3.ONE * 1.25
	creature_chase.tower.apply_colors(Color("#306c70"), Color("#e5a85b"))
	creature_chase.tower.get_node("LightRig/RangeLabel").hide()
	_update_selection()
	set_preview_active(false)

func set_preview_active(active: bool) -> void:
	creature_chase.set_active(active)
	var mode := SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	left_viewport.render_target_update_mode = mode
	beacon_preview.set_active(active)

func set_selected(role: String) -> void:
	if role not in ["creature", "beacon"]:
		return
	selected_role = role
	_update_selection()

func confirm_selection() -> void:
	faction_chosen.emit(selected_role)

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventMouseMotion:
		var mouse: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if Rect2(Vector2.ZERO, size).has_point(mouse):
			set_selected("creature" if mouse.x < size.x * 0.5 else "beacon")

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		set_selected("creature" if event.position.x < size.x * 0.5 else "beacon")
		accept_event()
		confirm_selection()

func _update_selection() -> void:
	var creature_selected := selected_role == "creature"
	left_dim.visible = not creature_selected
	right_dim.visible = creature_selected
	left_border.visible = creature_selected
	right_border.visible = not creature_selected
	left_button.modulate = Color.WHITE if creature_selected else Color(0.66, 0.66, 0.66)
	right_button.modulate = Color(0.66, 0.66, 0.66) if creature_selected else Color.WHITE

