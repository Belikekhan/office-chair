class_name CheckpointGate
extends Area3D

@export var time_bonus: float = 5.0

var _triggered: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _triggered:
		return
	if body.has_method("pass_checkpoint"):
		_triggered = true
		set_deferred("monitoring", false)
		body.pass_checkpoint(time_bonus)
		var tween: Tween = create_tween()
		tween.tween_property(self, "scale", Vector3(1.15, 1.3, 1.15), 0.18).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector3(1.0, 0.02, 1.0), 0.22).set_ease(Tween.EASE_IN)
		tween.tween_callback(queue_free)
