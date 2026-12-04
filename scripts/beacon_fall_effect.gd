extends CPUParticles3D

var _meshes: Dictionary[String, Mesh]
var _effect := ""

func _ready() -> void:
	var dust := SphereMesh.new()
	dust.radius = 0.026
	dust.height = 0.052
	dust.radial_segments = 8
	dust.rings = 4
	dust.material = _material(Color("#ffdeac"))
	_meshes = {"dust": dust, "petals": _petal(), "snow": _snowflake()}

func set_effect(effect: String) -> void:
	if effect == _effect:
		return
	_effect = effect
	emitting = false
	visible = _meshes.has(effect)
	if not visible:
		return
	mesh = _meshes[effect]
	amount = 78 if effect == "dust" else 48
	scale_amount_min = 0.7
	scale_amount_max = 1.32
	angular_velocity_min = 0.0 if effect == "dust" else -90.0
	angular_velocity_max = 0.0 if effect == "dust" else 90.0
	angle_min = 0.0
	angle_max = 0.0 if effect == "dust" else 360.0
	emitting = true
	restart()

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material

func _petal() -> ArrayMesh:
	var outline := PackedVector2Array([
		Vector2(0.0, -0.11), Vector2(-0.047, -0.064), Vector2(-0.080, 0.008),
		Vector2(-0.068, 0.065), Vector2(-0.029, 0.081), Vector2(0.003, 0.060),
		Vector2(0.038, 0.081), Vector2(0.071, 0.051), Vector2(0.077, 0.010),
		Vector2(0.047, -0.060)
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material(Color("#ff99bf")))
	for index in range(outline.size()):
		var first := outline[index]
		var second := outline[(index + 1) % outline.size()]
		surface.add_vertex(Vector3(0.0, 0.0, 0.021))
		surface.add_vertex(Vector3(first.x, first.y, 0.0))
		surface.add_vertex(Vector3(second.x, second.y, 0.0))
	return surface.commit()

func _snowflake() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material(Color("#ecf8ff")))
	for index in range(6):
		var arm := Vector2.RIGHT.rotated(index * TAU / 6.0)
		_add_branch(surface, Vector2.ZERO, arm * 0.079)
		_add_branch(surface, arm * 0.049, arm * 0.064 + arm.orthogonal() * 0.021)
		_add_branch(surface, arm * 0.049, arm * 0.064 - arm.orthogonal() * 0.021)
	return surface.commit()

func _add_branch(surface: SurfaceTool, from: Vector2, to: Vector2) -> void:
	var width := from.direction_to(to).orthogonal() * 0.006
	for point: Vector2 in [from - width, from + width, to + width, from - width, to + width, to - width]:
		surface.add_vertex(Vector3(point.x, point.y, 0.0))
