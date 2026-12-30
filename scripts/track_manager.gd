class_name TrackManager
extends Node3D

signal special_segment_approaching(kind: String)
signal boardroom_breached
signal screen_breached
signal restroom_breached
signal restroom_exited
signal atrium_mode_changed(active: bool, floor_y: float)
signal finish_line_crossed(body: Node3D)
signal outdoor_finish_entered

const TrackSegmentScript = preload("res://scripts/track_segment.gd")
const RestroomScript = preload("res://scripts/restroom_segment.gd")
const ChairRacerScript = preload("res://scripts/chair_racer.gd")
const StageConfigScript = preload("res://scripts/stage_config.gd")
const MAT_FINISH_CHECKER: Material = preload("res://materials/hazard_yellow.tres")
const MAT_FINISH_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_FINISH_BANNER: Material = preload("res://materials/fluorescent_light.tres")
const MeetingRoomScene: PackedScene = preload("res://scenes/segments/MeetingRoomSegment.tscn")
const VentTunnelScene: PackedScene = preload("res://scenes/segments/VentTunnelSegment.tscn")
const RestroomScene: PackedScene = preload("res://scenes/segments/RestroomSegment.tscn")
const DownhillDropScene: PackedScene = preload("res://scenes/segments/DownhillDropSegment.tscn")
const BankedValleyTurnScene: PackedScene = preload("res://scenes/segments/BankedValleyTurnSegment.tscn")
const UphillClimbScene: PackedScene = preload("res://scenes/segments/UphillClimbSegment.tscn")
const FinishLineScene: PackedScene = preload("res://scenes/segments/FinishLineSegment.tscn")

enum PacingPhase {
	WARMUP,
	SPECIAL,
	ELEVATION,
}

const ACTIVE_AHEAD: int = 8
const KEEP_BEHIND: int = 3
const SAFE_START_SEGMENTS: int = 2
const MAX_TRACK_YAW_DEG: float = 148.0
const RESTROOM_INTERIOR_COUNT: int = 4 # Small punchy washroom (~350m / ~17s total with entrance & exit)
const FLOOR_JUMP_DISTANCE_M: float = 450.0 # ~28-30s at ~15 m/s between grand High/Low Floor Jumps

var cursor_pos: Vector3 = Vector3(0.0, 0.0, 8.0)
var cursor_yaw: float = 0.0
var _anchor_yaw: float = 0.0
var base_floor_y: float = 0.0
var active_segments: Array[Node3D] = []
var player_ref: Node3D = null
var stage_id: int = 0
var _total_spawned: int = 0
var _stair_cooldown: int = 0
var _segments_since_special: int = 0
var _next_special_gap: int = 10
var _next_special_idx: int = 0
var _restroom_queue: Array[int] = []
var _restroom_mod_counter: int = 0
var _in_restroom_reverb: bool = false
var _restroom_spawned_once: bool = false
var _on_upper_floor: bool = false
var _dist_since_floor_jump: float = 0.0
var _pacing_phase: PacingPhase = PacingPhase.WARMUP
var _warmup_remaining: int = 5
var _pacing_loop_count: int = 0
var _elevation_queue: Array[int] = []
var _elevation_turn_sign: float = 1.0
var _segs_since_cp: int = 0


var _closest_point: Vector3 = Vector3.ZERO
var _closest_is_vent: bool = false
var circuit_mode: bool = true
var spine_points: PackedVector3Array = PackedVector3Array()
var spine_cum_dist: PackedFloat32Array = PackedFloat32Array()
var spine_is_vent: Array[bool] = []
var spine_is_meeting: Array[bool] = []
var total_track_length: float = 0.0
var _finish_gate_root: Node3D = null
var _finish_segment: Node3D = null
var _finish_crossed_ids: Dictionary = {}
var _current_closest_seg_idx: int = 0
var _visual_theme: int = 0
var _hazard_rate: float = 0.34


func setup(target_player: Node3D, p_stage_id: int = 0) -> void:
	player_ref = target_player
	stage_id = p_stage_id
	var sinfo: Dictionary = StageConfigScript.get_stage_info(stage_id)
	_visual_theme = int(sinfo.get("visual_theme", 0))
	_hazard_rate = float(sinfo.get("hazard_rate", 0.34))
	if circuit_mode:
		_build_grand_prix_circuit()
	else:
		for i: int in range(ACTIVE_AHEAD):
			_spawn_next_segment(i < SAFE_START_SEGMENTS)


func rebuild_for_stage(p_stage_id: int) -> void:
	_set_restroom_reverb(false)
	for seg: Node3D in active_segments:
		if is_instance_valid(seg):
			remove_child(seg)
			seg.queue_free()
	active_segments.clear()
	if is_instance_valid(_finish_gate_root):
		remove_child(_finish_gate_root)
		_finish_gate_root.queue_free()
		_finish_gate_root = null
	_finish_segment = null
	_finish_crossed_ids.clear()
	spine_points.clear()
	spine_cum_dist.clear()
	spine_is_vent.clear()
	spine_is_meeting.clear()
	total_track_length = 0.0
	_current_closest_seg_idx = 0
	_restroom_queue.clear()
	_restroom_mod_counter = 0
	_elevation_queue.clear()
	_elevation_turn_sign = 1.0
	cursor_pos = Vector3(0.0, 0.0, 8.0)
	cursor_yaw = 0.0
	_anchor_yaw = 0.0
	base_floor_y = 0.0
	_total_spawned = 0
	_stair_cooldown = 0
	_segments_since_special = 0
	_next_special_gap = 10
	_next_special_idx = 0
	_restroom_spawned_once = false
	_on_upper_floor = false
	_dist_since_floor_jump = 0.0
	_pacing_phase = PacingPhase.WARMUP
	_warmup_remaining = 5
	_pacing_loop_count = 0
	_segs_since_cp = 0
	setup(player_ref, p_stage_id)


