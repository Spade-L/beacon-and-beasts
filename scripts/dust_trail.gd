extends Node3D

const PUFF := preload("res://scenes/dust_puff.tscn")
const POOL_LIMIT := 6
var _puffs: Array[CPUParticles3D] = []
var _next_puff := 0
var _travel := 0.0

func set_active(active: bool) -> void:
	visible = active
	if not active:
		_travel = 0.0
		for puff in _puffs:
			puff.emitting = false

func reset_spacing() -> void:
	_travel = 0.0

func follow_motion(previous: Vector3, current: Vector3, creature_scale: float) -> void:
	if not visible:
		return
	var motion := Vector3(current.x - previous.x, 0.0, current.z - previous.z)
	var distance := motion.length()
	if distance <= 0.001:
		return
	var spacing := clampf(creature_scale * 0.56, 0.29, 0.70)
	_travel += distance
	if _travel < spacing:
		return
	_travel = fmod(_travel, spacing)
	var direction := motion / distance
	var origin := Vector3(current.x, 0.05, current.z) - direction * (creature_scale * 0.43 + _travel)
	_emit_puff(origin, direction, creature_scale)

func _emit_puff(origin: Vector3, direction: Vector3, creature_scale: float) -> void:
	var puff: CPUParticles3D
	if _puffs.size() < POOL_LIMIT:
		puff = PUFF.instantiate() as CPUParticles3D
		add_child(puff)
		_puffs.append(puff)
	else:
		puff = _puffs[_next_puff]
		_next_puff = (_next_puff + 1) % POOL_LIMIT
	puff.global_position = origin
	puff.direction = Vector3(-direction.x, 0.55, -direction.z).normalized()
	var size_factor := clampf(creature_scale, 0.48, 1.42)
	puff.scale_amount_min = size_factor * 0.62
	puff.scale_amount_max = size_factor * 1.34
	puff.restart()
