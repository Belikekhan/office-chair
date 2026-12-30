class_name ElevationSegment
extends Node3D

const StageConfigScript = preload("res://scripts/stage_config.gd")
const CheckpointScript = preload("res://scripts/checkpoint_gate.gd")
const NPC_SCENE: PackedScene = preload("res://scenes/OfficeNPC.tscn")
const NPC_SCRIPT = preload("res://scripts/office_npc.gd")
const MYSTERY_POWERUP_SCENE: PackedScene = preload("res://scenes/pickups/MysteryPowerUp.tscn")

const MAT_FLOOR_CORP: Material = preload("res://materials/pbr_floor.tres")
const MAT_FLOOR_90S: Material = preload("res://materials/pbr_floor_90s.tres")
const MAT_FLOOR_BACKROOMS: Material = preload("res://materials/pbr_floor_backrooms.tres")
const MAT_CUBICLE: Material = preload("res://materials/pbr_cubicle.tres")
const MAT_WALL_BACKROOMS: Material = preload("res://materials/pbr_backrooms_wall.tres")
const MAT_CEILING: Material = preload("res://materials/pbr_ceiling.tres")
const MAT_LIGHT: Material = preload("res://materials/fluorescent_light.tres")
const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_LEATHER: Material = preload("res://materials/exec_leather.tres")
const MAT_WOOD: Material = preload("res://materials/desk_wood.tres")
const MAT_SPREADSHEET: Material = preload("res://materials/monitor_spreadsheet.tres")
const MAT_CHEVRON: Material = preload("res://materials/chevron_glow.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")

enum ElevationKind {
	DOWNHILL_DROP = 0,
	BANKED_VALLEY_TURN = 1,
	UPHILL_CLIMB = 2,
}

const HALF_WIDTH: float = 6.0
const DROP_HEIGHT: float = 9.5
const DROP_LENGTH: float = 48.0
const TURN_LENGTH: float = 54.0
const TURN_ANGLE_DEG: float = 55.0
const TURN_BANK_DEG: float = 10.5
const CLIMB_HEIGHT: float = 9.5
const CLIMB_LENGTH: float = 56.0
const CEILING_HEIGHT: float = 4.6

@export_enum("DOWNHILL_DROP", "BANKED_VALLEY_TURN", "UPHILL_CLIMB") var kind: int = 0

var turn_sign: float = 1.0
var stage_id: int = 0
var base_floor_y: float = 0.0
var sample_points: Array[Vector3] = []

var _player_ref: Node3D = null
var _add_checkpoint: bool = false
var _built: bool = false
var _npcs: Array[Node3D] = []


func _ready() -> void:
	if not _built and not has_meta("defer_build"):
		_build_segment()


func setup(
	player_ref: Node3D,
	p_stage_id: int = 0,
	p_base_y: float = 0.0,
	p_turn_sign: float = 1.0,
	p_add_checkpoint: bool = false
) -> void:
	_player_ref = player_ref
	stage_id = p_stage_id
	base_floor_y = p_base_y
	turn_sign = 1.0 if p_turn_sign >= 0.0 else -1.0
	_add_checkpoint = p_add_checkpoint
	_built = false
	_build_segment()

	for npc: Node3D in _npcs:
		if is_instance_valid(npc) and npc.has_method("configure"):
			var mode_val: int = NPC_SCRIPT.BehaviorMode.CHEERING if randf() < 0.35 else NPC_SCRIPT.BehaviorMode.WORKING
			npc.call("configure", mode_val, _player_ref)


func _get_stage_floor_mat() -> Material:
	match stage_id:
		StageConfigScript.StageId.RETRO_90S:
			return MAT_FLOOR_90S
		StageConfigScript.StageId.BACKROOMS:
			return MAT_FLOOR_BACKROOMS
		_:
			return MAT_FLOOR_CORP


func _get_length() -> float:
	match kind:
		ElevationKind.DOWNHILL_DROP:
			return DROP_LENGTH
		ElevationKind.BANKED_VALLEY_TURN:
			return TURN_LENGTH
		_:
			return CLIMB_LENGTH


