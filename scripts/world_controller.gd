extends Node3D
class_name WorldController

const CHAPTER_LAYOUTS: Array[PackedScene] = [
	preload("res://scenes/chapters/01_field_paths.tscn"),
	preload("res://scenes/chapters/02_blossom_grove.tscn"),
	preload("res://scenes/chapters/03_bamboo_channels.tscn"),
	preload("res://scenes/chapters/04_wheat_lanes.tscn"),
	preload("res://scenes/chapters/05_drying_yard.tscn"),
	preload("res://scenes/chapters/06_lotus_garden.tscn"),
	preload("res://scenes/chapters/07_orchard.tscn"),
	preload("res://scenes/chapters/08_corn_maze.tscn"),
	preload("res://scenes/chapters/09_stone_pasture.tscn"),
	preload("res://scenes/chapters/10_woodyard.tscn"),
	preload("res://scenes/chapters/11_snowy_barn.tscn"),
	preload("res://scenes/chapters/12_frozen_farm.tscn"),
]

@onready var farm_ground: MeshInstance3D = $FarmGround
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var soft_sun: DirectionalLight3D = $SoftSun
@onready var spawn_points: Node3D = $AnimalSpawn/SpawnPoints
@onready var animal_spawn: Marker3D = $AnimalSpawn
@onready var safe_zone: MeshInstance3D = $AnimalSpawn/SafeZone
@onready var farm_goal: MeshInstance3D = $FarmGoal
@onready var light_start: Marker3D = $LightStart
@onready var _layout: Node3D = $Chapter1
@onready var obstacles: Node3D = _layout.get_node("Obstacles")
@onready var shelters: Node3D = _layout.get_node("Shelters")
@onready var weed_patches: Node3D = _layout.get_node("WeedPatches")
@onready var _beacon: BeaconController = $Beacon
@onready var _crop_rows: Node3D = $FarmCropRows

const NAVIGATION_CLEARANCE := 0.75
const NAVIGATION_SEARCH_RADIUS := 5
const SHELTER_INTERIOR := 1.18
const SHELTER_DOOR_HALF_WIDTH := 0.98
var _small_creature_grid := AStarGrid2D.new()
var _large_creature_grid := AStarGrid2D.new()
var chapter_index := -1
var time_of_day := LevelData.DayPeriod.DAY
var _path_blockers: Array[CollisionShape3D] = []
var _light_blockers: Array[CollisionShape3D] = []

func get_spawn_position(index: int) -> Vector3:
	var marker := spawn_points.get_child(posmod(index, spawn_points.get_child_count())) as Marker3D
	var point := to_local(marker.global_position)
	return point

func constrain_creature(point: Vector3) -> Vector3:
	return _clamp_to_ground(point, 0.9)

func _clamp_to_ground(point: Vector3, inset := 0.0) -> Vector3:
	var margin := (farm_ground.mesh as PlaneMesh).size * 0.5 - Vector2.ONE * inset
	var center := farm_ground.global_position
	point.x = clampf(point.x, center.x - margin.x, center.x + margin.x)
	point.z = clampf(point.z, center.z - margin.y, center.z + margin.y)
	return point

func resolve_creature_move(previous: Vector3, target: Vector3, can_hide: bool) -> Vector3:
	target = constrain_creature(target)
	if _can_creature_step(previous, target, can_hide):
		return target
	var horizontal_step := constrain_creature(Vector3(target.x, previous.y, previous.z))
	if _can_creature_step(previous, horizontal_step, can_hide):
		return horizontal_step
	var vertical_step := constrain_creature(Vector3(previous.x, previous.y, target.z))
	if _can_creature_step(previous, vertical_step, can_hide):
		return vertical_step
	return previous

func find_creature_path(start: Vector3, destination: Vector3, can_hide: bool) -> PackedVector3Array:
	destination = constrain_creature(destination)
	if _is_creature_segment_clear(start, destination, can_hide):
		return PackedVector3Array([destination])
	if _small_creature_grid.region.size == Vector2i.ZERO:
		_build_creature_navigation()
	var grid := _small_creature_grid if can_hide else _large_creature_grid
	var start_cell := _nearest_navigation_cell(grid, start, can_hide)
	var end_cell := _nearest_navigation_cell(grid, destination, can_hide)
	if not grid.region.has_point(start_cell) or not grid.region.has_point(end_cell):
		return PackedVector3Array()
	var cells := grid.get_id_path(start_cell, end_cell)
	if cells.is_empty():
		return PackedVector3Array()

	var waypoints := PackedVector3Array()
	var anchor := start
	var last_visible := start
	for cell in cells:
		var point := Vector3(cell.x, start.y, cell.y)
		if not _is_creature_segment_clear(anchor, point, can_hide):
			waypoints.append(last_visible)
			anchor = last_visible
		last_visible = point
	if not _is_creature_segment_clear(anchor, destination, can_hide):
		waypoints.append(last_visible)
	waypoints.append(destination)
	return waypoints

