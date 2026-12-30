class_name RacingCamera
extends Node3D

const ChairRacerScript = preload("res://scripts/chair_racer.gd")

enum CameraMode {
	SHOWCASE,
	PANNING_TO_RACE,
	RACING,
	VICTORY,
}

const BASE_FOV: float = 64.0
const TOP_CRUISE_FOV: float = 72.0
const TURBO_FOV: float = 82.0
const SHOWCASE_FOV: float = 48.0
const SHOWCASE_AZIMUTH: float = -1.82 # ~-104 deg: left 3/4 side profile
const SHOWCASE_RADIUS: float = 2.15
const SHOWCASE_HEIGHT: float = 0.96

@export var pivot_height: float = 1.40
@export var follow_distance: float = 2.25
@export var look_ahead_dist: float = 2.4
@export var look_target_y: float = 1.18
@export var pos_damping: float = 14.0
@export var dir_damping: float = 3.5

var mode: CameraMode = CameraMode.RACING
var _pan_elapsed: float = 0.0
var _pan_duration: float = 0.95
var _pan_time: float = 0.0
var _target: ChairRacerScript
var _chase_dir: Vector3 = Vector3(0.0, 0.0, -1.0)
var _shake_strength: float = 0.0
var _landing_dip: float = 0.0
var _roll_deg: float = 0.0
var _side_orbit: float = 0.0
var _turn_look_offset: float = 0.0
var current_slope_factor: float = 0.0
var _pipe_up: Vector3 = Vector3.UP
var _pipe_exit_timer: float = 0.0
var _victory_elapsed: float = 0.0
var _victory_yaw: float = 0.0
var _victory_banner_pos: Vector3 = Vector3.ZERO
var _victory_start_pos: Vector3 = Vector3.ZERO

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func setup(target: ChairRacerScript, showcase_start: bool = false) -> void:
	_target = target
	_chase_dir = _target.get_heading_direction()
	spring_arm.add_excluded_object(_target.get_rid())
	if showcase_start:
		start_showcase()
	else:
		mode = CameraMode.RACING
		spring_arm.spring_length = follow_distance
		global_position = _target.global_position + Vector3(0.0, pivot_height, 0.0)
		camera.fov = BASE_FOV
		_orient_rig()


func start_showcase() -> void:
	mode = CameraMode.SHOWCASE
	_pan_time = 0.0
	spring_arm.spring_length = 0.0
	spring_arm.rotation_degrees = Vector3.ZERO
	camera.rotation_degrees = Vector3.ZERO
	camera.fov = SHOWCASE_FOV
	_update_showcase_camera(0.0)


func start_race_pan(duration: float = 0.95) -> void:
	if mode == CameraMode.RACING:
		return
	mode = CameraMode.PANNING_TO_RACE
	_pan_elapsed = 0.0
	_pan_duration = maxf(duration, 0.25)
	_chase_dir = _target.get_heading_direction()


func start_victory_shot(banner_world_pos: Vector3, player_yaw: float) -> void:
	mode = CameraMode.VICTORY
	_victory_elapsed = 0.0
	_victory_banner_pos = banner_world_pos
	_victory_yaw = player_yaw
	_victory_start_pos = camera.global_position if is_instance_valid(camera) else global_position
	spring_arm.spring_length = 0.0
	spring_arm.rotation_degrees = Vector3.ZERO
	camera.rotation_degrees = Vector3.ZERO
	global_position = _victory_start_pos


