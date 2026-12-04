extends SubViewportContainer

@onready var field: WorldController = $SubViewport/World
@onready var field_camera: Camera3D = $SubViewport/PreviewCamera
@onready var field_beacon: BeaconController = $SubViewport/World/Beacon
@onready var fleeing_creature: CreatureController = $SubViewport/World/Creature
@onready var viewport: SubViewport = $SubViewport

var _elapsed := 0.0
var _animal_origins: Array[Vector3] = []
var _animals: Array[CreatureController] = []

func _ready() -> void:
	field.apply_level(0)
	field_camera.make_current()
	field_beacon.light_rig.visible = true
	field_beacon.get_node("LightRig/RangeLabel").hide()
	var starts := [
		Vector3(-1.0, 0.0, -7.6),
		Vector3(1.8, 0.0, -4.3),
		Vector3(3.0, 0.0, -6.5),
		Vector3(5.8, 0.0, 2.8)
	]
	var species := [1, 0, 2, 3]
	for index in range(species.size()):
		var node_name := "Creature" if index == 0 else "Creature%d" % (index + 1)
		var node := field.get_node(node_name) as CreatureController
		node.spawn_index = index
		node.set_kind(species[index])
		node.global_position = starts[index]
		node.apply_colors(
			[Color("#efe4d0"), Color("#82b9c4"), Color("#dfac61"), Color("#83ae55")][index],
			LevelData.SPECIES[species[index]]["accent"]
		)
		node.species_label.hide()
		_animal_origins.append(starts[index])
		_animals.append(node)
	fleeing_creature.scale = Vector3.ONE * 0.90
	_update_field_chase()
	set_active(false)

func set_active(active: bool) -> void:
	set_process(active)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED

func set_appearance(tower_color: Color, light_color: Color, effect: String) -> void:
	field_beacon.apply_colors(tower_color, light_color)
	field_beacon.set_fall_effect(effect)

func _process(delta: float) -> void:
	_elapsed += delta
	_update_field_chase(delta)

func _update_field_chase(delta := 0.0) -> void:
	for index in range(_animals.size()):
		var animal := _animals[index]
		var previous := animal.global_position
		var phase := _elapsed * (0.74 + index * 0.09) + index * 1.47
		animal.position = _animal_origins[index] + (_chase_position(phase) if index == 0 else Vector3(sin(phase) * 1.1, 0.0, cos(phase) * 0.72))
		animal.rotation.y = atan2(-cos(phase) * (3.1 if index == 0 else 1.1), sin(phase) * (1.9 if index == 0 else 0.72))
		if delta > 0.0:
			animal.animate_motion(delta, previous)
	var light_position := _animal_origins[0] + _chase_position(_elapsed * 0.74 - 0.9)
	field_beacon.set_aim(light_position, field)
	var focus := light_position.lerp(fleeing_creature.global_position, 0.40) + Vector3.UP * 0.33
	field_camera.global_position = focus + Vector3(-2.8, 3.15, 6.45)
	field_camera.look_at(focus, Vector3.UP)

func _chase_position(phase: float) -> Vector3:
	return Vector3(sin(phase) * 3.1, 0.0, cos(phase) * 1.9)