func _ready() -> void:
	if active_segments.is_empty() and player_ref != null:
		setup(player_ref, stage_id)


func update_for_player(player_pos: Vector3) -> void:
	if active_segments.is_empty():
		return

	var closest_idx: int = 0
	var closest_dist_sq: float = INF
	for i: int in range(active_segments.size()):
		var seg: Node3D = active_segments[i]
		var pts: Variant = seg.get("sample_points")
		if pts is Array:
			for pt: Vector3 in pts:
				var d_sq: float = player_pos.distance_squared_to(pt)
				if d_sq < closest_dist_sq:
					closest_dist_sq = d_sq
					closest_idx = i
					_closest_point = pt

	var active_seg: Node3D = active_segments[closest_idx]
	_current_closest_seg_idx = closest_idx
	_closest_is_vent = String(active_seg.get_meta("special_kind", "")) == "vent"
	var is_floor_jump_seg: bool = active_seg.has_meta("is_floor_jump") or active_seg.has_meta("is_split_track")
	var is_elevation_seg: bool = active_seg.has_meta("is_elevation_zone")
	var is_outdoor_fin: bool = active_seg.has_meta("outdoor_active")
	var next_is_vent: bool = (closest_idx + 1 < active_segments.size()) and (String(active_segments[closest_idx + 1].get_meta("special_kind", "")) == "vent")
	var next_is_elevation: bool = (closest_idx + 1 < active_segments.size()) and active_segments[closest_idx + 1].has_meta("is_elevation_zone")
	if is_elevation_seg or next_is_elevation or is_outdoor_fin:
		atrium_mode_changed.emit(true, base_floor_y)
	elif not _closest_is_vent and not next_is_vent and not is_floor_jump_seg:
		var seg_floor_y: Variant = active_seg.get("base_floor_y")
		if seg_floor_y != null:
			atrium_mode_changed.emit(false, float(seg_floor_y))

	if active_seg.get_meta("restroom_interior", false):
		_set_restroom_reverb(true)
	elif not active_seg.has_meta("is_restroom_zone"):
		_set_restroom_reverb(false)

	# Warn the player 2 segments ahead of a special set-piece
	for look_i: int in range(closest_idx + 1, mini(closest_idx + 3, active_segments.size())):
		var upcoming: Node3D = active_segments[look_i]
		if upcoming.has_meta("special_kind") and not upcoming.has_meta("warned"):
			upcoming.set_meta("warned", true)
			special_segment_approaching.emit(String(upcoming.get_meta("special_kind")))

	if not circuit_mode:
		# Endless mode: keep ACTIVE_AHEAD segments ahead and recycle far-behind ones
		while active_segments.size() - closest_idx <= ACTIVE_AHEAD:
			_spawn_next_segment(false)

		while closest_idx > KEEP_BEHIND:
			var old_seg: Node3D = active_segments.pop_front()
			old_seg.queue_free()
			closest_idx -= 1


func get_all_sample_points() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var start_i: int = maxi(_current_closest_seg_idx - 2, 0) if circuit_mode else 0
	var end_i: int = mini(_current_closest_seg_idx + 6, active_segments.size()) if circuit_mode else active_segments.size()
	for idx: int in range(start_i, end_i):
		var seg: Node3D = active_segments[idx]
		var seg_pts: Variant = seg.get("sample_points")
		if seg_pts is Array:
			for p: Vector3 in seg_pts:
				pts.append(p)
	return pts


func get_closest_track_point() -> Vector3:
	return _closest_point


