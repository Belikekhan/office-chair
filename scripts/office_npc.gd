class_name OfficeNPC
extends Node3D

enum BehaviorMode {
	WORKING,
	CHEERING,
	MEETING,
	WASHROOM_SINK,
	WASHROOM_STALL,
}

const SHIRT_COLORS: Array[Color] = [
	Color(0.92, 0.95, 0.99), # Crisp white
	Color(0.76, 0.87, 0.98), # Light office blue
	Color(0.89, 0.92, 0.94), # Pale cool gray
	Color(0.96, 0.92, 0.86), # Warm cream
]

const TIE_COLORS: Array[Color] = [
	Color(0.45, 0.09, 0.14), # Burgundy
	Color(0.11, 0.22, 0.44), # Navy
	Color(0.14, 0.36, 0.26), # Forest green
	Color(0.24, 0.24, 0.28), # Slate charcoal
]

const HAIR_COLORS: Array[Color] = [
	Color(0.10, 0.09, 0.08), # Jet black
	Color(0.28, 0.18, 0.11), # Dark brown
	Color(0.48, 0.34, 0.18), # Chestnut
	Color(0.45, 0.46, 0.48), # Salt & pepper
]

const CHEER_RADIUS_SQ: float = 256.0 # 16m * 16m
const PANIC_RADIUS_SQ: float = 196.0 # 14m * 14m
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")

var behavior_mode: BehaviorMode = BehaviorMode.WORKING
var player_ref: Node3D = null

var _time: float = 0.0
var _phase: float = 0.0
var _base_body_y: float = 0.0
var _is_panicking: bool = false
var _is_stunned: bool = false
var _panic_particles: GPUParticles3D = null
var _stun_particles: GPUParticles3D = null

@onready var body_root: Node3D = $BodyRoot
@onready var legs_seated: Node3D = $BodyRoot/LegsSeated
@onready var legs_standing: Node3D = $BodyRoot/LegsStanding
@onready var torso_pivot: Node3D = $BodyRoot/TorsoPivot
@onready var head_pivot: Node3D = $BodyRoot/TorsoPivot/HeadPivot
@onready var arm_left_pivot: Node3D = $BodyRoot/TorsoPivot/ArmLeftPivot
@onready var arm_right_pivot: Node3D = $BodyRoot/TorsoPivot/ArmRightPivot
@onready var chest_mesh: MeshInstance3D = $BodyRoot/TorsoPivot/Chest
@onready var sleeve_left_mesh: MeshInstance3D = $BodyRoot/TorsoPivot/ArmLeftPivot/UpperArmLeft
@onready var sleeve_right_mesh: MeshInstance3D = $BodyRoot/TorsoPivot/ArmRightPivot/UpperArmRight
@onready var tie_mesh: MeshInstance3D = $BodyRoot/TorsoPivot/Tie
@onready var hair_mesh: MeshInstance3D = $BodyRoot/TorsoPivot/HeadPivot/Hair


func _ready() -> void:
	_phase = randf_range(0.0, TAU)
	_apply_random_outfit()
	_apply_mode_pose()


func configure(mode: BehaviorMode, target_player: Node3D) -> void:
	behavior_mode = mode
	player_ref = target_player
	if is_node_ready():
		_apply_mode_pose()


func _apply_random_outfit() -> void:
	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = SHIRT_COLORS[randi() % SHIRT_COLORS.size()]
	shirt_mat.roughness = 0.72
	chest_mesh.material_override = shirt_mat
	sleeve_left_mesh.material_override = shirt_mat
	sleeve_right_mesh.material_override = shirt_mat

	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_color = TIE_COLORS[randi() % TIE_COLORS.size()]
	tie_mat.roughness = 0.45
	tie_mesh.material_override = tie_mat

	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = HAIR_COLORS[randi() % HAIR_COLORS.size()]
	hair_mat.roughness = 0.65
	hair_mesh.material_override = hair_mat


func _apply_mode_pose() -> void:
	if behavior_mode == BehaviorMode.WORKING or behavior_mode == BehaviorMode.MEETING:
		_base_body_y = 0.48
		body_root.position.y = _base_body_y
		legs_seated.visible = true
		legs_standing.visible = false
		if behavior_mode == BehaviorMode.MEETING:
			arm_left_pivot.rotation_degrees = Vector3(48.0, 12.0, -10.0)
			arm_right_pivot.rotation_degrees = Vector3(48.0, -12.0, 10.0)
			torso_pivot.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
		else:
			arm_left_pivot.rotation_degrees = Vector3(58.0, 0.0, -8.0)
			arm_right_pivot.rotation_degrees = Vector3(58.0, 0.0, 8.0)
	else:
		_base_body_y = 0.88
		body_root.position.y = _base_body_y
		legs_seated.visible = false
		legs_standing.visible = true
		arm_left_pivot.rotation_degrees = Vector3(12.0, 0.0, -14.0)
		arm_right_pivot.rotation_degrees = Vector3(12.0, 0.0, 14.0)
		if behavior_mode == BehaviorMode.WASHROOM_SINK:
			arm_left_pivot.rotation_degrees = Vector3(58.0, -18.0, -8.0)
			arm_right_pivot.rotation_degrees = Vector3(58.0, 18.0, 8.0)
		elif behavior_mode == BehaviorMode.WASHROOM_STALL:
			arm_left_pivot.rotation_degrees = Vector3(88.0, 6.0, -14.0)
			arm_right_pivot.rotation_degrees = Vector3(88.0, -6.0, 14.0)


