class_name AIChairRacer
extends CharacterBody3D

signal finished_race(racer_ref: AIChairRacer, finish_time: float)

const CustomizationScript = preload("res://scripts/customization_manager.gd")
const VisualBuilderScript = preload("res://scripts/racer_visual_builder.gd")

var racer_name: String = "AI Racer"
var char_id: String = "boss"
var chair_id: String = "office_chair"

var track_progress: float = 0.0
var is_racing: bool = false
var is_finished: bool = false
var finish_time: float = 0.0

var base_cruise_speed: float = 15.2
var _current_speed: float = 0.0
var _lane_offset: float = 0.0
var _target_lane: float = 0.0
var _lane_timer: float = 0.0
var _rubber_bias: float = 0.0
var _turbo_timer: float = 0.0
var _was_in_curve: bool = false
var _time: float = 0.0
var _heading_yaw: float = 0.0
var _prev_yaw: float = 0.0
var _bank_deg: float = 0.0
var _pitch_deg: float = 0.0
var _air_spin_deg: float = 0.0
var _last_y: float = 0.0

var _track_manager: Node3D = null
var _player_ref: Node3D = null

var _visual_root: Node3D = null
var _exec_chair: Node3D = null
var _worker_body: Node3D = null
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _arm_left: Node3D = null
var _arm_right: Node3D = null
var _tie_pivot: Node3D = null
var _hip_left: Node3D = null
var _hip_right: Node3D = null
var _knee_left: Node3D = null
var _knee_right: Node3D = null
var _caster_wheels: Array[MeshInstance3D] = []
var _base_worker_y: float = 0.48
var _base_worker_z: float = -0.02
var _base_worker_pitch: float = 0.0
var _base_hip_pitch: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	_build_racer_rig()


func configure(
	p_name: String,
	p_char_id: String,
	p_chair_id: String,
	p_speed: float,
	p_lane: float,
	p_start_dist: float,
	p_track_manager: Node3D,
	p_player: Node3D
) -> void:
	racer_name = p_name
	char_id = p_char_id
	chair_id = p_chair_id
	base_cruise_speed = p_speed
	_lane_offset = p_lane
	_target_lane = p_lane
	track_progress = p_start_dist
	_track_manager = p_track_manager
	_player_ref = p_player
	if is_inside_tree():
		_apply_character_visuals()
		_snap_to_spine(true)


func start_race() -> void:
	is_racing = true
	is_finished = false
	finish_time = 0.0
	_time = 0.0
	_turbo_timer = 0.0
	_was_in_curve = false
	_current_speed = base_cruise_speed * 0.92


func _build_racer_rig() -> void:
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.55
	col.shape = sph
	col.position = Vector3(0.0, 0.65, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_exec_chair = Node3D.new()
	_exec_chair.name = "ExecutiveChair"
	_visual_root.add_child(_exec_chair)

	_worker_body = Node3D.new()
	_worker_body.name = "WorkerBody"
	_worker_body.position = Vector3(0.0, 0.48, -0.02)
	_visual_root.add_child(_worker_body)

	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.14, 0.06)
	_worker_body.add_child(_torso_pivot)

	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.52, -0.02)
	_torso_pivot.add_child(_head_pivot)

	_arm_left = Node3D.new()
	_arm_left.name = "ArmLeftPivot"
	_arm_left.position = Vector3(-0.24, 0.36, -0.02)
	_torso_pivot.add_child(_arm_left)

	_arm_right = Node3D.new()
	_arm_right.name = "ArmRightPivot"
	_arm_right.position = Vector3(0.24, 0.36, -0.02)
	_torso_pivot.add_child(_arm_right)

	_tie_pivot = Node3D.new()
	_tie_pivot.name = "TiePivot"
	_tie_pivot.position = Vector3(0.0, 0.42, -0.115)
	_torso_pivot.add_child(_tie_pivot)

	_hip_left = Node3D.new()
	_hip_left.name = "HipLeftPivot"
	_hip_left.position = Vector3(-0.11, 0.04, 0.02)
	_worker_body.add_child(_hip_left)

	_knee_left = Node3D.new()
	_knee_left.name = "KneeLeftPivot"
	_knee_left.position = Vector3(0.0, 0.0, -0.34)
	_hip_left.add_child(_knee_left)

	_hip_right = Node3D.new()
	_hip_right.name = "HipRightPivot"
	_hip_right.position = Vector3(0.11, 0.04, 0.02)
	_worker_body.add_child(_hip_right)

	_knee_right = Node3D.new()
	_knee_right.name = "KneeRightPivot"
	_knee_right.position = Vector3(0.0, 0.0, -0.34)
	_hip_right.add_child(_knee_right)

	_apply_character_visuals()
	_snap_to_spine(true)


