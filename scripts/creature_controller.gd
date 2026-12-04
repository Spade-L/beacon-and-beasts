extends Node3D
class_name CreatureController

const MotionPose := preload("res://scripts/creature_motion_pose.gd")
const CALLS := {
	"duck": preload("res://sound/ducks-quacking-to-each-other.wav"),
	"chicken": preload("res://sound/jarredgibb__chicken-buck-2-96khz.wav"),
	"goose": preload("res://sound/antique98__a-squeaking-goose.wav"),
	"swallow": preload("res://sound/dobroide__20090531swallow00.wav"),
	"eagle": preload("res://sound/soundmary__eagle-owl.mp3"),
	"elk": preload("res://sound/gleith__moose_elk.mp3"),
	"wild_goose": preload("res://sound/nettioutside__wild-geese-in-the-netherlands-2.wav"),
}
const MOVEMENT_SOUNDS := {
	"mantis": preload("res://sound/727650__cjspellsfish__basic-retro-jump.wav"),
	"otter": preload("res://sound/sophiehall3535__bare-feet-light.wav"),
}

@onready var visual: Node3D = $Visual
@onready var round_sound: AudioStreamPlayer3D = $RoundSound
@onready var body: MeshInstance3D = $Visual/Body
@onready var head: MeshInstance3D = $Visual/Head
@onready var beak: MeshInstance3D = $Visual/Beak
@onready var body_material: StandardMaterial3D = $Visual/Body.material_override
@onready var beak_material: StandardMaterial3D = $Visual/Beak.material_override
@onready var wings: Array[MeshInstance3D] = [$Visual/WingLeft, $Visual/WingRight]
@onready var feet: Array[MeshInstance3D] = [$Visual/FootLeft, $Visual/FootRight]
@onready var ears: Array[MeshInstance3D] = [$Visual/EarLeft, $Visual/EarRight]
@onready var whiskers: Array[MeshInstance3D] = [$Visual/WhiskerLeft, $Visual/WhiskerRight]
@onready var antennae: Array[MeshInstance3D] = [$Visual/AntennaLeft, $Visual/AntennaRight]
@onready var antlers: Array[MeshInstance3D] = [$Visual/AntlerLeft, $Visual/AntlerRight]
@onready var muzzle: MeshInstance3D = $Visual/Muzzle
@onready var beak_mesh: MeshInstance3D = $Visual/Beak
@onready var tail: MeshInstance3D = $Visual/Tail
@onready var comb: MeshInstance3D = $Visual/Comb
@onready var neck: MeshInstance3D = $Visual/Neck
@onready var species_label: Label3D = $SpeciesLabel
@onready var mantis_arms: Array[MeshInstance3D] = [$Visual/MantisArmLeft, $Visual/MantisArmRight]
@onready var front_decorations: Array[MeshInstance3D] = [
	$Visual/EarLeft, $Visual/EarRight, $Visual/WhiskerLeft, $Visual/WhiskerRight, $Visual/AntennaLeft, $Visual/AntennaRight,
	$Visual/AntlerLeft, $Visual/AntlerRight, $Visual/Muzzle, $Visual/Beak, $Visual/Tail, $Visual/MantisArmLeft, $Visual/MantisArmRight,
	$Visual/Comb, $Visual/Neck
]

var spawn_position := LevelData.CREATURE_SPAWN
var spawn_index := 0
var species_index := 0
var species_scale := 0.6
var can_hide := true
var movement_style := "waddle"
var _ai_waypoints := PackedVector3Array()
var _ai_waypoint_index := 0
var _ai_path := PackedVector3Array()
var _evading_light := false
var _evade_until := 0.0
var _next_evade_at := 0.0
var _ai_blocked_time := 0.0
var _pose := MotionPose.new()
var _next_call_at := 0.0

func _ready() -> void:
	body_material = body_material.duplicate() as StandardMaterial3D
	beak_material = beak_material.duplicate() as StandardMaterial3D
	body.material_override = body_material
	head.material_override = body_material
	beak.material_override = beak_material
	for foot in feet:
		foot.material_override = beak_material
	_pose.root = visual
	_pose.head_parts.assign([head, beak_mesh, comb, neck, muzzle] + ears + whiskers + antennae + antlers)
	_pose.wings = wings
	_pose.arms = mantis_arms
	_pose.feet = feet
	_pose.tail = tail

func move_toward_goal(delta: float, elapsed: float, speed: float, is_lit: bool) -> void:
	var world := get_parent() as WorldController
	var goal := world.to_local(world.farm_goal.global_position)
	goal.y = position.y
	var direction := position.direction_to(goal)
	var wiggle := Vector3(sin(elapsed * 3.0) * 0.12, 0.0, cos(elapsed * 2.2) * 0.10)
	var actual_speed := speed * (0.48 if is_lit else 1.0)
	scale = Vector3.ONE * species_scale * (1.06 if is_lit else 1.0)
	var move_direction := (direction + wiggle).normalized()
	var previous := position
	position += move_direction * actual_speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-move_direction.x, -move_direction.z), delta * 5.0)
	position = get_parent().resolve_creature_move(previous, position, can_hide)