func trigger_stunned() -> void:
	if _is_stunned:
		return
	_is_stunned = true
	AudioManager.play_meeting_disrupt()
	if _stun_particles == null:
		_stun_particles = GPUParticles3D.new()
		_stun_particles.amount = 16
		_stun_particles.lifetime = 1.35
		_stun_particles.one_shot = true
		_stun_particles.explosiveness = 0.94
		_stun_particles.position = Vector3(0.0, 1.35, -0.25)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, 0.25)
		pm.spread = 70.0
		pm.initial_velocity_min = 3.2
		pm.initial_velocity_max = 6.0
		pm.angular_velocity_min = -280.0
		pm.angular_velocity_max = 280.0
		pm.gravity = Vector3(0.0, -4.2, 0.0)
		_stun_particles.process_material = pm
		var qm := QuadMesh.new()
		qm.size = Vector2(0.16, 0.16) # Paper towel / toilet paper squares
		qm.material = MAT_PAPER
		_stun_particles.draw_pass_1 = qm
		add_child(_stun_particles)
	_stun_particles.restart()
	_stun_particles.emitting = true


func trigger_panic() -> void:
	if _is_panicking:
		return
	_is_panicking = true
	AudioManager.play_meeting_disrupt()
	if _panic_particles == null:
		_panic_particles = GPUParticles3D.new()
		_panic_particles.amount = 14
		_panic_particles.lifetime = 1.25
		_panic_particles.one_shot = true
		_panic_particles.explosiveness = 0.92
		_panic_particles.position = Vector3(0.0, 1.0, -0.35)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 65.0
		pm.initial_velocity_min = 2.8
		pm.initial_velocity_max = 5.2
		pm.angular_velocity_min = -240.0
		pm.angular_velocity_max = 240.0
		pm.gravity = Vector3(0.0, -4.5, 0.0)
		_panic_particles.process_material = pm
		var qm := QuadMesh.new()
		qm.size = Vector2(0.18, 0.24)
		qm.material = MAT_PAPER
		_panic_particles.draw_pass_1 = qm
		add_child(_panic_particles)
	_panic_particles.restart()
	_panic_particles.emitting = true


