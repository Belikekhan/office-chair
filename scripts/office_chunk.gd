class_name OfficeChunk
extends Node3D

const CHUNK_LENGTH: float = 20.0
const LANES: Array[float] = [-2.5, 0.0, 2.5]

const OBSTACLE_LOW_SCENE: PackedScene = preload("res://scenes/ObstacleLow.tscn")
const OBSTACLE_OVERHEAD_SCENE: PackedScene = preload("res://scenes/ObstacleOverhead.tscn")
const OBSTACLE_TALL_SCENE: PackedScene = preload("res://scenes/ObstacleTall.tscn")
const COFFEE_CUP_SCENE: PackedScene = preload("res://scenes/CoffeeCup.tscn")

@onready var spawn_root: Node3D = $SpawnRoot


func clear_spawns() -> void:
	for child: Node in spawn_root.get_children():
		child.queue_free()


func populate(is_safe: bool, difficulty: float) -> void:
	clear_spawns()
	if is_safe:
		# Put a welcoming line of 3 coffee cups in the center lane on the 2nd safe chunk
		if randf() < 0.7:
			_spawn_coffee_line(1, -6.0, -14.0, 3, 0.85)
		return

	# Two obstacle rows per 20m chunk: z = -5.0 and z = -15.0
	_spawn_row(-5.0, difficulty)
	_spawn_row(-15.0, difficulty)


func _spawn_row(z_pos: float, difficulty: float) -> void:
	var pattern_count: int = 6 if difficulty > 0.25 else 5
	var pattern: int = randi() % pattern_count

	match pattern:
		0:
			# 1 Tall Blocker + 1 Low + 1 Open (with coffee in open lane)
			var lanes: Array[int] = [0, 1, 2]
			lanes.shuffle()
			_spawn_obstacle(OBSTACLE_TALL_SCENE, lanes[0], z_pos)
			_spawn_obstacle(OBSTACLE_LOW_SCENE, lanes[1], z_pos)
			_spawn_coffee_line(lanes[2], z_pos + 1.8, z_pos - 1.8, 3, 0.85)
		1:
			# 2 Tall Blockers + 1 Open lane (risk/reward coffee trail)
			var lanes: Array[int] = [0, 1, 2]
			lanes.shuffle()
			_spawn_obstacle(OBSTACLE_TALL_SCENE, lanes[0], z_pos)
			_spawn_obstacle(OBSTACLE_TALL_SCENE, lanes[1], z_pos)
			_spawn_coffee_line(lanes[2], z_pos + 2.0, z_pos - 2.0, 3, 0.85)
		2:
			# Full-width Overhead AC Ducts across all 3 lanes (requires recline)
			for lane_idx: int in range(3):
				_spawn_obstacle(OBSTACLE_OVERHEAD_SCENE, lane_idx, z_pos)
			var reward_lane: int = randi() % 3
			_spawn_coffee_line(reward_lane, z_pos + 1.2, z_pos - 1.2, 2, 0.45)
		3:
			# Low hurdles across all 3 lanes (requires jump) + high coffee reward
			for lane_idx: int in range(3):
				_spawn_obstacle(OBSTACLE_LOW_SCENE, lane_idx, z_pos)
			var jump_lane: int = randi() % 3
			_spawn_coffee(jump_lane, z_pos, 1.75)
		4:
			# 1 Tall + 1 Overhead + 1 Open
			var lanes: Array[int] = [0, 1, 2]
			lanes.shuffle()
			_spawn_obstacle(OBSTACLE_TALL_SCENE, lanes[0], z_pos)
			_spawn_obstacle(OBSTACLE_OVERHEAD_SCENE, lanes[1], z_pos)
			_spawn_coffee_line(lanes[2], z_pos + 1.5, z_pos - 1.5, 2, 0.85)
			if randf() < 0.65:
				_spawn_coffee(lanes[1], z_pos, 0.45)
		5:
			# Mixed triple: 1 Tall + 1 Overhead + 1 Low (both Overhead & Low are solvable)
			var lanes: Array[int] = [0, 1, 2]
			lanes.shuffle()
			_spawn_obstacle(OBSTACLE_TALL_SCENE, lanes[0], z_pos)
			_spawn_obstacle(OBSTACLE_OVERHEAD_SCENE, lanes[1], z_pos)
			_spawn_obstacle(OBSTACLE_LOW_SCENE, lanes[2], z_pos)
			_spawn_coffee(lanes[2], z_pos, 1.75)


func _spawn_obstacle(scene: PackedScene, lane_idx: int, z_pos: float) -> void:
	var obs: Node3D = scene.instantiate() as Node3D
	obs.position = Vector3(LANES[lane_idx], 0.0, z_pos)
	spawn_root.add_child(obs)


func _spawn_coffee(lane_idx: int, z_pos: float, y_pos: float) -> void:
	var cup: Node3D = COFFEE_CUP_SCENE.instantiate() as Node3D
	cup.position = Vector3(LANES[lane_idx], y_pos, z_pos)
	spawn_root.add_child(cup)


func _spawn_coffee_line(lane_idx: int, z_start: float, z_end: float, count: int, y_pos: float) -> void:
	if count <= 1:
		_spawn_coffee(lane_idx, z_start, y_pos)
		return
	for i: int in range(count):
		var t: float = float(i) / float(count - 1)
		var z_val: float = lerpf(z_start, z_end, t)
		_spawn_coffee(lane_idx, z_val, y_pos)