func _build_creature_navigation() -> void:
	var minimum := constrain_creature(Vector3(-INF, 0.0, -INF))
	var maximum := constrain_creature(Vector3(INF, 0.0, INF))
	var corner := Vector2i(ceili(minimum.x), ceili(minimum.z))
	var far_corner := Vector2i(floori(maximum.x) + 1, floori(maximum.z) + 1)
	var region := Rect2i(corner, far_corner - corner)
	for grid in [_small_creature_grid, _large_creature_grid]:
		grid.region = region
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()

	var blockers := _path_blockers.duplicate()
	for shelter in shelters.get_children():
		blockers.append(shelter.get_node("Cover") as CollisionShape3D)
	for z in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var cell := Vector2i(x, z)
			var point := Vector3(x, minimum.y, z)
			for blocker in blockers:
				if _inside_box(point, blocker, NAVIGATION_CLEARANCE):
					_small_creature_grid.set_point_solid(cell)
					break
			var near_spawn := _inside_disc(point, safe_zone, NAVIGATION_CLEARANCE)
			_large_creature_grid.set_point_solid(cell, _small_creature_grid.is_point_solid(cell) or near_spawn)

func _nearest_navigation_cell(grid: AStarGrid2D, point: Vector3, can_hide: bool) -> Vector2i:
	var center := Vector2i(roundi(point.x), roundi(point.z))
	var nearest := grid.region.end
	var nearest_distance := INF
	for z in range(center.y - NAVIGATION_SEARCH_RADIUS, center.y + NAVIGATION_SEARCH_RADIUS + 1):
		for x in range(center.x - NAVIGATION_SEARCH_RADIUS, center.x + NAVIGATION_SEARCH_RADIUS + 1):
			var cell := Vector2i(x, z)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell):
				continue
			var candidate := Vector3(x, point.y, z)
			var distance := point.distance_squared_to(candidate)
			if distance < nearest_distance and _is_creature_segment_clear(point, candidate, can_hide):
				nearest = cell
				nearest_distance = distance
	return nearest

func _can_creature_step(previous: Vector3, target: Vector3, can_hide: bool) -> bool:
	# Large animals spawn inside the safe area and must be able to leave it.
	if not can_hide and is_spawn_safe(target) and not is_spawn_safe(previous):
		return false
	return not _is_shelter_wall(target, can_hide) and not _is_blocked_by_path(previous, target)

func _is_creature_segment_clear(start: Vector3, finish: Vector3, can_hide: bool) -> bool:
	if _is_blocked_by_path(start, finish):
		return false
	if not can_hide and not is_spawn_safe(start):
		var from := safe_zone.to_local(start)
		var to := safe_zone.to_local(finish)
		var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Vector2(from.x, from.z), Vector2(to.x, to.z))
		var radius := (safe_zone.mesh as CylinderMesh).top_radius
		if closest.length_squared() <= radius * radius:
			return false
	for shelter in shelters.get_children():
		var volume := shelter.get_node("Cover") as CollisionShape3D
		var from := volume.to_local(start)
		var to := volume.to_local(finish)
		var start_2d := Vector2(from.x, from.z)
		var finish_2d := Vector2(to.x, to.z)
		var size := (volume.shape as BoxShape3D).size
		var half := Vector2(size.x, size.z) * 0.5
		if not _crosses_rectangle(start_2d, finish_2d, -half, half):
			continue
		if not can_hide:
			return false
		if _crosses_rectangle(start_2d, finish_2d, -half, Vector2(half.x, -SHELTER_INTERIOR)):
			return false
		if _crosses_rectangle(start_2d, finish_2d, Vector2(SHELTER_INTERIOR, -half.y), Vector2(half.x, SHELTER_INTERIOR)):
			return false
		if _crosses_rectangle(start_2d, finish_2d, Vector2(-half.x, -half.y), Vector2(-SHELTER_INTERIOR, SHELTER_INTERIOR)):
			return false
		if _crosses_rectangle(start_2d, finish_2d, Vector2(SHELTER_DOOR_HALF_WIDTH, SHELTER_INTERIOR), half):
			return false
		if _crosses_rectangle(start_2d, finish_2d, Vector2(-half.x, SHELTER_INTERIOR), Vector2(-SHELTER_DOOR_HALF_WIDTH, half.y)):
			return false
	return true

