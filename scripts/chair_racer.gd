class_name ChairRacer
extends CharacterBody3D

signal crashed(reason: String)
signal coffee_collected(points: int, time_bonus: float)
signal checkpoint_passed(time_bonus: float)
signal turbo_triggered(tier: int)
signal wall_scraped(intensity: float)
signal water_slipped
signal ramp_jumped
signal slide_entered
signal stairs_entered
signal window_broken(banner_text: String)
signal grind_started
signal grind_points_earned(points: int)
signal grind_ended
signal pipe_entered
signal pipe_exited
signal obstacle_stumbled(is_heavy: bool)
signal water_jet_hit(is_heavy: bool)
signal air_blasted
signal mega_landed(impact_speed: float)
signal powerup_activated(kind: int, duration: float, icon_text: String, toast_msg: String)
signal powerup_expired(kind: int)

const SKID_MARK_MAT: Material = preload("res://materials/skid_mark.tres")
const RacerVisualBuilderScript = preload("res://scripts/racer_visual_builder.gd")

enum PowerUpKind {
	NONE = -1,
	FIRE_EXTINGUISHER = 0,
	RESIGNATION_PAPER = 1,
	HYPER_JUMP = 2,
}

enum JumpTrick {
	HORIZONTAL_SPIN = 0,
	FRONT_FLIP = 1,
	BACK_FLIP = 2,
	NOSE_DIP = 3,
	STAND_CELEBRATE = 4,
	SEAT_HOP = 5,
}

@export var base_cruise_speed: float = 12.5
@export var max_cruise_speed: float = 17.5
@export var throttle_bonus: float = 3.0
@export var brake_penalty: float = 5.0
@export var min_speed: float = 6.5
@export var normal_turn_rate: float = 2.05
@export var drift_turn_rate: float = 2.75
@export var normal_grip: float = 10.0
@export var drift_grip: float = 2.2
@export var gravity: float = 28.0

var heading_yaw: float = 0.0
var move_vel: Vector3 = Vector3(0.0, 0.0, -11.5)
var distance_traveled: float = 0.0
var is_alive: bool = true
var is_racing: bool = true
var _stage_speed_mult: float = 1.0
var _desk_flip_timer: float = 0.0

var is_drifting: bool = false
var drift_dir: int = 0
var drift_charge: float = 0.0
var turbo_timer: float = 0.0
var turbo_bonus_speed: float = 0.0
var boost_charge_rate: float = 1.0
var slip_timer: float = 0.0
var is_ramp_airborne: bool = false
var is_window_airborne: bool = false
var is_mega_airborne: bool = false
var is_grinding: bool = false
var in_pipe_mode: bool = false
var pipe_progress: float = 0.0
var pipe_angle: float = 0.0
var min_floor_y: float = 0.0
var stumble_timer: float = 0.0

var _base_worker_y: float = 0.46
var _base_worker_z: float = 0.03
var _base_worker_pitch: float = 0.0
var _base_hip_pitch: float = 10.0
var _stumble_duration: float = 1.95
var _stumble_side: float = 1.0
var _stumble_invuln: float = 0.0
var _visual_kickout_deg: float = 0.0
var _visual_bank_deg: float = 0.0
var _slope_pitch_deg: float = 0.0
var _slope_bank_deg: float = 0.0
var slope_pitch_rad: float = 0.0
var slope_bank_rad: float = 0.0
var _pacing_speed_tier: int = 0
var _scrape_cooldown: float = 0.0
var _on_boardroom_table: bool = false
var _skid_timer: float = 0.0
var _time: float = 0.0
var _pending_jump_vel: float = 0.0
var _jump_cooldown: float = 0.0
var _air_flip_elapsed: float = 0.0
var _air_flip_duration: float = 0.85
var _air_flip_yaw_deg: float = 0.0
var _air_flip_bank_deg: float = 0.0
var _air_pitch_deg: float = 0.0
var _air_flip_dir: float = 1.0
var _slowmo_real_timer: float = 0.0
var _slowmo_total_dur: float = 0.65
var _slowmo_min_scale: float = 0.36
var _landing_jolt_timer: float = 0.0
var _crash_slowmo_elapsed: float = 0.0
var _window_air_elapsed: float = 0.0
var _window_turn_remaining: float = 0.0
var _stair_bounce_phase: float = 0.0
var _slide_zones: Array[Node] = []
var _stair_zones: Array[Node] = []
var _puddle_zones: Array[Node] = []
var _water_jet_cooldown: float = 0.0
var _air_blast_cooldown: float = 0.0
var _water_splash_left: GPUParticles3D = null
var _water_splash_right: GPUParticles3D = null
var _active_rail: Node = null
var _rail_progress: float = 0.0
var _rail_length: float = 1.0
var _rail_speed: float = 28.0
var _rail_cooldown: float = 0.0
var _rail_time: float = 0.0
var _grind_point_accum: float = 0.0
var _grind_side_sign: float = 1.0
var _pipe_tunnel: Node3D = null
var _pipe_ang_vel: float = 0.0
var _pipe_speed: float = 20.0
var _pipe_up_vec: Vector3 = Vector3.UP
var _pipe_center: Vector3 = Vector3.ZERO
var _pipe_tangent: Vector3 = Vector3.FORWARD
var _pipe_entry_blend: float = 1.0
var _pipe_exit_roll_timer: float = 0.0
var _pipe_exit_start_roll_deg: float = 0.0
var _pipe_exit_roll_deg: float = 0.0
var _handling_mult: float = 1.0
var _skid_pool: Array[MeshInstance3D] = []
var _skid_index: int = 0
var _skid_mesh: QuadMesh
var _caster_wheels: Array[MeshInstance3D] = []

var _is_crashing: bool = false
var _crash_vel: Vector3 = Vector3.ZERO
var _crash_chair_spin: float = 0.0
var _crash_chair_tilt: float = 0.0
var _was_on_floor: bool = true
var _last_y_velocity: float = 0.0
var _ramp_flip_sfx_played: bool = false
var _was_pipe_upside_down: bool = false
var _pipe_flip_sfx_cooldown: float = 0.0

var chair_pivot: Node3D = null
var character_pivot: Node3D = null
var _last_jump_trick: int = -1
var _active_jump_trick: int = -1
var _trick_tween: Tween = null
var _land_tween: Tween = null
var _airborne_elapsed: float = 0.0
var _trick_yaw_deg: float = 0.0
var _trick_pitch_deg: float = 0.0
var _trick_roll_deg: float = 0.0
var _trick_char_lift_y: float = 0.0
var _trick_stand_blend: float = 0.0
var _trick_nose_lean_blend: float = 0.0
var _chair_bank_deg: float = 0.0
var _chair_swivel_deg: float = 0.0
var _land_char_pop_y: float = 0.0
var _land_torso_dip_deg: float = 0.0
var _land_imbalance_deg: Vector3 = Vector3.ZERO

var active_powerup: int = PowerUpKind.NONE
var powerup_timer: float = 0.0
var powerup_duration: float = 1.0
var is_immune: bool = false

var _ext_root: Node3D = null
var _ext_particles: GPUParticles3D = null
var _resign_root: Node3D = null
var _resign_orbit: Node3D = null
var _resign_shield: MeshInstance3D = null
var _resign_particles: GPUParticles3D = null
var _spring_root: Node3D = null

@onready var visual_root: Node3D = $VisualRoot
@onready var executive_chair: Node3D = $VisualRoot/ExecutiveChair
@onready var worker_body: Node3D = $VisualRoot/WorkerBody
@onready var hip_left: Node3D = $VisualRoot/WorkerBody/HipLeftPivot
@onready var knee_left: Node3D = $VisualRoot/WorkerBody/HipLeftPivot/KneeLeftPivot
@onready var hip_right: Node3D = $VisualRoot/WorkerBody/HipRightPivot
@onready var knee_right: Node3D = $VisualRoot/WorkerBody/HipRightPivot/KneeRightPivot
@onready var torso_pivot: Node3D = $VisualRoot/WorkerBody/TorsoPivot
@onready var arm_left: Node3D = $VisualRoot/WorkerBody/TorsoPivot/ArmLeftPivot
@onready var arm_right: Node3D = $VisualRoot/WorkerBody/TorsoPivot/ArmRightPivot
@onready var head_pivot: Node3D = $VisualRoot/WorkerBody/TorsoPivot/HeadPivot
@onready var tie_pivot: Node3D = $VisualRoot/WorkerBody/TorsoPivot/TiePivot
@onready var drift_sparks_left: GPUParticles3D = $VisualRoot/DriftSparksLeft
@onready var drift_sparks_right: GPUParticles3D = $VisualRoot/DriftSparksRight
@onready var drift_light: OmniLight3D = $VisualRoot/DriftLight
@onready var crash_paper_particles: GPUParticles3D = $CrashPaperParticles


func _ready() -> void:
	collision_layer = 1
	collision_mask = 24 # Layer 4 (Floor=8) + Layer 5 (TrackWalls=16)
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	_apply_customization()
	_init_powerup_rigs()
	_init_skid_pool()
	_init_water_splash_particles()
	AudioManager.reset_for_new_run()


func _apply_customization() -> void:
	refresh_customization(false)


func set_stage_speed_mult(mult: float) -> void:
	_stage_speed_mult = mult
	refresh_customization(false)


func set_pacing_speed_tier(tier: int) -> void:
	_pacing_speed_tier = maxi(tier, 0)


func get_slope_pitch() -> float:
	return slope_pitch_rad


func get_slope_bank() -> float:
	return slope_bank_rad


func refresh_customization(pop_anim: bool = true) -> void:
	var chair_data: Dictionary = CustomizationManager.get_chair_data()
	var speed_mult: float = float(chair_data.get("speed_mult", 1.0))
	var grip_mult: float = float(chair_data.get("drift_grip_mult", 1.0))
	var handling_mult: float = float(chair_data.get("handling_mult", 1.0))
	var boost_mult: float = float(chair_data.get("boost_charge_mult", 1.0))

	base_cruise_speed = 12.5 * _stage_speed_mult * speed_mult
	max_cruise_speed = 17.5 * _stage_speed_mult * speed_mult
	if is_racing and move_vel.length_squared() > 0.1:
		move_vel = get_heading_direction() * base_cruise_speed
	drift_grip = 2.2 * grip_mult
	normal_turn_rate = 2.05 * handling_mult
	drift_turn_rate = 2.75 * handling_mult
	boost_charge_rate = boost_mult
	_handling_mult = handling_mult

	var vis_info: Dictionary = RacerVisualBuilderScript.apply_selection(
		visual_root,
		CustomizationManager.selected_character_id,
		CustomizationManager.selected_chair_id
	)
	_base_worker_y = float(vis_info.get("base_worker_y", 0.46))
	_base_hip_pitch = float(vis_info.get("base_hip_pitch", 10.0))
	chair_pivot = vis_info.get("chair_pivot", visual_root.get_node_or_null("ChairPivot")) as Node3D
	character_pivot = vis_info.get("character_pivot", visual_root.get_node_or_null("CharacterPivot")) as Node3D
	var chnode := vis_info.get("executive_chair", null) as Node3D
	if chnode != null:
		executive_chair = chnode
	var wnode := vis_info.get("worker_body", null) as Node3D
	if wnode != null:
		worker_body = wnode
		_base_worker_z = wnode.position.z
		_base_worker_pitch = wnode.rotation_degrees.x
	_caster_wheels.clear()
	for w: Variant in vis_info.get("casters", []):
		if w is MeshInstance3D:
			_caster_wheels.append(w as MeshInstance3D)

	if pop_anim and is_inside_tree():
		visual_root.scale = Vector3(1.07, 0.93, 1.07)
		var tw: Tween = create_tween()
		tw.tween_property(visual_root, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_showcase_mode(enabled: bool) -> void:
	is_racing = not enabled
	_desk_flip_timer = 0.0
	if enabled:
		heading_yaw = 0.0
		move_vel = Vector3.ZERO
		velocity = Vector3.ZERO
		global_position = Vector3(0.0, 0.1, 0.0)
		visual_root.rotation = Vector3(0.0, deg_to_rad(-42.0), 0.0)
		AudioManager.update_speed_audio(0.0, false)
		AudioManager.update_turn_audio(0.0, false)
	else:
		start_race()


func trigger_desk_flip_emote() -> void:
	_desk_flip_timer = 0.45
	AudioManager.play_desk_clatter(0.75)


func start_race() -> void:
	if is_racing:
		return
	is_racing = true
	_desk_flip_timer = 0.0
	heading_yaw = 0.0
	_visual_kickout_deg = clampf(wrapf(visual_root.rotation_degrees.y, -180.0, 180.0), -60.0, 60.0)
	move_vel = Vector3(0.0, 0.0, -base_cruise_speed * 0.40)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	AudioManager.stop_loops()


func _init_skid_pool() -> void:
	_skid_mesh = QuadMesh.new()
	_skid_mesh.size = Vector2(0.16, 0.55)
	_skid_mesh.orientation = PlaneMesh.FACE_Y
	_skid_mesh.material = SKID_MARK_MAT

	var skid_container := Node3D.new()
	skid_container.name = "SkidMarks"
	get_parent().call_deferred("add_child", skid_container)

	for i: int in range(140):
		var mi := MeshInstance3D.new()
		mi.mesh = _skid_mesh
		mi.visible = false
		skid_container.add_child(mi)
		_skid_pool.append(mi)


func _init_water_splash_particles() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.85, 0.65)
	pm.spread = 38.0
	pm.initial_velocity_min = 2.6
	pm.initial_velocity_max = 5.4
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.scale_min = 0.75
	pm.scale_max = 1.45

	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.68, 0.92, 1.0, 0.85)
	wmat.emission_enabled = true
	wmat.emission = Color(0.45, 0.82, 1.0, 1.0)
	wmat.emission_energy_multiplier = 1.15
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.14)
	qm.material = wmat

	for side_idx: int in range(2):
		var gp := GPUParticles3D.new()
		gp.name = "WaterSplashLeft" if side_idx == 0 else "WaterSplashRight"
		gp.position = Vector3(-0.24 if side_idx == 0 else 0.24, 0.05, 0.24)
		gp.emitting = false
		gp.amount = 28
		gp.lifetime = 0.36
		gp.process_material = pm
		gp.draw_pass_1 = qm
		visual_root.add_child(gp)
		if side_idx == 0:
			_water_splash_left = gp
		else:
			_water_splash_right = gp


