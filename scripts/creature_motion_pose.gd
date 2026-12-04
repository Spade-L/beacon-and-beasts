extends RefCounted

var root: Node3D
var head_parts: Array[MeshInstance3D] = []
var wings: Array[MeshInstance3D] = []
var arms: Array[MeshInstance3D] = []
var feet: Array[MeshInstance3D] = []
var tail: MeshInstance3D
var form := ""
var _rest: Dictionary[Node3D, Transform3D] = {}
var _time := 0.0
var _stride := 0.0
var _walk_blend := 0.0

func capture_rest(species_form: String) -> void:
	form = species_form
	_rest.clear()
	for part in head_parts + wings + arms + feet + [tail]:
		_rest[part] = part.transform
	reset()

func reset(phase := 0.0) -> void:
	_time = phase
	_stride = 0.0
	_walk_blend = 0.0
	root.transform = Transform3D.IDENTITY
	for part in _rest:
		part.transform = _rest[part]

func update(delta: float, distance := 0.0) -> bool:
	_time += delta
	var previous_stride := _stride
	_stride += distance * 9.0
	var moving := distance > 0.0005
	_walk_blend = lerpf(_walk_blend, 1.0 if moving else 0.0, 1.0 - exp(-delta * 13.0))
	var idle := 1.0 - _walk_blend
	var t := _time
	var rise := 0.0
	var tilt := Vector3.ZERO
	var stretch := 0.0
	var head_offset := Vector3.ZERO
	var flap := 0.0
	var tail_wag := 0.0
	var arm_wave := 0.0

	match form:
		"chicken":
			var peck := pow(maxf(0.0, sin(t * 4.2)), 8.0)
			head_offset = Vector3(sin(t * 2.3) * 0.07, -peck * 0.30, -peck * 0.20)
			tilt.x = -peck * 0.13
		"duck":
			var wobble := sin(t * 3.8)
			tilt.z = wobble * 0.13
			stretch = sin(t * 7.6) * 0.048
			tail_wag = sin(t * 12.0) * 0.33
		"goose":
			head_offset = Vector3(sin(t * 2.1) * 0.17, sin(t * 2.9) * 0.14, -maxf(0.0, sin(t * 2.9)) * 0.16)
			tilt.y = sin(t * 1.45) * 0.16
		"otter":
			var bounce := sin(t * 5.0)
			rise = maxf(0.0, bounce) * 0.19
			stretch = bounce * 0.15
			tilt.z = sin(t * 2.5) * 0.08
			tail_wag = sin(t * 5.6) * 0.36
		"swallow":
			var flutter := pow(maxf(0.0, sin(t * 3.4)), 4.0)
			rise = flutter * 0.19
			tilt.z = sin(t * 19.0) * flutter * 0.16
			flap = sin(t * 25.0) * flutter * 0.60
			tail_wag = sin(t * 8.0) * 0.15
		"mantis":
			tilt.z = sin(t * 2.2) * 0.16
			head_offset.x = sin(t * 3.2) * 0.10
			arm_wave = sin(t * 5.0) * 0.72
		"eagle":
			var opening := pow(maxf(0.0, sin(t * 1.9)), 3.0)
			flap = opening * 0.72 - sin(t * 4.0) * 0.12
			head_offset.x = sin(t * 2.6) * 0.09
			tilt.x = sin(t * 1.9) * 0.07
		"elk":
			head_offset.y = sin(t * 2.4) * 0.16
			head_offset.z = -maxf(0, sin(t * 2.4)) * 0.12
			tilt.x = sin(t * 2.4) * 0.11
			stretch = sin(t * 2.4) * 0.055
		"wild_goose":
			var honk := pow(maxf(0.0, sin(t * 3.1)), 5.0)
			head_offset = Vector3(0, honk * 0.17, -honk * 0.25)
			flap = sin(t * 10.0) * honk * 0.44
			tilt.x = -honk * 0.10

	var gait := sin(_stride)
	var travel_rise := absf(gait) * 0.10
	var hop_started := false
	if form == "mantis":
		travel_rise = sin(fposmod(_stride, TAU) * 0.5) * 0.40
		hop_started = moving and (is_zero_approx(previous_stride) or floori(previous_stride / TAU) != floori(_stride / TAU))
	root.position.y = rise * idle + travel_rise * _walk_blend
	root.rotation = tilt * idle + Vector3(-0.08, 0.0, gait * 0.10) * _walk_blend
	root.scale = Vector3(1.0 - stretch * 0.37, 1.0 + stretch, 1.0 - stretch * 0.37).lerp(Vector3.ONE, _walk_blend)
	for part in head_parts:
		part.position = _rest[part].origin + head_offset * idle
	_restore_and_rotate(tail, Vector3.UP, tail_wag * idle)
	for index in range(feet.size()):
		var phase := _stride + index * PI
		feet[index].position = _rest[feet[index]].origin + Vector3(0, maxf(0.0, sin(phase)) * 0.17, cos(phase) * 0.24) * _walk_blend
		_restore_and_rotate(wings[index], Vector3.BACK, flap * (1.0 if index == 0 else -1.0) * idle)
		_restore_and_rotate(arms[index], Vector3.RIGHT, arm_wave * (1.0 if index == 0 else -1.0) * idle)
	return hop_started

func _restore_and_rotate(part: Node3D, axis: Vector3, amount: float) -> void:
	part.transform = _rest[part]
	part.rotate(axis, amount)
