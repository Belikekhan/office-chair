class_name VentTunnelSegment
extends Node3D

signal vent_entered(tunnel: Node3D)
signal vent_exited(new_floor_y: float)

const HAZARD_SCRIPT: GDScript = preload("res://scripts/obstacle_hazard.gd")
const CHECKPOINT_SCRIPT: GDScript = preload("res://scripts/checkpoint_gate.gd")
const COFFEE_CUP_SCENE: PackedScene = preload("res://scenes/CoffeeCup.tscn")
const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")
const MAT_CHEVRON: Material = preload("res://materials/chevron_glow.tres")

const PIPE_RADIUS: float = 6.5
const WALL_THICKNESS: float = 0.55
const ENTRY_COLLAR_LEN: float = 2.5
const LEAD_LEN: float = 10.0
const ARC_STEPS: int = 28
const ARC_LEN: float = 204.0
const DROP_HEIGHT: float = 6.0

@export var turn_sign: float = 1.0

var sample_points: Array[Vector3] = []
var base_floor_y: float = 0.0

var _pipe_path: Path3D = null
var _pipe_len: float = 80.0
var _rotors: Array[Node3D] = []
var _entered_fired: bool = false
var _exited_fired: bool = false


func setup(_player_ref: Node3D, p_base_y: float = 0.0, p_turn_sign: float = 1.0) -> void:
	base_floor_y = p_base_y
	turn_sign = 1.0 if p_turn_sign >= 0.0 else -1.0
	_build_vent_tunnel()


func _ready() -> void:
	if _pipe_path == null:
		_build_vent_tunnel()


func _process(delta: float) -> void:
	for i: int in range(_rotors.size()):
		var rotor: Node3D = _rotors[i]
		if is_instance_valid(rotor):
			var spin_dir: float = 1.0 if i % 2 == 0 else -1.0
			rotor.rotate_object_local(Vector3.FORWARD, 0.85 * spin_dir * delta)


func get_pipe_frame_at(dist: float) -> Dictionary:
	if _pipe_path == null or _pipe_path.curve == null:
		return {
			"center": global_position + Vector3(0.0, PIPE_RADIUS, 0.0),
			"tangent": -global_transform.basis.z,
			"right": global_transform.basis.x,
			"up": Vector3.UP,
			"length": _pipe_len,
			"radius": PIPE_RADIUS,
		}
	var curve: Curve3D = _pipe_path.curve
	var d: float = clampf(dist, 0.0, _pipe_len)
	var d0: float = maxf(d - 0.5, 0.0)
	var d1: float = minf(d + 0.5, _pipe_len)
	var center_w: Vector3 = _pipe_path.to_global(curve.sample_baked(d))
	var p0: Vector3 = _pipe_path.to_global(curve.sample_baked(d0))
	var p1: Vector3 = _pipe_path.to_global(curve.sample_baked(d1))
	var tang: Vector3 = (p1 - p0).normalized() if (p1 - p0).length_squared() > 0.0001 else -global_transform.basis.z
	var right_v: Vector3 = tang.cross(Vector3.UP)
	if right_v.length_squared() < 0.0001:
		right_v = global_transform.basis.x
	else:
		right_v = right_v.normalized()
	var up_v: Vector3 = right_v.cross(tang).normalized()
	return {
		"center": center_w,
		"tangent": tang,
		"right": right_v,
		"up": up_v,
		"length": _pipe_len,
		"radius": PIPE_RADIUS,
	}


func get_entry_progress(world_pos: Vector3) -> float:
	if _pipe_path == null or _pipe_path.curve == null:
		return 0.0
	return _pipe_path.curve.get_closest_offset(_pipe_path.to_local(world_pos))


