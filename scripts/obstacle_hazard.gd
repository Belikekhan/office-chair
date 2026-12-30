class_name ObstacleHazard
extends Area3D

@export var is_heavy: bool = true

var _hit_cooldown: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _hit_cooldown > 0.0:
		_hit_cooldown -= delta


func _on_body_entered(body: Node3D) -> void:
	if _hit_cooldown > 0.0:
		return
	if body.get("is_immune") and body.has_method("smash_obstacle"):
		_hit_cooldown = 5.0
		set_deferred("monitoring", false)
		body.call("smash_obstacle", self)
		return
	if body.has_method("on_hazard_hit"):
		_hit_cooldown = 0.35
		body.on_hazard_hit(global_position, is_heavy)
	elif body.has_method("crash"):
		body.crash("WIPEOUT!")