func _sample_local(t: float) -> Dictionary:
	var length: float = _get_length()
	var pos := Vector3.ZERO
	var yaw: float = 0.0
	var dy_ds: float = 0.0
	var bank_rad: float = 0.0

	if kind == ElevationKind.DOWNHILL_DROP:
		pos = Vector3(0.0, -DROP_HEIGHT * 0.5 * (1.0 - cos(t * PI)), -length * t)
		dy_ds = (-DROP_HEIGHT * 0.5 * PI * sin(t * PI)) / length
	elif kind == ElevationKind.UPHILL_CLIMB:
		pos = Vector3(0.0, CLIMB_HEIGHT * 0.5 * (1.0 - cos(t * PI)), -length * t)
		dy_ds = (CLIMB_HEIGHT * 0.5 * PI * sin(t * PI)) / length
	else:
		var delta_yaw: float = turn_sign * deg_to_rad(TURN_ANGLE_DEG)
		var radius: float = length / absf(delta_yaw)
		yaw = delta_yaw * t
		var start_right := Vector3(1.0, 0.0, 0.0)
		var cur_right := Vector3(cos(yaw), 0.0, -sin(yaw))
		if delta_yaw > 0.0:
			var center := -start_right * radius
			pos = center + cur_right * radius
		else:
			var center := start_right * radius
			pos = center - cur_right * radius
		bank_rad = turn_sign * deg_to_rad(TURN_BANK_DEG) * sin(t * PI)

	var horiz_fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var tangent: Vector3 = (horiz_fwd + Vector3(0.0, dy_ds, 0.0)).normalized()
	var flat_right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var flat_up: Vector3 = flat_right.cross(tangent).normalized()

	var bank_rot := Basis(tangent, bank_rad)
	var right_vec: Vector3 = (bank_rot * flat_right).normalized()
	var up_vec: Vector3 = (bank_rot * flat_up).normalized()
	var frame_basis := Basis(right_vec, up_vec, -tangent).orthonormalized()

	return {
		"pos": pos,
		"yaw": yaw,
		"tangent": tangent,
		"right": right_vec,
		"up": up_vec,
		"basis": frame_basis,
	}


func _build_segment() -> void:
	if _built:
		return
	_built = true

	var keep_names: Array[String] = ["ExitPoint", "TrackPath"]
	for child: Node in get_children():
		if child.name in keep_names:
			continue
		remove_child(child)
		child.queue_free()
	_npcs.clear()

	# Populate Path3D spine for visual/tool clarity
	var path_node := get_node_or_null("TrackPath") as Path3D
	if path_node == null:
		path_node = Path3D.new()
		path_node.name = "TrackPath"
		add_child(path_node)
	var curve := Curve3D.new()
	var mesh_rings: int = 32
	for ri: int in range(mesh_rings + 1):
		var s: Dictionary = _sample_local(float(ri) / float(mesh_rings))
		if ri % 4 == 0:
			curve.add_point(s["pos"])
	path_node.curve = curve

	# Set exact ExitPoint transform for seamless TrackManager chaining
	var end_s: Dictionary = _sample_local(1.0)
	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	if exit_marker == null:
		exit_marker = Marker3D.new()
		exit_marker.name = "ExitPoint"
		add_child(exit_marker)
	exit_marker.position = end_s["pos"]
	exit_marker.rotation = Vector3(0.0, float(end_s["yaw"]), 0.0)

	# Record global sample points for TrackManager closest-track & OfficeRoom clearance
	sample_points.clear()
	var col_steps: int = 24
	for ci: int in range(col_steps + 1):
		var s: Dictionary = _sample_local(float(ci) / float(col_steps))
		sample_points.append(to_global(s["pos"]))

	_build_smooth_floor_and_ceiling_meshes(mesh_rings)
	_build_smooth_convex_floor_collision(col_steps)
	_build_cubicle_barriers_and_lights(16)
	_build_slope_chevrons()

	if _add_checkpoint:
		var mid_s: Dictionary = _sample_local(0.5)
		_build_checkpoint_arch(mid_s["pos"], mid_s["basis"])

	_spawn_elevation_mystery_pickups()


func _spawn_elevation_mystery_pickups() -> void:
	var t_list: Array[float] = [0.46]
	if kind == ElevationKind.BANKED_VALLEY_TURN:
		t_list = [0.34, 0.72]
	for idx: int in range(t_list.size()):
		var s: Dictionary = _sample_local(t_list[idx])
		var pu := MYSTERY_POWERUP_SCENE.instantiate() as Area3D
		var lat: float = -1.6 if idx % 2 == 0 else 1.6
		pu.position = (s["pos"] as Vector3) + (s["right"] as Vector3) * lat + (s["up"] as Vector3) * 0.82
		add_child(pu)