func _build_vent_tunnel() -> void:
	_rotors.clear()
	for child: Node in get_children():
		if child.name == "ExitPoint":
			continue
		remove_child(child)
		child.queue_free()

	# Build Path3D centerline so bottom of pipe (Y - PIPE_RADIUS) aligns with Y=0 at entry and Y=-DROP_HEIGHT at exit
	_pipe_path = Path3D.new()
	_pipe_path.name = "PipePath"
	var curve := Curve3D.new()
	curve.bake_interval = 0.5

	var raw_pts: Array[Vector3] = []
	raw_pts.append(Vector3(0.0, PIPE_RADIUS, -ENTRY_COLLAR_LEN))
	raw_pts.append(Vector3(0.0, PIPE_RADIUS, -ENTRY_COLLAR_LEN - LEAD_LEN))

	var total_yaw: float = deg_to_rad(30.0) * turn_sign
	var curve_radius: float = ARC_LEN / maxf(absf(total_yaw), 0.01)
	var center_x: float = -turn_sign * curve_radius

	var last_pos: Vector3 = raw_pts[1]
	var last_yaw: float = 0.0
	for i: int in range(1, ARC_STEPS + 1):
		var t: float = float(i) / float(ARC_STEPS)
		var theta: float = t * absf(total_yaw)
		var px: float = center_x + turn_sign * cos(theta) * curve_radius
		var pz: float = -ENTRY_COLLAR_LEN - LEAD_LEN - sin(theta) * curve_radius
		var py: float = PIPE_RADIUS - DROP_HEIGHT * (0.5 - 0.5 * cos(t * PI))
		last_pos = Vector3(px, py, pz)
		last_yaw = total_yaw * t
		raw_pts.append(last_pos)

	var exit_fwd := Vector3(-sin(last_yaw), 0.0, -cos(last_yaw))
	var end_center: Vector3 = last_pos + exit_fwd * LEAD_LEN
	raw_pts.append(end_center)

	var pt_count: int = raw_pts.size()
	for i: int in range(pt_count):
		var p: Vector3 = raw_pts[i]
		var prev_p: Vector3 = raw_pts[maxi(i - 1, 0)]
		var next_p: Vector3 = raw_pts[mini(i + 1, pt_count - 1)]
		var tang: Vector3 = next_p - prev_p
		var h_len: float = minf(tang.length() * 0.24, 3.5)
		var dir: Vector3 = tang.normalized() if tang.length_squared() > 0.0001 else Vector3.FORWARD
		var p_in: Vector3 = Vector3.ZERO if i == 0 else -dir * h_len
		var p_out: Vector3 = Vector3.ZERO if i == pt_count - 1 else dir * h_len
		curve.add_point(p, p_in, p_out)

	_pipe_path.curve = curve
	add_child(_pipe_path)
	_pipe_len = maxf(curve.get_baked_length(), 10.0)

	# Align ExitPoint right on the bottom floor of the pipe exit
	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	if exit_marker == null:
		exit_marker = Marker3D.new()
		exit_marker.name = "ExitPoint"
		add_child(exit_marker)
	exit_marker.position = end_center - Vector3(0.0, PIPE_RADIUS, 0.0)
	exit_marker.rotation = Vector3(0.0, last_yaw, 0.0)

	# Sample world points along the floor line of the tunnel for TrackManager
	sample_points.clear()
	for si: int in range(13):
		var d: float = (float(si) / 12.0) * _pipe_len
		var c_local: Vector3 = curve.sample_baked(d)
		sample_points.append(to_global(c_local - Vector3(0.0, PIPE_RADIUS, 0.0)))

	# Brushed galvanized metal PBR material with subtle procedural brushed-metal seam normal map
	var metal_mat := _create_galvanized_metal_mat()
	var dark_steel_mat := StandardMaterial3D.new()
	dark_steel_mat.albedo_color = Color(0.24, 0.27, 0.31, 1.0)
	dark_steel_mat.metallic = 0.80
	dark_steel_mat.roughness = 0.42

	# Build hollow 360° circular tunnel using two half-ring CSGPolygon3D shells (inward normals + collision)
	_build_hollow_pipe_csg(metal_mat)

	# Industrial details: raised bolted flange rings every 6m + alternating cool-white / amber cage lights
	_build_flanges_and_lights(curve, dark_steel_mat)

	# Entry shattered vent grate bulkhead + Exit floor transition pad & collar
	_build_entry_and_exit_bulkheads(end_center, last_yaw, dark_steel_mat)

	# 360° Radial Obstacles & Coffee Corkscrew
	_build_pipe_obstacles_and_corkscrew(curve)

	# Pipe Mode & Shell Visibility Triggers
	_build_triggers(end_center, last_yaw)