func _apply_character_visuals() -> void:
	if _visual_root == null:
		return
	var res: Dictionary = VisualBuilderScript.apply_selection(_visual_root, char_id, chair_id)
	_exec_chair = res.get("executive_chair", _visual_root.get_node_or_null("ExecutiveChair")) as Node3D
	_worker_body = res.get("worker_body", _visual_root.get_node_or_null("WorkerBody")) as Node3D
	if is_instance_valid(_worker_body):
		_torso_pivot = _worker_body.get_node_or_null("TorsoPivot") as Node3D
		_hip_left = _worker_body.get_node_or_null("HipLeftPivot") as Node3D
		_hip_right = _worker_body.get_node_or_null("HipRightPivot") as Node3D
		if is_instance_valid(_torso_pivot):
			_head_pivot = _torso_pivot.get_node_or_null("HeadPivot") as Node3D
			_arm_left = _torso_pivot.get_node_or_null("ArmLeftPivot") as Node3D
			_arm_right = _torso_pivot.get_node_or_null("ArmRightPivot") as Node3D
			_tie_pivot = _torso_pivot.get_node_or_null("TiePivot") as Node3D
		if is_instance_valid(_hip_left):
			_knee_left = _hip_left.get_node_or_null("KneeLeftPivot") as Node3D
		if is_instance_valid(_hip_right):
			_knee_right = _hip_right.get_node_or_null("KneeRightPivot") as Node3D
	var wheels: Variant = res.get("casters", [])
	_caster_wheels.clear()
	if wheels is Array:
		for w: Variant in wheels:
			if w is MeshInstance3D:
				_caster_wheels.append(w as MeshInstance3D)
	_base_worker_y = float(res.get("base_worker_y", 0.48))
	_base_worker_z = float(res.get("base_worker_z", -0.02))
	_base_worker_pitch = float(res.get("base_worker_pitch", 0.0))
	_base_hip_pitch = float(res.get("base_hip_pitch", 0.0))
	if is_instance_valid(_worker_body):
		_worker_body.position = Vector3(0.0, _base_worker_y, _base_worker_z)
		_worker_body.rotation_degrees = Vector3(_base_worker_pitch, 0.0, 0.0)
	if is_instance_valid(_hip_left):
		_hip_left.rotation_degrees = Vector3(_base_hip_pitch, 4.0, 3.0)
	if is_instance_valid(_hip_right):
		_hip_right.rotation_degrees = Vector3(_base_hip_pitch, -4.0, -3.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if _track_manager == null or not _track_manager.has_method("get_spine_sample_at"):
		return

	if not is_racing:
		_update_idle_pose(delta)
		return

	var total_len: float = float(_track_manager.call("get_total_track_length"))
	var sample_now: Dictionary = _track_manager.call("get_spine_sample_at", track_progress)
	var sample_ahead: Dictionary = _track_manager.call("get_spine_sample_at", track_progress + 14.0)
	var yaw_diff: float = angle_difference(float(sample_now["yaw"]), float(sample_ahead["yaw"]))
	var in_curve: bool = absf(yaw_diff) > 0.16

	# Trigger AI Drift Mini-Turbo coming out of corners
	if _was_in_curve and not in_curve and not is_finished:
		_turbo_timer = 1.15
	_was_in_curve = in_curve
	if _turbo_timer > 0.0:
		_turbo_timer = maxf(_turbo_timer - delta, 0.0)

	# Smart lane selection: cut inside apex on curves, race tightly on straights
	_lane_timer -= delta
	if in_curve:
		var apex_lane: float = clampf(-signf(yaw_diff) * 2.35 + sin(_time * 1.1 + float(get_instance_id() % 5)) * 0.45, -3.2, 3.2)
		_target_lane = apex_lane
	elif _lane_timer <= 0.0:
		_lane_timer = randf_range(1.2, 2.4)
		_target_lane = randf_range(-2.9, 2.9)
		if _player_ref != null and _track_manager.has_meta("player_spine_progress"):
			var p_prog: float = float(_track_manager.get_meta("player_spine_progress", 0.0))
			var d_gap: float = track_progress - p_prog
			if d_gap > 0.5 and d_gap < 10.0:
				# Rival slightly ahead defends the racing line
				var right_now := Vector3(cos(float(sample_now["yaw"])), 0.0, -sin(float(sample_now["yaw"])))
				var p_lat: float = (_player_ref.global_position - (sample_now["pos"] as Vector3)).dot(right_now)
				_target_lane = clampf(p_lat + randf_range(-0.55, 0.55), -3.1, 3.1)
	_lane_offset = lerpf(_lane_offset, _target_lane, clampf((3.2 if in_curve else 2.2) * delta, 0.0, 1.0))

	# Competitive rubber-banding: catch up strongly when behind, hold lead firmly when ahead
	var target_spd: float = base_cruise_speed
	if is_finished:
		target_spd = 7.5
	elif _player_ref != null and _track_manager.has_method("get_progress_along_spine"):
		var player_prog: float = float(_track_manager.get_meta("player_spine_progress", 0.0))
		var gap: float = player_prog - track_progress # + if player is ahead
		var desired_bias: float = clampf(gap * 0.085, 0.0, 4.6) if gap >= 0.0 else clampf(gap * 0.025, -0.75, 0.0)
		_rubber_bias = lerpf(_rubber_bias, desired_bias, clampf(3.2 * delta, 0.0, 1.0))
		target_spd += _rubber_bias + sin(_time * 1.4 + float(get_instance_id() % 7)) * 0.45

	# Cornering & downhill gravity momentum + corner-exit Mini-Turbo
	var tang_now: Vector3 = sample_now["tangent"]
	if tang_now.y < -0.04:
		target_spd += clampf(-tang_now.y * 10.0, 0.0, 3.2)
	if in_curve:
		target_spd *= 0.985
	if _turbo_timer > 0.0:
		target_spd += 3.0

	_current_speed = lerpf(_current_speed, target_spd, clampf(5.5 * delta, 0.0, 1.0))
	var max_runoff: float = maxf(total_len + 18.0, 50.0)
	track_progress = minf(track_progress + _current_speed * delta, max_runoff)

	if not is_finished and total_len > 10.0 and track_progress >= total_len:
		is_finished = true
		finish_time = _time
		finished_race.emit(self, finish_time)

	_snap_to_spine(false, delta)


func _snap_to_spine(instant: bool, delta: float = 0.016) -> void:
	if _track_manager == null or not _track_manager.has_method("get_spine_sample_at"):
		return
	var sample: Dictionary = _track_manager.call("get_spine_sample_at", track_progress)
	var center: Vector3 = sample["pos"]
	var tang: Vector3 = sample["tangent"]
	var target_yaw: float = float(sample["yaw"])
	var is_vent: bool = bool(sample.get("is_vent", false))
	var is_meeting: bool = bool(sample.get("is_meeting", false))

	var right_xz := Vector3(cos(target_yaw), 0.0, -sin(target_yaw))
	var lateral: float = _lane_offset
	if is_vent:
		lateral *= 0.35
	elif is_meeting:
		lateral = clampf(lateral, -2.15, 2.15)
	var world_pos: Vector3 = center + right_xz * lateral

	if instant:
		global_position = world_pos
		_heading_yaw = target_yaw
		_prev_yaw = target_yaw
		_last_y = world_pos.y
		_visual_root.basis = Basis(Quaternion.from_euler(Vector3(0.0, _heading_yaw, 0.0)))
		return

	global_position = global_position.lerp(world_pos, clampf(16.0 * delta, 0.0, 1.0))
	var prev_yaw: float = _heading_yaw
	_heading_yaw = lerp_angle(_heading_yaw, target_yaw, clampf(10.0 * delta, 0.0, 1.0))
	var turn_rate: float = angle_difference(_heading_yaw, prev_yaw) / maxf(delta, 0.001)

	# Visual lean, slope pitch, and celebratory spin over big floor jumps
	var y_vel: float = (world_pos.y - _last_y) / maxf(delta, 0.001)
	_last_y = world_pos.y
	var target_bank: float = clampf(turn_rate * 16.0 + (_lane_offset - _target_lane) * 4.5, -24.0, 24.0)
	var target_pitch: float = clampf(rad_to_deg(asin(clampf(tang.y, -0.5, 0.5))), -20.0, 20.0)
	_bank_deg = lerpf(_bank_deg, target_bank, clampf(9.0 * delta, 0.0, 1.0))
	_pitch_deg = lerpf(_pitch_deg, target_pitch, clampf(9.0 * delta, 0.0, 1.0))
	if absf(y_vel) > 5.0:
		_air_spin_deg = wrapf(_air_spin_deg + 320.0 * delta, 0.0, 360.0)
	else:
		_air_spin_deg = lerpf(_air_spin_deg, 0.0 if _air_spin_deg < 180.0 else 360.0, clampf(12.0 * delta, 0.0, 1.0))

	var q := Quaternion.from_euler(Vector3(
		deg_to_rad(_pitch_deg),
		_heading_yaw + deg_to_rad(_air_spin_deg),
		deg_to_rad(_bank_deg)
	))
	_visual_root.basis = Basis(_visual_root.basis.get_rotation_quaternion().slerp(q, clampf(14.0 * delta, 0.0, 1.0)))

	# Roll wheels & animate curved humanoid seated racing pose
	var wheel_spin: float = (_current_speed * delta) / 0.038
	for w: MeshInstance3D in _caster_wheels:
		w.rotation.x -= wheel_spin

	var blend: float = clampf(10.0 * delta, 0.0, 1.0)
	_torso_pivot.rotation_degrees.x = lerpf(_torso_pivot.rotation_degrees.x, -6.5 if not is_finished else 8.0, blend)
	_torso_pivot.rotation_degrees.z = lerpf(_torso_pivot.rotation_degrees.z, _bank_deg * 0.65, blend)
	_head_pivot.rotation_degrees.y = lerpf(_head_pivot.rotation_degrees.y, clampf(turn_rate * 12.0, -22.0, 22.0), blend)
	_arm_left.rotation_degrees = _arm_left.rotation_degrees.lerp(Vector3(12.0 + sin(_time * 8.0) * 6.0, 0.0, -14.0 if not is_finished else -75.0), blend)
	_arm_right.rotation_degrees = _arm_right.rotation_degrees.lerp(Vector3(12.0 + cos(_time * 8.0) * 6.0, 0.0, 14.0 if not is_finished else 75.0), blend)
	_tie_pivot.rotation_degrees.x = lerpf(_tie_pivot.rotation_degrees.x, -clampf(_current_speed * 1.4, 5.0, 38.0), blend)
	_tie_pivot.rotation_degrees.z = lerpf(_tie_pivot.rotation_degrees.z, -_bank_deg * 0.7, blend)


func _update_idle_pose(delta: float) -> void:
	var bob: float = sin(_time * 2.8 + float(get_instance_id() % 5)) * 0.014
	_worker_body.position.y = lerpf(_worker_body.position.y, _base_worker_y + bob, clampf(8.0 * delta, 0.0, 1.0))
	_head_pivot.rotation_degrees.y = sin(_time * 1.6) * 8.0
