class_name Player
extends CharacterBody3D

signal crashed
signal coffee_collected(points: int)

const LANES: Array[float] = [-2.5, 0.0, 2.5]
const NORMAL_HEIGHT: float = 1.8
const NORMAL_CENTER_Y: float = 0.9
const RECLINE_HEIGHT: float = 0.9
const RECLINE_CENTER_Y: float = 0.45

@export var lane_switch_speed: float = 15.0
@export var jump_velocity: float = 10.8
@export var gravity: float = 30.0
@export var recline_duration: float = 0.65
@export var recline_angle_deg: float = 65.0
@export var drift_tilt_deg: float = 16.0
@export var drift_swivel_deg: float = 18.0

var current_lane: int = 1
var is_reclining: bool = false
var recline_timer: float = 0.0
var is_alive: bool = true
var drift_tilt: float = 0.0
var drift_swivel: float = 0.0

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var visual_root: Node3D = $VisualRoot
@onready var task_chair: Node3D = $VisualRoot/TaskChair
@onready var recline_pivot: Node3D = $VisualRoot/ReclinePivot
@onready var seated_worker: Node3D = $VisualRoot/ReclinePivot/SeatedWorker
@onready var wheel_particles: GPUParticles3D = $WheelParticles
@onready var crash_paper_particles: GPUParticles3D = $CrashPaperParticles


func _ready() -> void:
	collision_layer = 1
	collision_mask = 8
	_apply_standing_hitbox()
	position.x = LANES[current_lane]
	_setup_chair_and_worker()


func _setup_chair_and_worker() -> void:
	# Reparent the chair's upper swivel assembly into ReclinePivot so the 5-star caster base
	# stays flat on the floor while seat, backrest, armrests, and worker recline together.
	var swivel: Node3D = task_chair.find_child("swivel", true, false) as Node3D
	if swivel != null:
		swivel.reparent(recline_pivot, true)

	var anim_player: AnimationPlayer = seated_worker.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player != null:
		anim_player.stop()

	var skeleton: Skeleton3D = seated_worker.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return

	var hips_idx: int = skeleton.find_bone("Hips")
	if hips_idx >= 0:
		var rest_pos: Vector3 = skeleton.get_bone_pose_position(hips_idx)
		skeleton.set_bone_pose_position(hips_idx, Vector3(rest_pos.x, 0.54, -0.02))

	_set_bone_rot(skeleton, "Spine", Vector3.RIGHT, 5.0)
	_set_bone_rot(skeleton, "Spine1", Vector3.RIGHT, 4.0)

	# Legs seated forward with knees bent down
	var l_upleg: int = skeleton.find_bone("LeftUpLeg")
	if l_upleg >= 0:
		skeleton.set_bone_pose_rotation(
			l_upleg,
			Quaternion(Vector3.RIGHT, deg_to_rad(-84.0)) * Quaternion(Vector3.FORWARD, deg_to_rad(5.0))
		)
	var r_upleg: int = skeleton.find_bone("RightUpLeg")
	if r_upleg >= 0:
		skeleton.set_bone_pose_rotation(
			r_upleg,
			Quaternion(Vector3.RIGHT, deg_to_rad(-84.0)) * Quaternion(Vector3.FORWARD, deg_to_rad(-5.0))
		)
	_set_bone_rot(skeleton, "LeftLeg", Vector3.RIGHT, 84.0)
	_set_bone_rot(skeleton, "RightLeg", Vector3.RIGHT, 84.0)

	# Arms lowered from T-pose and resting forward on the chair armrests
	var l_arm: int = skeleton.find_bone("LeftArm")
	if l_arm >= 0:
		skeleton.set_bone_pose_rotation(
			l_arm,
			Quaternion(Vector3.UP, deg_to_rad(-18.0)) * Quaternion(Vector3.FORWARD, deg_to_rad(-65.0))
		)
	var r_arm: int = skeleton.find_bone("RightArm")
	if r_arm >= 0:
		skeleton.set_bone_pose_rotation(
			r_arm,
			Quaternion(Vector3.UP, deg_to_rad(18.0)) * Quaternion(Vector3.FORWARD, deg_to_rad(65.0))
		)
	_set_bone_rot(skeleton, "LeftForeArm", Vector3.UP, -62.0)
	_set_bone_rot(skeleton, "RightForeArm", Vector3.UP, 62.0)
	skeleton.force_update_all_bone_transforms()


