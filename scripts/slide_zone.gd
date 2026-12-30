class_name SlideZone
extends Area3D


@export var flow_yaw: float = 0.0
@export var bank_deg: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("enter_slide_zone"):
		body.enter_slide_zone(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("exit_slide_zone"):
		body.exit_slide_zone(self)