func set_ai_route(waypoints: PackedVector3Array) -> void:
	_ai_waypoints = waypoints
	_ai_waypoint_index = 0
	_ai_path.clear()
	_evading_light = false
	_evade_until = 0.0
	_next_evade_at = 0.0
	_ai_blocked_time = 0.0

func move_autonomously(delta: float, elapsed: float, speed: float, is_lit: bool, world: WorldController, light_multiplier := -1.0) -> void:
	if _evading_light and (elapsed >= _evade_until or _ai_path.is_empty()):
		_evading_light = false
		_ai_path.clear()
		_ai_blocked_time = 0.0
		_next_evade_at = elapsed + 2.0
	if is_lit and can_hide and not _evading_light and elapsed >= _next_evade_at:
		var escape_path := world.find_light_escape_path(global_position, can_hide)
		_next_evade_at = elapsed + 2.0
		if not escape_path.is_empty():
			_ai_path = escape_path
			_evading_light = true
			_evade_until = elapsed + 0.8
			_ai_blocked_time = 0.0
	if _ai_path.is_empty():
		_plan_next_ai_leg(world)
	if _ai_path.is_empty():
		return

	var move_speed := speed
	var sway := 0.0
	match movement_style:
		"peck":
			if fposmod(elapsed + float(spawn_index) * 0.37, 2.4) < 0.28:
				return
		"waddle", "slalom":
			sway = sin(elapsed * 2.6 + spawn_index) * 0.17
		"dash":
			move_speed *= 1.55 if fposmod(elapsed + spawn_index, 2.3) < 0.55 else 0.72
			sway = sin(elapsed * 2.0 + spawn_index) * 0.22
		"dart":
			move_speed *= 0.72
			sway = sin(elapsed * 3.5 + spawn_index) * 0.30
		"glide", "formation":
			sway = sin(elapsed * 0.75 + spawn_index) * 0.10
		"charge":
			move_speed *= 1.18
	if light_multiplier >= 0.0:
		move_speed *= light_multiplier
	elif is_lit:
		move_speed *= 0.55 if can_hide else 0.82

	var to_waypoint := _ai_path[0] - global_position
	var distance := to_waypoint.length()
	var direction := to_waypoint.normalized()
	var side := Vector3(-direction.z, 0.0, direction.x)
	var stride := minf(distance, move_speed * delta)
	var step := (direction + side * sway * clampf(distance - 0.4, 0.0, 1.0)).normalized() * stride
	var previous := global_position
	var next := world.resolve_creature_move(previous, previous + step, can_hide)
	if not next.is_equal_approx(previous + step):
		next = world.resolve_creature_move(previous, previous + direction * stride, can_hide)
	global_position = next
	_face_direction(direction, delta)
	if global_position.distance_squared_to(_ai_path[0]) < 0.0025:
		_ai_path.remove_at(0)
		_ai_blocked_time = 0.0
	elif global_position.distance_squared_to(previous) < stride * stride * 0.04:
		_ai_blocked_time += delta
		if _ai_blocked_time > 0.3:
			_ai_path.clear()
			_ai_blocked_time = 0.0
	else:
		_ai_blocked_time = 0.0

func _plan_next_ai_leg(world: WorldController) -> void:
	while _ai_waypoint_index < _ai_waypoints.size():
		var waypoint := _ai_waypoints[_ai_waypoint_index]
		if global_position.distance_squared_to(waypoint) >= 0.0025:
			_ai_path = world.find_creature_path(global_position, waypoint, can_hide)
			if not _ai_path.is_empty():
				return
		_ai_waypoint_index += 1

func move_with_direction(direction: Vector3, delta: float, speed: float) -> void:
	if direction.is_zero_approx():
		return
	direction = direction.normalized()
	var side := Vector3(-direction.z, 0.0, direction.x)
	match movement_style:
		"slalom":
			direction = (direction + side * sin(Time.get_ticks_msec() * 0.006 + spawn_index) * 0.22).normalized()
		"dart":
			direction = (direction + side * sin(Time.get_ticks_msec() * 0.009 + spawn_index) * 0.36).normalized()
	var previous := position
	position += direction * speed * delta
	_face_direction(direction, delta)
	position = get_parent().resolve_creature_move(previous, position, can_hide)

func _face_direction(direction: Vector3, delta: float) -> void:
	if not direction.is_zero_approx():
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(delta * 7.0, 1.0))

func reset_to_spawn() -> void:
	spawn_position = get_parent().get_spawn_position(spawn_index)
	spawn_position.y = 0.0
	position = spawn_position
	rotation.y = 0.0
	scale = Vector3.ONE * species_scale
	_pose.reset(float(spawn_index) * 0.47)
	$DustTrail.reset_spacing()