func _build_smooth_floor_and_ceiling_meshes(rings: int) -> void:
	var st_floor := SurfaceTool.new()
	st_floor.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_ceil := SurfaceTool.new()
	st_ceil.begin(Mesh.PRIMITIVE_TRIANGLES)

	var samples: Array[Dictionary] = []
	for i: int in range(rings + 1):
		samples.append(_sample_local(float(i) / float(rings)))

	var length: float = _get_length()
	var floor_hw: float = HALF_WIDTH + 6.5
	var ceil_hw: float = HALF_WIDTH + 6.5

	for i: int in range(rings):
		var s0: Dictionary = samples[i]
		var s1: Dictionary = samples[i + 1]
		var p0: Vector3 = s0["pos"]
		var p1: Vector3 = s1["pos"]
		var r0: Vector3 = s0["right"]
		var r1: Vector3 = s1["right"]
		var u0: Vector3 = s0["up"]
		var u1: Vector3 = s1["up"]

		var v0: float = (float(i) / float(rings)) * (length / 4.0)
		var v1: float = (float(i + 1) / float(rings)) * (length / 4.0)

		# Floor quad (CW when viewed from +up above -> geometric normal = +up)
		var fl0: Vector3 = p0 - r0 * floor_hw
		var fr0: Vector3 = p0 + r0 * floor_hw
		var fl1: Vector3 = p1 - r1 * floor_hw
		var fr1: Vector3 = p1 + r1 * floor_hw

		_add_quad(
			st_floor,
			fl0, fl1, fr1, fr0,
			u0, u1, u1, u0,
			Vector2(0.0, v0), Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0)
		)

		# Ceiling quad (CW when viewed from -up below -> geometric normal = -up)
		var cl0: Vector3 = p0 - r0 * ceil_hw + u0 * CEILING_HEIGHT
		var cr0: Vector3 = p0 + r0 * ceil_hw + u0 * CEILING_HEIGHT
		var cl1: Vector3 = p1 - r1 * ceil_hw + u1 * CEILING_HEIGHT
		var cr1: Vector3 = p1 + r1 * ceil_hw + u1 * CEILING_HEIGHT

		_add_quad(
			st_ceil,
			cr0, cr1, cl1, cl0,
			-u0, -u1, -u1, -u0,
			Vector2(1.0, v0), Vector2(1.0, v1), Vector2(0.0, v1), Vector2(0.0, v0)
		)

	st_floor.generate_tangents()
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = st_floor.commit()
	floor_mi.material_override = _get_stage_floor_mat()
	add_child(floor_mi)

	st_ceil.generate_tangents()
	var ceil_mi := MeshInstance3D.new()
	ceil_mi.mesh = st_ceil.commit()
	ceil_mi.material_override = MAT_CEILING
	ceil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceil_mi)


func _add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	na: Vector3,
	nb: Vector3,
	nc: Vector3,
	nd: Vector3,
	uva: Vector2,
	uvb: Vector2,
	uvc: Vector2,
	uvd: Vector2
) -> void:
	st.set_normal(na)
	st.set_uv(uva)
	st.add_vertex(a)

	st.set_normal(nb)
	st.set_uv(uvb)
	st.add_vertex(b)

	st.set_normal(nc)
	st.set_uv(uvc)
	st.add_vertex(c)

	st.set_normal(na)
	st.set_uv(uva)
	st.add_vertex(a)

	st.set_normal(nc)
	st.set_uv(uvc)
	st.add_vertex(c)

	st.set_normal(nd)
	st.set_uv(uvd)
	st.add_vertex(d)


func _build_smooth_convex_floor_collision(col_steps: int) -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 8
	floor_body.collision_mask = 0
	add_child(floor_body)

	var col_hw: float = HALF_WIDTH + 0.45
	var thick: float = 0.42

	for i: int in range(col_steps):
		var s0: Dictionary = _sample_local(float(i) / float(col_steps))
		var s1: Dictionary = _sample_local(float(i + 1) / float(col_steps))
		var p0: Vector3 = s0["pos"]
		var p1: Vector3 = s1["pos"]
		var r0: Vector3 = s0["right"]
		var r1: Vector3 = s1["right"]
		var u0: Vector3 = s0["up"]
		var u1: Vector3 = s1["up"]

		var pts := PackedVector3Array([
			p0 - r0 * col_hw,
			p0 + r0 * col_hw,
			p1 - r1 * col_hw,
			p1 + r1 * col_hw,
			p0 - r0 * col_hw - u0 * thick,
			p0 + r0 * col_hw - u0 * thick,
			p1 - r1 * col_hw - u1 * thick,
			p1 + r1 * col_hw - u1 * thick,
		])
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		var col := CollisionShape3D.new()
		col.shape = shape
		floor_body.add_child(col)


