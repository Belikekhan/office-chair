class_name JumpRamp
extends Area3D


@export var jump_velocity: float = 9.0
@export var forward_boost: float = 5.5


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("trigger_ramp_jump"):
		body.trigger_ramp_jump(jump_velocity, forward_boost)