func _create_galvanized_metal_mat() -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.09
	noise.fractal_octaves = 3

	var normal_tex := NoiseTexture2D.new()
	normal_tex.width = 256
	normal_tex.height = 256
	normal_tex.seamless = true
	normal_tex.as_normal_map = true
	normal_tex.bump_strength = 4.2
	normal_tex.noise = noise

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.58, 0.62, 0.67, 1.0)
	mat.metallic = 0.75
	mat.roughness = 0.35
	mat.normal_enabled = true
	mat.normal_texture = normal_tex
	mat.normal_scale = 0.65
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.35, 0.35, 0.14)
	return mat


func _build_hollow_pipe_csg(metal_mat: Material) -> void:
	var ring_steps: int = 14
	var outer_r: float = PIPE_RADIUS + WALL_THICKNESS

	# Two seamless 180-deg half-rings make a clean hollow 360-deg tube with inward normals
	for half_idx: int in range(2):
		var a_start: float = -PI * 0.5 if half_idx == 0 else PI * 0.5
		var a_end: float = PI * 0.5 if half_idx == 0 else PI * 1.5
		var poly := PackedVector2Array()

		# Inner arc (forward)
		for i: int in range(ring_steps + 1):
			var a: float = lerpf(a_start, a_end, float(i) / float(ring_steps))
			poly.append(Vector2(cos(a) * PIPE_RADIUS, sin(a) * PIPE_RADIUS))
		# Outer arc (reverse)
		for i: int in range(ring_steps, -1, -1):
			var a: float = lerpf(a_start, a_end, float(i) / float(ring_steps))
			poly.append(Vector2(cos(a) * outer_r, sin(a) * outer_r))

		var csg := CSGPolygon3D.new()
		csg.name = "PipeHalfCSG_%d" % half_idx
		csg.polygon = poly
		csg.mode = CSGPolygon3D.MODE_PATH
		csg.path_interval_type = CSGPolygon3D.PATH_INTERVAL_DISTANCE
		csg.path_interval = 2.0
		csg.path_simplify_angle = 0.0
		csg.path_rotation = CSGPolygon3D.PATH_ROTATION_PATH_FOLLOW
		csg.path_local = true
		csg.smooth_faces = true
		csg.material = metal_mat
		csg.use_collision = true
		csg.collision_layer = 8
		csg.collision_mask = 0
		add_child(csg)
		csg.path_node = csg.get_path_to(_pipe_path)