func _spawn_next_segment(is_safe: bool) -> void:
	# 1. Drain queued Restroom modules cleanly, then enter Phase 3 (Elevation Zone)
	if not _restroom_queue.is_empty():
		var prev_p: Vector3 = cursor_pos
		var next_slot: int = _restroom_queue.pop_front()
		_spawn_restroom_module(next_slot)
		_dist_since_floor_jump += Vector2(cursor_pos.x - prev_p.x, cursor_pos.z - prev_p.z).length()
		_total_spawned += 1
		if _restroom_queue.is_empty():
			_pacing_phase = PacingPhase.ELEVATION
			_queue_elevation_zone()
		return

	# 2. Drain queued Roller-Coaster Elevation segments, then return to Phase 1 (Warmup) at next speed tier
	if not _elevation_queue.is_empty():
		var prev_p: Vector3 = cursor_pos
		var next_elev: int = _elevation_queue.pop_front()
		var is_first_elev: bool = (_elevation_queue.size() == (_elevation_total_queued - 1))
		_spawn_elevation_segment(next_elev, is_first_elev)
		_dist_since_floor_jump += Vector2(cursor_pos.x - prev_p.x, cursor_pos.z - prev_p.z).length()
		_total_spawned += 1
		if _elevation_queue.is_empty():
			_pacing_loop_count += 1
			if is_instance_valid(player_ref) and player_ref.has_method("set_pacing_speed_tier"):
				player_ref.call("set_pacing_speed_tier", _pacing_loop_count)
			_pacing_phase = PacingPhase.WARMUP
			_warmup_remaining = 4
			_segments_since_special = 0
		return

	var on_main_floor: bool = absf(cursor_pos.y - base_floor_y) < 0.12

	# Phase 1 -> Grand Floor Jump occasionally on later loops (keeps loop 0 pure flat -> special -> coaster)
	if not is_safe and _pacing_loop_count >= 1 and _pacing_phase == PacingPhase.WARMUP and on_main_floor and _dist_since_floor_jump >= FLOOR_JUMP_DISTANCE_M:
		_spawn_floor_jump_segment(not _on_upper_floor)
		_on_upper_floor = not _on_upper_floor
		_dist_since_floor_jump = 0.0
		_total_spawned += 1
		return

	# Phase 2: Special Set-Piece (Meeting Room -> Restroom once -> 360° Vent Tunnel)
	if not is_safe and _pacing_phase == PacingPhase.SPECIAL:
		if not on_main_floor:
			# Settle smoothly back to main floor before entering a special set-piece
			var drop_seg := TrackSegmentScript.new()
			add_child(drop_seg)
			drop_seg.build(cursor_pos, cursor_yaw, TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP, false, false, player_ref, stage_id, base_floor_y)
			var drop_exit := drop_seg.get_node_or_null("ExitPoint") as Marker3D
			if drop_exit != null:
				cursor_pos = drop_exit.global_position
				var dfwd: Vector3 = -drop_exit.global_transform.basis.z
				cursor_yaw = atan2(-dfwd.x, -dfwd.z)
			else:
				cursor_pos = drop_seg.end_pos
				cursor_yaw = drop_seg.end_yaw
			active_segments.append(drop_seg)
			_total_spawned += 1
			return

		if _next_special_idx == 0:
			var prev_p: Vector3 = cursor_pos
			_spawn_meeting_room_segment()
			_dist_since_floor_jump += Vector2(cursor_pos.x - prev_p.x, cursor_pos.z - prev_p.z).length()
			_next_special_idx = 1
			_pacing_phase = PacingPhase.ELEVATION
			_queue_elevation_zone()
			_total_spawned += 1
		elif _next_special_idx == 1 and not _restroom_spawned_once:
			_restroom_spawned_once = true
			_queue_restroom_zone()
			_next_special_idx = 2
			_spawn_next_segment(false)
		else:
			_spawn_vent_tunnel_segment()
			_on_upper_floor = false
			_dist_since_floor_jump = 0.0
			_next_special_idx = 0
			_pacing_phase = PacingPhase.ELEVATION
			_queue_elevation_zone()
			_total_spawned += 1
		return

	# Phase 1: Flat Warmup & Curves (4-5 segments)
	var seg_type: int = _choose_safe_segment_type(is_safe)
	var seg := TrackSegmentScript.new()
	var no_cp: bool = (
		seg_type == TrackSegmentScript.SegmentType.MEZZANINE_UP
		or seg_type == TrackSegmentScript.SegmentType.DOWN_STAIRS
		or seg_type == TrackSegmentScript.SegmentType.JUMP_STRAIGHT
		or seg_type == TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP
		or seg_type == TrackSegmentScript.SegmentType.SIDE_WINDOW_DROP_LEFT
		or seg_type == TrackSegmentScript.SegmentType.SIDE_WINDOW_DROP_RIGHT
		or seg_type == TrackSegmentScript.SegmentType.SPLIT_UP_DOWN
		or seg_type == TrackSegmentScript.SegmentType.CURVE_RAIL_LEFT
		or seg_type == TrackSegmentScript.SegmentType.CURVE_RAIL_RIGHT
	)
	var add_checkpoint: bool = (not is_safe) and (not no_cp) and (_segs_since_cp >= 1)
	if add_checkpoint:
		_segs_since_cp = 0
	elif not is_safe and not no_cp:
		_segs_since_cp += 1
	var prev_seg_pos: Vector3 = cursor_pos
	add_child(seg)
	if seg_type == TrackSegmentScript.SegmentType.SPLIT_UP_DOWN:
		seg.set_meta("is_split_track", true)
		seg.connect("floor_transition", func(active: bool, target_y: float) -> void:
			atrium_mode_changed.emit(active, target_y)
		)
	seg.build(cursor_pos, cursor_yaw, seg_type, is_safe, add_checkpoint, player_ref, _visual_theme, base_floor_y, _hazard_rate)

	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
	else:
		cursor_pos = seg.end_pos
		cursor_yaw = seg.end_yaw
	_dist_since_floor_jump += Vector2(cursor_pos.x - prev_seg_pos.x, cursor_pos.z - prev_seg_pos.z).length()
	active_segments.append(seg)
	_total_spawned += 1
	_segments_since_special += 1
	_warmup_remaining = maxi(_warmup_remaining - 1, 0)
	if _warmup_remaining == 0 and _pacing_phase == PacingPhase.WARMUP:
		_pacing_phase = PacingPhase.SPECIAL


func _spawn_floor_jump_segment(is_high: bool) -> void:
	var seg_type: int = TrackSegmentScript.SegmentType.HIGH_FLOOR_JUMP if is_high else TrackSegmentScript.SegmentType.LOW_FLOOR_JUMP
	var seg := TrackSegmentScript.new()
	add_child(seg)
	seg.set_meta("is_floor_jump", true)
	seg.set_meta("special_kind", "high_jump" if is_high else "low_jump")
	seg.build(cursor_pos, cursor_yaw, seg_type, false, false, player_ref, _visual_theme, base_floor_y, _hazard_rate)
	seg.connect("floor_transition", func(active: bool, target_y: float) -> void:
		atrium_mode_changed.emit(active, target_y)
	)
	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
		base_floor_y = cursor_pos.y
	active_segments.append(seg)


