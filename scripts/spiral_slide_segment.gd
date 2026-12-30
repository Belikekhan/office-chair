class_name SpiralSlideSegment
extends Node3D

signal atrium_entered
signal atrium_exited(new_floor_y: float)

const SLIDE_ZONE_SCRIPT: GDScript = preload("res://scripts/slide_zone.gd")
const GRIND_RAIL_SCRIPT: GDScript = preload("res://scripts/grind_rail.gd")
const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_CHEVRON: Material = preload("res://materials/chevron_glow.tres")
const MAT_SLIDE: Material = preload("res://materials/slide_surface.tres")
const MAT_WINDOW_GLASS: Material = preload("res://materials/window_shatter_glass.tres")

const SLIDE_RADIUS: float = 24.0
const DROP_HEIGHT: float = 11.0
const LEAD_LEN: float = 6.0

@export var turn_sign: float = 1.0 # +1.0 = 180 deg Left, -1.0 = 180 deg Right

var sample_points: Array[Vector3] = []
var base_floor_y: float = 0.0

var _slide_path: Path3D = null
var _atrium_entered_fired: bool = false
var _atrium_exited_fired: bool = false


func setup(_player_ref: Node3D, p_base_y: float = 0.0, p_turn_sign: float = 1.0) -> void:
	base_floor_y = p_base_y
	turn_sign = 1.0 if p_turn_sign >= 0.0 else -1.0
	_build_spiral_slide()


func _ready() -> void:
	# If placed directly in a test scene without setup(), build once
	if _slide_path == null:
		_build_spiral_slide()