func _build_flanges_and_lights(curve: Curve3D, dark_steel_mat: Material) -> void:
	var cool_light_mat := StandardMaterial3D.new()
	cool_light_mat.albedo_color = Color(0.84, 0.95, 1.0, 1.0)
	cool_light_mat.emission_enabled = true
	cool_light_mat.emission = Color(0.75, 0.92, 1.0, 1.0)
	cool_light_mat.emission_energy_multiplier = 2.6

	var amber_light_mat := StandardMaterial3D.new()
	amber_light_mat.albedo_color = Color(1.0, 0.78, 0.36, 1.0)
	amber_light_mat.emission_enabled = true
	amber_light_mat.emission = Color(1.0, 0.65, 0.18, 1.0)
	amber_light_mat.emission_energy_multiplier = 2.6

	var ring_spacing: float = 6.0
	var ring_count: int = int(floor((_pipe_len - 4.0) / ring_spacing))
	for idx: int in range(1, ring_count + 1):
		var d: float = float(idx) * ring_spacing
		var f: Dictionary = _local_frame(curve, d)
		var c: Vector3 = f["center"]
		var tang: Vector3 = f["tangent"]
		var basis_pipe := Basis(f["right"], f["up"], -tang).orthonormalized()

		# Raised bolted flange ring
		var flange := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = PIPE_RADIUS - 0.14
		tm.outer_radius = PIPE_RADIUS + 0.08
		tm.rings = 24
		tm.ring_segments = 8
		flange.mesh = tm
		flange.material_override = dark_steel_mat
		flange.position = c
		flange.basis = basis_pipe * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		add_child(flange)

		# 12 Industrial rivet/bolt studs around the flange
		for bi: int in range(12):
			var ba: float = float(bi) * TAU / 12.0
			var radial: Vector3 = -f["up"] * cos(ba) + f["right"] * sin(ba)
			var bolt := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.11, 0.11, 0.18)
			bolt.mesh = bm
			bolt.material_override = MAT_CHROME
			bolt.position = c + radial * (PIPE_RADIUS - 0.06)
			bolt.basis = basis_pipe
			add_child(bolt)

		# Alternating cool-white & amber industrial cage lights recessed around the pipe walls
		var is_amber: bool = (idx % 2 == 0)
		var lmat: Material = amber_light_mat if is_amber else cool_light_mat
		for ang_deg: float in [-125.0, -45.0, 45.0, 125.0]:
			var la: float = deg_to_rad(ang_deg)
			var l_rad: Vector3 = -f["up"] * cos(la) + f["right"] * sin(la)
			var fix_root := Node3D.new()
			fix_root.position = c + l_rad * (PIPE_RADIUS - 0.08)
			var fix_up: Vector3 = -l_rad
			var fix_right: Vector3 = tang.cross(fix_up).normalized()
			fix_root.basis = Basis(fix_right, fix_up, -tang).orthonormalized()
			add_child(fix_root)

			var bulb := MeshInstance3D.new()
			var blm := BoxMesh.new()
			blm.size = Vector3(0.42, 0.12, 1.35)
			bulb.mesh = blm
			bulb.material_override = lmat
			fix_root.add_child(bulb)

			var cage := MeshInstance3D.new()
			var cgm := BoxMesh.new()
			cgm.size = Vector3(0.54, 0.08, 1.48)
			cage.mesh = cgm
			cage.material_override = dark_steel_mat
			cage.position = Vector3(0.0, -0.02, 0.0)
			fix_root.add_child(cage)

		if idx % 2 == 1:
			var omni := OmniLight3D.new()
			omni.position = c
			omni.light_color = Color(0.88, 0.72, 0.48, 1.0) if is_amber else Color(0.74, 0.84, 0.94, 1.0)
			omni.light_energy = 2.45
			omni.omni_range = 16.0
			omni.omni_attenuation = 1.25
			omni.shadow_enabled = false
			add_child(omni)


func _build_entry_and_exit_bulkheads(end_center: Vector3, exit_yaw: float, dark_steel_mat: Material) -> void:
	# Entry shattered maintenance vent grate frame placed outside the 12m driving corridor
	for sx: float in [-6.35, 6.35]:
		var jamb := MeshInstance3D.new()
		var jm := BoxMesh.new()
		jm.size = Vector3(0.65, 5.2, 1.2)
		jamb.mesh = jm
		jamb.material_override = dark_steel_mat
		jamb.position = Vector3(sx, 2.6, -2.2)
		add_child(jamb)

	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(13.4, 0.85, 1.2)
	lintel.mesh = lm
	lintel.material_override = MAT_HAZARD_YELLOW
	lintel.position = Vector3(0.0, 4.9, -2.2)
	add_child(lintel)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "HVAC SHAFT B  —  360° DUCT ACCESS"
	sign_lbl.font_size = 44
	sign_lbl.modulate = Color(0.10, 0.10, 0.12, 1.0)
	sign_lbl.position = Vector3(0.0, 4.9, -1.55)
	add_child(sign_lbl)

	# Bent/broken louver slats peeled outward past the driving lane edges
	for slat_x: float in [-5.5, -4.6, 4.6, 5.5]:
		var slat := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.12, 3.6, 0.9)
		slat.mesh = sm
		slat.material_override = MAT_CHROME
		slat.position = Vector3(slat_x, 2.2, -2.5)
		slat.rotation_degrees = Vector3(randf_range(-18.0, 18.0), signf(slat_x) * -28.0, signf(slat_x) * 16.0)
		add_child(slat)

	# Smooth entry funnel rails (Layer 16) bridging the track edge to the pipe mouth
	for side_x: float in [-6.15, 6.15]:
		var rail_body := StaticBody3D.new()
		rail_body.collision_layer = 16
		rail_body.collision_mask = 0
		rail_body.position = Vector3(side_x, 0.65, -1.25)
		add_child(rail_body)
		var rcol := CollisionShape3D.new()
		var rbox := BoxShape3D.new()
		rbox.size = Vector3(0.35, 1.3, 3.2)
		rcol.shape = rbox
		rail_body.add_child(rcol)

	# Seamless flat floor transition pads at entry and exit (Layer 8)
	var entry_pad := StaticBody3D.new()
	entry_pad.collision_layer = 8
	entry_pad.collision_mask = 0
	entry_pad.position = Vector3(0.0, -0.20, -1.5)
	add_child(entry_pad)
	var epcol := CollisionShape3D.new()
	var epbox := BoxShape3D.new()
	epbox.size = Vector3(12.4, 0.40, 9.0)
	epcol.shape = epbox
	entry_pad.add_child(epcol)

	var exit_pad := StaticBody3D.new()
	exit_pad.collision_layer = 8
	exit_pad.collision_mask = 0
	exit_pad.position = end_center - Vector3(0.0, PIPE_RADIUS + 0.20, 0.0)
	exit_pad.rotation = Vector3(0.0, exit_yaw, 0.0)
	add_child(exit_pad)
	var xpcol := CollisionShape3D.new()
	var xpbox := BoxShape3D.new()
	xpbox.size = Vector3(12.4, 0.40, 12.0)
	xpcol.shape = xpbox
	exit_pad.add_child(xpcol)


