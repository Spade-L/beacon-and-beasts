extends Node3D
class_name BeaconController

const FallEffect := preload("res://scripts/beacon_fall_effect.gd")

@onready var light_rig: Node3D = $LightRig
@onready var search_light: SpotLight3D = $LightRig/SearchLight
@onready var tower_material: StandardMaterial3D = $Tower.material_override
@onready var lamp_material: StandardMaterial3D = $Lamp.material_override
@onready var range_disc: CylinderMesh = $LightRig/RangeDisc.mesh
@onready var range_fill: StandardMaterial3D = $LightRig/RangeDisc.material_override
@onready var range_edge: StandardMaterial3D = $LightRig/RangeRing.material_override
@onready var slow_aura: CPUParticles3D = $LightRig/SlowAura
@onready var falling_particles: FallEffect = $LightRig/FallEffect

func _ready() -> void:
	var height := search_light.position.y
	search_light.spot_angle = rad_to_deg(atan(range_disc.top_radius / height))
	search_light.spot_range = Vector2(height, range_disc.top_radius).length()

func reset_aim(world: WorldController) -> void:
	set_aim(world.light_start.global_position, world)

func move_aim(direction: Vector3, distance: float, world: WorldController) -> void:
	set_aim(light_rig.global_position + direction * distance, world)

func patrol(elapsed: float, distance: float, world: WorldController) -> void:
	var extent := (world.farm_ground.mesh as PlaneMesh).size * 0.5
	var target := world.farm_ground.global_position + Vector3(
		sin(elapsed * 0.22) * extent.x, 0.0, sin(elapsed * 0.34) * extent.y
	)
	set_aim(light_rig.global_position.move_toward(target, distance), world)

func set_aim(target: Vector3, world: WorldController) -> void:
	light_rig.global_position = world.limit_light_position(target, range_disc.top_radius)

func is_point_lit(point: Vector3, world: WorldController) -> bool:
	if world.is_spawn_safe(point):
		return false
	var offset := point - light_rig.global_position
	var radius := range_disc.top_radius
	return Vector2(offset.x, offset.z).length_squared() <= radius * radius + 0.00002

func is_creature_lit(creature: CreatureController, world: WorldController) -> bool:
	var point := creature.global_position
	if not is_point_lit(point, world) or world.is_in_shelter(point, creature.can_hide):
		return false
	return not world.is_creature_in_shadow(search_light.global_position, creature.body.global_position)

func apply_colors(tower_color: Color, light_color: Color) -> void:
	tower_material.albedo_color = tower_color
	lamp_material.albedo_color = light_color
	lamp_material.emission = light_color
	search_light.light_color = light_color
	range_fill.albedo_color = Color(light_color, range_fill.albedo_color.a)
	range_edge.albedo_color = Color(light_color, range_edge.albedo_color.a)
	range_edge.emission = light_color
	$LightRig/RangeLabel.modulate = light_color.lightened(0.22)

func set_slow_effect(active: bool) -> void:
	slow_aura.visible = active
	slow_aura.emitting = active

func set_fall_effect(effect: String) -> void:
	falling_particles.set_effect(effect)
