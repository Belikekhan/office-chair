class_name WetFloorFallingSign
extends Node3D

const WET_SIGN_SCENE: PackedScene = preload("res://assets/models/wet-floor-sign-d39967.glb")
const MAT_WATER_PUDDLE: Material = preload("res://materials/water_puddle.tres")

@export var puddle_radius: float = 2.75
@export var tip_direction: float = 1.0

var _sign_body: RigidBody3D = null
var _splash_particles: GPUParticles3D = null
var _has_fallen: bool = false
var _built: bool = false


func _ready() -> void:
	if not _built:
		_rebuild()


func setup(p_radius: float = 2.75, p_tip_dir: float = 1.0) -> void:
	puddle_radius = p_radius
	tip_direction = 1.0 if p_tip_dir >= 0.0 else -1.0
	if is_node_ready():
		_rebuild()


func _rebuild() -> void:
	_built = true
	_has_fallen = false
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

	# Reflective water puddle on the floor
	var puddle_mi := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = puddle_radius
	pcyl.bottom_radius = puddle_radius * 1.05
	pcyl.height = 0.022
	puddle_mi.mesh = pcyl
	puddle_mi.material_override = MAT_WATER_PUDDLE
	puddle_mi.position = Vector3(0.0, 0.042, 0.0)
	puddle_mi.scale = Vector3(1.15, 1.0, 1.35)
	add_child(puddle_mi)

	var puddle_area := Area3D.new()
	puddle_area.name = "PuddleArea"
	puddle_area.collision_layer = 2
	puddle_area.collision_mask = 1
	puddle_area.position = Vector3(0.0, 0.42, 0.0)
	puddle_area.body_entered.connect(_on_puddle_entered)
	puddle_area.body_exited.connect(_on_puddle_exited)
	add_child(puddle_area)

	var pcol := CollisionShape3D.new()
	var pshape := CylinderShape3D.new()
	pshape.radius = puddle_radius * 1.08
	pshape.height = 0.85
	pcol.shape = pshape
	puddle_area.add_child(pcol)

	# Yellow Wet Floor sign RigidBody3D standing at edge of puddle, topples over when player nears
	_sign_body = RigidBody3D.new()
	_sign_body.name = "FallingSignBody"
	_sign_body.collision_layer = 0
	_sign_body.collision_mask = 8
	_sign_body.mass = 2.5
	_sign_body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	_sign_body.freeze = true
	_sign_body.position = Vector3(-tip_direction * 0.65, 0.44, 0.55)
	_sign_body.rotation_degrees.y = tip_direction * 14.0
	add_child(_sign_body)

	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(0.55, 0.84, 0.42)
	scol.shape = sbox
	_sign_body.add_child(scol)

	var sign_vis := WET_SIGN_SCENE.instantiate() as Node3D
	sign_vis.position = Vector3(0.0, -0.42, 0.0)
	sign_vis.scale = Vector3.ONE * 1.25
	_sign_body.add_child(sign_vis)

	# Splash puff when the sign slams onto the water
	_splash_particles = GPUParticles3D.new()
	_splash_particles.position = Vector3(0.0, 0.08, 0.35)
	_splash_particles.amount = 24
	_splash_particles.lifetime = 0.55
	_splash_particles.one_shot = true
	_splash_particles.explosiveness = 0.90
	_splash_particles.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 65.0
	pm.initial_velocity_min = 2.4
	pm.initial_velocity_max = 4.6
	pm.gravity = Vector3(0.0, -11.0, 0.0)
	_splash_particles.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.76, 0.94, 1.0, 0.85)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.material = smat
	_splash_particles.draw_pass_1 = qm
	add_child(_splash_particles)

	# Proximity trigger (~9m ahead along +Z approach) so the sign visibly topples onto the water spill
	var fall_trig := Area3D.new()
	fall_trig.name = "FallTriggerArea"
	fall_trig.collision_layer = 2
	fall_trig.collision_mask = 1
	fall_trig.position = Vector3(0.0, 1.2, 7.5)
	fall_trig.body_entered.connect(_on_fall_trigger_entered)
	add_child(fall_trig)

	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(11.0, 2.6, 4.5)
	fcol.shape = fbox
	fall_trig.add_child(fcol)

	# Direct sign bump area (slip if driven straight over the fallen sign)
	var bump_area := Area3D.new()
	bump_area.name = "SignBumpArea"
	bump_area.collision_layer = 2
	bump_area.collision_mask = 1
	bump_area.position = Vector3(0.0, 0.45, 0.35)
	bump_area.body_entered.connect(_on_sign_bump_entered)
	add_child(bump_area)

	var bcol := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(1.15, 0.85, 0.95)
	bcol.shape = bbox
	bump_area.add_child(bcol)


func trigger_sign_fall() -> void:
	if _has_fallen:
		return
	_has_fallen = true
	if is_instance_valid(_sign_body):
		_sign_body.freeze = false
		var basis_w: Basis = global_transform.basis
		_sign_body.apply_central_impulse(basis_w * Vector3(tip_direction * 2.4, 1.8, -1.2) * _sign_body.mass)
		_sign_body.apply_torque_impulse(basis_w * Vector3(-4.5, tip_direction * 2.2, -tip_direction * 6.8) * _sign_body.mass)
	if is_instance_valid(_splash_particles):
		_splash_particles.restart()
		_splash_particles.emitting = true


func _on_fall_trigger_entered(body: Node3D) -> void:
	if body is ChairRacer:
		trigger_sign_fall()


func _on_sign_bump_entered(body: Node3D) -> void:
	if not _has_fallen:
		trigger_sign_fall()
	if body.has_method("trigger_water_slip"):
		body.trigger_water_slip()


func _on_puddle_entered(body: Node3D) -> void:
	if body.has_method("enter_puddle_zone"):
		body.enter_puddle_zone(self)


func _on_puddle_exited(body: Node3D) -> void:
	if body.has_method("exit_puddle_zone"):
		body.exit_puddle_zone(self)