func _set_bone_rot(skeleton: Skeleton3D, bone_name: String, axis: Vector3, angle_deg: float) -> void:
	var idx: int = skeleton.find_bone(bone_name)
	if idx >= 0:
		skeleton.set_bone_pose_rotation(idx, Quaternion(axis, deg_to_rad(angle_deg)))


func _unhandled_input(event: InputEvent) -> void:
	if not is_alive:
		return

	if event.is_action_pressed("move_left"):
		_switch_lane(-1)
	elif event.is_action_pressed("move_right"):
		_switch_lane(1)
	elif event.is_action_pressed("jump"):
		_try_jump()
	elif event.is_action_pressed("recline"):
		_start_recline()


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	# Recline timer countdown
	if is_reclining:
		recline_timer -= delta
		if recline_timer <= 0.0:
			_end_recline()

	# Smooth 3-lane X interpolation
	var target_x: float = LANES[current_lane]
	position.x = lerpf(position.x, target_x, clampf(lane_switch_speed * delta, 0.0, 1.0))

	# Chair drift & swivel juice
	drift_tilt = lerpf(drift_tilt, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	drift_swivel = lerpf(drift_swivel, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	visual_root.rotation_degrees.z = drift_tilt
	visual_root.rotation_degrees.y = drift_swivel

	# Smooth recline backrest + seated worker tilt (65 deg backward)
	var target_recline_x: float = recline_angle_deg if is_reclining else 0.0
	recline_pivot.rotation_degrees.x = lerpf(
		recline_pivot.rotation_degrees.x,
		target_recline_x,
		clampf(18.0 * delta, 0.0, 1.0)
	)

	# Gravity & floor movement
	if not is_on_floor():
		velocity.y -= gravity * delta

	move_and_slide()

	if position.y < 0.0:
		position.y = 0.0
		velocity.y = maxf(velocity.y, 0.0)

	# Wheel sparks / scuff trail intensifies during lane drifts
	var is_grounded: bool = is_on_floor() or position.y <= 0.02
	wheel_particles.emitting = is_grounded
	var is_drifting: bool = absf(drift_swivel) > 2.5 or absf(target_x - position.x) > 0.15
	wheel_particles.amount_ratio = 1.0 if is_drifting else 0.25


func _switch_lane(direction: int) -> void:
	var next_lane: int = clampi(current_lane + direction, 0, LANES.size() - 1)
	if next_lane == current_lane:
		return
	current_lane = next_lane
	drift_tilt = -float(direction) * drift_tilt_deg
	drift_swivel = -float(direction) * drift_swivel_deg


func _try_jump() -> void:
	var can_jump: bool = is_on_floor() or position.y <= 0.05
	if not can_jump:
		return
	if is_reclining:
		_end_recline()
	velocity.y = jump_velocity


func _start_recline() -> void:
	is_reclining = true
	recline_timer = recline_duration
	_apply_recline_hitbox()
	if not is_on_floor() and position.y > 0.05:
		velocity.y = minf(velocity.y, -15.0)


func _end_recline() -> void:
	is_reclining = false
	recline_timer = 0.0
	_apply_standing_hitbox()


func _apply_standing_hitbox() -> void:
	var box: BoxShape3D = collision_shape.shape as BoxShape3D
	if box != null:
		box.size = Vector3(0.75, NORMAL_HEIGHT, 0.75)
	collision_shape.position = Vector3(0.0, NORMAL_CENTER_Y, 0.0)


func _apply_recline_hitbox() -> void:
	var box: BoxShape3D = collision_shape.shape as BoxShape3D
	if box != null:
		box.size = Vector3(0.75, RECLINE_HEIGHT, 0.75)
	collision_shape.position = Vector3(0.0, RECLINE_CENTER_Y, 0.0)


func collect_coffee(points: int) -> void:
	if is_alive:
		coffee_collected.emit(points)


func crash() -> void:
	if not is_alive:
		return
	is_alive = false
	wheel_particles.emitting = false
	crash_paper_particles.restart()
	crash_paper_particles.emitting = true
	crashed.emit()
