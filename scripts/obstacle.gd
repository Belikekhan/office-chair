class_name Obstacle
extends Area3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.get("is_immune") and body.has_method("smash_obstacle"):
		set_deferred("monitoring", false)
		body.call("smash_obstacle", self)
		return
	if body.has_method("crash"):
		body.crash()