func _crosses_rectangle(start: Vector2, finish: Vector2, minimum: Vector2, maximum: Vector2) -> bool:
	var entry := 0.0
	var exit := 1.0
	for axis in range(2):
		var delta := finish[axis] - start[axis]
		if is_zero_approx(delta):
			if start[axis] < minimum[axis] or start[axis] > maximum[axis]:
				return false
			continue
		var near := (minimum[axis] - start[axis]) / delta
		var far := (maximum[axis] - start[axis]) / delta
		entry = maxf(entry, minf(near, far))
		exit = minf(exit, maxf(near, far))
		if entry > exit:
			return false
	return true

func limit_light_position(point: Vector3, light_radius: float) -> Vector3:
	point = _clamp_to_ground(point)
	point.y = global_position.y
	var center := Vector2(safe_zone.global_position.x, safe_zone.global_position.z)
	var offset := Vector2(point.x, point.z) - center
	var clearance := (safe_zone.mesh as CylinderMesh).top_radius + light_radius
	if offset.length_squared() < clearance * clearance:
		var direction := Vector2.RIGHT if offset.is_zero_approx() else offset.normalized()
		var edge := center + direction * clearance
		point.x = edge.x
		point.z = edge.y
	return point

func is_spawn_safe(point: Vector3) -> bool:
	return _inside_disc(point, safe_zone)

func has_reached_farm(point: Vector3) -> bool:
	return _inside_disc(point, farm_goal)

func is_in_shelter(point: Vector3, can_hide: bool) -> bool:
	if not can_hide:
		return false
	for shelter in shelters.get_children():
		if _inside_box(point, shelter.get_node("Cover") as CollisionShape3D):
			return true
	for patch in weed_patches.get_children():
		if _inside_box(point, patch.get_node("Concealment") as CollisionShape3D):
			return true
	return false

func nearest_shelter_position(point: Vector3) -> Vector3:
	var nearest := point
	var nearest_distance := INF
	for collection in [shelters, weed_patches]:
		for shelter in collection.get_children():
			var destination: Vector3 = shelter.to_global(Vector3(0.0, 0.0, 1.25)) if collection == shelters else shelter.global_position
			destination.y = point.y
			var distance := point.distance_squared_to(destination)
			if distance < nearest_distance:
				nearest = destination
				nearest_distance = distance
	return nearest

func is_creature_in_shadow(light_position: Vector3, point: Vector3) -> bool:
	for blocker in _light_blockers:
		if _crosses_blocker(light_position, point, blocker):
			return true
	for shelter in shelters.get_children():
		var from: Vector3 = shelter.to_local(light_position)
		var to: Vector3 = shelter.to_local(point)
		# Shelter models share a roof and three walls. The front remains open.
		for part_name in ["Roof", "BackWall", "LeftWall", "RightWall"]:
			var part := shelter.get_node(part_name) as MeshInstance3D
			var size := (part.mesh as BoxMesh).size * part.scale
			var bounds := AABB(part.position - size * 0.5, size)
			if bounds.has_point(to) or bounds.intersects_segment(from, to) != null:
				return true
	return false

func find_light_escape_path(point: Vector3, can_hide: bool) -> PackedVector3Array:
	var center := _beacon.light_rig.global_position
	center.y = point.y
	var away := center.direction_to(point)
	if away.is_zero_approx():
		away = point.direction_to(Vector3(farm_goal.global_position.x, point.y, farm_goal.global_position.z))
	var exit_radius := _beacon.range_disc.top_radius + 0.25
	var cover := nearest_shelter_position(point)
	if point.distance_squared_to(cover) < 9.0 and not point.is_equal_approx(cover):
		var cover_path := find_creature_path(point, cover, can_hide)
		if not cover_path.is_empty():
			return cover_path
	for angle in [0.0, PI / 3.0, -PI / 3.0]:
		var exit_point := constrain_creature(center + away.rotated(Vector3.UP, angle) * exit_radius)
		if center.distance_squared_to(exit_point) >= exit_radius * exit_radius - 0.00001 and _is_creature_segment_clear(point, exit_point, can_hide):
			return PackedVector3Array([exit_point])
	return PackedVector3Array()

func _is_blocked_by_path(previous: Vector3, target: Vector3) -> bool:
	var start := previous + Vector3.UP * 0.45
	var finish := target + Vector3.UP * 0.45
	if start.is_equal_approx(finish):
		return false
	for blocker in _path_blockers:
		if _crosses_blocker(start, finish, blocker):
			return true
	return false

func _crosses_blocker(start: Vector3, finish: Vector3, volume: CollisionShape3D) -> bool:
	var half_size := (volume.shape as BoxShape3D).size * 0.5
	var bounds := AABB(-half_size, half_size * 2.0)
	var local_start := volume.to_local(start)
	var local_finish := volume.to_local(finish)
	return bounds.has_point(local_start) or bounds.intersects_segment(local_start, local_finish) != null