func _spawn_meeting_room_segment() -> void:
	var seg := MeetingRoomScene.instantiate() as Node3D
	add_child(seg)
	seg.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, cursor_yaw, 0.0)), cursor_pos)
	seg.set_meta("special_kind", "meeting")
	if seg.has_method("setup"):
		seg.call("setup", player_ref, base_floor_y)
	if seg.has_signal("boardroom_breached"):
		seg.connect("boardroom_breached", func() -> void: boardroom_breached.emit())
	if seg.has_signal("screen_breached"):
		seg.connect("screen_breached", func() -> void: screen_breached.emit())

	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
	active_segments.append(seg)


func _spawn_vent_tunnel_segment(forced_turn: float = 0.0) -> void:
	var seg := VentTunnelScene.instantiate() as Node3D
	add_child(seg)
	seg.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, cursor_yaw, 0.0)), cursor_pos)
	seg.set_meta("special_kind", "vent")
	var rel_yaw: float = angle_difference(cursor_yaw, _anchor_yaw)
	var vent_turn: float = forced_turn if absf(forced_turn) > 0.1 else (-1.0 if rel_yaw > 0.25 else (1.0 if rel_yaw < -0.25 else (1.0 if randf() > 0.5 else -1.0)))
	if seg.has_method("setup"):
		seg.call("setup", player_ref, base_floor_y, vent_turn)
	if seg.has_signal("vent_entered"):
		seg.connect("vent_entered", func(_tunnel: Node3D) -> void: atrium_mode_changed.emit(true, base_floor_y))
	if seg.has_signal("vent_exited"):
		seg.connect("vent_exited", func(new_y: float) -> void: atrium_mode_changed.emit(false, new_y))

	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
		base_floor_y = cursor_pos.y
		_anchor_yaw = cursor_yaw
	active_segments.append(seg)


var _elevation_total_queued: int = 0


func _queue_elevation_zone() -> void:
	_elevation_queue.clear()
	if _pacing_loop_count % 2 == 0:
		# 4-segment roller coaster: Drop -> Banked Turn -> Banked S-Turn -> Climb
		_elevation_queue = [0, 1, 1, 2]
	else:
		# 6-segment double roller coaster: Drop -> Banked Turn -> Climb -> Drop -> Banked Turn -> Climb
		_elevation_queue = [0, 1, 2, 0, 1, 2]
	_elevation_total_queued = _elevation_queue.size()


func _spawn_elevation_segment(elev_kind: int, is_first: bool, forced_turn_sign: float = 0.0) -> void:
	var scene: PackedScene = DownhillDropScene
	if elev_kind == 1:
		scene = BankedValleyTurnScene
	elif elev_kind == 2:
		scene = UphillClimbScene

	var seg := scene.instantiate() as Node3D
	seg.set_meta("defer_build", true)
	add_child(seg)
	seg.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, cursor_yaw, 0.0)), cursor_pos)
	seg.set_meta("is_elevation_zone", true)
	if is_first:
		seg.set_meta("special_kind", "elevation")

	var turn_s: float = 1.0
	if elev_kind == 1:
		if absf(forced_turn_sign) > 0.1:
			turn_s = 1.0 if forced_turn_sign > 0.0 else -1.0
		else:
			var rel_yaw: float = angle_difference(cursor_yaw, _anchor_yaw)
			if absf(rel_yaw) > 0.35:
				turn_s = -1.0 if rel_yaw > 0.0 else 1.0
			else:
				turn_s = _elevation_turn_sign
			_elevation_turn_sign = -turn_s

	var add_cp: bool = (elev_kind == 1)
	if seg.has_method("setup"):
		seg.call("setup", player_ref, _visual_theme, base_floor_y, turn_s, add_cp)

	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
	active_segments.append(seg)


func _queue_restroom_zone() -> void:
	_restroom_queue.clear()
	_restroom_mod_counter = 0
	_restroom_queue.append(RestroomScript.ModuleKind.ENTRANCE)
	for _i: int in range(RESTROOM_INTERIOR_COUNT):
		# -1 sentinel picks alternating straight / gentle-curve while respecting yaw anchor
		_restroom_queue.append(-1)
	_restroom_queue.append(RestroomScript.ModuleKind.EXIT)


func _pick_restroom_interior_kind() -> int:
	# Mix wide plazas, 45-deg curves, sharp 60-deg turns, and medium straights so the 1-min run feels varied
	var pattern: int = _restroom_mod_counter % 5
	var cands: Array[int] = []
	if pattern == 1:
		cands = [RestroomScript.ModuleKind.WIDE_PLAZA, RestroomScript.ModuleKind.STRAIGHT_MEDIUM]
	elif pattern == 2:
		cands = [RestroomScript.ModuleKind.CURVE_LEFT_45, RestroomScript.ModuleKind.CURVE_RIGHT_45, RestroomScript.ModuleKind.STRAIGHT_MEDIUM]
	elif pattern == 3:
		cands = [RestroomScript.ModuleKind.CURVE_RIGHT_60, RestroomScript.ModuleKind.CURVE_LEFT_60, RestroomScript.ModuleKind.WIDE_PLAZA]
	elif pattern == 4:
		cands = [RestroomScript.ModuleKind.STRAIGHT_MEDIUM, RestroomScript.ModuleKind.WIDE_PLAZA]
	else:
		cands = [RestroomScript.ModuleKind.CURVE_LEFT_60, RestroomScript.ModuleKind.CURVE_RIGHT_45, RestroomScript.ModuleKind.CURVE_RIGHT_60, RestroomScript.ModuleKind.STRAIGHT_MEDIUM]

	for kind: int in cands:
		if _is_restroom_candidate_valid(kind):
			return kind
	return RestroomScript.ModuleKind.STRAIGHT_MEDIUM