func _build_pipe_obstacles_and_corkscrew(curve: Curve3D) -> void:
	# Light, well-spaced 360° obstacles (just 3 across the 204m pipe)
	_spawn_vent_baffle(curve, 54.0, deg_to_rad(0.0))
	_spawn_exhaust_fan(curve, 116.0)
	_spawn_utility_pipe_cluster(curve, 174.0, deg_to_rad(-90.0))

	# Full-circumference glowing Pipe Ring Checkpoints (trigger at any 360° wall angle)
	for cp_dist: float in [78.0, 156.0]:
		var f_cp: Dictionary = _local_frame(curve, cp_dist)
		var gate := Area3D.new()
		gate.set_script(CHECKPOINT_SCRIPT)
		gate.set("time_bonus", 6.5)
		gate.position = f_cp["center"]
		gate.basis = Basis(f_cp["right"], f_cp["up"], -f_cp["tangent"]).orthonormalized()
		add_child(gate)

		var gcol := CollisionShape3D.new()
		var gsph := SphereShape3D.new()
		gsph.radius = PIPE_RADIUS + 0.6
		gcol.shape = gsph
		gate.add_child(gcol)

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = PIPE_RADIUS - 0.75
		tm.outer_radius = PIPE_RADIUS - 0.45
		tm.rings = 24
		tm.ring_segments = 12
		ring.mesh = tm
		ring.material_override = MAT_CHEVRON
		ring.rotation_degrees.x = 90.0
		gate.add_child(ring)

	# 360° Coffee Corkscrew spiraling two full circles along the inner pipe wall
	var cup_count: int = 32
	for ci: int in range(cup_count):
		var u: float = float(ci) / float(cup_count - 1)
		var d: float = lerpf(22.0, 200.0, u)
		var angle: float = u * TAU * 2.0 * turn_sign
		var f: Dictionary = _local_frame(curve, d)
		var radial: Vector3 = -f["up"] * cos(angle) + f["right"] * sin(angle)
		var cup := COFFEE_CUP_SCENE.instantiate() as Area3D
		cup.position = f["center"] + radial * (PIPE_RADIUS - 0.85)
		var cup_up: Vector3 = -radial
		var cup_right: Vector3 = f["tangent"].cross(cup_up).normalized()
		cup.basis = Basis(cup_right, cup_up, -f["tangent"]).orthonormalized()
		add_child(cup)