func _process(delta: float) -> void:
	_time += delta
	var t: float = _time + _phase

	if behavior_mode == BehaviorMode.MEETING:
		if not _is_panicking and player_ref != null:
			if global_position.distance_squared_to(player_ref.global_position) <= PANIC_RADIUS_SQ:
				trigger_panic()
		if _is_panicking:
			var wave: float = sin(t * 16.0)
			body_root.position.y = _base_body_y + absf(sin(t * 9.0)) * 0.12
			torso_pivot.rotation_degrees = Vector3(18.0 + sin(t * 12.0) * 5.0, wave * 12.0, wave * 10.0)
			arm_left_pivot.rotation_degrees = Vector3(152.0 + wave * 24.0, 0.0, -28.0)
			arm_right_pivot.rotation_degrees = Vector3(152.0 - wave * 24.0, 0.0, 28.0)
			head_pivot.rotation_degrees = Vector3(10.0, wave * 28.0, wave * 10.0)
		else:
			torso_pivot.rotation_degrees.x = -12.0 + sin(t * 1.8) * 3.0
			arm_left_pivot.rotation_degrees.x = 46.0 + sin(t * 2.2) * 5.0
			arm_right_pivot.rotation_degrees.x = 46.0 + cos(t * 2.2) * 5.0
			head_pivot.rotation_degrees.y = sin(t * 0.9) * 14.0
		return

	if behavior_mode == BehaviorMode.WORKING:
		# Smooth procedural typing & subtle monitor glance
		arm_left_pivot.rotation_degrees.x = 56.0 + sin(t * 14.0) * 8.0
		arm_right_pivot.rotation_degrees.x = 56.0 + cos(t * 15.5) * 8.0
		torso_pivot.rotation_degrees.x = -6.0 + sin(t * 2.4) * 2.5
		head_pivot.rotation_degrees.y = sin(t * 1.1) * 16.0
		head_pivot.rotation_degrees.x = -8.0 + sin(t * 2.8) * 4.0
		return

	if behavior_mode == BehaviorMode.WASHROOM_SINK or behavior_mode == BehaviorMode.WASHROOM_STALL:
		if not _is_stunned and player_ref != null:
			if global_position.distance_squared_to(player_ref.global_position) <= PANIC_RADIUS_SQ:
				trigger_stunned()
		if _is_stunned:
			var blend: float = clampf(16.0 * delta, 0.0, 1.0)
			body_root.position.y = lerpf(body_root.position.y, _base_body_y + 0.08, blend)
			torso_pivot.rotation_degrees = torso_pivot.rotation_degrees.lerp(Vector3(24.0, 0.0, 0.0), blend)
			arm_left_pivot.rotation_degrees = arm_left_pivot.rotation_degrees.lerp(Vector3(132.0, 26.0, -56.0), blend)
			arm_right_pivot.rotation_degrees = arm_right_pivot.rotation_degrees.lerp(Vector3(132.0, -26.0, 56.0), blend)
			if player_ref != null:
				var to_p: Vector3 = player_ref.global_position - global_position
				var loc_dir: Vector3 = global_transform.basis.inverse() * to_p
				var yaw_deg: float = clampf(rad_to_deg(atan2(-loc_dir.x, -loc_dir.z)), -65.0, 65.0)
				head_pivot.rotation_degrees = head_pivot.rotation_degrees.lerp(Vector3(-12.0, yaw_deg, 0.0), blend)
		elif behavior_mode == BehaviorMode.WASHROOM_SINK:
			var task_idx: int = int(_phase * 10.0) % 3
			if task_idx == 0:
				# Washing hands
				arm_left_pivot.rotation_degrees = Vector3(56.0 + sin(t * 9.0) * 6.0, -20.0, -8.0)
				arm_right_pivot.rotation_degrees = Vector3(56.0 - sin(t * 9.0) * 6.0, 20.0, 8.0)
				head_pivot.rotation_degrees = Vector3(-16.0, sin(t * 1.4) * 8.0, 0.0)
			elif task_idx == 1:
				# Fixing tie in mirror
				arm_left_pivot.rotation_degrees = Vector3(88.0 + sin(t * 4.5) * 8.0, -24.0, -6.0)
				arm_right_pivot.rotation_degrees = Vector3(82.0 - sin(t * 4.5) * 6.0, 22.0, 6.0)
				head_pivot.rotation_degrees = Vector3(-4.0, sin(t * 1.8) * 10.0, 0.0)
			else:
				# Checking phone
				arm_left_pivot.rotation_degrees = Vector3(64.0, -22.0, -10.0)
				arm_right_pivot.rotation_degrees = Vector3(72.0 + sin(t * 6.0) * 4.0, 18.0, 6.0)
				head_pivot.rotation_degrees = Vector3(-22.0, 4.0, 0.0)
			torso_pivot.rotation_degrees.x = -5.0 + sin(t * 2.0) * 2.0
		else:
			# Peeking over stall partition / half-open stall door
			body_root.position.y = _base_body_y + sin(t * 2.1) * 0.035
			arm_left_pivot.rotation_degrees = Vector3(88.0, 6.0, -14.0)
			arm_right_pivot.rotation_degrees = Vector3(88.0, -6.0, 14.0)
			torso_pivot.rotation_degrees.x = -8.0
			head_pivot.rotation_degrees = Vector3(-4.0, sin(t * 1.4) * 22.0, 0.0)
		return

	# Cheering NPC: check distance to player (16m radius)
	var is_cheering: bool = false
	if player_ref != null:
		var dist_sq: float = global_position.distance_squared_to(player_ref.global_position)
		is_cheering = dist_sq <= CHEER_RADIUS_SQ

	if is_cheering:
		# Arms raised pumping up and down + slight excited hop + head tracks player
		var pump: float = sin(t * 11.0)
		arm_left_pivot.rotation_degrees = Vector3(145.0 + pump * 26.0, 0.0, -24.0)
		arm_right_pivot.rotation_degrees = Vector3(145.0 - pump * 26.0, 0.0, 24.0)
		body_root.position.y = _base_body_y + absf(sin(t * 5.5)) * 0.14
		torso_pivot.rotation_degrees.x = 4.0 + pump * 5.0

		# Track player smoothly with head
		var to_player: Vector3 = player_ref.global_position - global_position
		var local_dir: Vector3 = global_transform.basis.inverse() * to_player
		var yaw_deg: float = clampf(rad_to_deg(atan2(-local_dir.x, -local_dir.z)), -55.0, 55.0)
		head_pivot.rotation_degrees.y = lerpf(head_pivot.rotation_degrees.y, yaw_deg, clampf(10.0 * delta, 0.0, 1.0))
	else:
		# Relaxed standing idle
		arm_left_pivot.rotation_degrees = Vector3(10.0 + sin(t * 1.6) * 3.0, 0.0, -12.0)
		arm_right_pivot.rotation_degrees = Vector3(10.0 - sin(t * 1.6) * 3.0, 0.0, 12.0)
		body_root.position.y = _base_body_y
		torso_pivot.rotation_degrees.x = 0.0
		head_pivot.rotation_degrees.y = lerpf(head_pivot.rotation_degrees.y, sin(t * 0.8) * 10.0, clampf(4.0 * delta, 0.0, 1.0))