func _update_victory_camera(delta: float) -> void:
	_victory_elapsed += delta
	var u: float = clampf(_victory_elapsed / 1.35, 0.0, 1.0)
	var e: float = u * u * (3.0 - 2.0 * u)
	var focus_pos: Vector3 = _target.get_focus_position()
	var fwd := Vector3(-sin(_victory_yaw), 0.0, -cos(_victory_yaw))
	var right := Vector3(cos(_victory_yaw), 0.0, -sin(_victory_yaw))
	var orbit_sway: float = sin(_victory_elapsed * 0.65) * 0.45
	var hero_pos: Vector3 = focus_pos - fwd * 5.2 + right * (2.6 + orbit_sway) + Vector3(0.0, 0.72, 0.0)
	global_position = _victory_start_pos.lerp(hero_pos, e)
	spring_arm.spring_length = 0.0
	spring_arm.rotation_degrees = Vector3.ZERO
	camera.rotation_degrees = Vector3.ZERO
	camera.fov = lerpf(camera.fov, 60.0, clampf(4.0 * delta, 0.0, 1.0))
	var look_mid: Vector3 = focus_pos.lerp(_victory_banner_pos, 0.48) + Vector3(-0.35, 0.55, 0.0)
	look_at(look_mid, Vector3.UP)
	if _shake_strength > 0.002:
		camera.h_offset = randf_range(-_shake_strength, _shake_strength)
		camera.v_offset = randf_range(-_shake_strength, _shake_strength)
		_shake_strength = lerpf(_shake_strength, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _update_showcase_camera(delta: float) -> void:
	_pan_time += delta
	var focus_pos: Vector3 = _target.get_focus_position()
	var sway: float = sin(_pan_time * 0.75) * 0.04
	var cam_off := Vector3(sin(SHOWCASE_AZIMUTH) * SHOWCASE_RADIUS, SHOWCASE_HEIGHT + sway * 0.4, cos(SHOWCASE_AZIMUTH) * SHOWCASE_RADIUS + sway)
	global_position = focus_pos + cam_off
	spring_arm.spring_length = 0.0
	spring_arm.rotation_degrees = Vector3.ZERO
	camera.rotation_degrees = Vector3.ZERO
	camera.fov = SHOWCASE_FOV
	# Aim slightly ahead (-Z) so the racer & chair sit prominently on the left/center major screen
	var look_pt: Vector3 = focus_pos + Vector3(0.0, 0.80, -0.45)
	look_at(look_pt, Vector3.UP)


func _update_pan_to_race(delta: float) -> void:
	_pan_elapsed += delta
	var u: float = clampf(_pan_elapsed / _pan_duration, 0.0, 1.0)
	var e: float = u * u * (3.0 - 2.0 * u)

	var focus_pos: Vector3 = _target.get_focus_position()
	var head_dir: Vector3 = _target.get_heading_direction()
	_chase_dir = head_dir

	# Compute exact ending camera position behind the player so handoff to SpringArm Racing is 100% seamless
	var end_pivot: Vector3 = focus_pos + Vector3(0.0, pivot_height, 0.0)
	var pitch_rad: float = deg_to_rad(3.0)
	var end_cam_pos: Vector3 = end_pivot - head_dir * (follow_distance * cos(pitch_rad)) + Vector3(0.0, follow_distance * sin(pitch_rad), 0.0)
	var end_look_pt: Vector3 = focus_pos + head_dir * look_ahead_dist + Vector3(0.0, look_target_y, 0.0)

	var az: float = lerpf(SHOWCASE_AZIMUTH, 0.0, e)
	var rad: float = lerpf(SHOWCASE_RADIUS, follow_distance, e)
	var h: float = lerpf(SHOWCASE_HEIGHT, end_cam_pos.y - focus_pos.y, e)
	var orbit_pos: Vector3 = focus_pos + Vector3(sin(az) * rad, h, cos(az) * rad)
	global_position = orbit_pos.lerp(end_cam_pos, e * e)

	spring_arm.spring_length = 0.0
	spring_arm.rotation_degrees = Vector3.ZERO
	camera.rotation_degrees = Vector3(lerpf(0.0, -8.5, e), 0.0, 0.0)
	camera.fov = lerpf(SHOWCASE_FOV, BASE_FOV, e)

	var start_look_pt: Vector3 = focus_pos + Vector3(0.0, 0.80, -0.45)
	look_at(start_look_pt.lerp(end_look_pt, e), Vector3.UP)

	if u >= 1.0:
		mode = CameraMode.RACING
		global_position = end_pivot
		spring_arm.spring_length = follow_distance
		_orient_rig()


func add_shake(amount: float) -> void:
	_shake_strength = maxf(_shake_strength, amount)


func trigger_mega_landing() -> void:
	add_shake(0.62)
	_landing_dip = -0.28


func _physics_process(delta: float) -> void:
	if _target == null:
		return

	if mode == CameraMode.SHOWCASE:
		_update_showcase_camera(delta)
		return
	if mode == CameraMode.PANNING_TO_RACE:
		_update_pan_to_race(delta)
		return
	if mode == CameraMode.VICTORY:
		_update_victory_camera(delta)
		return

	if _target.in_pipe_mode:
		_update_pipe_camera(delta)
		return

	if _pipe_exit_timer > 0.0:
		_pipe_exit_timer = maxf(_pipe_exit_timer - delta, 0.0)
		_pipe_up = _pipe_up.lerp(Vector3.UP, clampf(10.0 * delta, 0.0, 1.0)).normalized()
		if _pipe_exit_timer <= 0.0:
			_pipe_up = Vector3.UP

	# Lag behind turns & follow velocity vector so turning swings out to reveal the character model
	var vel_dir: Vector3 = _target.get_velocity_direction()
	var head_dir: Vector3 = _target.get_heading_direction()
	var desired_dir: Vector3 = (vel_dir * 0.72 + head_dir * 0.28).normalized()
	_chase_dir = _chase_dir.lerp(desired_dir, clampf(dir_damping * delta, 0.0, 1.0)).normalized()

	var steer_input: float = Input.get_axis("move_right", "move_left")
	_side_orbit = lerpf(_side_orbit, -steer_input * 0.40, clampf(4.2 * delta, 0.0, 1.0))
	_turn_look_offset = lerpf(_turn_look_offset, -steer_input * 0.95, clampf(3.2 * delta, 0.0, 1.0))
	var right_dir: Vector3 = Vector3(-_chase_dir.z, 0.0, _chase_dir.x)

	# Smoothly track slope pitch (< -0.05 = downhill drop, > +0.05 = uphill climb)
	var slope_pitch: float = _target.get_slope_pitch()
	if not _target.is_on_floor():
		var vel_pitch: float = atan2(_target.velocity.y, maxf(_target.get_speed(), 6.0))
		slope_pitch = lerpf(slope_pitch, vel_pitch, 0.55)
	var target_slope: float = 0.0
	if slope_pitch < -0.05:
		target_slope = -clampf((-slope_pitch - 0.05) / 0.24, 0.0, 1.0)
	elif slope_pitch > 0.05:
		target_slope = clampf((slope_pitch - 0.05) / 0.22, 0.0, 1.0)
	current_slope_factor = lerpf(current_slope_factor, target_slope, clampf(2.5 * delta, 0.0, 1.0))
	var down_t: float = clampf(-current_slope_factor, 0.0, 1.0)
	var up_t: float = clampf(current_slope_factor, 0.0, 1.0)

	var focus_pos: Vector3 = _target.get_focus_position()
	var height_adj: float = _landing_dip + lerpf(0.0, 0.92, down_t) - lerpf(0.0, 0.25, up_t)
	_landing_dip = lerpf(_landing_dip, 0.0, clampf(8.5 * delta, 0.0, 1.0))
	if _target.is_on_slide():
		height_adj -= 0.16
	elif _target.is_mega_airborne:
		height_adj += 0.24
	elif _target.is_ramp_airborne or _target.is_window_airborne:
		height_adj += 0.14
	var desired_pivot: Vector3 = focus_pos + Vector3(0.0, pivot_height + height_adj, 0.0) + right_dir * _side_orbit
	global_position = global_position.lerp(desired_pivot, clampf(pos_damping * delta, 0.0, 1.0))

	var target_dist: float = follow_distance + lerpf(0.0, 0.35, down_t)
	if _target.is_mega_airborne:
		target_dist = follow_distance + 0.85
	elif _target.is_ramp_airborne or _target.is_window_airborne:
		target_dist = follow_distance + 0.55
	spring_arm.spring_length = lerpf(spring_arm.spring_length, target_dist, clampf(6.0 * delta, 0.0, 1.0))

	_orient_rig(right_dir, down_t, up_t)

	# Smoothly bank into turns (4-7 deg feel) + subtle slope bank echo
	var cross_y: float = vel_dir.cross(head_dir).y
	var bank_deg_road: float = rad_to_deg(_target.get_slope_bank())
	var target_roll: float = clampf(cross_y * 12.0 + steer_input * 3.8 + bank_deg_road * 0.45, -6.5, 6.5)
	_roll_deg = lerpf(_roll_deg, target_roll, clampf(5.5 * delta, 0.0, 1.0))
	camera.rotation_degrees.z = _roll_deg

	# Dynamic FOV: 64 base -> 72 cruise -> wider (+8.5 deg) on downhill plunges & 82 on Drift Turbo
	var speed: float = _target.get_speed()
	var speed_t: float = clampf((speed - 16.0) / 10.0, 0.0, 1.0)
	var target_fov: float = lerpf(BASE_FOV, TOP_CRUISE_FOV, speed_t) + lerpf(0.0, 8.5, down_t)
	if _target.turbo_timer > 0.0:
		target_fov = maxf(target_fov, TURBO_FOV)
	elif _target.is_mega_airborne:
		target_fov = maxf(target_fov, 80.0)
	elif _target.is_ramp_airborne or _target.is_window_airborne:
		target_fov = maxf(target_fov, 76.0)
	elif _target.is_on_slide():
		target_fov = maxf(target_fov, 75.0)
	if _target.get("active_powerup") == 0:
		target_fov += 10.0
		add_shake(0.032)
	camera.fov = lerpf(camera.fov, target_fov, clampf(5.0 * delta, 0.0, 1.0))

	# Screen shake decay
	if _shake_strength > 0.002:
		camera.h_offset = randf_range(-_shake_strength, _shake_strength)
		camera.v_offset = randf_range(-_shake_strength, _shake_strength) + _landing_dip * 0.45
		_shake_strength = lerpf(_shake_strength, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	else:
		camera.h_offset = 0.0
		camera.v_offset = _landing_dip * 0.45


func _update_pipe_camera(delta: float) -> void:
	_pipe_exit_timer = 0.35
	var target_up: Vector3 = _target.get_pipe_up_vector()
	_pipe_up = _pipe_up.lerp(target_up, clampf(8.5 * delta, 0.0, 1.0)).normalized()
	var p_tang: Vector3 = _target.get_pipe_tangent()
	var p_center: Vector3 = _target.get_pipe_center()

	var desired_pos: Vector3 = _target.global_position - p_tang * 2.35 + _pipe_up * 1.45
	var radial_off: Vector3 = desired_pos - p_center
	if radial_off.length() > 5.5:
		desired_pos = p_center + radial_off.normalized() * 5.5

	global_position = global_position.lerp(desired_pos, clampf(16.0 * delta, 0.0, 1.0))
	var clamped_off: Vector3 = global_position - p_center
	if clamped_off.length() > 5.5:
		global_position = p_center + clamped_off.normalized() * 5.5

	spring_arm.spring_length = 0.0
	spring_arm.rotation_degrees = Vector3.ZERO
	camera.rotation_degrees = Vector3.ZERO

	var look_pt: Vector3 = _target.global_position + p_tang * 3.4 + _pipe_up * 0.45
	look_at(look_pt, _pipe_up)

	var target_fov: float = 82.0 if _target.turbo_timer > 0.0 else 75.0
	camera.fov = lerpf(camera.fov, target_fov, clampf(6.5 * delta, 0.0, 1.0))

	if _shake_strength > 0.002:
		camera.h_offset = randf_range(-_shake_strength, _shake_strength)
		camera.v_offset = randf_range(-_shake_strength, _shake_strength)
		_shake_strength = lerpf(_shake_strength, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _orient_rig(right_dir: Vector3 = Vector3.RIGHT, down_t: float = 0.0, up_t: float = 0.0) -> void:
	var focus_pos: Vector3 = _target.get_focus_position()
	var slope_look_y: float = lerpf(0.0, -0.78, down_t) + lerpf(0.0, 0.48, up_t)
	var ahead_point: Vector3 = focus_pos + _chase_dir * look_ahead_dist + right_dir * _turn_look_offset + Vector3(0.0, look_target_y + slope_look_y, 0.0)
	var up_ref: Vector3 = _pipe_up if _pipe_exit_timer > 0.0 else Vector3.UP
	look_at(ahead_point, up_ref)
	# Raise SpringArm & pitch camera downward on drops; lower & pitch upward on climbs
	spring_arm.rotation_degrees = Vector3(-3.0 - 4.0 * down_t + 1.8 * up_t, 0.0, 0.0)
	camera.rotation_degrees.x = -5.5 - 4.8 * down_t + 3.2 * up_t