func _spawn_vent_baffle(curve: Curve3D, dist: float, center_angle: float) -> void:
	var f: Dictionary = _local_frame(curve, dist)
	var c_rad: Vector3 = -f["up"] * cos(center_angle) + f["right"] * sin(center_angle)
	var hazard := Area3D.new()
	hazard.set_script(HAZARD_SCRIPT)
	hazard.set("is_heavy", true)
	hazard.position = f["center"] + c_rad * (PIPE_RADIUS - 0.95)
	add_child(hazard)

	# Cover a 135-deg arc with 3 angled steel hazard plates bolted flush to the wall
	for offset_deg: float in [-45.0, 0.0, 45.0]:
		var a: float = center_angle + deg_to_rad(offset_deg)
		var radial: Vector3 = -f["up"] * cos(a) + f["right"] * sin(a)
		var wall_up: Vector3 = -radial
		var wall_right: Vector3 = f["tangent"].cross(wall_up).normalized()
		var panel_basis := Basis(wall_right, wall_up, -f["tangent"]).orthonormalized()
		var panel_pos: Vector3 = f["center"] + radial * (PIPE_RADIUS - 0.95)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.6, 1.9, 0.55)
		col.shape = box
		col.position = panel_pos - hazard.position
		col.basis = panel_basis
		hazard.add_child(col)

		var plate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.6, 1.9, 0.42)
		plate.mesh = bm
		plate.material_override = MAT_CHROME
		plate.position = panel_pos
		plate.basis = panel_basis
		add_child(plate)

		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(3.55, 0.34, 0.46)
		stripe.mesh = sm
		stripe.material_override = MAT_HAZARD_YELLOW
		stripe.position = panel_pos + wall_up * 0.72
		stripe.basis = panel_basis
		add_child(stripe)


func _spawn_exhaust_fan(curve: Curve3D, dist: float) -> void:
	var f: Dictionary = _local_frame(curve, dist)
	var rotor := Node3D.new()
	rotor.position = f["center"]
	rotor.basis = Basis(f["right"], f["up"], -f["tangent"]).orthonormalized()
	add_child(rotor)
	_rotors.append(rotor)

	# Central industrial fan hub
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 1.1
	hm.bottom_radius = 1.1
	hm.height = 1.1
	hub.mesh = hm
	hub.material_override = MAT_CHROME
	hub.rotation_degrees.x = 90.0
	rotor.add_child(hub)

	# 3 Wide rotating blades leaving large open angular gaps to steer through
	for bi: int in range(3):
		var ba: float = float(bi) * (TAU / 3.0)
		var blade_holder := Node3D.new()
		blade_holder.rotation.z = ba
		rotor.add_child(blade_holder)

		var hazard := Area3D.new()
		hazard.set_script(HAZARD_SCRIPT)
		hazard.set("is_heavy", true)
		hazard.position = Vector3(0.0, 3.6, 0.0)
		blade_holder.add_child(hazard)

		var bcol := CollisionShape3D.new()
		var bbox := BoxShape3D.new()
		bbox.size = Vector3(1.15, 5.4, 0.55)
		bcol.shape = bbox
		hazard.add_child(bcol)

		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 5.4, 0.28)
		blade.mesh = bm
		blade.material_override = MAT_CHROME
		blade.position = Vector3(0.0, 3.6, 0.0)
		blade.rotation_degrees.y = 18.0
		blade_holder.add_child(blade)

		var tip := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(1.18, 0.65, 0.32)
		tip.mesh = tm
		tip.material_override = MAT_HAZARD_YELLOW
		tip.position = Vector3(0.0, 6.0, 0.0)
		tip.rotation_degrees.y = 18.0
		blade_holder.add_child(tip)