func _build_spiral_slide() -> void:
	for child: Node in get_children():
		if child.name == "ExitPoint":
			continue
		remove_child(child)
		child.queue_free()

	var exit_x: float = turn_sign * -SLIDE_RADIUS * 2.0
	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	if exit_marker == null:
		exit_marker = Marker3D.new()
		exit_marker.name = "ExitPoint"
		add_child(exit_marker)
	exit_marker.position = Vector3(exit_x, -DROP_HEIGHT, 0.0)
	exit_marker.rotation = Vector3(0.0, PI * turn_sign, 0.0)

	# Build smooth Path3D curve: 6m straight lead -> 180 deg descending spiral -> 6m exit run-out
	_slide_path = Path3D.new()
	_slide_path.name = "SlidePath"
	var curve := Curve3D.new()
	curve.bake_interval = 0.5

	var raw_points: Array[Vector3] = []
	var raw_tilts: Array[float] = []

	raw_points.append(Vector3(0.0, 0.0, 0.0))
	raw_tilts.append(0.0)
	raw_points.append(Vector3(0.0, 0.0, -LEAD_LEN))
	raw_tilts.append(0.0)

	var arc_steps: int = 12
	var center_x: float = -turn_sign * SLIDE_RADIUS
	for i: int in range(1, arc_steps + 1):
		var t: float = float(i) / float(arc_steps)
		var theta: float = t * PI
		var px: float = center_x + turn_sign * cos(theta) * SLIDE_RADIUS
		var pz: float = -LEAD_LEN - sin(theta) * SLIDE_RADIUS
		var py: float = -DROP_HEIGHT * (0.5 - 0.5 * cos(t * PI))
		raw_points.append(Vector3(px, py, pz))
		raw_tilts.append(deg_to_rad(10.0 * turn_sign) * sin(t * PI))

	raw_points.append(Vector3(exit_x, -DROP_HEIGHT, 0.0))
	raw_tilts.append(0.0)

	var pt_count: int = raw_points.size()
	for i: int in range(pt_count):
		var p: Vector3 = raw_points[i]
		var prev_p: Vector3 = raw_points[maxi(i - 1, 0)]
		var next_p: Vector3 = raw_points[mini(i + 1, pt_count - 1)]
		var tang: Vector3 = next_p - prev_p
		var h_len: float = minf(tang.length() * 0.24, 3.8)
		var dir: Vector3 = tang.normalized() if tang.length_squared() > 0.0001 else Vector3.FORWARD
		var p_in: Vector3 = Vector3.ZERO if i == 0 else -dir * h_len
		var p_out: Vector3 = Vector3.ZERO if i == pt_count - 1 else dir * h_len
		curve.add_point(p, p_in, p_out)
		curve.set_point_tilt(i, raw_tilts[i])

	_slide_path.curve = curve
	add_child(_slide_path)

	# Translucent blue/glass PBR slide material
	var chute_mat := StandardMaterial3D.new()
	chute_mat.albedo_color = Color(0.16, 0.52, 0.86, 0.82)
	chute_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chute_mat.metallic = 0.22
	chute_mat.roughness = 0.08
	chute_mat.clearcoat_enabled = true
	chute_mat.clearcoat = 0.85

	# Smooth U-shaped banked CSGPolygon3D extruded along SlidePath with collision enabled
	var csg := CSGPolygon3D.new()
	csg.name = "SlideChuteCSG"
	csg.polygon = PackedVector2Array([
		Vector2(-6.0, 2.25),
		Vector2(-5.45, 1.05),
		Vector2(-4.35, 0.34),
		Vector2(-2.35, 0.06),
		Vector2(0.0, 0.0),
		Vector2(2.35, 0.06),
		Vector2(4.35, 0.34),
		Vector2(5.45, 1.05),
		Vector2(6.0, 2.25),
		Vector2(6.38, 2.25),
		Vector2(5.82, 0.90),
		Vector2(4.65, 0.04),
		Vector2(2.50, -0.28),
		Vector2(0.0, -0.36),
		Vector2(-2.50, -0.28),
		Vector2(-4.65, 0.04),
		Vector2(-5.82, 0.90),
		Vector2(-6.38, 2.25),
	])
	csg.mode = CSGPolygon3D.MODE_PATH
	csg.path_interval_type = CSGPolygon3D.PATH_INTERVAL_DISTANCE
	csg.path_interval = 1.6
	csg.path_simplify_angle = 0.0
	csg.path_rotation = CSGPolygon3D.PATH_ROTATION_PATH_FOLLOW
	csg.path_local = true
	csg.smooth_faces = true
	csg.material = chute_mat
	csg.use_collision = true
	csg.collision_layer = 8 # Floor layer
	csg.collision_mask = 0
	add_child(csg)
	csg.path_node = csg.get_path_to(_slide_path)

	# Populate world-space sample points, speed chevrons, and SlideZones along the baked curve
	var baked_len: float = curve.get_baked_length()
	sample_points.clear()
	for si: int in range(13):
		var d: float = (float(si) / 12.0) * baked_len
		sample_points.append(to_global(curve.sample_baked(d)))

	var chevron_count: int = 16
	for ci: int in range(chevron_count):
		var d: float = ((float(ci) + 0.5) / float(chevron_count)) * baked_len
		var p: Vector3 = curve.sample_baked(d)
		var p_next: Vector3 = curve.sample_baked(minf(d + 0.8, baked_len))
		var tang: Vector3 = (p_next - p).normalized()
		var local_yaw: float = atan2(-tang.x, -tang.z)
		var pitch: float = atan2(tang.y, maxf(Vector2(tang.x, tang.z).length(), 0.01))

		var chev := Node3D.new()
		chev.position = p + Vector3(0.0, 0.05, 0.0)
		chev.basis = Basis.from_euler(Vector3(pitch, local_yaw, 0.0))
		add_child(chev)
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.28, 0.03, 1.45)
			bar.mesh = bm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.52, 0.0, 0.0)
			bar.rotation_degrees.y = arm * 34.0
			chev.add_child(bar)

		# SlideZone Area3D for downhill speed boost + extra drift glide
		var zone := Area3D.new()
		zone.set_script(SLIDE_ZONE_SCRIPT)
		var global_tang: Vector3 = (global_transform.basis * tang).normalized()
		zone.set("flow_yaw", atan2(-global_tang.x, -global_tang.z))
		zone.set("bank_deg", 10.0 * turn_sign * sin((d / baked_len) * PI))
		zone.position = p + Vector3(0.0, 1.1, 0.0)
		zone.rotation = Vector3(0.0, local_yaw, 0.0)
		add_child(zone)

		var zcol := CollisionShape3D.new()
		var zbox := BoxShape3D.new()
		zbox.size = Vector3(11.4, 2.5, (baked_len / float(chevron_count)) + 1.2)
		zcol.shape = zbox
		zone.add_child(zcol)

	# Build solid guardrails (Layer 16) + floor backup slabs (Layer 8) so racer cannot leave or fall through the spiral
	_build_spiral_guardrails_and_floor_seals(curve, baked_len, exit_x)

	# Build brightly lit architectural Glass Atrium around the spiral drop
	_build_atrium_architecture(center_x)

	# Build 3 Skateboard Grind Rails along outer edge, inner apex, and center finisher
	_spawn_spiral_grind_rail(curve, baked_len, 0.14, 0.46, 3.2 * -turn_sign, turn_sign, Color(0.22, 0.90, 1.0, 1.0))
	_spawn_spiral_grind_rail(curve, baked_len, 0.36, 0.68, 3.0 * turn_sign, -turn_sign, Color(1.0, 0.65, 0.14, 1.0))
	_spawn_spiral_grind_rail(curve, baked_len, 0.64, 0.90, 0.0, turn_sign, Color(1.0, 0.45, 0.10, 1.0))

	# Entrance & Exit Area3D triggers to hide/restore OfficeRoom shell at new Y elevation
	_build_atrium_triggers(exit_x)


