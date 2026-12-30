class_name GarageCamera
extends Camera3D

var _tween: Tween = null
var _from_pos: Vector3 = Vector3.ZERO
var _to_pos: Vector3 = Vector3.ZERO
var _from_quat: Quaternion = Quaternion.IDENTITY
var _to_quat: Quaternion = Quaternion.IDENTITY


func focus_to(target_pos: Vector3, look_target: Vector3, duration: float = 0.65, instant: bool = false) -> void:
	var target_xform := Transform3D(Basis.IDENTITY, target_pos).looking_at(look_target, Vector3.UP)
	var dest_quat: Quaternion = target_xform.basis.get_rotation_quaternion().normalized()

	if _tween != null and _tween.is_valid():
		_tween.kill()

	if instant or duration <= 0.0:
		global_position = target_pos
		quaternion = dest_quat
		return

	_from_pos = global_position
	_to_pos = target_pos
	_from_quat = quaternion.normalized()
	_to_quat = dest_quat

	_tween = create_tween()
	_tween.tween_method(_apply_glide, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _apply_glide(t: float) -> void:
	var pos: Vector3 = _from_pos.lerp(_to_pos, t)
	# Subtle overhead arc when gliding across the long table so camera clears characters cleanly
	var horiz_dist: float = Vector2(_to_pos.x - _from_pos.x, _to_pos.z - _from_pos.z).length()
	if horiz_dist > 1.0:
		pos.y += sin(t * PI) * minf(horiz_dist * 0.09, 0.48)
	global_position = pos
	quaternion = _from_quat.slerp(_to_quat, t)