func _build_cubicle_barriers_and_lights(substeps: int) -> void:
	var length: float = _get_length()
	var step_len: float = length / float(substeps)
	var wall_mat: Material = MAT_WALL_BACKROOMS if stage_id == StageConfigScript.StageId.BACKROOMS else MAT_CUBICLE

	for i: int in range(substeps):
		var t_mid: float = (float(i) + 0.5) / float(substeps)
		var sm: Dictionary = _sample_local(t_mid)
		var pos: Vector3 = sm["pos"]
		var right_vec: Vector3 = sm["right"]
		var up_vec: Vector3 = sm["up"]
		var b: Basis = sm["basis"]

		# Ceiling light panels & chrome AC vents matching starting office roof
		if i % 2 == 1:
			for lx: float in [-3.6, 0.6, 4.8]:
				if ((i + int(roundf(lx))) % 2) == 0:
					continue
				var light_panel := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(1.14, 0.04, 2.34)
				light_panel.mesh = lm
				light_panel.material_override = MAT_LIGHT
				light_panel.position = pos + right_vec * lx + up_vec * (CEILING_HEIGHT - 0.05)
				light_panel.basis = b
				add_child(light_panel)
		else:
			var vent := MeshInstance3D.new()
			var vm := BoxMesh.new()
			vm.size = Vector3(1.15, 0.14, 1.15)
			vent.mesh = vm
			vent.material_override = MAT_CHROME
			vent.position = pos + right_vec * (0.6 if (i % 4 == 0) else -2.8) + up_vec * (CEILING_HEIGHT - 0.09)
			vent.basis = b
			add_child(vent)

		if i == 3 or i == 9 or i == 13:
			var omni := OmniLight3D.new()
			omni.light_color = Color(0.95, 0.88, 0.62, 1.0) if stage_id == StageConfigScript.StageId.BACKROOMS else Color(0.84, 0.93, 1.0, 1.0)
			omni.light_energy = 1.65
			omni.omni_range = 15.0
			omni.omni_attenuation = 1.5
			omni.shadow_enabled = false
			omni.position = pos + up_vec * (CEILING_HEIGHT - 0.35)
			add_child(omni)

		# Ceiling collider slab for SpringArm3D anti-clip safety
		var ceil_body := StaticBody3D.new()
		ceil_body.collision_layer = 16
		ceil_body.collision_mask = 0
		ceil_body.position = pos + up_vec * (CEILING_HEIGHT + 0.22)
		ceil_body.basis = b
		add_child(ceil_body)
		var ccol := CollisionShape3D.new()
		var cbox := BoxShape3D.new()
		cbox.size = Vector3(HALF_WIDTH * 2.0 + 3.0, 0.28, step_len + 0.6)
		ccol.shape = cbox
		ceil_body.add_child(ccol)

		# Left and Right track guardrails + sloped office cubicles
		for side: float in [-1.0, 1.0]:
			var wall_body := StaticBody3D.new()
			wall_body.collision_layer = 16
			wall_body.collision_mask = 0
			wall_body.position = pos + right_vec * (HALF_WIDTH * side)
			wall_body.basis = b
			add_child(wall_body)

			var wcol := CollisionShape3D.new()
			var wbox := BoxShape3D.new()
			wbox.size = Vector3(0.32, 5.2, step_len + 0.65)
			wcol.shape = wbox
			wcol.position = Vector3(0.0, 2.4, 0.0)
			wall_body.add_child(wcol)

			# Cubicle partition wall + chrome trim + desk + dual monitors
			var wall_h: float = 2.6 if stage_id == StageConfigScript.StageId.BACKROOMS else 1.24
			var front_len: float = step_len * 0.72
			var front_wall := MeshInstance3D.new()
			var fw := BoxMesh.new()
			fw.size = Vector3(0.14, wall_h, front_len)
			front_wall.mesh = fw
			front_wall.material_override = wall_mat
			front_wall.position = Vector3(0.0, wall_h * 0.5, -step_len * 0.12)
			wall_body.add_child(front_wall)

			var back_wall := MeshInstance3D.new()
			var bw := BoxMesh.new()
			bw.size = Vector3(0.14, wall_h, step_len + 0.2)
			back_wall.mesh = bw
			back_wall.material_override = wall_mat
			back_wall.position = Vector3(side * 2.55, wall_h * 0.5, 0.0)
			wall_body.add_child(back_wall)

			var div_wall := MeshInstance3D.new()
			var dw := BoxMesh.new()
			dw.size = Vector3(2.58, wall_h, 0.14)
			div_wall.mesh = dw
			div_wall.material_override = wall_mat
			div_wall.position = Vector3(side * 1.28, wall_h * 0.5, -step_len * 0.48)
			wall_body.add_child(div_wall)

			if stage_id != StageConfigScript.StageId.BACKROOMS:
				var cap := MeshInstance3D.new()
				var cm := BoxMesh.new()
				cm.size = Vector3(0.17, 0.045, front_len)
				cap.mesh = cm
				cap.material_override = MAT_CHROME
				cap.position = Vector3(0.0, wall_h + 0.02, -step_len * 0.12)
				wall_body.add_child(cap)

				var desk := MeshInstance3D.new()
				var dm := BoxMesh.new()
				dm.size = Vector3(0.75, 0.06, step_len * 0.62)
				desk.mesh = dm
				desk.material_override = MAT_WOOD
				desk.position = Vector3(side * 0.54, 0.74, -0.15)
				wall_body.add_child(desk)

				var mon := MeshInstance3D.new()
				var mm := BoxMesh.new()
				mm.size = Vector3(0.04, 0.34, 0.58)
				mon.mesh = mm
				mon.material_override = MAT_LEATHER
				mon.position = Vector3(side * 0.36, 1.04, -0.15)
				wall_body.add_child(mon)

				var scr := MeshInstance3D.new()
				var scm := BoxMesh.new()
				scm.size = Vector3(0.05, 0.30, 0.54)
				scr.mesh = scm
				scr.material_override = MAT_SPREADSHEET
				scr.position = Vector3(side * 0.36, 1.04, -0.15)
				wall_body.add_child(scr)

				if i % 3 == 1:
					var npc := NPC_SCENE.instantiate() as Node3D
					npc.position = Vector3(side * 1.15, 0.0, -0.15)
					npc.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
					wall_body.add_child(npc)
					_npcs.append(npc)


