class_name RaceMinimap
extends Control

var _track_manager: Node3D = null
var _player_ref: Node3D = null
var _ai_racers: Array = []

var _cached_pts: PackedVector2Array = PackedVector2Array()
var _finish_pt_2d: Vector2 = Vector2.ZERO
var _has_finish_2d: bool = false
var _min_xz: Vector2 = Vector2.ZERO
var _scale_f: float = 1.0
var _draw_offset: Vector2 = Vector2.ZERO
var _built_point_count: int = -1


func setup(p_track_manager: Node3D, p_player: Node3D, p_ai_racers: Array) -> void:
	_track_manager = p_track_manager
	_player_ref = p_player
	_ai_racers = p_ai_racers
	_built_point_count = -1
	_rebuild_path()
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _track_manager != null and _track_manager.get("spine_points") is PackedVector3Array:
		var sp: PackedVector3Array = _track_manager.get("spine_points")
		if sp.size() != _built_point_count:
			_rebuild_path()
	queue_redraw()


func _rebuild_path() -> void:
	_cached_pts.clear()
	_has_finish_2d = false
	if _track_manager == null:
		return
	var raw: Variant = _track_manager.get("spine_points")
	if not (raw is PackedVector3Array):
		return
	var sp: PackedVector3Array = raw as PackedVector3Array
	_built_point_count = sp.size()
	if _built_point_count < 2:
		return

	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF
	for p: Vector3 in sp:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)

	var pad: float = 13.0
	var inner: Vector2 = Vector2(maxf(size.x - pad * 2.0, 24.0), maxf(size.y - pad * 2.0, 24.0))
	var span_x: float = maxf(max_x - min_x, 12.0)
	var span_z: float = maxf(max_z - min_z, 12.0)
	_scale_f = minf(inner.x / span_x, inner.y / span_z)
	_min_xz = Vector2(min_x, min_z)
	var used_w: float = span_x * _scale_f
	var used_h: float = span_z * _scale_f
	_draw_offset = Vector2((size.x - used_w) * 0.5, (size.y - used_h) * 0.5)

	for i: int in range(sp.size()):
		# Sample every point so curved loops render smoothly
		_cached_pts.append(_world_to_map(sp[i]))

	var total_len_v: Variant = _track_manager.get("total_track_length")
	if total_len_v != null and _track_manager.has_method("get_spine_sample_at"):
		var fs: Dictionary = _track_manager.call("get_spine_sample_at", float(total_len_v))
		if fs.has("pos"):
			_finish_pt_2d = _world_to_map(fs["pos"] as Vector3)
			_has_finish_2d = true


func _world_to_map(pos: Vector3) -> Vector2:
	return _draw_offset + Vector2((pos.x - _min_xz.x) * _scale_f, (pos.z - _min_xz.y) * _scale_f)


func _draw() -> void:
	if _cached_pts.size() < 2:
		_rebuild_path()
		if _cached_pts.size() < 2:
			return

	# Track shadow & line
	draw_polyline(_cached_pts, Color(0.04, 0.07, 0.12, 0.90), 5.2, true)
	draw_polyline(_cached_pts, Color(0.42, 0.68, 0.88, 0.85), 2.5, true)

	# Start dot & Finish ring
	draw_circle(_cached_pts[0], 3.5, Color(0.22, 0.85, 0.45, 0.95))
	if _has_finish_2d:
		draw_circle(_finish_pt_2d, 5.2, Color(0.98, 0.78, 0.16, 1.0))
		draw_circle(_finish_pt_2d, 2.5, Color(0.08, 0.10, 0.14, 1.0))

	# AI Players
	for ai_var: Variant in _ai_racers:
		if not is_instance_valid(ai_var):
			continue
		var ai: Node3D = ai_var as Node3D
		var pt: Vector2 = _world_to_map(ai.global_position)
		var dot_col := Color(0.96, 0.62, 0.18, 1.0)
		var cid_v: Variant = ai.get("char_id")
		if cid_v != null:
			var cdata: Dictionary = CustomizationManager.get_character_data(String(cid_v))
			if cdata.has("tie_color"):
				dot_col = (cdata["tie_color"] as Color).lerp(Color.WHITE, 0.25)
		draw_circle(pt, 4.7, Color(0.05, 0.08, 0.12, 0.95))
		draw_circle(pt, 3.4, dot_col)

	# Human Player (bright cyan directional marker on top)
	if is_instance_valid(_player_ref):
		var p_pt: Vector2 = _world_to_map(_player_ref.global_position)
		var yaw_v: Variant = _player_ref.get("heading_yaw")
		var yaw: float = float(yaw_v) if yaw_v != null else 0.0
		var fwd_2d := Vector2(-sin(yaw), -cos(yaw)).normalized()
		var right_2d := Vector2(-fwd_2d.y, fwd_2d.x)
		var tri := PackedVector2Array([
			p_pt + fwd_2d * 7.4,
			p_pt - fwd_2d * 4.5 + right_2d * 4.8,
			p_pt - fwd_2d * 4.5 - right_2d * 4.8,
		])
		draw_circle(p_pt, 6.2, Color(0.03, 0.06, 0.10, 0.95))
		draw_colored_polygon(tri, Color(0.22, 0.88, 1.0, 1.0))
		draw_circle(p_pt, 2.4, Color.WHITE)