func finish_race(stop_target: Vector3 = Vector3.INF, face_yaw: float = 0.0) -> void:
	if not is_alive:
		return
	if active_powerup != PowerUpKind.NONE:
		_deactivate_powerup(false)
	is_alive = false
	_is_finished = true
	_victory_stop_pos = stop_target
	_victory_face_yaw = face_yaw
	_victory_elapsed = 0.0
	_victory_stood_up = false
	_victory_hop_ready = false
	_victory_hop_phase = 0.0
	_cancel_air_trick()
	_slowmo_real_timer = 0.0
	Engine.time_scale = 1.0
	drift_sparks_left.emitting = false
	drift_sparks_right.emitting = false
	if is_instance_valid(_water_splash_left):
		_water_splash_left.emitting = false
	if is_instance_valid(_water_splash_right):
		_water_splash_right.emitting = false
	drift_light.visible = false
	AudioManager.update_speed_audio(0.0, false)
	AudioManager.update_turn_audio(0.0, false)
	AudioManager.update_grind_audio(false)


var _is_finished: bool = false
var _victory_stop_pos: Vector3 = Vector3.INF
var _victory_face_yaw: float = 0.0
var _victory_elapsed: float = 0.0
var _victory_stood_up: bool = false
var _victory_hop_ready: bool = false
var _victory_hop_phase: float = 0.0
var _victory_tween: Tween = null