func _spawn_spiral_grind_rail(
	curve: Curve3D,
	baked_len: float,
	t_start: float,
	t_end: float,
	lateral_offset: float,
	side_sign: float,
	glow_col: Color
) -> void:
	var pts := PackedVector3Array()
	var seg_steps: int = 12
	for i: int in range(seg_steps + 1):
		var u: float = float(i) / float(seg_steps)
		var d: float = lerpf(t_start, t_end, u) * baked_len
		var d_next: float = minf(d + 0.6, baked_len)
		var p: Vector3 = curve.sample_baked(d)
		var p_next: Vector3 = curve.sample_baked(d_next)
		var tang_xz: Vector3 = Vector3(p_next.x - p.x, 0.0, p_next.z - p.z)
		if tang_xz.length_squared() < 0.0001:
			tang_xz = Vector3.FORWARD
		else:
			tang_xz = tang_xz.normalized()
		var right_xz := Vector3(-tang_xz.z, 0.0, tang_xz.x)
		# Gentle entry & exit height curve so player rolls/hops smoothly onto the rail
		var end_dip: float = sin(clampf(u, 0.0, 1.0) * PI)
		var height_above_floor: float = 0.24 + 0.46 * minf(end_dip * 2.2, 1.0)
		var bank_lift: float = absf(lateral_offset) * 0.035
		pts.append(p + right_xz * lateral_offset + Vector3(0.0, height_above_floor + bank_lift, 0.0))

	var rail := Node3D.new()
	rail.set_script(GRIND_RAIL_SCRIPT)
	add_child(rail)
	rail.call("setup_from_points", pts, side_sign, glow_col)


func _build_spiral_guardrails_and_floor_seals(curve: Curve3D, baked_len: float, exit_x: float) -> void:
	var substeps: int = 24
	var half_w: float = 5.65
	for i: int in range(substeps):
		var d0: float = (float(i) / float(substeps)) * baked_len
		var d1: float = (float(i + 1) / float(substeps)) * baked_len
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var seg: Vector3 = p1 - p0
		var horiz_len: float = Vector2(seg.x, seg.z).length()
		if horiz_len < 0.05:
			continue
		var seg_dir_xz := Vector3(seg.x, 0.0, seg.z).normalized()
		var right_xz := Vector3(-seg_dir_xz.z, 0.0, seg_dir_xz.x)
		var seg_yaw: float = atan2(-seg_dir_xz.x, -seg_dir_xz.z)
		var slope_pitch: float = atan2(seg.y, horiz_len)
		var slab_len: float = seg.length() + 0.95
		var mid: Vector3 = (p0 + p1) * 0.5
		var seg_basis := Basis.from_euler(Vector3(slope_pitch, seg_yaw, 0.0))

		# Tall invisible TrackWalls guardrails on both sides (collision_layer = 16)
		for side: float in [-1.0, 1.0]:
			var wall_body := StaticBody3D.new()
			wall_body.collision_layer = 16
			wall_body.collision_mask = 0
			wall_body.position = mid + right_xz * (half_w * side) + Vector3(0.0, 3.2, 0.0)
			wall_body.basis = seg_basis
			add_child(wall_body)

			var wcol := CollisionShape3D.new()
			var wbox := BoxShape3D.new()
			wbox.size = Vector3(0.65, 8.0, slab_len)
			wcol.shape = wbox
			wall_body.add_child(wcol)

		# Solid floor seal prism directly under the slide floor (collision_layer = 8)
		var r0: Vector3 = right_xz * 5.95
		var floor_body := StaticBody3D.new()
		floor_body.collision_layer = 8
		floor_body.collision_mask = 0
		add_child(floor_body)

		var fcol := CollisionShape3D.new()
		var prism := ConvexPolygonShape3D.new()
		prism.points = PackedVector3Array([
			p0 - r0, p0 + r0, p1 - r0, p1 + r0,
			p0 - r0 - Vector3(0.0, 0.45, 0.0),
			p0 + r0 - Vector3(0.0, 0.45, 0.0),
			p1 - r0 - Vector3(0.0, 0.45, 0.0),
			p1 + r0 - Vector3(0.0, 0.45, 0.0),
		])
		fcol.shape = prism
		floor_body.add_child(fcol)

	# Flat entry & exit floor overlap pads (collision_layer = 8) for seamless office floor transitions
	for pad_pos: Vector3 in [Vector3(0.0, -0.22, -3.0), Vector3(exit_x, -DROP_HEIGHT - 0.22, -3.0)]:
		var pad := StaticBody3D.new()
		pad.collision_layer = 8
		pad.collision_mask = 0
		pad.position = pad_pos
		add_child(pad)

		var pcol := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3(12.2, 0.44, 8.0)
		pcol.shape = pbox
		pad.add_child(pcol)


