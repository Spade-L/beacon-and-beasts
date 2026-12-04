extends Node3D
class_name MenuChase

@export var character_closeup := false

@onready var animal: CreatureController = $Goose
@onready var tower: BeaconController = $Tower
@onready var beam: MeshInstance3D = $Beam
@onready var camera: Camera3D = $Camera
@onready var lamp: MeshInstance3D = $Tower/Lamp

var _time := 0.0

func _ready() -> void:
	animal.set_kind(2)
	animal.apply_colors(Color("#f1e7d2"), Color("#d78a3e"))
	animal.species_label.hide()
	animal.scale = Vector3.ONE * 1.4
	tower.get_node("LightRig/RangeLabel").hide()
	_update_chase()

func set_active(active: bool) -> void:
	visible = active
	set_process(active)
	if active:
		camera.make_current()

func _process(delta: float) -> void:
	var previous := animal.global_position
	_time += delta
	_update_chase()
	animal.leave_movement_dust(previous)

func _update_chase() -> void:
	var stride := _time * 11.5
	var run := _run_position(_time)
	animal.position = run + Vector3.UP * absf(sin(stride)) * 0.09
	animal.rotation = Vector3(0.13, -1.13 + sin(_time * 1.25) * 0.28, sin(stride) * 0.075)
	for index in range(animal.feet.size()):
		var phase := stride + index * PI
		animal.feet[index].position.y = 0.14 + maxf(sin(phase), 0.0) * 0.20
		animal.feet[index].position.z = -0.06 + cos(phase) * 0.29

	var light_target := to_global(_run_position(_time - 0.50) + Vector3(-1.35, 0.0, 0.56))
	tower.light_rig.global_position = light_target
	var beam_axis := lamp.global_position - light_target
	beam.global_position = light_target + beam_axis * 0.5
	beam.global_basis = Basis(Quaternion(Vector3.UP, beam_axis.normalized())).scaled_local(Vector3(1.0, beam_axis.length(), 1.0))

	if character_closeup:
		camera.position = run + Vector3(3.25, 1.35, -5.4)
		camera.look_at(to_global(run + Vector3(-0.5, 0.82, 0.45)))
	else:
		camera.position = Vector3(3.4, 0.38, -6.3) + Vector3(run.x * 0.43, 0.0, run.z * 0.34)
		camera.look_at(to_global(Vector3(3.0 + (run.x - 1.2) * 0.7, 1.04, 0.0)))

func _run_position(time: float) -> Vector3:
	return Vector3(1.2 + sin(time * 0.81) * 1.25, 0, -0.35 + sin(time * 1.23) * 0.55)
