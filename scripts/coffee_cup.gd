class_name CoffeeCup
extends Area3D

@export var points: int = 10
@export var time_bonus: float = 2.0
@export var spin_speed: float = 2.6
@export var bob_amplitude: float = 0.12
@export var bob_speed: float = 3.5

var _collected: bool = false
var _time: float = 0.0
var _base_y: float = 0.0

@onready var visual: Node3D = $Visual


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_base_y = visual.position.y
	_apply_mug_emission()
	body_entered.connect(_on_body_entered)


func _apply_mug_emission() -> void:
	for node: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null or mi.name == "GlowHalo":
			continue
		for s: int in range(mi.mesh.get_surface_count()):
			var base_mat: Material = mi.mesh.surface_get_material(s)
			if base_mat is StandardMaterial3D:
				var mat: StandardMaterial3D = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.emission_enabled = true
				mat.emission = Color(1.0, 0.65, 0.22, 1.0)
				mat.emission_energy_multiplier = 0.35
				mi.set_surface_override_material(s, mat)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	visual.rotation.y += spin_speed * delta
	visual.position.y = _base_y + sin(_time * bob_speed) * bob_amplitude


func _on_body_entered(body: Node3D) -> void:
	if _collected:
		return
	if body.has_method("collect_coffee"):
		_collected = true
		set_deferred("monitoring", false)
		body.collect_coffee(points, time_bonus)
		var tween: Tween = create_tween()
		tween.tween_property(visual, "scale", Vector3.ONE * 1.65, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(visual, "position:y", visual.position.y + 0.6, 0.16)
		tween.tween_property(visual, "scale", Vector3.ZERO, 0.12).set_ease(Tween.EASE_IN)
		tween.tween_callback(queue_free)