func _inside_box(point: Vector3, volume: CollisionShape3D, padding := 0.0) -> bool:
	var local_point := volume.to_local(point)
	var half_size := (volume.shape as BoxShape3D).size * 0.5
	return absf(local_point.x) <= half_size.x + padding and absf(local_point.z) <= half_size.z + padding

func _is_shelter_wall(point: Vector3, can_hide: bool) -> bool:
	for shelter in shelters.get_children():
		var volume := shelter.get_node("Cover") as CollisionShape3D
		var local_point := volume.to_local(point)
		var half_size := (volume.shape as BoxShape3D).size * 0.5
		if absf(local_point.x) > half_size.x or absf(local_point.z) > half_size.z:
			continue
		var inside := absf(local_point.x) < SHELTER_INTERIOR and local_point.z > -SHELTER_INTERIOR and local_point.z < SHELTER_INTERIOR
		var at_open_door := absf(local_point.x) < SHELTER_DOOR_HALF_WIDTH and local_point.z >= SHELTER_INTERIOR
		if not can_hide and (inside or at_open_door):
			return true
		if not inside and not at_open_door:
			return true
	return false

func _inside_disc(point: Vector3, disc: MeshInstance3D, padding := 0.0) -> bool:
	var offset := disc.to_local(point)
	var radius := (disc.mesh as CylinderMesh).top_radius + padding
	return Vector2(offset.x, offset.z).length_squared() <= radius * radius

func set_round_ambience(active: bool) -> void:
	var ambience := _layout.get_node_or_null("RoundAmbience") as AudioStreamPlayer3D
	if ambience == null:
		return
	if active:
		var loop := ambience.stream as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		ambience.play()
	else:
		ambience.stop()

func set_time_of_day(period: int) -> void:
	time_of_day = clampi(period, 0, LevelData.DAY_PERIOD_NAMES.size() - 1)
	var level: Dictionary = LevelData.LEVELS[maxi(chapter_index, 0)]
	var sky: Color = level["sky"]
	var ground: Color = level["ground"]
	var environment := world_environment.environment
	var ground_material := farm_ground.material_override as StandardMaterial3D
	match time_of_day:
		LevelData.DayPeriod.DAY:
			soft_sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
			soft_sun.light_color = Color("#ffe1af")
			soft_sun.light_energy = 1.15
			environment.background_color = sky.lerp(Color("#86bfcf"), 0.70)
			environment.ambient_light_color = Color(0.6, 0.68, 0.78)
			environment.ambient_light_energy = 0.44
			ground_material.albedo_color = ground
		LevelData.DayPeriod.DUSK:
			soft_sun.rotation_degrees = Vector3(-17.0, 34.0, 0.0)
			soft_sun.light_color = Color("#ff9569")
			soft_sun.light_energy = 0.70
			environment.background_color = sky.lerp(Color("#ba706a"), 0.64)
			environment.ambient_light_color = Color("#c68a82")
			environment.ambient_light_energy = 0.40
			ground_material.albedo_color = ground.darkened(0.14)
		LevelData.DayPeriod.NIGHT:
			soft_sun.rotation_degrees = Vector3(-13.0, -142.0, 0.0)
			soft_sun.light_color = Color("#98b5ef")
			soft_sun.light_energy = 0.37
			environment.background_color = Color("#111a34").lerp(sky, 0.16)
			environment.ambient_light_color = Color("#7d93bc")
			environment.ambient_light_energy = 0.36
			ground_material.albedo_color = ground.darkened(0.25)

func apply_level(index: int) -> void:
	if chapter_index == index:
		return
	if index != 0 or chapter_index >= 0:
		remove_child(_layout)
		_layout.queue_free()
		_layout = CHAPTER_LAYOUTS[index].instantiate() as Node3D
		add_child(_layout)
	chapter_index = index
	obstacles = _layout.get_node("Obstacles")
	shelters = _layout.get_node("Shelters")
	weed_patches = _layout.get_node("WeedPatches")
	animal_spawn.global_position = _layout.get_node("Spawn").global_position
	farm_goal.global_position = _layout.get_node("Goal").global_position
	_crop_rows.global_position = Vector3(farm_goal.global_position.x, global_position.y, farm_goal.global_position.z)
	_beacon.global_position = _layout.get_node("Tower").global_position
	light_start.global_position = _layout.get_node("LightStart").global_position
	_beacon.reset_aim(self)

	_path_blockers.clear()
	_light_blockers.clear()
	for obstacle in obstacles.get_children():
		var blocker := obstacle.get_node("Blocker") as CollisionShape3D
		_path_blockers.append(blocker)
		if obstacle.is_in_group("blocks_light"):
			_light_blockers.append(blocker)
	_small_creature_grid = AStarGrid2D.new()
	_large_creature_grid = AStarGrid2D.new()
	set_time_of_day(time_of_day)