func _is_restroom_candidate_valid(kind: int) -> bool:
	var info: Dictionary = RestroomScript.compute_end(cursor_pos, cursor_yaw, kind)
	var end_yaw: float = float(info["end_yaw"])
	var end_pos: Vector3 = info["end_pos"]
	var mid_pos: Vector3 = info["mid_pos"]
	if absf(angle_difference(end_yaw, _anchor_yaw)) > deg_to_rad(MAX_TRACK_YAW_DEG):
		return false

	var check_count: int = maxi(active_segments.size() - 2, 0)
	for i: int in range(check_count):
		var seg: Node3D = active_segments[i]
		var pts: Variant = seg.get("sample_points")
		if pts is Array:
			for pt: Vector3 in pts:
				if absf(pt.y - mid_pos.y) < 5.0 and pt.distance_squared_to(mid_pos) < 324.0:
					return false
				if absf(pt.y - end_pos.y) < 5.0 and pt.distance_squared_to(end_pos) < 324.0:
					return false
	return true


func _spawn_restroom_module(slot_kind: int) -> void:
	var kind: int = _pick_restroom_interior_kind() if slot_kind < 0 else slot_kind
	var seg := RestroomScene.instantiate() as Node3D
	add_child(seg)
	seg.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, cursor_yaw, 0.0)), cursor_pos)
	seg.set_meta("is_restroom_zone", true)
	if kind == RestroomScript.ModuleKind.ENTRANCE:
		seg.set_meta("special_kind", "restroom")
	elif kind != RestroomScript.ModuleKind.EXIT:
		seg.set_meta("restroom_interior", true)

	_restroom_mod_counter += 1
	var add_cp: bool = (slot_kind < 0) and (_restroom_mod_counter % 2 == 0)
	if seg.has_method("setup"):
		seg.call("setup", player_ref, base_floor_y, kind, add_cp, _restroom_mod_counter)
	if seg.has_signal("restroom_breached"):
		seg.connect("restroom_breached", func() -> void:
			_set_restroom_reverb(true)
			restroom_breached.emit()
		)
	if seg.has_signal("restroom_exited"):
		seg.connect("restroom_exited", func() -> void:
			_set_restroom_reverb(false)
			restroom_exited.emit()
		)

	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
	active_segments.append(seg)


func _set_restroom_reverb(enabled: bool) -> void:
	if _in_restroom_reverb == enabled:
		return
	_in_restroom_reverb = enabled
	AudioManager.set_tunnel_reverb(enabled)


func _exit_tree() -> void:
	_set_restroom_reverb(false)


func _choose_safe_segment_type(is_safe: bool) -> int:
	if is_safe:
		return TrackSegmentScript.SegmentType.STRAIGHT

	# Phase 1 on Loop 0: gentle flat curves and wide plazas so the player settles in smoothly
	if _pacing_loop_count == 0:
		var gentle_cands: Array[int] = [
			TrackSegmentScript.SegmentType.CURVE_LEFT_45,
			TrackSegmentScript.SegmentType.CURVE_RIGHT_45,
			TrackSegmentScript.SegmentType.WIDE_PLAZA,
			TrackSegmentScript.SegmentType.STRAIGHT,
		]
		gentle_cands.shuffle()
		for cand: int in gentle_cands:
			if _is_candidate_valid(cand):
				return cand
		return TrackSegmentScript.SegmentType.STRAIGHT

	# If currently on the elevated mezzanine, descend via Balcony Break, Side Window Break, Slide, or rare Stairs
	if cursor_pos.y > base_floor_y + 0.5:
		var high_cands: Array[int] = [
			TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP,
			TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP,
			TrackSegmentScript.SegmentType.SIDE_WINDOW_DROP_LEFT,
			TrackSegmentScript.SegmentType.SIDE_WINDOW_DROP_RIGHT,
			TrackSegmentScript.SegmentType.LOW_SLIDE_LEFT,
			TrackSegmentScript.SegmentType.LOW_SLIDE_RIGHT,
		]
		high_cands.shuffle()
		for cand: int in high_cands:
			if _is_candidate_valid(cand):
				return cand
		return TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP

	var candidates: Array[int] = [
		TrackSegmentScript.SegmentType.STRAIGHT,
		TrackSegmentScript.SegmentType.SPLIT_UP_DOWN,
		TrackSegmentScript.SegmentType.SPLIT_UP_DOWN,
		TrackSegmentScript.SegmentType.CURVE_RAIL_LEFT,
		TrackSegmentScript.SegmentType.CURVE_RAIL_RIGHT,
		TrackSegmentScript.SegmentType.CURVE_LEFT_135,
		TrackSegmentScript.SegmentType.CURVE_RIGHT_135,
		TrackSegmentScript.SegmentType.NARROW_CURVE_LEFT_45,
		TrackSegmentScript.SegmentType.NARROW_CURVE_RIGHT_45,
		TrackSegmentScript.SegmentType.WIDE_PLAZA,
		TrackSegmentScript.SegmentType.WIDE_PLAZA,
		TrackSegmentScript.SegmentType.JUMP_STRAIGHT,
		TrackSegmentScript.SegmentType.LOW_SLIDE_LEFT,
		TrackSegmentScript.SegmentType.LOW_SLIDE_RIGHT,
		TrackSegmentScript.SegmentType.MEZZANINE_UP,
		TrackSegmentScript.SegmentType.CURVE_LEFT_45,
		TrackSegmentScript.SegmentType.CURVE_RIGHT_45,
		TrackSegmentScript.SegmentType.CURVE_LEFT_90,
		TrackSegmentScript.SegmentType.CURVE_RIGHT_90,
	]
	candidates.shuffle()

	for cand: int in candidates:
		if _is_candidate_valid(cand):
			return cand
	return TrackSegmentScript.SegmentType.STRAIGHT