func _build_atrium_architecture(center_x: float) -> void:
	var atrium_center := Vector3(center_x, -DROP_HEIGHT * 0.5, -LEAD_LEN - SLIDE_RADIUS * 0.45)

	# Tall structural steel & glass columns ringing the open atrium shaft
	var ring_radius: float = 34.5
	var col_count: int = 12
	for i: int in range(col_count):
		var ang: float = (float(i) / float(col_count)) * TAU
		var px: float = atrium_center.x + cos(ang) * ring_radius
		var pz: float = atrium_center.z + sin(ang) * ring_radius

		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.75, 28.0, 0.75)
		pillar.mesh = pm
		pillar.material_override = MAT_CHROME
		pillar.position = Vector3(px, -3.0, pz)
		pillar.rotation = Vector3(0.0, -ang, 0.0)
		add_child(pillar)

		# Translucent architectural glass curtain wall panels between columns
		var glass := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.12, 24.0, 18.0)
		glass.mesh = gm
		glass.material_override = MAT_WINDOW_GLASS
		glass.position = Vector3(px, -3.0, pz)
		glass.rotation = Vector3(0.0, -ang, 0.0)
		add_child(glass)

	# Glowing horizontal structural atrium halo rings above & around the spiral
	for ring_y: float in [6.5, -2.5, -10.5]:
		var ring_mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 32.8
		tm.outer_radius = 34.2
		tm.rings = 24
		tm.ring_segments = 8
		ring_mi.mesh = tm
		ring_mi.material_override = MAT_CHEVRON if ring_y < -5.0 else MAT_CHROME
		ring_mi.position = Vector3(atrium_center.x, ring_y, atrium_center.z)
		add_child(ring_mi)

	# Skylight lighting pools flooding the spiral drop
	for ly_offset: Array in [
		[Vector3(0.0, 3.0, -8.0), Color(0.72, 0.92, 1.0, 1.0), 3.0],
		[Vector3(center_x, 4.0, -LEAD_LEN - SLIDE_RADIUS), Color(0.95, 0.97, 1.0, 1.0), 3.6],
		[Vector3(center_x * 2.0, -DROP_HEIGHT + 3.5, -8.0), Color(1.0, 0.90, 0.72, 1.0), 2.8],
	]:
		var omni := OmniLight3D.new()
		omni.position = ly_offset[0]
		omni.light_color = ly_offset[1]
		omni.light_energy = ly_offset[2]
		omni.omni_range = 28.0
		omni.omni_attenuation = 1.15
		omni.shadow_enabled = false
		add_child(omni)


func _build_atrium_triggers(exit_x: float) -> void:
	var enter_area := Area3D.new()
	enter_area.name = "AtriumEnterTrigger"
	enter_area.collision_layer = 2
	enter_area.collision_mask = 1
	enter_area.position = Vector3(0.0, 3.5, -4.2)
	enter_area.body_entered.connect(_on_atrium_enter)
	add_child(enter_area)

	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(12.4, 9.0, 3.0)
	ecol.shape = ebox
	enter_area.add_child(ecol)

	var exit_area := Area3D.new()
	exit_area.name = "AtriumExitTrigger"
	exit_area.collision_layer = 2
	exit_area.collision_mask = 1
	exit_area.position = Vector3(exit_x, -DROP_HEIGHT + 4.5, -2.0)
	exit_area.body_entered.connect(_on_atrium_exit)
	add_child(exit_area)

	var xcol := CollisionShape3D.new()
	var xbox := BoxShape3D.new()
	xbox.size = Vector3(12.4, 12.0, 8.0)
	xcol.shape = xbox
	exit_area.add_child(xcol)


func _on_atrium_enter(body: Node3D) -> void:
	if _atrium_entered_fired or not (body is ChairRacer):
		return
	_atrium_entered_fired = true
	var racer := body as ChairRacer
	racer.min_floor_y = minf(racer.min_floor_y, global_position.y - DROP_HEIGHT)
	atrium_entered.emit()


func _on_atrium_exit(body: Node3D) -> void:
	if _atrium_exited_fired or not (body is ChairRacer):
		return
	_atrium_exited_fired = true
	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	var exit_y: float = exit_marker.global_position.y if exit_marker != null else (global_position.y - DROP_HEIGHT)
	var racer := body as ChairRacer
	racer.min_floor_y = exit_y
	atrium_exited.emit(exit_y)
