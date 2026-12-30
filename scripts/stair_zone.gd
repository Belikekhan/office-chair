class_name StairZone
extends Area3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("enter_stair_zone"):
		body.enter_stair_zone(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("exit_stair_zone"):
		body.exit_stair_zone(self)