func _is_candidate_valid(seg_type: int) -> bool:
	var info: Dictionary = TrackSegmentScript.compute_end(cursor_pos, cursor_yaw, seg_type, base_floor_y)
	var end_yaw: float = info["end_yaw"]
	var end_pos: Vector3 = info["end_pos"]
	var mid_pos: Vector3 = info["mid_pos"]

	# Bias turns to snake forward around current anchor yaw without looping back onto earlier track
	if absf(angle_difference(end_yaw, _anchor_yaw)) > deg_to_rad(MAX_TRACK_YAW_DEG):
		return false

	# Check horizontal clearance against earlier active segments on the same elevation
	var check_count: int = maxi(active_segments.size() - 2, 0)
	for i: int in range(check_count):
		var seg: Node3D = active_segments[i]
		var pts: Variant = seg.get("sample_points")
		if pts is Array:
			for pt: Vector3 in pts:
				if absf(pt.y - mid_pos.y) < 5.0 and pt.distance_squared_to(mid_pos) < 256.0:
					return false
				if absf(pt.y - end_pos.y) < 5.0 and pt.distance_squared_to(end_pos) < 256.0:
					return false
	return true


func _build_grand_prix_circuit() -> void:
	match stage_id:
		1:
			_build_circuit_drift_apex()
		2:
			_build_circuit_skyline_stunts()
		3:
			_build_circuit_hazard_gauntlet()
		4:
			_build_circuit_coaster_archive()
		_:
			_build_circuit_corporate_gp()
	_build_track_spine()


func _build_circuit_corporate_gp() -> void:
	# Track 1: All Sections Balanced Tour
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, true, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.WIDE_PLAZA, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RAIL_LEFT, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_45, false, true)
	_spawn_meeting_room_segment()
	_spawn_floor_jump_segment(true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.SPLIT_UP_DOWN, false, false)
	_spawn_floor_jump_segment(false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.MEZZANINE_UP, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.LOW_SLIDE_RIGHT, false, false)
	_spawn_restroom_module(RestroomScript.ModuleKind.ENTRANCE)
	_spawn_restroom_module(RestroomScript.ModuleKind.WIDE_PLAZA)
	_spawn_restroom_module(RestroomScript.ModuleKind.CURVE_RIGHT_45)
	_spawn_restroom_module(RestroomScript.ModuleKind.EXIT)
	_spawn_elevation_segment(0, true)
	_spawn_elevation_segment(1, false)
	_spawn_elevation_segment(2, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.JUMP_STRAIGHT, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_45, false, false)
	_spawn_vent_tunnel_segment()
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, false, false)
	_spawn_finish_line_segment()


func _build_circuit_drift_apex() -> void:
	# Track 2: Curves, Hairpins & Dual Grind Rails Focus (yaw stays in [-75, +90])
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, true, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_90, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RAIL_RIGHT, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_90, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_135, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_135, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RAIL_LEFT, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.WIDE_PLAZA, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_45, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.LOW_SLIDE_RIGHT, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RAIL_LEFT, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_45, false, false)
	_spawn_vent_tunnel_segment(-1.0)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, false, false)
	_spawn_finish_line_segment()


func _build_circuit_skyline_stunts() -> void:
	# Track 3: Mega Jumps, Glass Drops, Mezzanines & Stunt Ramps Focus
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, true, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.JUMP_STRAIGHT, false, false)
	_spawn_floor_jump_segment(true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.SPLIT_UP_DOWN, false, false)
	_spawn_floor_jump_segment(false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_45, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.MEZZANINE_UP, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.BALCONY_WINDOW_DROP, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.JUMP_STRAIGHT, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_90, false, false)
	_spawn_meeting_room_segment()
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_45, false, true)
	_spawn_floor_jump_segment(true)
	_spawn_floor_jump_segment(false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.JUMP_STRAIGHT, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, false, false)
	_spawn_finish_line_segment()


func _build_circuit_hazard_gauntlet() -> void:
	# Track 4: Obstacles, Tight Aisles, Low Slides & Restroom Leaks Focus
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, true, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.NARROW_CORRIDOR, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.LOW_SLIDE_LEFT, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.NARROW_CURVE_RIGHT_45, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.WIDE_PLAZA, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_45, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.LOW_SLIDE_RIGHT, false, true)
	_spawn_restroom_module(RestroomScript.ModuleKind.ENTRANCE)
	_spawn_restroom_module(RestroomScript.ModuleKind.WIDE_PLAZA)
	_spawn_restroom_module(RestroomScript.ModuleKind.CURVE_LEFT_45)
	_spawn_restroom_module(RestroomScript.ModuleKind.CURVE_RIGHT_45)
	_spawn_restroom_module(RestroomScript.ModuleKind.EXIT)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_LEFT_90, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.NARROW_CORRIDOR, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.NARROW_CURVE_RIGHT_45, false, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.WIDE_PLAZA, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, false, false)
	_spawn_finish_line_segment()


func _build_circuit_coaster_archive() -> void:
	# Track 5: Double Roller-Coaster Elevation Slopes, Valleys & 360° Vent Shaft
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, true, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.WIDE_PLAZA, false, false)
	_spawn_elevation_segment(0, true)
	_spawn_elevation_segment(1, false, 1.0)
	_spawn_elevation_segment(2, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RIGHT_45, false, true)
	_spawn_elevation_segment(0, true)
	_spawn_elevation_segment(1, false, -1.0)
	_spawn_elevation_segment(2, false)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.CURVE_RAIL_LEFT, false, true)
	_spawn_vent_tunnel_segment(-1.0)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.JUMP_STRAIGHT, false, true)
	_spawn_fixed_track_segment(TrackSegmentScript.SegmentType.STRAIGHT, false, false)
	_spawn_finish_line_segment()


