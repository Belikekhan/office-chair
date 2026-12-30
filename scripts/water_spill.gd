class_name WaterSpill
extends Area3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("trigger_water_slip"):
		body.trigger_water_slip()