func return_to_spawn() -> void:
	reset_to_spawn()

func set_kind(kind: int) -> void:
	if not _pose.form.is_empty():
		_pose.reset()
	var species: Dictionary = LevelData.SPECIES[posmod(kind, LevelData.SPECIES.size())]
	species_index = posmod(kind, LevelData.SPECIES.size())
	var form: String = species["form"]
	round_sound.stream = MOVEMENT_SOUNDS.get(form, CALLS.get(form))
	species_label.text = species["name"]
	species_scale = 0.6 * float(species["size"])
	can_hide = bool(species["can_hide"])
	movement_style = str(species["movement"])
	body_material.albedo_color = species["body"]
	beak_material.albedo_color = species["accent"]
	head.material_override = body_material
	body.scale = Vector3.ONE
	head.position = Vector3(0.0, 1.28, -0.25)
	beak_mesh.scale = Vector3.ONE
	for wing in wings:
		wing.scale = Vector3(0.42, 0.17, 0.85)
	scale = Vector3.ONE * species_scale
	_set_visible(wings, form in ["swallow", "eagle", "goose", "wild_goose"])
	for decoration in front_decorations:
		decoration.visible = false
	var is_bird := form in ["duck", "chicken", "goose", "wild_goose", "swallow", "eagle"]
	beak_mesh.visible = is_bird
	_set_visible(feet, is_bird)
	match form:
		"duck":
			beak_mesh.scale = Vector3(1.55, 0.68, 1.2)
			body.scale = Vector3(1.1, 0.92, 1.18)
			_set_visible([tail], true)
		"chicken":
			comb.visible = true
			body.scale = Vector3(0.93, 0.92, 0.96)
		"goose":
			head.position = Vector3(0.0, 1.56, -0.32)
			neck.visible = true
			body.scale = Vector3(0.92, 1.0, 1.0)
		"wild_goose":
			head.position = Vector3(0.0, 1.68, -0.4)
			neck.visible = true
			body.scale = Vector3(1.16, 0.96, 1.0)
			for wing in wings:
				wing.scale = Vector3(0.55, 0.14, 1.15)
		"otter":
			_set_visible(ears, true)
			_set_visible(whiskers, true)
			muzzle.visible = true
			_set_visible([tail], true)
		"swallow":
			_set_visible([tail], true)
		"mantis":
			_set_visible(antennae, true)
			_set_visible(mantis_arms, true)
			body.scale = Vector3(0.8, 0.82, 1.45)
		"eagle":
			_set_visible(wings, true)
		"elk":
			_set_visible(ears, true)
			_set_visible(antlers, true)
			muzzle.visible = true
	beak_mesh.position = head.position + Vector3(0, -0.035, -0.39)
	_pose.capture_rest(form)

func animate_motion(delta: float, previous: Vector3, round_elapsed := -1.0) -> void:
	var distance := Vector2(global_position.x - previous.x, global_position.z - previous.z).length()
	var hop_started := _pose.update(delta, distance)
	leave_movement_dust(previous)
	if round_elapsed >= 0.0:
		_update_round_audio(round_elapsed, hop_started, distance > 0.0005)

func animate_idle(delta: float) -> void:
	_pose.update(delta)

func reset_round_audio() -> void:
	round_sound.stop()
	round_sound.stream_paused = false
	_next_call_at = 1.25 + spawn_index * 0.9

func _update_round_audio(elapsed: float, hop_started: bool, moving: bool) -> void:
	if round_sound.stream == null:
		return
	match _pose.form:
		"mantis":
			if hop_started:
				round_sound.play()
		"otter":
			if moving and not round_sound.playing:
				round_sound.play()
			elif not moving and round_sound.playing:
				round_sound.stop()
		_:
			if elapsed >= _next_call_at:
				round_sound.play()
				_next_call_at = elapsed + maxf(6.0, round_sound.stream.get_length() + 3.0) + spawn_index * 0.85

func set_stealthed(hidden: bool, show_to_player := false) -> void:
	visual.visible = not hidden or show_to_player
	species_label.visible = not hidden
	$GroundShadow.visible = not hidden
	$DustTrail.set_active(not hidden)
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.transparency = 0.72 if hidden and show_to_player else 0.0

func leave_movement_dust(previous: Vector3) -> void:
	$DustTrail.follow_motion(previous, global_position, scale.x)

func _set_visible(nodes: Array[MeshInstance3D], value: bool) -> void:
	for node in nodes:
		node.visible = value

func apply_colors(body_color: Color, beak_color: Color) -> void:
	body_material.albedo_color = body_color
	beak_material.albedo_color = beak_color

func _clamp_to_arena() -> void:
	position = get_parent().constrain_creature(position)