func _spawn_finish_line_segment() -> void:
	var fin := FinishLineScene.instantiate() as Node3D
	fin.set_meta("defer_build", true)
	add_child(fin)
	fin.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, cursor_yaw, 0.0)), cursor_pos)
	fin.set_meta("is_finish_zone", true)
	fin.set_meta("special_kind", "finish")
	if fin.has_method("setup"):
		fin.call("setup", base_floor_y)
	if fin.has_signal("outdoor_entered"):
		fin.connect("outdoor_entered", func() -> void:
			fin.set_meta("outdoor_active", true)
			atrium_mode_changed.emit(true, base_floor_y)
			outdoor_finish_entered.emit()
		)
	if fin.has_signal("finish_crossed"):
		fin.connect("finish_crossed", func(body: Node3D) -> void:
			if body == null:
				return
			var id: int = body.get_instance_id()
			if _finish_crossed_ids.has(id):
				return
			_finish_crossed_ids[id] = true
			finish_line_crossed.emit(body)
		)
	var exit_pt := fin.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
	active_segments.append(fin)
	_finish_segment = fin


func get_finish_segment() -> Node3D:
	return _finish_segment


func get_finish_approach_transform() -> Transform3D:
	if is_instance_valid(_finish_segment):
		var approach_pos: Vector3 = _finish_segment.to_global(Vector3(0.0, 0.15, 16.0))
		return Transform3D(_finish_segment.global_transform.basis, approach_pos)
	return Transform3D.IDENTITY


func _spawn_fixed_track_segment(seg_type: int, is_safe: bool, add_checkpoint: bool) -> void:
	var seg := TrackSegmentScript.new()
	add_child(seg)
	if seg_type == TrackSegmentScript.SegmentType.SPLIT_UP_DOWN:
		seg.set_meta("is_split_track", true)
		seg.connect("floor_transition", func(active: bool, target_y: float) -> void:
			atrium_mode_changed.emit(active, target_y)
		)
	seg.build(cursor_pos, cursor_yaw, seg_type, is_safe, add_checkpoint, player_ref, _visual_theme, base_floor_y, _hazard_rate)
	var exit_pt := seg.get_node_or_null("ExitPoint") as Marker3D
	if exit_pt != null:
		cursor_pos = exit_pt.global_position
		var fwd: Vector3 = -exit_pt.global_transform.basis.z
		cursor_yaw = atan2(-fwd.x, -fwd.z)
	else:
		cursor_pos = seg.end_pos
		cursor_yaw = seg.end_yaw
	active_segments.append(seg)
	_total_spawned += 1


func _spawn_finish_gate(gate_pos: Vector3, gate_yaw: float) -> void:
	if is_instance_valid(_finish_gate_root):
		_finish_gate_root.queue_free()

	_finish_gate_root = Node3D.new()
	_finish_gate_root.name = "GrandFinishGate"
	_finish_gate_root.position = gate_pos
	_finish_gate_root.rotation = Vector3(0.0, gate_yaw, 0.0)
	add_child(_finish_gate_root)

	# Side Pylons
	for sx: float in [-4.9, 4.9]:
		var pylon := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.24
		pm.bottom_radius = 0.30
		pm.height = 4.6
		pylon.mesh = pm
		pylon.material_override = MAT_FINISH_CHROME
		pylon.position = Vector3(sx, 2.3, 0.0)
		_finish_gate_root.add_child(pylon)

	# Overhead Checkered Arch Beam + Glowing FINISH Banner
	var arch := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(10.6, 0.72, 0.45)
	arch.mesh = am
	arch.material_override = MAT_FINISH_CHECKER
	arch.position = Vector3(0.0, 4.25, 0.0)
	_finish_gate_root.add_child(arch)

	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(9.8, 0.14, 0.75)
	strip.mesh = sm
	strip.material_override = MAT_FINISH_BANNER
	strip.position = Vector3(0.0, 0.03, 0.0)
	_finish_gate_root.add_child(strip)

	var lbl := Label3D.new()
	lbl.text = "GRAND PRIX FINISH"
	lbl.font_size = 56
	lbl.modulate = Color(1.0, 0.92, 0.25, 1.0)
	lbl.outline_size = 10
	lbl.position = Vector3(0.0, 4.25, 0.28)
	_finish_gate_root.add_child(lbl)

	var lbl_back := Label3D.new()
	lbl_back.text = "GRAND PRIX FINISH"
	lbl_back.font_size = 56
	lbl_back.modulate = Color(1.0, 0.92, 0.25, 1.0)
	lbl_back.outline_size = 10
	lbl_back.position = Vector3(0.0, 4.25, -0.28)
	lbl_back.rotation_degrees.y = 180.0
	_finish_gate_root.add_child(lbl_back)

	# Trigger Area3D detecting Human + AI racers (layers 1 & 2 -> mask 3, or any ChairRacer/AIChairRacer)
	var area := Area3D.new()
	area.name = "FinishTrigger"
	area.collision_layer = 2
	area.collision_mask = 1 | 2
	area.position = Vector3(0.0, 2.0, 0.0)
	_finish_gate_root.add_child(area)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(11.0, 4.6, 2.4)
	col.shape = box
	area.add_child(col)

	area.body_entered.connect(func(body: Node3D) -> void:
		if body == null:
			return
		var id: int = body.get_instance_id()
		if _finish_crossed_ids.has(id):
			return
		_finish_crossed_ids[id] = true
		finish_line_crossed.emit(body)
	)


