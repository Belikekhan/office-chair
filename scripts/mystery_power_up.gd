class_name MysteryPowerUp
extends Area3D

var _time: float = 0.0
var _collected: bool = false
var _base_y: float = 0.0

@onready var visual_pivot: Node3D = $Visual
@onready var cube_mesh: MeshInstance3D = $Visual/MysteryCube
@onready var orb_mesh: MeshInstance3D = $Visual/GlowOrb
@onready var halo_mesh: MeshInstance3D = $Visual/HaloRing
@onready var aura_light: OmniLight3D = $AuraLight
@onready var burst_particles: GPUParticles3D = $CollectBurst


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_base_y = visual_pivot.position.y if visual_pivot != null else 0.0
	_time = randf() * TAU
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	if is_instance_valid(visual_pivot):
		visual_pivot.position.y = _base_y + sin(_time * 2.8) * 0.14
	if is_instance_valid(cube_mesh):
		cube_mesh.rotation.y += delta * 1.9
		cube_mesh.rotation.x = sin(_time * 1.7) * 0.22
		cube_mesh.rotation.z = cos(_time * 1.4) * 0.16
	if is_instance_valid(halo_mesh):
		halo_mesh.rotation.y -= delta * 2.4
		halo_mesh.rotation.x = cos(_time * 2.1) * 0.45
	if is_instance_valid(orb_mesh):
		var pulse: float = 1.0 + sin(_time * 4.5) * 0.08
		orb_mesh.scale = Vector3.ONE * pulse
	if is_instance_valid(aura_light):
		aura_light.light_energy = 2.0 + sin(_time * 5.0) * 0.55


func _on_body_entered(body: Node3D) -> void:
	if _collected or body == null:
		return
	if not body.has_method("activate_random_powerup"):
		return
	_collected = true
	set_deferred("monitoring", false)
	body.call("activate_random_powerup")

	if is_instance_valid(visual_pivot):
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(visual_pivot, "scale", Vector3.ONE * 1.65, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(visual_pivot, "scale", Vector3.ZERO, 0.16).set_delay(0.12)
	if is_instance_valid(aura_light):
		aura_light.light_energy = 4.2
	if is_instance_valid(burst_particles):
		burst_particles.restart()
		burst_particles.emitting = true

	var cleanup_tw: Tween = create_tween()
	cleanup_tw.tween_interval(0.55)
	cleanup_tw.tween_callback(queue_free)