func _spawn_utility_pipe_cluster(curve: Curve3D, dist: float, angle: float) -> void:
	var f: Dictionary = _local_frame(curve, dist)
	var radial: Vector3 = -f["up"] * cos(angle) + f["right"] * sin(angle)
	var wall_up: Vector3 = -radial
	var wall_right: Vector3 = f["tangent"].cross(wall_up).normalized()
	var pipe_basis := Basis(wall_right, wall_up, -f["tangent"]).orthonormalized()
	var cluster_pos: Vector3 = f["center"] + radial * (PIPE_RADIUS - 0.82)

	var hazard := Area3D.new()
	hazard.set_script(HAZARD_SCRIPT)
	hazard.set("is_heavy", false)
	hazard.position = cluster_pos
	hazard.basis = pipe_basis
	add_child(hazard)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.3, 5.2)
	col.shape = box
	hazard.add_child(col)

	for px: float in [-0.65, 0.0, 0.65]:
		var pipe := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.28
		cm.bottom_radius = 0.28
		cm.height = 5.4
		pipe.mesh = cm
		pipe.material_override = MAT_CHROME
		pipe.position = Vector3(px, 0.0, 0.0)
		pipe.rotation_degrees.x = 90.0
		hazard.add_child(pipe)

	for cz: float in [-2.0, 0.0, 2.0]:
		var clamp_ring := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(2.1, 0.68, 0.22)
		clamp_ring.mesh = rm
		clamp_ring.material_override = MAT_HAZARD_YELLOW
		clamp_ring.position = Vector3(0.0, 0.0, cz)
		hazard.add_child(clamp_ring)


func _build_triggers(end_center: Vector3, exit_yaw: float) -> void:
	var enter_area := Area3D.new()
	enter_area.name = "VentEnterTrigger"
	enter_area.collision_layer = 2
	enter_area.collision_mask = 1
	enter_area.position = Vector3(0.0, 3.0, -0.5)
	enter_area.body_entered.connect(_on_vent_enter)
	add_child(enter_area)

	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(13.0, 9.0, 4.0)
	ecol.shape = ebox
	enter_area.add_child(ecol)

	var exit_fwd := Vector3(-sin(exit_yaw), 0.0, -cos(exit_yaw))
	var exit_area := Area3D.new()
	exit_area.name = "VentExitTrigger"
	exit_area.collision_layer = 2
	exit_area.collision_mask = 1
	exit_area.position = end_center + exit_fwd * 1.4
	exit_area.rotation = Vector3(0.0, exit_yaw, 0.0)
	exit_area.body_entered.connect(_on_vent_exit)
	add_child(exit_area)

	var xcol := CollisionShape3D.new()
	var xbox := BoxShape3D.new()
	xbox.size = Vector3(13.0, 13.0, 3.0)
	xcol.shape = xbox
	exit_area.add_child(xcol)


func _local_frame(curve: Curve3D, dist: float) -> Dictionary:
	var d: float = clampf(dist, 0.0, _pipe_len)
	var d0: float = maxf(d - 0.5, 0.0)
	var d1: float = minf(d + 0.5, _pipe_len)
	var c: Vector3 = curve.sample_baked(d)
	var p0: Vector3 = curve.sample_baked(d0)
	var p1: Vector3 = curve.sample_baked(d1)
	var tang: Vector3 = (p1 - p0).normalized() if (p1 - p0).length_squared() > 0.0001 else Vector3.FORWARD
	var r: Vector3 = tang.cross(Vector3.UP)
	if r.length_squared() < 0.0001:
		r = Vector3.RIGHT
	else:
		r = r.normalized()
	var u: Vector3 = r.cross(tang).normalized()
	return {"center": c, "tangent": tang, "right": r, "up": u}


func _on_vent_enter(body: Node3D) -> void:
	if _entered_fired or not (body is ChairRacer):
		return
	_entered_fired = true
	var racer := body as ChairRacer
	if racer.has_method("enter_pipe_mode"):
		racer.call("enter_pipe_mode", self)
	vent_entered.emit(self)


func _on_vent_exit(body: Node3D) -> void:
	if _exited_fired or not (body is ChairRacer):
		return
	_exited_fired = true
	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	var exit_y: float = exit_marker.global_position.y if exit_marker != null else (global_position.y - DROP_HEIGHT)
	var racer := body as ChairRacer
	racer.min_floor_y = exit_y
	racer.pass_checkpoint(4.0)
	if racer.has_method("exit_pipe_mode"):
		racer.call("exit_pipe_mode", exit_marker)
	vent_exited.emit(exit_y)
