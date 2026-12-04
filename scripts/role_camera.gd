extends Camera3D
class_name RoleCamera

var focus_point := Vector3.ZERO
var orbit_yaw := -0.35
var orbit_pitch := deg_to_rad(22.0)
@export var mouse_sensitivity := 0.003

func orbit_mouse(motion: Vector2) -> void:
	orbit_yaw = wrapf(orbit_yaw - motion.x * mouse_sensitivity, -PI, PI)
	orbit_pitch = clampf(orbit_pitch - motion.y * mouse_sensitivity, deg_to_rad(10.0), deg_to_rad(62.0))

func reset_orbit() -> void:
	orbit_yaw = -0.35
	orbit_pitch = deg_to_rad(22.0)

func movement_direction(input: Vector2) -> Vector3:
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, orbit_yaw)

func update_role_view(role: String, light_position: Vector3, creature_position: Vector3, delta: float) -> void:
	var view_basis := Basis.from_euler(Vector3(-orbit_pitch, orbit_yaw, 0.0))
	var target_point := creature_position + Vector3.UP * 1.25
	var target_position := target_point + view_basis.z * 4.0
	var target_fov := 58.0
	if role == "beacon":
		target_fov = 62.0
		target_point = light_position + Vector3.UP * 0.45
		target_position = target_point + view_basis.z * 5.5 + Vector3(0, 1.4, 0)
	var blend := 1.0 if delta <= 0.0 else minf(1.0, delta * 7.0)
	global_position = global_position.lerp(target_position, blend)
	focus_point = focus_point.lerp(target_point, blend)
	fov = lerpf(fov, target_fov, blend)
	look_at(focus_point, Vector3.UP)