func _build_track_spine() -> void:
	spine_points.clear()
	spine_cum_dist.clear()
	spine_is_vent.clear()
	spine_is_meeting.clear()
	total_track_length = 0.0

	var last_pt := Vector3(INF, INF, INF)
	var cum: float = 0.0
	for seg: Node3D in active_segments:
		if seg == _finish_gate_root:
			continue
		var sk: String = String(seg.get_meta("special_kind", ""))
		var seg_vent: bool = (sk == "vent")
		var seg_meeting: bool = (sk == "meeting")
		var pts: Variant = seg.get("sample_points")
		if pts is Array:
			for p_var: Variant in pts:
				if not (p_var is Vector3):
					continue
				var p: Vector3 = p_var as Vector3
				if spine_points.size() > 0 and p.distance_squared_to(last_pt) < 0.09:
					continue
				if spine_points.size() > 0:
					cum += p.distance_to(last_pt)
				spine_points.append(p)
				spine_cum_dist.append(cum)
				spine_is_vent.append(seg_vent)
				spine_is_meeting.append(seg_meeting)
				last_pt = p
	# Place finish distance right on FinishLineSegment's painted finish line (Z = -16.5)
	if is_instance_valid(_finish_segment):
		var fin_world: Vector3 = _finish_segment.to_global(Vector3(0.0, 0.0, -16.5))
		var best_idx: int = maxi(spine_points.size() - 1, 0)
		var best_d: float = INF
		for i: int in range(maxi(spine_points.size() - 20, 0), spine_points.size()):
			var d: float = spine_points[i].distance_squared_to(fin_world)
			if d < best_d:
				best_d = d
				best_idx = i
		total_track_length = spine_cum_dist[best_idx]
		return
	total_track_length = cum


func get_total_track_length() -> float:
	return total_track_length


func get_spine_sample_at(dist_m: float) -> Dictionary:
	var n: int = spine_points.size()
	if n == 0:
		return {"pos": Vector3.ZERO, "tangent": Vector3.FORWARD, "yaw": 0.0, "is_vent": false, "is_meeting": false}
	if n == 1 or dist_m <= 0.0:
		var t0: Vector3 = (spine_points[mini(1, n - 1)] - spine_points[0]).normalized() if n > 1 else Vector3.FORWARD
		return {
			"pos": spine_points[0],
			"tangent": t0,
			"yaw": atan2(-t0.x, -t0.z),
			"is_vent": spine_is_vent[0] if not spine_is_vent.is_empty() else false,
			"is_meeting": spine_is_meeting[0] if not spine_is_meeting.is_empty() else false,
		}
	var max_d: float = spine_cum_dist[n - 1]
	if dist_m >= max_d:
		var tn: Vector3 = (spine_points[n - 1] - spine_points[n - 2]).normalized()
		return {
			"pos": spine_points[n - 1],
			"tangent": tn,
			"yaw": atan2(-tn.x, -tn.z),
			"is_vent": spine_is_vent[n - 1] if not spine_is_vent.is_empty() else false,
			"is_meeting": spine_is_meeting[n - 1] if not spine_is_meeting.is_empty() else false,
		}

	# Binary search spine_cum_dist
	var lo: int = 0
	var hi: int = n - 2
	while lo < hi:
		var mid: int = (lo + hi + 1) >> 1
		if spine_cum_dist[mid] <= dist_m:
			lo = mid
		else:
			hi = mid - 1

	var d0: float = spine_cum_dist[lo]
	var d1: float = spine_cum_dist[lo + 1]
	var seg_len: float = maxf(d1 - d0, 0.001)
	var frac: float = clampf((dist_m - d0) / seg_len, 0.0, 1.0)
	var p0: Vector3 = spine_points[lo]
	var p1: Vector3 = spine_points[lo + 1]
	var pos: Vector3 = p0.lerp(p1, frac)
	var tang: Vector3 = (p1 - p0).normalized()
	return {
		"pos": pos,
		"tangent": tang,
		"yaw": atan2(-tang.x, -tang.z),
		"is_vent": spine_is_vent[lo] if lo < spine_is_vent.size() else false,
		"is_meeting": spine_is_meeting[lo] if lo < spine_is_meeting.size() else false,
	}


func get_progress_along_spine(world_pos: Vector3, hint_dist: float = -1.0) -> float:
	var n: int = spine_points.size()
	if n < 2:
		return 0.0

	var best_i: int = 0
	var best_t: float = 0.0
	var best_dist_sq: float = INF
	var min_scan: int = 0
	var max_scan: int = n - 1
	if hint_dist >= 0.0:
		# Find local search bounds +-120m around hint_dist
		for i: int in range(n - 1):
			if spine_cum_dist[i] >= hint_dist - 120.0:
				min_scan = maxi(i - 1, 0)
				break
		for i: int in range(min_scan, n):
			if spine_cum_dist[i] > hint_dist + 120.0:
				max_scan = mini(i + 1, n - 1)
				break

	for i: int in range(min_scan, max_scan):
		var a: Vector3 = spine_points[i]
		var b: Vector3 = spine_points[i + 1]
		var ab: Vector3 = b - a
		var ab_len_sq: float = ab.length_squared()
		if ab_len_sq < 0.0001:
			continue
		var t: float = clampf((world_pos - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		var proj: Vector3 = a + ab * t
		var d_sq: float = world_pos.distance_squared_to(proj)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_i = i
			best_t = t

	var d0: float = spine_cum_dist[best_i]
	var d1: float = spine_cum_dist[best_i + 1]
	return lerpf(d0, d1, best_t)