func _start_victory_stand_up() -> void:
	_victory_stood_up = true
	if _victory_tween != null and _victory_tween.is_running():
		_victory_tween.kill()
	_victory_tween = create_tween().set_parallel(true)
	if is_instance_valid(character_pivot):
		_victory_tween.tween_property(character_pivot, "position", Vector3(0.0, 0.36, -0.68), 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_instance_valid(worker_body):
		_victory_tween.tween_property(worker_body, "rotation_degrees", Vector3(0.0, 0.0, 0.0), 0.45).set_ease(Tween.EASE_OUT)
	if is_instance_valid(hip_left):
		_victory_tween.tween_property(hip_left, "rotation_degrees", Vector3(-86.0, 6.0, 4.0), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(hip_right):
		_victory_tween.tween_property(hip_right, "rotation_degrees", Vector3(-86.0, -6.0, -4.0), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(knee_left):
		_victory_tween.tween_property(knee_left, "rotation_degrees:x", 86.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(knee_right):
		_victory_tween.tween_property(knee_right, "rotation_degrees:x", 86.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(torso_pivot):
		_victory_tween.tween_property(torso_pivot, "rotation_degrees", Vector3(4.0, 0.0, 0.0), 0.48).set_ease(Tween.EASE_OUT)
	if is_instance_valid(arm_left):
		_victory_tween.tween_property(arm_left, "rotation_degrees", Vector3(162.0, 14.0, -32.0), 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_instance_valid(arm_right):
		_victory_tween.tween_property(arm_right, "rotation_degrees", Vector3(162.0, -14.0, 32.0), 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_victory_tween.chain().tween_callback(func() -> void:
		_victory_hop_ready = true
	)


func _physics_process(delta: float) -> void:
	if not is_alive:
		if _is_crashing:
			var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
			_crash_slowmo_elapsed += real_delta
			if _crash_slowmo_elapsed < 1.2:
				Engine.time_scale = 0.28
			elif _crash_slowmo_elapsed < 2.2:
				Engine.time_scale = lerpf(0.28, 0.65, (_crash_slowmo_elapsed - 1.2) / 1.0)
			else:
				Engine.time_scale = 0.65
			_update_crash_tumble(delta)
		elif _is_finished:
			_time += delta
			_victory_elapsed += delta
			if _victory_stop_pos != Vector3.INF:
				var to_stop: Vector3 = _victory_stop_pos - global_position
				to_stop.y = 0.0
				var dist_left: float = to_stop.length()
				if dist_left > 0.35 and _victory_elapsed < 0.95:
					var desired_v: Vector3 = to_stop.normalized() * clampf(dist_left * 3.8, 0.0, 14.0)
					move_vel = move_vel.lerp(desired_v, clampf(7.5 * delta, 0.0, 1.0))
					heading_yaw = lerp_angle(heading_yaw, _victory_face_yaw, clampf(8.0 * delta, 0.0, 1.0))
				else:
					move_vel = move_vel.lerp(Vector3.ZERO, clampf(10.0 * delta, 0.0, 1.0))
					heading_yaw = lerp_angle(heading_yaw, _victory_face_yaw, clampf(10.0 * delta, 0.0, 1.0))
			else:
				move_vel = move_vel.lerp(Vector3.ZERO, clampf(3.2 * delta, 0.0, 1.0))
			velocity = Vector3(move_vel.x, 0.0 if is_on_floor() else velocity.y - gravity * delta, move_vel.z)
			move_and_slide()
			var c_blend: float = clampf(10.0 * delta, 0.0, 1.0)
			var u_quat: Quaternion = Quaternion.from_euler(Vector3(0.0, heading_yaw, 0.0))
			visual_root.basis = Basis(visual_root.basis.get_rotation_quaternion().slerp(u_quat, c_blend))
			if not _victory_stood_up and (_victory_elapsed >= 0.42 or move_vel.length() < 1.6):
				_start_victory_stand_up()
			if _victory_hop_ready:
				_victory_hop_phase = fmod(_victory_hop_phase + delta / 1.12, 1.0)
				var p: float = _victory_hop_phase
				var hip_x: float = -86.0
				var knee_x: float = 86.0
				var torso_x: float = 4.0
				var arm_x: float = 160.0
				var char_y: float = 0.36
				if p < 0.28:
					# Anticipation: bend knees & lean forward before jumping
					var c: float = sin((p / 0.28) * (PI * 0.5))
					hip_x = lerpf(-86.0, -46.0, c)
					knee_x = lerpf(86.0, 102.0, c)
					torso_x = lerpf(4.0, -22.0, c)
					arm_x = lerpf(156.0, 62.0, c)
					char_y = lerpf(0.36, 0.22, c)
				elif p < 0.72:
					# Explosive takeoff & parabolic airborne celebration jump
					var u: float = (p - 0.28) / 0.44
					var arc: float = sin(u * PI)
					char_y = lerpf(0.22, 0.36, clampf(u * 3.0, 0.0, 1.0)) + arc * 0.44
					hip_x = lerpf(-88.0, -72.0, arc)
					knee_x = lerpf(88.0, 98.0, arc)
					torso_x = lerpf(-12.0, 8.0, clampf(u * 2.2, 0.0, 1.0))
					arm_x = lerpf(110.0, 172.0, clampf(u * 2.0, 0.0, 1.0))
				else:
					# Cushioned knee-bend landing & forward absorb
					var l: float = (p - 0.72) / 0.28
					var absorb: float = sin(l * PI)
					char_y = 0.36 - absorb * 0.12
					hip_x = lerpf(-86.0, -54.0, absorb)
					knee_x = lerpf(86.0, 100.0, absorb)
					torso_x = lerpf(4.0, -16.0, absorb)
					arm_x = lerpf(168.0, 146.0, absorb)

				var j_blend: float = clampf(16.0 * delta, 0.0, 1.0)
				if is_instance_valid(character_pivot):
					character_pivot.position.y = lerpf(character_pivot.position.y, char_y, j_blend)
				if is_instance_valid(hip_left) and is_instance_valid(hip_right):
					hip_left.rotation_degrees = hip_left.rotation_degrees.lerp(Vector3(hip_x, 6.0, 4.0), j_blend)
					hip_right.rotation_degrees = hip_right.rotation_degrees.lerp(Vector3(hip_x, -6.0, -4.0), j_blend)
				if is_instance_valid(knee_left) and is_instance_valid(knee_right):
					knee_left.rotation_degrees.x = lerpf(knee_left.rotation_degrees.x, knee_x, j_blend)
					knee_right.rotation_degrees.x = lerpf(knee_right.rotation_degrees.x, knee_x, j_blend)
				if is_instance_valid(torso_pivot):
					torso_pivot.rotation_degrees = torso_pivot.rotation_degrees.lerp(Vector3(torso_x, 0.0, 0.0), j_blend)
				if is_instance_valid(arm_left) and is_instance_valid(arm_right):
					arm_left.rotation_degrees = arm_left.rotation_degrees.lerp(Vector3(arm_x, 14.0, -30.0), j_blend)
					arm_right.rotation_degrees = arm_right.rotation_degrees.lerp(Vector3(arm_x, -14.0, 30.0), j_blend)
				if is_instance_valid(head_pivot):
					head_pivot.rotation_degrees = head_pivot.rotation_degrees.lerp(Vector3(-8.0, sin(_time * 3.0) * 12.0, 0.0), c_blend)
		return

	_time += delta
	if not is_racing:
		_update_showcase_idle(delta)
		return
	_update_slowmo(delta)
	if _scrape_cooldown > 0.0:
		_scrape_cooldown -= delta
	if _jump_cooldown > 0.0:
		_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	if _rail_cooldown > 0.0:
		_rail_cooldown = maxf(_rail_cooldown - delta, 0.0)
	if slip_timer > 0.0:
		slip_timer = maxf(slip_timer - delta, 0.0)
	if stumble_timer > 0.0:
		stumble_timer = maxf(stumble_timer - delta, 0.0)
	if _stumble_invuln > 0.0:
		_stumble_invuln = maxf(_stumble_invuln - delta, 0.0)
	if _water_jet_cooldown > 0.0:
		_water_jet_cooldown = maxf(_water_jet_cooldown - delta, 0.0)
	if _air_blast_cooldown > 0.0:
		_air_blast_cooldown = maxf(_air_blast_cooldown - delta, 0.0)
	if _landing_jolt_timer > 0.0:
		_landing_jolt_timer = maxf(_landing_jolt_timer - delta, 0.0)
	_update_active_powerup(delta)

	if _pipe_exit_roll_timer > 0.0:
		_pipe_exit_roll_timer = maxf(_pipe_exit_roll_timer - delta, 0.0)
		var t_roll: float = _pipe_exit_roll_timer / 0.35
		_pipe_exit_roll_deg = _pipe_exit_start_roll_deg * (t_roll * t_roll)
	else:
		_pipe_exit_roll_deg = 0.0

	if _pipe_flip_sfx_cooldown > 0.0:
		_pipe_flip_sfx_cooldown = maxf(_pipe_flip_sfx_cooldown - delta, 0.0)

	if in_pipe_mode:
		_update_pipe_mode(delta)
		var pipe_steer: float = Input.get_axis("move_right", "move_left")
		var pipe_speed_ratio: float = clampf(_pipe_speed / maxf(max_cruise_speed, 1.0), 0.0, 1.0)
		var pipe_turn_intensity: float = 0.0
		if is_drifting:
			pipe_turn_intensity = clampf(0.65 + 0.35 * absf(pipe_steer), 0.0, 1.0)
		elif absf(_pipe_ang_vel) > 0.35:
			pipe_turn_intensity = clampf(absf(_pipe_ang_vel) / 2.2, 0.0, 0.65)
		AudioManager.update_speed_audio(pipe_speed_ratio, true, turbo_timer > 0.0)
		AudioManager.update_turn_audio(pipe_turn_intensity, true)
		AudioManager.update_grind_audio(false)
		return

	if is_grinding:
		_update_grinding(delta)
		var rail_ratio: float = clampf(_rail_speed / maxf(max_cruise_speed, 1.0), 0.0, 1.0)
		AudioManager.update_speed_audio(0.0, false)
		AudioManager.update_turn_audio(0.0, false)
		AudioManager.update_grind_audio(true, rail_ratio)
		return

	var on_slide: bool = is_on_slide()
	var on_stairs: bool = is_on_stairs()

	var steer_input: float = Input.get_axis("move_right", "move_left") # +1 left, -1 right
	var drift_held: bool = Input.is_action_pressed("drift")
	var accel_held: bool = Input.is_action_pressed("accelerate")
	var brake_held: bool = Input.is_action_pressed("brake")

	var current_speed: float = Vector2(move_vel.x, move_vel.z).length()

	# Drift state machine
	if drift_held and current_speed > 8.5 and not is_ramp_airborne:
		if not is_drifting and absf(steer_input) > 0.12:
			is_drifting = true
			drift_dir = 1 if steer_input > 0.0 else -1
			drift_charge = 0.0
	else:
		if is_drifting:
			_release_drift()

	# Steering yaw update
	if is_drifting:
		var drift_steer: float = float(drift_dir) * 0.65 + steer_input * 0.55
		heading_yaw += drift_steer * drift_turn_rate * delta
		drift_charge += delta * (1.0 + 0.35 * absf(steer_input)) * boost_charge_rate
	else:
		var speed_factor: float = clampf(current_speed / 14.0, 0.5, 1.15)
		heading_yaw += steer_input * normal_turn_rate * speed_factor * delta

	if on_slide and not is_ramp_airborne:
		var flow_yaw: float = _get_active_slide_flow_yaw()
		heading_yaw = lerp_angle(heading_yaw, flow_yaw, clampf(1.65 * delta, 0.0, 1.0))

	# Target forward speed
	if turbo_timer > 0.0:
		turbo_timer -= delta
		if turbo_timer <= 0.0:
			turbo_bonus_speed = 0.0

	var tier_bonus: float = minf(float(_pacing_speed_tier) * 0.55, 2.5)
	var ramp_speed: float = clampf(base_cruise_speed + tier_bonus + distance_traveled * 0.0045, base_cruise_speed, max_cruise_speed + tier_bonus)
	var target_speed: float = ramp_speed + (0.0 if on_stairs else turbo_bonus_speed)
	if accel_held and not on_stairs:
		target_speed += throttle_bonus
	if brake_held:
		target_speed = maxf(target_speed - brake_penalty, min_speed)
	if is_drifting:
		target_speed *= 0.94
	if on_slide:
		target_speed += 2.2
	if slope_pitch_rad < -0.04:
		var down_ratio: float = clampf((-slope_pitch_rad - 0.04) / 0.28, 0.0, 1.0)
		target_speed += down_ratio * (max_cruise_speed * 0.18)
	elif slope_pitch_rad > 0.04:
		var up_ratio: float = clampf((slope_pitch_rad - 0.04) / 0.26, 0.0, 1.0)
		target_speed = maxf(target_speed - up_ratio * 0.85, ramp_speed * 0.94)
	if on_stairs:
		target_speed = maxf(target_speed * 0.58, min_speed * 1.1)
	if stumble_timer > 0.0:
		var st_ratio: float = clampf(stumble_timer / maxf(_stumble_duration, 0.1), 0.0, 1.0)
		target_speed = lerpf(target_speed, min_speed * 0.68, clampf(st_ratio * 1.25, 0.0, 1.0))
	if active_powerup == PowerUpKind.FIRE_EXTINGUISHER:
		target_speed *= 1.45

	# Separate Heading vs Velocity vectors for arcade grip / slide physics
	var forward_dir: Vector3 = Vector3(-sin(heading_yaw), 0.0, -cos(heading_yaw))
	var right_dir: Vector3 = Vector3(cos(heading_yaw), 0.0, -sin(heading_yaw))

	var fwd_speed: float = move_vel.dot(forward_dir)
	var lat_speed: float = move_vel.dot(right_dir)

	var down_accel: float = 2.6 * clampf((-slope_pitch_rad - 0.04) / 0.28, 0.0, 1.0) if slope_pitch_rad < -0.04 else 0.0
	var accel_rate: float = 12.0 if turbo_timer > 0.0 else (2.6 if stumble_timer > 0.0 else (8.5 if on_stairs else 5.5 + down_accel))
	fwd_speed = lerpf(fwd_speed, target_speed, clampf(accel_rate * delta, 0.0, 1.0))

	var grip: float = drift_grip if is_drifting else (3.4 if on_slide else normal_grip)
	if is_ramp_airborne or is_window_airborne:
		grip = 2.0
	if is_in_puddle():
		grip *= 0.65
	if absf(_window_turn_remaining) > 0.001:
		var step_turn: float = _window_turn_remaining * clampf(4.8 * delta, 0.0, 1.0)
		heading_yaw += step_turn
		_window_turn_remaining -= step_turn
	if slip_timer > 0.0:
		grip = 0.55
		lat_speed += sin(_time * 16.0) * 9.5 * delta
	lat_speed = lerpf(lat_speed, 0.0, clampf(grip * delta, 0.0, 1.0))

	move_vel = forward_dir * fwd_speed + right_dir * lat_speed

	# Apply gravity & vertical launch
	var vert_vel: float = velocity.y
	if _pending_jump_vel > 0.0:
		vert_vel = _pending_jump_vel
		_pending_jump_vel = 0.0
		floor_snap_length = 0.0
	elif not is_on_floor():
		var active_g: float = 20.5 if is_ramp_airborne else (23.0 if is_window_airborne else gravity)
		if active_powerup == PowerUpKind.HYPER_JUMP:
			active_g *= 0.78
		vert_vel -= active_g * delta
		floor_snap_length = 0.0
	else:
		vert_vel = 0.0
		floor_snap_length = 0.45

	velocity = Vector3(move_vel.x, vert_vel, move_vel.z)
	_last_y_velocity = velocity.y
	var prev_pos: Vector3 = global_position
	move_and_slide()
	move_vel = Vector3(velocity.x, 0.0, velocity.z)
	distance_traveled += Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()

	var now_on_floor: bool = is_on_floor()
	if not now_on_floor:
		_airborne_elapsed += delta
	else:
		if not _was_on_floor and (_airborne_elapsed > 0.14 or absf(_last_y_velocity) > 3.5):
			AudioManager.play_land(absf(_last_y_velocity))
			_trigger_cartoon_landing(absf(_last_y_velocity))
		_airborne_elapsed = 0.0
	_was_on_floor = now_on_floor

	if global_position.y < min_floor_y - 16.0:
		global_position.y = min_floor_y
		velocity.y = 0.0

	if is_ramp_airborne:
		_air_flip_elapsed += delta
		var flip_t: float = clampf(_air_flip_elapsed / _air_flip_duration, 0.0, 1.0)
		_air_pitch_deg = lerpf(8.0, -6.0, flip_t)
		if is_on_floor() and _air_flip_elapsed > 0.16 and velocity.y <= 0.5:
			is_ramp_airborne = false
			_cancel_air_trick()
			if is_mega_airborne:
				_trigger_mega_landing()
			else:
				wall_scraped.emit(0.32)
	elif is_window_airborne:
		_window_air_elapsed += delta
		_air_pitch_deg = lerpf(14.0, -15.0, clampf(_window_air_elapsed / 0.55, 0.0, 1.0))
		if is_on_floor() and _window_air_elapsed > 0.18 and velocity.y <= 0.5:
			is_window_airborne = false
			_cancel_air_trick()
			_window_turn_remaining = 0.0
			if is_mega_airborne:
				_trigger_mega_landing()
			else:
				wall_scraped.emit(0.45)

	if is_on_floor():
		var floor_n: Vector3 = get_floor_normal()
		var raw_pitch_rad: float = asin(clampf(-floor_n.dot(forward_dir), -0.6, 0.6))
		var raw_bank_rad: float = asin(clampf(-floor_n.dot(right_dir), -0.35, 0.35))
		slope_pitch_rad = lerpf(slope_pitch_rad, raw_pitch_rad, clampf(8.0 * delta, 0.0, 1.0))
		slope_bank_rad = lerpf(slope_bank_rad, raw_bank_rad, clampf(8.0 * delta, 0.0, 1.0))
		_slope_pitch_deg = clampf(rad_to_deg(slope_pitch_rad), -24.0, 24.0)
		_slope_bank_deg = clampf(rad_to_deg(slope_bank_rad), -16.0, 16.0)
	else:
		slope_pitch_rad = lerpf(slope_pitch_rad, 0.0, clampf(5.0 * delta, 0.0, 1.0))
		slope_bank_rad = lerpf(slope_bank_rad, 0.0, clampf(5.0 * delta, 0.0, 1.0))
		_slope_pitch_deg = lerpf(_slope_pitch_deg, 0.0, clampf(6.0 * delta, 0.0, 1.0))
		_slope_bank_deg = lerpf(_slope_bank_deg, 0.0, clampf(6.0 * delta, 0.0, 1.0))

	_handle_wall_scrapes()
	_update_visual_juice(delta, steer_input)
	_update_leg_steering(delta, steer_input)
	_update_drift_sparks_and_skids(delta, steer_input)

	var grounded_audio: bool = now_on_floor and not is_ramp_airborne and not is_window_airborne
	var speed_ratio: float = clampf(move_vel.length() / maxf(max_cruise_speed, 1.0), 0.0, 1.0)
	var turn_intensity: float = 0.0
	if is_drifting:
		turn_intensity = clampf(0.65 + 0.35 * absf(steer_input), 0.0, 1.0)
	elif slip_timer > 0.0:
		turn_intensity = 0.85
	elif absf(steer_input) > 0.15 and move_vel.length() > 6.0:
		turn_intensity = clampf(absf(steer_input) * 0.45 + clampf(absf(lat_speed) / 6.0, 0.0, 0.45), 0.0, 0.85)
	if active_powerup == PowerUpKind.FIRE_EXTINGUISHER:
		speed_ratio = 1.0
	AudioManager.update_speed_audio(speed_ratio, grounded_audio, turbo_timer > 0.0 or active_powerup == PowerUpKind.FIRE_EXTINGUISHER, _on_boardroom_table, on_slide)
	AudioManager.update_turn_audio(turn_intensity, grounded_audio)
	AudioManager.update_grind_audio(false)


func _update_showcase_idle(delta: float) -> void:
	var blend: float = clampf(10.0 * delta, 0.0, 1.0)
	visual_root.position.y = lerpf(visual_root.position.y, 0.0, blend)
	executive_chair.rotation_degrees = executive_chair.rotation_degrees.lerp(Vector3.ZERO, blend)
	worker_body.position = worker_body.position.lerp(Vector3(0.0, _base_worker_y + sin(_time * 2.4) * 0.012, _base_worker_z), blend)
	worker_body.rotation_degrees = worker_body.rotation_degrees.lerp(Vector3(_base_worker_pitch, 0.0, 0.0), blend)
	hip_left.rotation_degrees = hip_left.rotation_degrees.lerp(Vector3(_base_hip_pitch, 4.0, 3.0), blend)
	hip_right.rotation_degrees = hip_right.rotation_degrees.lerp(Vector3(_base_hip_pitch, -4.0, -3.0), blend)
	knee_left.rotation_degrees.x = lerpf(knee_left.rotation_degrees.x, 0.0, blend)
	knee_right.rotation_degrees.x = lerpf(knee_right.rotation_degrees.x, 0.0, blend)

	if _desk_flip_timer > 0.0:
		_desk_flip_timer = maxf(_desk_flip_timer - delta, 0.0)
		var flip_blend: float = clampf(18.0 * delta, 0.0, 1.0)
		visual_root.rotation_degrees = visual_root.rotation_degrees.lerp(Vector3(0.0, -8.0, 0.0), clampf(8.0 * delta, 0.0, 1.0))
		torso_pivot.rotation_degrees = torso_pivot.rotation_degrees.lerp(Vector3(18.0, 0.0, -8.0), flip_blend)
		head_pivot.rotation_degrees = head_pivot.rotation_degrees.lerp(Vector3(14.0, -10.0, 0.0), flip_blend)
		arm_left.rotation_degrees = arm_left.rotation_degrees.lerp(Vector3(148.0, 14.0, -36.0), flip_blend)
		arm_right.rotation_degrees = arm_right.rotation_degrees.lerp(Vector3(148.0, -14.0, 36.0), flip_blend)
		tie_pivot.rotation_degrees = tie_pivot.rotation_degrees.lerp(Vector3(-22.0, 0.0, 12.0), flip_blend)
	else:
		# Seated sideways at the desk typing frustratedly on the laptop
		visual_root.rotation_degrees = visual_root.rotation_degrees.lerp(Vector3(0.0, -42.0 + sin(_time * 0.8) * 1.8, 0.0), clampf(6.0 * delta, 0.0, 1.0))
		torso_pivot.rotation_degrees = torso_pivot.rotation_degrees.lerp(Vector3(-9.5 + sin(_time * 3.2) * 1.8, 0.0, 0.0), blend)
		head_pivot.rotation_degrees = head_pivot.rotation_degrees.lerp(Vector3(-14.0 + sin(_time * 5.0) * 2.5, sin(_time * 3.8) * 4.5, 0.0), blend)
		tie_pivot.rotation_degrees = tie_pivot.rotation_degrees.lerp(Vector3(10.0, 0.0, sin(_time * 2.2) * 2.5), blend)
		arm_left.rotation_degrees = Vector3(54.0 + sin(_time * 18.0) * 8.0, -8.0, -6.0)
		arm_right.rotation_degrees = Vector3(54.0 + cos(_time * 19.5) * 8.0, 8.0, 6.0)

	drift_sparks_left.emitting = false
	drift_sparks_right.emitting = false
	if is_instance_valid(_water_splash_left):
		_water_splash_left.emitting = false
	if is_instance_valid(_water_splash_right):
		_water_splash_right.emitting = false
	drift_light.visible = false
	AudioManager.update_speed_audio(0.0, false)
	AudioManager.update_turn_audio(0.0, false)
	AudioManager.update_grind_audio(false)


func _update_crash_tumble(delta: float) -> void:
	# Empty chair spins out and tips backward at impact point
	executive_chair.rotation_degrees.y += _crash_chair_spin * delta
	_crash_chair_spin = lerpf(_crash_chair_spin, 0.0, clampf(4.2 * delta, 0.0, 1.0))
	executive_chair.rotation_degrees.x = lerpf(executive_chair.rotation_degrees.x, _crash_chair_tilt, clampf(7.5 * delta, 0.0, 1.0))

	# Ejected worker launches forward off the chair, drops to the floor, and slides
	_crash_vel.y -= 24.0 * delta
	worker_body.position += _crash_vel * delta

	# Pitch worker forward (-88 deg around X = face-first toward -Z)
	var pitch_rate: float = 10.0 if worker_body.position.y > 0.18 else 14.0
	worker_body.rotation_degrees.x = lerpf(worker_body.rotation_degrees.x, -88.0, clampf(pitch_rate * delta, 0.0, 1.0))
	worker_body.rotation_degrees.z = lerpf(worker_body.rotation_degrees.z, 12.0, clampf(8.0 * delta, 0.0, 1.0))

	# Relax/flail limbs forward during tumble
	var blend: float = clampf(9.0 * delta, 0.0, 1.0)
	hip_left.rotation_degrees = hip_left.rotation_degrees.lerp(Vector3(-8.0, 14.0, 8.0), blend)
	hip_right.rotation_degrees = hip_right.rotation_degrees.lerp(Vector3(-12.0, -16.0, -8.0), blend)
	knee_left.rotation_degrees.x = lerpf(knee_left.rotation_degrees.x, 12.0, blend)
	knee_right.rotation_degrees.x = lerpf(knee_right.rotation_degrees.x, 8.0, blend)

	if worker_body.position.y <= 0.16:
		worker_body.position.y = 0.16
		if _crash_vel.y < -2.2:
			_crash_vel.y = -_crash_vel.y * 0.32
		else:
			_crash_vel.y = 0.0
		_crash_vel.x = lerpf(_crash_vel.x, 0.0, clampf(4.8 * delta, 0.0, 1.0))
		_crash_vel.z = lerpf(_crash_vel.z, 0.0, clampf(4.2 * delta, 0.0, 1.0))


func _release_drift() -> void:
	if drift_charge >= 2.0:
		turbo_bonus_speed = 6.5
		turbo_timer = 1.25
		AudioManager.play_turbo_boost(2)
		turbo_triggered.emit(2)
	elif drift_charge >= 1.0:
		turbo_bonus_speed = 4.5
		turbo_timer = 1.2
		AudioManager.play_turbo_boost(1)
		turbo_triggered.emit(1)
	is_drifting = false
	drift_dir = 0
	drift_charge = 0.0


func _handle_wall_scrapes() -> void:
	for i: int in range(get_slide_collision_count()):
		var col: KinematicCollision3D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is CollisionObject3D and ((collider as CollisionObject3D).collision_layer & 16) == 0:
			continue
		var normal: Vector3 = col.get_normal()
		if absf(normal.y) > 0.5:
			continue
		move_vel = move_vel.slide(normal) + normal * 3.5
		move_vel *= 0.88
		if move_vel.length_squared() > 1.0:
			var vel_yaw: float = atan2(-move_vel.x, -move_vel.z)
			heading_yaw = lerp_angle(heading_yaw, vel_yaw, 0.35)
		if _scrape_cooldown <= 0.0:
			_scrape_cooldown = 0.16
			AudioManager.play_desk_clatter(0.45)
			wall_scraped.emit(0.45)
		break


func _update_slowmo(delta: float) -> void:
	if _slowmo_real_timer <= 0.0:
		if not is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = 1.0
		return

	var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
	_slowmo_real_timer = maxf(_slowmo_real_timer - real_delta, 0.0)
	var total_dur: float = maxf(_slowmo_total_dur, 0.1)
	var p: float = 1.0 - (_slowmo_real_timer / total_dur)
	if p < 0.16:
		Engine.time_scale = lerpf(1.0, _slowmo_min_scale, p / 0.16)
	elif p < 0.72:
		Engine.time_scale = _slowmo_min_scale
	else:
		Engine.time_scale = lerpf(_slowmo_min_scale, 1.0, (p - 0.72) / 0.28)
	if _slowmo_real_timer <= 0.0:
		Engine.time_scale = 1.0


func _update_visual_juice(delta: float, steer_input: float) -> void:
	var speed: float = move_vel.length()
	var on_slide: bool = is_on_slide()
	var on_stairs: bool = is_on_stairs() and is_on_floor() and not is_ramp_airborne

	var exp_slow: float = 1.0 - exp(-9.5 * delta)
	var exp_fast: float = 1.0 - exp(-14.0 * delta)
	var exp_kick: float = 1.0 - exp(-11.0 * delta)

	var target_kickout: float = steer_input * 12.0
	var target_chair_bank: float = steer_input * 14.0
	var target_chair_swivel: float = -steer_input * 6.5
	var target_roll_root: float = steer_input * 4.5
	if is_drifting:
		target_kickout = float(drift_dir) * 32.0 + steer_input * 9.0
		target_chair_bank = clampf(float(drift_dir) * 22.0 + steer_input * 3.0, -24.0, 24.0)
		target_chair_swivel = -float(drift_dir) * 10.0
		target_roll_root = float(drift_dir) * 6.0
	if on_slide:
		var sbank: float = _get_active_slide_bank_deg()
		target_roll_root += sbank * 0.45
		target_chair_bank += sbank * 0.55
	if slip_timer > 0.0:
		target_kickout += sin(_time * 17.0) * 42.0
		target_chair_bank += cos(_time * 15.0) * 16.0

	_visual_kickout_deg = lerpf(_visual_kickout_deg, target_kickout, exp_kick)
	_visual_bank_deg = lerpf(_visual_bank_deg, target_roll_root, exp_slow)
	_chair_bank_deg = lerpf(_chair_bank_deg, target_chair_bank, exp_slow)
	_chair_swivel_deg = lerpf(_chair_swivel_deg, target_chair_swivel, exp_slow)

	# Compose floor-normal slope & jump-trick rotations smoothly on VisualRoot via Quaternion slerp
	var base_pitch: float = _air_pitch_deg if (is_ramp_airborne or is_window_airborne) else _slope_pitch_deg
	var base_roll: float = _visual_bank_deg + _air_flip_bank_deg + _pipe_exit_roll_deg + _slope_bank_deg
	var base_yaw: float = heading_yaw + deg_to_rad(_visual_kickout_deg + _air_flip_yaw_deg)
	var base_quat: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(base_pitch), base_yaw, deg_to_rad(base_roll)))
	var trick_quat: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(_trick_pitch_deg), deg_to_rad(_trick_yaw_deg), deg_to_rad(_trick_roll_deg)))
	var target_quat: Quaternion = base_quat * trick_quat
	var cur_quat: Quaternion = visual_root.basis.get_rotation_quaternion()
	visual_root.basis = Basis(cur_quat.slerp(target_quat, exp_fast))

	# Independent ChairPivot bank + counter-swivel + landing imbalance wobble
	if is_instance_valid(chair_pivot):
		chair_pivot.rotation_degrees = Vector3(
			_land_imbalance_deg.x,
			_chair_swivel_deg + _land_imbalance_deg.y,
			_chair_bank_deg + _land_imbalance_deg.z
		)
	# Independent CharacterPivot seat-pop bounce & mid-air hop/stand vertical offset
	if is_instance_valid(character_pivot):
		character_pivot.position.y = _trick_char_lift_y + _land_char_pop_y

	# Spin all 5 caster wheels proportionally to speed (slow down in air)
	var wheel_spin: float = (speed * delta) / 0.038
	if is_ramp_airborne or is_window_airborne:
		wheel_spin *= 0.25
	for wheel: MeshInstance3D in _caster_wheels:
		wheel.rotation.x -= wheel_spin

	if on_stairs:
		_stair_bounce_phase += delta * 12.5 * clampf(speed / 10.0, 0.75, 1.35)
		var hop: float = absf(sin(_stair_bounce_phase))
		visual_root.position.y = hop * 0.17
		executive_chair.rotation_degrees.x = sin(_stair_bounce_phase * 2.0) * 9.5 - 6.0
		executive_chair.rotation_degrees.z = cos(_stair_bounce_phase) * 9.0
		worker_body.position.y = _base_worker_y + absf(sin(_stair_bounce_phase - 0.55)) * 0.11
		torso_pivot.rotation_degrees.x = -12.0 + sin(_stair_bounce_phase * 2.0) * 10.0
		torso_pivot.rotation_degrees.z = cos(_stair_bounce_phase) * 11.0
		head_pivot.rotation_degrees.x = sin(_stair_bounce_phase * 2.0 - 0.8) * 18.0
		head_pivot.rotation_degrees.z = cos(_stair_bounce_phase) * 12.0
		head_pivot.rotation_degrees.y = sin(_stair_bounce_phase * 0.7) * 14.0
		tie_pivot.rotation_degrees.x = -18.0 + sin(_stair_bounce_phase * 2.0) * 28.0
		tie_pivot.rotation_degrees.z = cos(_stair_bounce_phase) * 22.0
		arm_left.rotation_degrees = Vector3(45.0 + sin(_stair_bounce_phase) * 38.0, 0.0, -32.0 - hop * 24.0)
		arm_right.rotation_degrees = Vector3(45.0 - sin(_stair_bounce_phase) * 38.0, 0.0, 32.0 + hop * 24.0)
		return

	if _apply_stumble_pose(delta):
		return

	# Recover stair/stumble offsets smoothly on inner chair/worker meshes
	visual_root.position.y = lerpf(visual_root.position.y, 0.0, exp_slow)
	executive_chair.rotation_degrees = executive_chair.rotation_degrees.lerp(Vector3.ZERO, exp_slow)
	worker_body.position = worker_body.position.lerp(Vector3(0.0, _base_worker_y, _base_worker_z), exp_slow)
	worker_body.rotation_degrees = worker_body.rotation_degrees.lerp(Vector3(_base_worker_pitch, 0.0, 0.0), exp_slow)

	# Fluid humanoid counter-lean into corners slightly ahead of ChairPivot tilt + mid-air trick poses
	var target_torso_z: float = clampf(target_chair_bank * 0.85, -18.0, 18.0)
	var target_torso_x: float = -10.0 if turbo_timer > 0.0 else (-4.5 if not on_slide else 10.5)
	target_torso_x += _land_torso_dip_deg
	var target_arm_l := Vector3(10.0, 0.0, -4.0)
	var target_arm_r := Vector3(10.0, 0.0, 4.0)
	if is_ramp_airborne:
		target_torso_x = lerpf(6.0, -28.0, _trick_nose_lean_blend)
		target_arm_l = Vector3(lerpf(85.0, 154.0, _trick_stand_blend), lerpf(0.0, 14.0, _trick_stand_blend), lerpf(-44.0, -34.0, _trick_stand_blend))
		target_arm_r = Vector3(lerpf(85.0, 154.0, _trick_stand_blend), lerpf(0.0, -14.0, _trick_stand_blend), lerpf(44.0, 34.0, _trick_stand_blend))
	elif is_window_airborne:
		target_torso_x = -18.0
		target_arm_l = Vector3(62.0, 22.0, -18.0)
		target_arm_r = Vector3(62.0, -22.0, 18.0)
	elif on_slide:
		target_arm_l = Vector3(28.0, 0.0, -18.0)
		target_arm_r = Vector3(28.0, 0.0, 18.0)

	torso_pivot.rotation_degrees.z = lerpf(torso_pivot.rotation_degrees.z, target_torso_z, exp_fast)
	torso_pivot.rotation_degrees.x = lerpf(torso_pivot.rotation_degrees.x, target_torso_x, exp_fast)
	arm_left.rotation_degrees = arm_left.rotation_degrees.lerp(target_arm_l, exp_fast)
	arm_right.rotation_degrees = arm_right.rotation_degrees.lerp(target_arm_r, exp_fast)

	var target_head_y: float = steer_input * 22.0 + (float(drift_dir) * 14.0 if is_drifting else 0.0)
	var target_head_x: float = lerpf(-2.0, -16.0, _trick_nose_lean_blend)
	head_pivot.rotation_degrees.x = lerpf(head_pivot.rotation_degrees.x, target_head_x, exp_fast)
	head_pivot.rotation_degrees.y = lerpf(head_pivot.rotation_degrees.y, target_head_y, exp_fast)
	head_pivot.rotation_degrees.z = lerpf(head_pivot.rotation_degrees.z, target_torso_z * 0.55, exp_fast)

	# Necktie trails backward with speed and sways laterally
	var tie_trail_x: float = -clampf(speed * 1.45, 6.0, 42.0) + sin(_time * 18.0) * 3.2
	var tie_sway_z: float = clampf(-_chair_bank_deg * 0.85, -18.0, 18.0) + cos(_time * 14.0) * 2.5
	tie_pivot.rotation_degrees.x = lerpf(tie_pivot.rotation_degrees.x, tie_trail_x, exp_fast)
	tie_pivot.rotation_degrees.z = lerpf(tie_pivot.rotation_degrees.z, tie_sway_z, exp_fast)


func _update_leg_steering(delta: float, steer_input: float) -> void:
	# Neutral braced pose when going straight: feet slightly lifted & braced forward
	var l_hip_rot := Vector3(_base_hip_pitch, 6.0, 3.0)
	var l_knee_rot_x: float = 14.0
	var r_hip_rot := Vector3(_base_hip_pitch, -6.0, -3.0)
	var r_knee_rot_x: float = 14.0

	if stumble_timer > 0.0:
		var k_swing: float = sin(_time * 16.0) * 24.0
		l_hip_rot = Vector3(-16.0 + k_swing, 14.0, 12.0)
		r_hip_rot = Vector3(-16.0 - k_swing, -14.0, -12.0)
		l_knee_rot_x = -20.0 + k_swing * 0.4
		r_knee_rot_x = -20.0 - k_swing * 0.4
	elif is_on_stairs() and is_on_floor() and not is_ramp_airborne:
		var kick_l: float = sin(_stair_bounce_phase) * 26.0
		var kick_r: float = -sin(_stair_bounce_phase) * 26.0
		l_hip_rot = Vector3(_base_hip_pitch + 14.0 + kick_l, 12.0, 8.0)
		r_hip_rot = Vector3(_base_hip_pitch + 14.0 + kick_r, -12.0, -8.0)
		l_knee_rot_x = -8.0 + kick_l * 0.6
		r_knee_rot_x = -8.0 + kick_r * 0.6
	elif is_ramp_airborne or is_window_airborne:
		l_hip_rot = Vector3(32.0 * (1.0 - _trick_stand_blend), 10.0, 8.0 * (1.0 - _trick_stand_blend))
		r_hip_rot = Vector3(32.0 * (1.0 - _trick_stand_blend), -10.0, -8.0 * (1.0 - _trick_stand_blend))
		l_knee_rot_x = -24.0 * (1.0 - _trick_stand_blend)
		r_knee_rot_x = -24.0 * (1.0 - _trick_stand_blend)
		if _trick_stand_blend > 0.05:
			# Extend hips down into upright standing legs on the chair seat
			l_hip_rot.x = lerpf(32.0, -86.0, _trick_stand_blend)
			r_hip_rot.x = lerpf(32.0, -86.0, _trick_stand_blend)
			l_knee_rot_x = lerpf(-24.0, 6.0, _trick_stand_blend)
			r_knee_rot_x = lerpf(-24.0, 6.0, _trick_stand_blend)
	else:
		var turn_strength: float = absf(steer_input)
		if is_drifting:
			turn_strength = 1.0
		var active_dir: int = drift_dir if is_drifting else (1 if steer_input > 0.1 else (-1 if steer_input < -0.1 else 0))

		if active_dir != 0 and turn_strength > 0.1:
			var push_kick: float = (4.0 + sin(_time * 13.0) * 18.0) if not is_drifting else -12.0
			if active_dir > 0:
				l_hip_rot = Vector3(-13.0 * turn_strength, 30.0 * turn_strength, 10.0 * turn_strength)
				l_knee_rot_x = push_kick * turn_strength
				r_hip_rot = Vector3(18.0 * turn_strength, -8.0, -5.0)
				r_knee_rot_x = 8.0 * turn_strength
			else:
				r_hip_rot = Vector3(-13.0 * turn_strength, -30.0 * turn_strength, -10.0 * turn_strength)
				r_knee_rot_x = push_kick * turn_strength
				l_hip_rot = Vector3(18.0 * turn_strength, 8.0, 5.0)
				l_knee_rot_x = 8.0 * turn_strength

	var blend: float = clampf(14.0 * delta, 0.0, 1.0)
	hip_left.rotation_degrees = hip_left.rotation_degrees.lerp(l_hip_rot, blend)
	knee_left.rotation_degrees.x = lerpf(knee_left.rotation_degrees.x, l_knee_rot_x, blend)
	hip_right.rotation_degrees = hip_right.rotation_degrees.lerp(r_hip_rot, blend)
	knee_right.rotation_degrees.x = lerpf(knee_right.rotation_degrees.x, r_knee_rot_x, blend)


func _update_drift_sparks_and_skids(delta: float, steer_input: float) -> void:
	var speed: float = move_vel.length()
	var on_slide: bool = is_on_slide()
	var is_turning: bool = absf(steer_input) > 0.10 and speed > 7.5
	var show_sparks: bool = not (is_ramp_airborne or is_window_airborne) and (is_turning or is_drifting or on_slide or turbo_timer > 0.0 or slip_timer > 0.0 or _scrape_cooldown > 0.0) and speed > 7.5

	drift_sparks_left.emitting = show_sparks and (is_drifting or on_slide or turbo_timer > 0.0 or slip_timer > 0.0 or steer_input <= 0.1 or absf(steer_input) > 0.35 or _scrape_cooldown > 0.0)
	drift_sparks_right.emitting = show_sparks and (is_drifting or on_slide or turbo_timer > 0.0 or slip_timer > 0.0 or steer_input >= -0.1 or absf(steer_input) > 0.35 or _scrape_cooldown > 0.0)

	var ratio: float = 1.0 if (is_drifting or turbo_timer > 0.0 or on_slide) else clampf(absf(steer_input) * 0.85, 0.35, 0.85)
	drift_sparks_left.amount_ratio = ratio
	drift_sparks_right.amount_ratio = ratio

	var splashing: bool = not (is_ramp_airborne or is_window_airborne) and is_on_floor() and (is_in_puddle() or slip_timer > 0.0) and speed > 5.0
	if is_instance_valid(_water_splash_left):
		_water_splash_left.emitting = splashing
	if is_instance_valid(_water_splash_right):
		_water_splash_right.emitting = splashing

	if show_sparks:
		var qm: QuadMesh = drift_sparks_left.draw_pass_1 as QuadMesh
		if qm != null and qm.material is StandardMaterial3D:
			var mat: StandardMaterial3D = qm.material as StandardMaterial3D
			if on_slide and not is_drifting and turbo_timer <= 0.0:
				mat.albedo_color = Color(0.55, 0.94, 1.0, 0.95)
				mat.emission = Color(0.25, 0.85, 1.0, 1.0)
				mat.emission_energy_multiplier = 3.0
			elif turbo_timer > 0.0 or drift_charge >= 2.0:
				mat.albedo_color = Color(1.0, 0.55, 0.15, 0.95)
				mat.emission = Color(1.0, 0.42, 0.08, 1.0)
				mat.emission_energy_multiplier = 3.5
			elif drift_charge >= 1.0:
				mat.albedo_color = Color(0.32, 0.85, 1.0, 0.95)
				mat.emission = Color(0.18, 0.75, 1.0, 1.0)
				mat.emission_energy_multiplier = 3.2
			else:
				mat.albedo_color = Color(1.0, 0.84, 0.32, 0.92)
				mat.emission = Color(1.0, 0.68, 0.18, 1.0)
				mat.emission_energy_multiplier = 2.6

	if is_drifting or turbo_timer > 0.0:
		drift_light.visible = true
		if turbo_timer > 0.0 or drift_charge >= 2.0:
			drift_light.light_color = Color(1.0, 0.44, 0.08, 1.0)
			drift_light.light_energy = 3.8 + (sin(_time * 24.0) * 0.45 if turbo_timer > 0.0 else 0.0)
		elif drift_charge >= 1.0:
			drift_light.light_color = Color(0.20, 0.80, 1.0, 1.0)
			drift_light.light_energy = 2.8
		else:
			drift_light.light_color = Color(0.45, 0.82, 1.0, 1.0)
			drift_light.light_energy = 1.6
	else:
		drift_light.visible = false
		drift_light.light_energy = 0.0

	var make_skids: bool = not (is_ramp_airborne or is_window_airborne) and is_on_floor() and (is_drifting or (absf(steer_input) > 0.65 and speed > 14.0)) and speed > 8.0
	if make_skids and not _skid_pool.is_empty():
		_skid_timer -= delta
		if _skid_timer <= 0.0:
			_skid_timer = 0.035 if is_drifting else 0.055
			var vis_yaw: float = visual_root.rotation.y
			var right_vis: Vector3 = Vector3(cos(vis_yaw), 0.0, -sin(vis_yaw))
			var back_vis: Vector3 = Vector3(sin(vis_yaw), 0.0, cos(vis_yaw)) * 0.25
			for side: float in [-0.24, 0.24]:
				var quad: MeshInstance3D = _skid_pool[_skid_index]
				_skid_index = (_skid_index + 1) % _skid_pool.size()
				quad.global_position = global_position + back_vis + right_vis * side + Vector3(0.0, 0.016, 0.0)
				quad.rotation = Vector3(0.0, vis_yaw, 0.0)
				quad.visible = true


func get_focus_position() -> Vector3:
	if _is_crashing:
		return worker_body.global_position
	return global_position


func get_heading_direction() -> Vector3:
	return Vector3(-sin(heading_yaw), 0.0, -cos(heading_yaw))


func get_velocity_direction() -> Vector3:
	if move_vel.length_squared() < 0.25:
		return get_heading_direction()
	return move_vel.normalized()


func get_speed() -> float:
	return move_vel.length()


func get_drift_tier() -> int:
	if not is_drifting:
		return 0
	if drift_charge >= 2.0:
		return 2
	if drift_charge >= 1.0:
		return 1
	return 0


func trigger_water_slip() -> void:
	if not is_alive or slip_timer > 0.3 or is_immune:
		return
	slip_timer = 1.15
	AudioManager.play_water_splash(false)
	water_slipped.emit()


func trigger_ramp_jump(jump_vel: float, forward_boost: float) -> void:
	if not is_alive or _jump_cooldown > 0.0:
		return
	_jump_cooldown = 0.75
	_pending_jump_vel = jump_vel
	is_ramp_airborne = true
	is_drifting = false
	_ramp_flip_sfx_played = false
	_air_flip_elapsed = 0.0
	_air_flip_duration = 0.85
	var steer: float = Input.get_axis("move_right", "move_left")
	if absf(steer) > 0.15:
		_air_flip_dir = 1.0 if steer > 0.0 else -1.0
	else:
		_air_flip_dir = 1.0 if randf() > 0.5 else -1.0
	_slowmo_real_timer = 0.65
	_slowmo_total_dur = 0.65
	_slowmo_min_scale = 0.36
	move_vel += get_heading_direction() * (forward_boost * 0.65)
	turbo_timer = maxf(turbo_timer, 0.95)
	turbo_bonus_speed = maxf(turbo_bonus_speed, 3.2)
	_start_random_jump_trick(_air_flip_duration)
	AudioManager.play_jump()
	ramp_jumped.emit()


func _start_random_jump_trick(duration_sec: float, forced_trick: int = -1) -> void:
	var pool: Array[int] = [
		JumpTrick.HORIZONTAL_SPIN,
		JumpTrick.FRONT_FLIP,
		JumpTrick.BACK_FLIP,
		JumpTrick.NOSE_DIP,
		JumpTrick.STAND_CELEBRATE,
		JumpTrick.SEAT_HOP,
	]
	pool.erase(_last_jump_trick)
	var chosen: int = forced_trick if (forced_trick >= 0 and forced_trick <= 5) else pool[randi() % pool.size()]
	_last_jump_trick = chosen
	_trigger_specific_trick(chosen, duration_sec)


func _trigger_specific_trick(trick_id: int, duration_sec: float) -> void:
	_cancel_air_trick()
	_active_jump_trick = trick_id
	if not is_inside_tree():
		return
	var dur: float = maxf(duration_sec, 0.55)
	_trick_tween = create_tween()

	match trick_id:
		JumpTrick.HORIZONTAL_SPIN:
			AudioManager.play_flip()
			if randf() < 0.45:
				# 180 whip + unwind cleanly forward before touchdown
				_trick_tween.tween_property(self, "_trick_yaw_deg", 180.0 * _air_flip_dir, dur * 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				_trick_tween.tween_property(self, "_trick_yaw_deg", 0.0, dur * 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			else:
				_trick_tween.tween_property(self, "_trick_yaw_deg", 360.0 * _air_flip_dir, dur * 0.84).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		JumpTrick.FRONT_FLIP:
			AudioManager.play_flip()
			_trick_tween.tween_property(self, "_trick_pitch_deg", -360.0, dur * 0.84).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		JumpTrick.BACK_FLIP:
			AudioManager.play_flip()
			_trick_tween.tween_property(self, "_trick_pitch_deg", 360.0, dur * 0.84).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		JumpTrick.NOSE_DIP:
			var dip_deg: float = -randf_range(35.0, 45.0)
			_trick_tween.tween_property(self, "_trick_pitch_deg", dip_deg, dur * 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_trick_tween.parallel().tween_property(self, "_trick_nose_lean_blend", 1.0, dur * 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_trick_tween.tween_interval(dur * 0.14)
			_trick_tween.tween_property(self, "_trick_pitch_deg", 0.0, dur * 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			_trick_tween.parallel().tween_property(self, "_trick_nose_lean_blend", 0.0, dur * 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		JumpTrick.STAND_CELEBRATE:
			_trick_tween.tween_property(self, "_trick_char_lift_y", 0.40, dur * 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_trick_tween.parallel().tween_property(self, "_trick_stand_blend", 1.0, dur * 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_trick_tween.tween_interval(dur * 0.32)
			_trick_tween.tween_property(self, "_trick_char_lift_y", 0.0, dur * 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_trick_tween.parallel().tween_property(self, "_trick_stand_blend", 0.0, dur * 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		JumpTrick.SEAT_HOP:
			_trick_tween.tween_property(self, "_trick_char_lift_y", 0.35, dur * 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_trick_tween.tween_property(self, "_trick_char_lift_y", 0.0, dur * 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _cancel_air_trick() -> void:
	if _trick_tween != null and _trick_tween.is_valid():
		_trick_tween.kill()
	_trick_tween = null
	_active_jump_trick = -1
	_air_flip_yaw_deg = 0.0
	_air_flip_bank_deg = 0.0
	_air_pitch_deg = 0.0
	_trick_yaw_deg = 0.0
	_trick_pitch_deg = 0.0
	_trick_roll_deg = 0.0
	_trick_char_lift_y = 0.0
	_trick_stand_blend = 0.0
	_trick_nose_lean_blend = 0.0


func _settle_trick_for_window() -> void:
	if _trick_tween != null and _trick_tween.is_valid():
		_trick_tween.kill()
	_trick_tween = null
	_trick_yaw_deg = wrapf(_trick_yaw_deg, -180.0, 180.0)
	_trick_pitch_deg = wrapf(_trick_pitch_deg, -180.0, 180.0)
	_trick_roll_deg = wrapf(_trick_roll_deg, -180.0, 180.0)
	if is_inside_tree():
		_trick_tween = create_tween().set_parallel(true)
		_trick_tween.tween_property(self, "_trick_yaw_deg", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_trick_tween.tween_property(self, "_trick_pitch_deg", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_trick_tween.tween_property(self, "_trick_roll_deg", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_trick_tween.tween_property(self, "_trick_char_lift_y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_trick_tween.tween_property(self, "_trick_stand_blend", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_trick_tween.tween_property(self, "_trick_nose_lean_blend", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _trigger_cartoon_landing(impact_speed: float) -> void:
	if in_pipe_mode or is_grinding or not is_inside_tree():
		return
	if _land_tween != null and _land_tween.is_valid():
		_land_tween.kill()
	var intensity: float = clampf(impact_speed / 12.0, 0.65, 1.35)
	var sign_z: float = 1.0 if randf() > 0.5 else -1.0
	var sign_x: float = 1.0 if randf() > 0.5 else -1.0
	_land_imbalance_deg = Vector3(
		sign_x * randf_range(6.0, 10.0) * clampf(intensity, 0.8, 1.15),
		0.0,
		sign_z * randf_range(10.0, 16.0) * clampf(intensity, 0.8, 1.15)
	)
	_land_char_pop_y = 0.0
	_land_torso_dip_deg = 0.0

	if is_instance_valid(chair_pivot):
		chair_pivot.scale = Vector3(1.12, 0.86, 1.12)

	_land_tween = create_tween().set_parallel(true)
	if is_instance_valid(chair_pivot):
		_land_tween.tween_property(chair_pivot, "scale", Vector3.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_land_tween.tween_property(self, "_land_imbalance_deg", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# Cartoon seat-pop bounce: pop CharacterPivot up (+0.28m, 0.14s) then bounce down (0.14s, TRANS_BOUNCE)
	var pop_seq: Tween = create_tween()
	pop_seq.tween_property(self, "_land_char_pop_y", 0.28, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_seq.parallel().tween_property(self, "_land_torso_dip_deg", -14.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_seq.tween_property(self, "_land_char_pop_y", 0.0, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	pop_seq.parallel().tween_property(self, "_land_torso_dip_deg", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func trigger_mega_jump(jump_vel: float, forward_boost: float, target_floor_y: float) -> void:
	if not is_alive:
		return
	_jump_cooldown = 0.0
	trigger_ramp_jump(jump_vel, forward_boost)
	is_mega_airborne = true
	var min_launch_spd: float = 18.8
	if move_vel.length() < min_launch_spd:
		move_vel = get_heading_direction() * min_launch_spd
	_air_flip_duration = 1.65
	_slowmo_real_timer = 2.45
	_slowmo_total_dur = 2.45
	_slowmo_min_scale = 0.34
	min_floor_y = minf(min_floor_y, target_floor_y)
	# Re-run trick smoothly across the longer mega-jump flight duration
	_trigger_specific_trick(_active_jump_trick if _active_jump_trick >= 0 else JumpTrick.FRONT_FLIP, 1.45)


func _trigger_mega_landing() -> void:
	is_mega_airborne = false
	_landing_jolt_timer = 0.52
	_slowmo_real_timer = minf(_slowmo_real_timer, 0.24)
	AudioManager.play_land(24.0)
	_trigger_cartoon_landing(24.0)
	wall_scraped.emit(0.75)
	mega_landed.emit(maxf(absf(_last_y_velocity), 14.0))


func trigger_window_break(jump_vel: float, forward_boost: float, side_turn_rad: float, banner_text: String) -> void:
	if not is_alive:
		return
	if is_ramp_airborne:
		_visual_kickout_deg = wrapf(_visual_kickout_deg + _air_flip_yaw_deg, -180.0, 180.0)
		_visual_bank_deg = clampf(_visual_bank_deg + _air_flip_bank_deg, -45.0, 45.0)
		_air_flip_yaw_deg = 0.0
		_air_flip_bank_deg = 0.0
		_air_pitch_deg = 0.0
		_settle_trick_for_window()
	if jump_vel > 0.0 and (not is_mega_airborne or velocity.y < jump_vel):
		_pending_jump_vel = maxf(_pending_jump_vel, jump_vel)
	is_window_airborne = true
	is_ramp_airborne = false
	is_drifting = false
	_window_air_elapsed = 0.0
	_window_turn_remaining = side_turn_rad
	if not is_mega_airborne:
		_slowmo_real_timer = 0.42
		_slowmo_total_dur = 0.42
		_slowmo_min_scale = 0.45
	else:
		_slowmo_real_timer = maxf(_slowmo_real_timer, 0.85)
	move_vel += get_heading_direction() * (forward_boost * 0.6)
	turbo_timer = maxf(turbo_timer, 1.0)
	turbo_bonus_speed = maxf(turbo_bonus_speed, 3.0)
	AudioManager.play_jump()
	AudioManager.play_glass_break()
	window_broken.emit(banner_text)


func enter_slide_zone(zone: Node) -> void:
	var was_empty: bool = not is_on_slide()
	if not _slide_zones.has(zone):
		_slide_zones.append(zone)
	if was_empty and is_alive:
		slide_entered.emit()


func exit_slide_zone(zone: Node) -> void:
	_slide_zones.erase(zone)


func is_on_slide() -> bool:
	_prune_zones(_slide_zones)
	return not _slide_zones.is_empty()


func _get_active_slide_flow_yaw() -> float:
	if _slide_zones.is_empty():
		return heading_yaw
	var z: Node = _slide_zones[_slide_zones.size() - 1]
	return float(z.get("flow_yaw"))


func _get_active_slide_bank_deg() -> float:
	if _slide_zones.is_empty():
		return 0.0
	var z: Node = _slide_zones[_slide_zones.size() - 1]
	return float(z.get("bank_deg"))


func enter_stair_zone(zone: Node) -> void:
	var was_empty: bool = not is_on_stairs()
	if not _stair_zones.has(zone):
		_stair_zones.append(zone)
	if was_empty and is_alive:
		stairs_entered.emit()


func start_grind(rail_node: Node) -> void:
	if not is_alive or is_grinding or _rail_cooldown > 0.0:
		return
	if rail_node == null or not rail_node.has_method("get_entry_info"):
		return
	var info: Dictionary = rail_node.call("get_entry_info", global_position)
	var prog: float = float(info.get("progress", 0.0))
	var total_len: float = float(info.get("length", 0.0))
	if total_len <= 1.0 or prog >= total_len - 1.0:
		return

	is_grinding = true
	_active_rail = rail_node
	_rail_progress = prog
	_rail_length = total_len
	_rail_speed = clampf(maxf(move_vel.length(), base_cruise_speed) * 1.12, 15.0, 22.0)
	_rail_time = 0.0
	_grind_point_accum = 0.0
	var side_val: Variant = rail_node.get("rail_side_sign")
	_grind_side_sign = 1.0 if (side_val == null or float(side_val) >= 0.0) else -1.0

	is_ramp_airborne = false
	is_window_airborne = false
	is_mega_airborne = false
	is_drifting = false
	_cancel_air_trick()
	_pending_jump_vel = 0.0
	_window_turn_remaining = 0.0
	_slope_pitch_deg = 0.0
	_slope_bank_deg = 0.0

	var pt: Vector3 = info.get("point", global_position)
	var tang: Vector3 = info.get("tangent", get_heading_direction())
	var tang_xz := Vector3(tang.x, 0.0, tang.z)
	if tang_xz.length_squared() < 0.001:
		tang_xz = get_heading_direction()
	else:
		tang_xz = tang_xz.normalized()
	global_position = pt + Vector3(0.0, 0.22, 0.0)
	heading_yaw = atan2(-tang_xz.x, -tang_xz.z)
	move_vel = tang_xz * _rail_speed
	velocity = Vector3(move_vel.x, 0.0, move_vel.z)
	AudioManager.play_rail_attach()
	grind_started.emit()


func _update_grinding(delta: float) -> void:
	if not is_instance_valid(_active_rail) or not _active_rail.is_inside_tree():
		_end_grind(false)
		return

	_rail_time += delta
	if _rail_time > 0.14 and Input.is_action_just_pressed("drift"):
		_end_grind(true)
		return

	_rail_progress += _rail_speed * delta
	var sample: Dictionary = _active_rail.call("sample_at_distance", _rail_progress)
	var pt: Vector3 = sample.get("point", global_position)
	var tang: Vector3 = sample.get("tangent", get_heading_direction())
	if tang.length_squared() < 0.001:
		tang = get_heading_direction()
	else:
		tang = tang.normalized()

	var tang_xz := Vector3(tang.x, 0.0, tang.z)
	if tang_xz.length_squared() < 0.001:
		tang_xz = get_heading_direction()
	else:
		tang_xz = tang_xz.normalized()

	var target_pos: Vector3 = pt + Vector3(0.0, 0.22, 0.0)
	var prev_pos: Vector3 = global_position
	global_position = target_pos
	distance_traveled += (global_position - prev_pos).length()
	heading_yaw = atan2(-tang_xz.x, -tang_xz.z)
	move_vel = tang_xz * _rail_speed
	velocity = Vector3(move_vel.x, 0.0, move_vel.z)

	# Rapidly charge Drift Boost / Caffeine Surge & tick bonus KPI points
	drift_charge = minf(drift_charge + delta * 1.45 * boost_charge_rate, 2.5)
	_grind_point_accum += delta * 160.0
	if _grind_point_accum >= 25.0:
		var pts: int = int(floor(_grind_point_accum / 25.0)) * 25
		_grind_point_accum -= float(pts)
		grind_points_earned.emit(pts)

	# 35 deg skateboard boardslide pose + balance arms
	var slope_pitch: float = clampf(rad_to_deg(asin(clampf(tang.y, -0.7, 0.7))), -28.0, 28.0)
	var blend: float = clampf(14.0 * delta, 0.0, 1.0)
	_visual_kickout_deg = lerpf(_visual_kickout_deg, 52.0 * _grind_side_sign, blend)
	_visual_bank_deg = lerpf(_visual_bank_deg, 35.0 * _grind_side_sign, blend)
	var grind_quat: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(slope_pitch), heading_yaw + deg_to_rad(_visual_kickout_deg), deg_to_rad(_visual_bank_deg)))
	visual_root.position.y = lerpf(visual_root.position.y, 0.0, blend)
	visual_root.basis = Basis(visual_root.basis.get_rotation_quaternion().slerp(grind_quat, blend))
	if is_instance_valid(chair_pivot):
		chair_pivot.rotation_degrees = chair_pivot.rotation_degrees.lerp(Vector3.ZERO, blend)
	if is_instance_valid(character_pivot):
		character_pivot.position.y = lerpf(character_pivot.position.y, 0.0, blend)
	executive_chair.rotation_degrees = executive_chair.rotation_degrees.lerp(Vector3.ZERO, blend)
	worker_body.position = worker_body.position.lerp(Vector3(0.0, _base_worker_y, _base_worker_z), blend)
	worker_body.rotation_degrees = worker_body.rotation_degrees.lerp(Vector3(_base_worker_pitch, 0.0, 0.0), blend)
	torso_pivot.rotation_degrees.z = lerpf(torso_pivot.rotation_degrees.z, -20.0 * _grind_side_sign, blend)
	torso_pivot.rotation_degrees.x = lerpf(torso_pivot.rotation_degrees.x, -8.0, blend)
	arm_left.rotation_degrees = arm_left.rotation_degrees.lerp(Vector3(38.0, 12.0, -54.0), blend)
	arm_right.rotation_degrees = arm_right.rotation_degrees.lerp(Vector3(38.0, -12.0, 54.0), blend)
	head_pivot.rotation_degrees.y = lerpf(head_pivot.rotation_degrees.y, -32.0 * _grind_side_sign, blend)
	hip_left.rotation_degrees = hip_left.rotation_degrees.lerp(Vector3(_base_hip_pitch + 8.0, 12.0 * _grind_side_sign, 5.0), blend)
	hip_right.rotation_degrees = hip_right.rotation_degrees.lerp(Vector3(_base_hip_pitch + 8.0, -12.0 * _grind_side_sign, -5.0), blend)
	knee_left.rotation_degrees.x = lerpf(knee_left.rotation_degrees.x, 20.0, blend)
	knee_right.rotation_degrees.x = lerpf(knee_right.rotation_degrees.x, 20.0, blend)

	for wheel: MeshInstance3D in _caster_wheels:
		wheel.rotation.x -= (_rail_speed * delta) / 0.038

	# Continuous bright orange/gold metal grind sparks + underglow light
	drift_sparks_left.emitting = true
	drift_sparks_right.emitting = true
	drift_sparks_left.amount_ratio = 1.0
	drift_sparks_right.amount_ratio = 1.0
	var qm: QuadMesh = drift_sparks_left.draw_pass_1 as QuadMesh
	if qm != null and qm.material is StandardMaterial3D:
		var mat: StandardMaterial3D = qm.material as StandardMaterial3D
		mat.albedo_color = Color(1.0, 0.72, 0.16, 0.98)
		mat.emission = Color(1.0, 0.56, 0.08, 1.0)
		mat.emission_energy_multiplier = 4.2
	drift_light.visible = true
	drift_light.light_color = Color(1.0, 0.62, 0.12, 1.0)
	drift_light.light_energy = 4.4 + sin(_time * 32.0) * 0.6

	if _rail_progress >= _rail_length:
		_end_grind(false)


func _end_grind(hop_off: bool) -> void:
	is_grinding = false
	in_pipe_mode = false
	_pipe_tunnel = null
	_active_rail = null
	_rail_cooldown = 0.75
	is_ramp_airborne = false
	is_window_airborne = false
	is_mega_airborne = false
	_cancel_air_trick()
	_slope_pitch_deg = 0.0
	_slope_bank_deg = 0.0
	_visual_kickout_deg = 0.0
	_visual_bank_deg = 0.0
	_window_turn_remaining = 0.0
	# Preserve heading direction strictly in XZ and let visual_root unwind cleanly to 0 deg
	move_vel = get_heading_direction() * maxf(Vector2(move_vel.x, move_vel.z).length(), _rail_speed)
	velocity.y = 0.0
	AudioManager.update_grind_audio(false)
	if hop_off:
		_pending_jump_vel = maxf(_pending_jump_vel, 8.8)
		AudioManager.play_jump()
	else:
		_pending_jump_vel = maxf(_pending_jump_vel, 4.4)
		turbo_bonus_speed = maxf(turbo_bonus_speed, 4.5)
		turbo_timer = maxf(turbo_timer, 1.05)
		AudioManager.play_turbo_boost(1)
		turbo_triggered.emit(1)
	grind_ended.emit()


func get_pipe_up_vector() -> Vector3:
	return _pipe_up_vec


func get_pipe_center() -> Vector3:
	return _pipe_center


func get_pipe_tangent() -> Vector3:
	return _pipe_tangent


func enter_pipe_mode(tunnel: Node3D) -> void:
	if not is_alive or in_pipe_mode or tunnel == null:
		return
	in_pipe_mode = true
	_pipe_tunnel = tunnel
	_pipe_entry_blend = 0.0
	is_ramp_airborne = false
	is_window_airborne = false
	is_mega_airborne = false
	is_grinding = false
	_cancel_air_trick()
	_active_rail = null
	_pipe_exit_roll_timer = 0.0
	_pipe_exit_roll_deg = 0.0

	pipe_progress = float(tunnel.call("get_entry_progress", global_position))
	var frame: Dictionary = tunnel.call("get_pipe_frame_at", pipe_progress)
	var center: Vector3 = frame["center"]
	var p_right: Vector3 = frame["right"]
	var p_up: Vector3 = frame["up"]
	var offset: Vector3 = global_position - center
	pipe_angle = clampf(atan2(offset.dot(p_right), -offset.dot(p_up)), -0.95, 0.95)
	_pipe_ang_vel = 0.0
	_pipe_speed = clampf(maxf(move_vel.length(), base_cruise_speed), 14.0, max_cruise_speed + 3.5)
	_pipe_center = center
	_pipe_tangent = frame["tangent"]
	_pipe_up_vec = (-(-p_up * cos(pipe_angle) + p_right * sin(pipe_angle))).normalized()
	min_floor_y = minf(min_floor_y, tunnel.global_position.y - 6.0)
	_was_pipe_upside_down = false
	AudioManager.set_tunnel_reverb(true)
	pipe_entered.emit()


func _update_pipe_mode(delta: float) -> void:
	if not is_instance_valid(_pipe_tunnel) or not _pipe_tunnel.is_inside_tree():
		exit_pipe_mode(null)
		return

	var steer_input: float = Input.get_axis("move_right", "move_left") # +1 Left (A), -1 Right (D)
	var drift_held: bool = Input.is_action_pressed("drift")
	var accel_held: bool = Input.is_action_pressed("accelerate")
	var brake_held: bool = Input.is_action_pressed("brake")

	if drift_held and (absf(steer_input) > 0.10 or absf(_pipe_ang_vel) > 0.22):
		if not is_drifting:
			is_drifting = true
			drift_dir = 1 if steer_input >= 0.0 else -1
			drift_charge = 0.0
	elif is_drifting:
		_release_drift()

	if is_drifting:
		drift_charge += delta * (1.0 + 0.35 * absf(steer_input)) * boost_charge_rate

	if turbo_timer > 0.0:
		turbo_timer -= delta
		if turbo_timer <= 0.0:
			turbo_bonus_speed = 0.0

	var ramp_speed: float = clampf(base_cruise_speed + distance_traveled * 0.005, base_cruise_speed, max_cruise_speed)
	var target_speed: float = ramp_speed + turbo_bonus_speed
	if accel_held:
		target_speed += throttle_bonus
	if brake_held:
		target_speed = maxf(target_speed - brake_penalty, min_speed)
	if is_drifting:
		target_speed *= 0.96
	if stumble_timer > 0.0:
		var st_ratio: float = clampf(stumble_timer / maxf(_stumble_duration, 0.1), 0.0, 1.0)
		target_speed = lerpf(target_speed, min_speed * 0.70, clampf(st_ratio * 1.25, 0.0, 1.0))
	if active_powerup == PowerUpKind.FIRE_EXTINGUISHER:
		target_speed *= 1.45
	_pipe_speed = lerpf(_pipe_speed, target_speed, clampf((2.6 if stumble_timer > 0.0 else 6.5) * delta, 0.0, 1.0))

	# Smooth 360-deg circumference angular steering with drift momentum
	var ang_max: float = (2.55 if is_drifting else 1.85) * _handling_mult
	var target_ang_vel: float = -steer_input * ang_max
	var ang_accel: float = 5.5 if is_drifting else 8.8
	_pipe_ang_vel = lerpf(_pipe_ang_vel, target_ang_vel, clampf(ang_accel * delta, 0.0, 1.0))
	pipe_angle = wrapf(pipe_angle + _pipe_ang_vel * delta, -PI, PI)
	pipe_progress += _pipe_speed * delta

	var is_upside_down: bool = absf(pipe_angle) >= deg_to_rad(145.0)
	if is_upside_down and not _was_pipe_upside_down and _pipe_flip_sfx_cooldown <= 0.0:
		_pipe_flip_sfx_cooldown = 0.65
		AudioManager.play_flip()
	_was_pipe_upside_down = is_upside_down

	var frame: Dictionary = _pipe_tunnel.call("get_pipe_frame_at", pipe_progress)
	var center: Vector3 = frame["center"]
	var tang: Vector3 = frame["tangent"]
	var p_right: Vector3 = frame["right"]
	var p_up: Vector3 = frame["up"]
	var radius: float = float(frame["radius"])
	var total_len: float = float(frame["length"])

	var radial_out: Vector3 = (-p_up * cos(pipe_angle) + p_right * sin(pipe_angle)).normalized()
	_pipe_up_vec = -radial_out
	_pipe_center = center
	_pipe_tangent = tang

	_pipe_entry_blend = move_toward(_pipe_entry_blend, 1.0, delta / 0.18)
	var remaining_len: float = total_len - pipe_progress
	if remaining_len < 12.0:
		var exit_level_t: float = clampf((12.0 - remaining_len) / 10.0, 0.0, 1.0)
		pipe_angle = lerpf(pipe_angle, 0.0, clampf(delta * (3.5 + 8.5 * exit_level_t), 0.0, 1.0))
		_pipe_ang_vel *= clampf(1.0 - delta * 6.0, 0.0, 1.0)

	var prev_pos: Vector3 = global_position
	var target_pos: Vector3 = center + radial_out * (radius - 0.04)
	if _pipe_entry_blend < 1.0:
		var smooth_pos: Vector3 = prev_pos + tang * (_pipe_speed * delta)
		global_position = smooth_pos.lerp(target_pos, _pipe_entry_blend)
	else:
		global_position = target_pos
	distance_traveled += (global_position - prev_pos).length()
	heading_yaw = atan2(-tang.x, -tang.z)

	var tang_around: Vector3 = radial_out.cross(tang).normalized()
	move_vel = tang * _pipe_speed + tang_around * (_pipe_ang_vel * radius)
	velocity = move_vel

	# Align VisualRoot flush onto the curved metal pipe wall (with drift kickout & bank)
	var base_right: Vector3 = tang.cross(_pipe_up_vec).normalized()
	var pipe_basis := Basis(base_right, _pipe_up_vec, -tang).orthonormalized()
	var target_kick: float = steer_input * 14.0 + (float(drift_dir) * 26.0 if is_drifting else 0.0)
	var target_bank: float = steer_input * 11.0 + (float(drift_dir) * 16.0 if is_drifting else 0.0)
	_visual_kickout_deg = lerpf(_visual_kickout_deg, target_kick, clampf(11.0 * delta, 0.0, 1.0))
	_visual_bank_deg = lerpf(_visual_bank_deg, target_bank, clampf(10.0 * delta, 0.0, 1.0))

	visual_root.position.y = 0.0
	visual_root.global_basis = pipe_basis * Basis.from_euler(Vector3(0.0, deg_to_rad(_visual_kickout_deg), deg_to_rad(_visual_bank_deg)))
	var p_exp: float = 1.0 - exp(-10.0 * delta)
	_chair_bank_deg = lerpf(_chair_bank_deg, float(drift_dir) * 22.0 if is_drifting else steer_input * 14.0, p_exp)
	_chair_swivel_deg = lerpf(_chair_swivel_deg, -float(drift_dir) * 10.0 if is_drifting else -steer_input * 6.5, p_exp)
	if is_instance_valid(chair_pivot):
		chair_pivot.rotation_degrees = Vector3(_land_imbalance_deg.x, _chair_swivel_deg + _land_imbalance_deg.y, _chair_bank_deg + _land_imbalance_deg.z)
	if is_instance_valid(character_pivot):
		character_pivot.position.y = _land_char_pop_y
	if not _apply_stumble_pose(delta):
		var rec_p: float = clampf(12.0 * delta, 0.0, 1.0)
		executive_chair.rotation_degrees = executive_chair.rotation_degrees.lerp(Vector3.ZERO, rec_p)
		worker_body.position = worker_body.position.lerp(Vector3(0.0, _base_worker_y, _base_worker_z), rec_p)
		worker_body.rotation_degrees = worker_body.rotation_degrees.lerp(Vector3(_base_worker_pitch, 0.0, 0.0), rec_p)
		torso_pivot.rotation_degrees.z = lerpf(torso_pivot.rotation_degrees.z, _chair_bank_deg * 0.85, p_exp)
		torso_pivot.rotation_degrees.x = lerpf(torso_pivot.rotation_degrees.x, -8.0 if turbo_timer > 0.0 else -3.5, p_exp)
		head_pivot.rotation_degrees.y = lerpf(head_pivot.rotation_degrees.y, steer_input * 20.0, p_exp)

	for wheel: MeshInstance3D in _caster_wheels:
		wheel.rotation.x -= (_pipe_speed * delta) / 0.038

	_update_leg_steering(delta, steer_input)
	_update_drift_sparks_and_skids(delta, steer_input)

	if pipe_progress >= total_len - 0.35:
		var exit_m := _pipe_tunnel.get_node_or_null("ExitPoint") as Marker3D
		exit_pipe_mode(exit_m)


func exit_pipe_mode(exit_marker: Marker3D = null) -> void:
	if not in_pipe_mode:
		return
	in_pipe_mode = false
	_pipe_exit_start_roll_deg = rad_to_deg(pipe_angle)
	_pipe_exit_roll_deg = _pipe_exit_start_roll_deg
	_pipe_exit_roll_timer = 0.35

	var horiz_tang := Vector3(_pipe_tangent.x, 0.0, _pipe_tangent.z)
	if horiz_tang.length_squared() > 0.001:
		horiz_tang = horiz_tang.normalized()
	else:
		horiz_tang = get_heading_direction()
	heading_yaw = atan2(-horiz_tang.x, -horiz_tang.z)
	move_vel = horiz_tang * _pipe_speed
	velocity = Vector3(move_vel.x, 0.0, move_vel.z)

	if exit_marker != null:
		min_floor_y = exit_marker.global_position.y
		var local_off: Vector3 = exit_marker.to_local(global_position)
		local_off.x = clampf(local_off.x, -4.6, 4.6)
		local_off.y = 0.16
		local_off.z = clampf(local_off.z, -1.5, -0.1)
		global_position = exit_marker.to_global(local_off)

	_pipe_tunnel = null
	_pipe_up_vec = Vector3.UP
	_was_pipe_upside_down = false
	AudioManager.set_tunnel_reverb(false)
	pipe_exited.emit()


func set_on_boardroom_table(active: bool) -> void:
	_on_boardroom_table = active


func exit_stair_zone(zone: Node) -> void:
	_stair_zones.erase(zone)


func is_on_stairs() -> bool:
	_prune_zones(_stair_zones)
	return not _stair_zones.is_empty()


func enter_puddle_zone(zone: Node) -> void:
	var was_empty: bool = not is_in_puddle()
	if not _puddle_zones.has(zone):
		_puddle_zones.append(zone)
	if was_empty and is_alive:
		AudioManager.play_water_splash(false)


func exit_puddle_zone(zone: Node) -> void:
	_puddle_zones.erase(zone)


func is_in_puddle() -> bool:
	_prune_zones(_puddle_zones)
	return not _puddle_zones.is_empty()


func trigger_water_jet_hit(jet_pos: Vector3, push_dir: Vector3, is_blockage: bool = false) -> void:
	if not is_alive or _water_jet_cooldown > 0.0:
		return
	if is_immune:
		_water_jet_cooldown = 0.45
		AudioManager.play_door_break()
		return
	_water_jet_cooldown = 0.65
	if is_blockage and move_vel.length() >= max_cruise_speed * 0.92:
		on_hazard_hit(jet_pos, true)
		return
	var horiz_push := Vector3(push_dir.x, 0.0, push_dir.z)
	if horiz_push.length_squared() < 0.001:
		horiz_push = global_position - jet_pos
		horiz_push.y = 0.0
	if horiz_push.length_squared() < 0.001:
		horiz_push = Vector3(cos(heading_yaw), 0.0, -sin(heading_yaw))
	horiz_push = horiz_push.normalized()

	var fwd_dir: Vector3 = get_heading_direction()
	var slowed_speed: float = maxf(move_vel.length() * 0.72, min_speed * 0.82)
	move_vel = fwd_dir * slowed_speed + horiz_push * 6.4
	slip_timer = maxf(slip_timer, 0.55)
	AudioManager.play_water_splash(true)
	wall_scraped.emit(0.75)
	water_jet_hit.emit(false)


func trigger_air_blast(blast_pos: Vector3, push_dir: Vector3) -> void:
	if not is_alive or _air_blast_cooldown > 0.0:
		return
	if is_immune:
		_air_blast_cooldown = 0.45
		return
	_air_blast_cooldown = 0.65
	var horiz_push := Vector3(push_dir.x, 0.0, push_dir.z)
	if horiz_push.length_squared() < 0.001:
		horiz_push = global_position - blast_pos
		horiz_push.y = 0.0
	if horiz_push.length_squared() < 0.001:
		horiz_push = Vector3(cos(heading_yaw), 0.0, -sin(heading_yaw))
	horiz_push = horiz_push.normalized()

	var fwd_dir: Vector3 = get_heading_direction()
	var slowed_speed: float = maxf(move_vel.length() * 0.78, min_speed * 0.85)
	move_vel = fwd_dir * slowed_speed + horiz_push * 7.4
	AudioManager.play_turbo_boost(1)
	wall_scraped.emit(0.62)
	air_blasted.emit()


func enter_restroom_audio() -> void:
	AudioManager.set_tunnel_reverb(true)


func exit_restroom_audio() -> void:
	AudioManager.set_tunnel_reverb(false)


func _prune_zones(zones: Array[Node]) -> void:
	for i: int in range(zones.size() - 1, -1, -1):
		if not is_instance_valid(zones[i]) or not zones[i].is_inside_tree():
			zones.remove_at(i)


func collect_coffee(points: int, time_bonus: float = 2.0) -> void:
	if is_alive:
		AudioManager.play_coffee_pickup()
		coffee_collected.emit(points, time_bonus)


func pass_checkpoint(time_bonus: float = 5.0) -> void:
	if is_alive:
		AudioManager.play_checkpoint(1.0)
		checkpoint_passed.emit(time_bonus)


func _apply_stumble_pose(delta: float) -> bool:
	if stumble_timer <= 0.0:
		return false
	var u: float = clampf(1.0 - (stumble_timer / maxf(_stumble_duration, 0.1)), 0.0, 1.0)
	var fall_amount: float = 0.0
	if u < 0.16:
		fall_amount = sin((u / 0.16) * PI * 0.5)
	elif u < 0.58:
		fall_amount = 1.0
	else:
		var rec: float = clampf((u - 0.58) / 0.42, 0.0, 1.0)
		fall_amount = 1.0 - (rec * rec * (3.0 - 2.0 * rec))

	var blend: float = clampf(16.0 * delta, 0.0, 1.0)
	var wobble: float = sin(_time * 18.0) * 4.5 * fall_amount
	executive_chair.rotation_degrees = executive_chair.rotation_degrees.lerp(
		Vector3(-18.0 * fall_amount + wobble, _stumble_side * 12.0 * fall_amount, _stumble_side * 15.0 * fall_amount),
		blend
	)
	worker_body.position = worker_body.position.lerp(
		Vector3(
			_stumble_side * 0.15 * fall_amount,
			_base_worker_y - 0.18 * fall_amount + absf(sin(_time * 14.0)) * 0.04 * fall_amount,
			_base_worker_z - 0.28 * fall_amount
		),
		blend
	)
	worker_body.rotation_degrees = worker_body.rotation_degrees.lerp(
		Vector3(lerpf(_base_worker_pitch, -36.0, fall_amount), _stumble_side * -14.0 * fall_amount, _stumble_side * -18.0 * fall_amount),
		blend
	)
	torso_pivot.rotation_degrees = torso_pivot.rotation_degrees.lerp(
		Vector3((-16.0 + sin(_time * 15.0) * 8.0) * fall_amount, 0.0, _stumble_side * -12.0 * fall_amount),
		blend
	)
	arm_left.rotation_degrees = arm_left.rotation_degrees.lerp(
		Vector3(lerpf(0.0, 88.0 + sin(_time * 18.0) * 28.0, fall_amount), 15.0 * fall_amount, -48.0 * fall_amount),
		blend
	)
	arm_right.rotation_degrees = arm_right.rotation_degrees.lerp(
		Vector3(lerpf(0.0, 88.0 - sin(_time * 18.0) * 28.0, fall_amount), -15.0 * fall_amount, 48.0 * fall_amount),
		blend
	)
	head_pivot.rotation_degrees = head_pivot.rotation_degrees.lerp(
		Vector3(22.0 * fall_amount, sin(_time * 12.0) * 14.0 * fall_amount, 0.0),
		blend
	)
	tie_pivot.rotation_degrees = tie_pivot.rotation_degrees.lerp(
		Vector3(-34.0 * fall_amount, 0.0, cos(_time * 16.0) * 22.0 * fall_amount),
		blend
	)
	return true


func on_hazard_hit(hazard_pos: Vector3, is_heavy: bool) -> void:
	if not is_alive or _stumble_invuln > 0.0:
		return
	if is_immune:
		smash_obstacle(null)
		return
	var to_hazard: Vector3 = hazard_pos - global_position
	if not in_pipe_mode:
		to_hazard.y = 0.0
	var speed: float = move_vel.length()
	var head_on: float = 0.0
	if to_hazard.length_squared() > 0.001 and speed > 0.1:
		head_on = move_vel.normalized().dot(to_hazard.normalized())

	var hard_hit: bool = is_heavy and speed > 10.5 and head_on > 0.25
	_trigger_stumble(hard_hit, hazard_pos, to_hazard)


func _trigger_stumble(hard_hit: bool, hazard_pos: Vector3, to_hazard: Vector3) -> void:
	_stumble_invuln = 1.30 if hard_hit else 0.75
	_stumble_duration = 1.95 if hard_hit else 1.15
	stumble_timer = _stumble_duration

	var right_dir: Vector3 = Vector3(cos(heading_yaw), 0.0, -sin(heading_yaw))
	var lat_dot: float = (hazard_pos - global_position).dot(right_dir)
	_stumble_side = -1.0 if lat_dot >= 0.0 else 1.0

	turbo_timer = 0.0
	turbo_bonus_speed = 0.0
	is_drifting = false
	drift_dir = 0
	drift_charge = 0.0

	AudioManager.play_stumble(hard_hit)

	if hard_hit:
		crash_paper_particles.restart()
		crash_paper_particles.emitting = true

	if in_pipe_mode:
		_pipe_speed = maxf(_pipe_speed * (0.42 if hard_hit else 0.65), min_speed * 0.72)
		_pipe_ang_vel = -_pipe_ang_vel * 0.5
		wall_scraped.emit(0.95 if hard_hit else 0.65)
		obstacle_stumbled.emit(hard_hit)
		return

	var slow_factor: float = 0.36 if hard_hit else 0.62
	var new_speed: float = maxf(move_vel.length() * slow_factor, min_speed * 0.72)
	var deflect: Vector3 = -to_hazard.normalized() if to_hazard.length_squared() > 0.001 else -get_heading_direction()
	move_vel = get_heading_direction() * new_speed + Vector3(deflect.x, 0.0, deflect.z) * (3.5 if hard_hit else 4.8)
	wall_scraped.emit(0.95 if hard_hit else 0.65)
	obstacle_stumbled.emit(hard_hit)


func crash(reason: String = "DEADLINE MISSED!") -> void:
	if not is_alive:
		return
	_cancel_air_trick()
	AudioManager.set_tunnel_reverb(false)
	AudioManager.play_dead()
	Engine.time_scale = 0.28
	_slowmo_real_timer = 0.0
	_crash_slowmo_elapsed = 0.0
	is_ramp_airborne = false
	is_window_airborne = false
	is_grinding = false
	in_pipe_mode = false
	_pipe_tunnel = null
	_active_rail = null
	is_alive = false
	is_drifting = false
	drift_sparks_left.emitting = false
	drift_sparks_right.emitting = false
	if is_instance_valid(_water_splash_left):
		_water_splash_left.emitting = false
	if is_instance_valid(_water_splash_right):
		_water_splash_right.emitting = false
	drift_light.visible = false
	drift_light.light_energy = 0.0

	# Launch worker forward off the chair/table on impact
	var impact_speed: float = maxf(move_vel.length(), 10.0)
	_is_crashing = true
	_crash_vel = Vector3(randf_range(-1.1, 1.1), 4.3, -clampf(impact_speed * 0.68, 8.5, 16.5))
	_crash_chair_spin = (1.0 if randf() > 0.5 else -1.0) * randf_range(260.0, 420.0)
	_crash_chair_tilt = randf_range(16.0, 26.0)

	crash_paper_particles.restart()
	crash_paper_particles.emitting = true
	crashed.emit(reason)


func _init_powerup_rigs() -> void:
	var ext_d: Dictionary = RacerVisualBuilderScript.create_fire_extinguisher_prop()
	_ext_root = ext_d["root"] as Node3D
	_ext_particles = ext_d["particles"] as GPUParticles3D
	_ext_root.position = Vector3(0.27, 0.58, 0.08)
	_ext_root.visible = false
	if is_instance_valid(character_pivot):
		character_pivot.add_child(_ext_root)
	else:
		visual_root.add_child(_ext_root)

	var res_d: Dictionary = RacerVisualBuilderScript.create_resignation_prop()
	_resign_root = res_d["root"] as Node3D
	_resign_orbit = res_d["orbit"] as Node3D
	_resign_shield = res_d["shield"] as MeshInstance3D
	_resign_particles = res_d["particles"] as GPUParticles3D
	_resign_root.visible = false
	visual_root.add_child(_resign_root)

	_spring_root = RacerVisualBuilderScript.create_spring_jump_prop()
	_spring_root.visible = false
	if is_instance_valid(chair_pivot):
		chair_pivot.add_child(_spring_root)
	else:
		visual_root.add_child(_spring_root)


func activate_random_powerup(forced_kind: int = -1) -> int:
	if not is_alive:
		return PowerUpKind.NONE
	var kind: int = forced_kind if (forced_kind >= 0 and forced_kind <= 2) else (randi() % 3)
	if active_powerup != PowerUpKind.NONE:
		_deactivate_powerup(false)

	active_powerup = kind
	var icon_str: String = "🧯"
	var toast_str: String = ""
	if kind == PowerUpKind.FIRE_EXTINGUISHER:
		powerup_duration = 4.5
		powerup_timer = 4.5
		is_immune = false
		if is_instance_valid(_ext_root):
			_ext_root.visible = true
		if is_instance_valid(_ext_particles):
			_ext_particles.restart()
			_ext_particles.emitting = true
		AudioManager.play_turbo_boost(2)
		AudioManager.play_jump()
		icon_str = "🧯"
		toast_str = "🧯 SAFETY HAZARD: Fire Extinguisher Turbo Engaged!"
	elif kind == PowerUpKind.RESIGNATION_PAPER:
		powerup_duration = 6.0
		powerup_timer = 6.0
		is_immune = true
		stumble_timer = 0.0
		slip_timer = 0.0
		if is_instance_valid(_resign_root):
			_resign_root.visible = true
		if is_instance_valid(_resign_particles):
			_resign_particles.restart()
			_resign_particles.emitting = true
		AudioManager.play_checkpoint(1.12)
		AudioManager.play_flip()
		icon_str = "📄"
		toast_str = "📄 HR NOTICE: Two-Week Immunity Active — Untouchable!"
	else:
		powerup_duration = 5.5
		powerup_timer = 5.5
		is_immune = false
		if is_instance_valid(_spring_root):
			_spring_root.visible = true
		_launch_spring_super_jump()
		icon_str = "⬆️"
		toast_str = "⬆️ HYDRAULIC BOOST: Super-Jump Ready! (SPACE to Leap)"

	powerup_activated.emit(kind, powerup_duration, icon_str, toast_str)
	return kind


func _launch_spring_super_jump() -> void:
	_jump_cooldown = 0.0
	trigger_ramp_jump(12.2, 5.2)
	_jump_cooldown = 0.65
	if is_instance_valid(chair_pivot):
		chair_pivot.scale = Vector3(0.88, 1.24, 0.88)
		var tw: Tween = create_tween()
		tw.tween_property(chair_pivot, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if is_inside_tree() and get_parent() != null:
		RacerVisualBuilderScript.spawn_jump_shockwave_ring(get_parent() as Node3D, global_position)


func _deactivate_powerup(emit_sig: bool = true) -> void:
	var prev: int = active_powerup
	if prev == PowerUpKind.NONE:
		return
	active_powerup = PowerUpKind.NONE
	powerup_timer = 0.0
	is_immune = false

	if is_instance_valid(_ext_root):
		_ext_root.visible = false
	if is_instance_valid(_ext_particles):
		_ext_particles.emitting = false
	if is_instance_valid(_resign_root):
		_resign_root.visible = false
	if is_instance_valid(_resign_particles):
		_resign_particles.emitting = false
	if is_instance_valid(_spring_root):
		_spring_root.visible = false
	if emit_sig:
		powerup_expired.emit(prev)


func _update_active_powerup(delta: float) -> void:
	if active_powerup == PowerUpKind.NONE:
		return
	powerup_timer -= delta
	if active_powerup == PowerUpKind.RESIGNATION_PAPER:
		if is_instance_valid(_resign_orbit):
			_resign_orbit.rotation.y += delta * 2.8
		if is_instance_valid(_resign_shield):
			var sp: float = 1.0 + sin(_time * 7.5) * 0.045
			_resign_shield.scale = Vector3.ONE * sp
	elif active_powerup == PowerUpKind.HYPER_JUMP:
		if is_instance_valid(_spring_root):
			_spring_root.scale.y = 1.0 + sin(_time * 16.0) * 0.08
		if is_on_floor() and not is_grinding and not in_pipe_mode and _jump_cooldown <= 0.0:
			if Input.is_action_just_pressed("drift") or Input.is_key_pressed(KEY_E):
				_launch_spring_super_jump()
	if powerup_timer <= 0.0:
		_deactivate_powerup(true)


func spawn_ram_paper_burst() -> void:
	if is_instance_valid(crash_paper_particles):
		crash_paper_particles.restart()
		crash_paper_particles.emitting = true


func smash_obstacle(obs: Node3D) -> void:
	spawn_ram_paper_burst()
	AudioManager.play_door_break()
	wall_scraped.emit(0.45)
	if obs != null and is_instance_valid(obs):
		for child: Node in obs.find_children("*", "CollisionShape3D", true, false):
			(child as CollisionShape3D).set_deferred("disabled", true)
		var away: Vector3 = obs.global_position - global_position
		away.y = 0.0
		away = away.normalized() if away.length_squared() > 0.001 else get_heading_direction()
		var target_pos: Vector3 = obs.global_position + away * 6.5 + Vector3(0.0, 5.2, 0.0)
		var tw: Tween = obs.create_tween().set_parallel(true)
		tw.tween_property(obs, "global_position", target_pos, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(obs, "rotation_degrees", obs.rotation_degrees + Vector3(260.0, 420.0, -180.0), 0.55)
		tw.tween_property(obs, "scale", Vector3.ONE * 0.1, 0.55)
		tw.chain().tween_callback(obs.queue_free)