func _build_slope_chevrons() -> void:
	var chevron_mat: Material = MAT_CHEVRON if kind != ElevationKind.UPHILL_CLIMB else MAT_HAZARD_YELLOW
	for t_chev: float in [0.18, 0.36, 0.54, 0.72, 0.88]:
		var s: Dictionary = _sample_local(t_chev)
		var root := Node3D.new()
		root.position = (s["pos"] as Vector3) + (s["up"] as Vector3) * 0.03
		root.basis = s["basis"]
		add_child(root)

		var x_shift: float = turn_sign * -1.4 if kind == ElevationKind.BANKED_VALLEY_TURN else 0.0
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, 0.025, 1.75)
			bar.mesh = bm
			bar.material_override = chevron_mat
			bar.position = Vector3(x_shift + arm * 0.58, 0.0, 0.0)
			bar.rotation_degrees.y = arm * 34.0
			root.add_child(bar)


func _build_checkpoint_arch(pos: Vector3, frame_basis: Basis) -> void:
	var gate := Area3D.new()
	gate.set_script(CheckpointScript)
	gate.position = pos
	gate.basis = frame_basis
	add_child(gate)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF_WIDTH * 1.9, 4.0, 1.8)
	col.shape = box
	col.position = Vector3(0.0, 2.0, 0.0)
	gate.add_child(col)

	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, 3.8, 0.24)
		post.mesh = pm
		post.material_override = MAT_CHROME
		post.position = Vector3(side * (HALF_WIDTH - 0.3), 1.9, 0.0)
		gate.add_child(post)

	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(HALF_WIDTH * 2.0, 0.32, 0.32)
	beam.mesh = bm
	beam.material_override = MAT_CHEVRON
	beam.position = Vector3(0.0, 3.8, 0.0)
	gate.add_child(beam)
