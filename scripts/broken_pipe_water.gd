class_name BrokenPipeWater
extends Node3D

enum JetMode {
	VERTICAL_DOWNPOUR,
	DIAGONAL_LEFT,
	DIAGONAL_RIGHT,
}

const STREAM_SHADER: Shader = preload("res://materials/water_stream.gdshader")
const MAT_WATER_PUDDLE: Material = preload("res://materials/water_puddle.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")

@export var jet_mode: JetMode = JetMode.VERTICAL_DOWNPOUR
@export var puddle_radius: float = 2.65

var _built: bool = false
var _push_local_dir: Vector3 = Vector3.RIGHT
var _leak_x: float = 0.0


func _ready() -> void:
	if not _built:
		_rebuild()


func setup(mode: JetMode, leak_x_offset: float = 0.0) -> void:
	jet_mode = mode
	_leak_x = clampf(leak_x_offset, -3.0, 3.0)
	if is_node_ready():
		_rebuild()


func _rebuild() -> void:
	_built = true
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

	var pipe_mat := StandardMaterial3D.new()
	pipe_mat.albedo_color = Color(0.28, 0.34, 0.38, 1.0)
	pipe_mat.metallic = 0.82
	pipe_mat.roughness = 0.32

	var stream_mat := ShaderMaterial.new()
	stream_mat.shader = STREAM_SHADER
	stream_mat.set_shader_parameter("scroll_speed", 4.4)
	stream_mat.set_shader_parameter("wobble_amp", 0.036)

	if jet_mode == JetMode.VERTICAL_DOWNPOUR:
		_build_vertical_downpour(pipe_mat, stream_mat)
	else:
		var wall_sign: float = -1.0 if jet_mode == JetMode.DIAGONAL_LEFT else 1.0
		_build_diagonal_leak(pipe_mat, stream_mat, wall_sign)


func _build_vertical_downpour(pipe_mat: Material, stream_mat: Material) -> void:
	_push_local_dir = Vector3(1.0 if _leak_x <= 0.0 else -1.0, 0.0, 0.0)

	# Overhead ceiling pipe spanning across at Y = 4.0m
	var ceil_pipe := MeshInstance3D.new()
	var cpcyl := CylinderMesh.new()
	cpcyl.top_radius = 0.16
	cpcyl.bottom_radius = 0.16
	cpcyl.height = 10.0
	ceil_pipe.mesh = cpcyl
	ceil_pipe.material_override = pipe_mat
	ceil_pipe.position = Vector3(0.0, 3.98, 0.0)
	ceil_pipe.rotation_degrees.z = 90.0
	add_child(ceil_pipe)

	# Jagged cracked joint / split collar at leak_x
	for dx: float in [-0.22, 0.22]:
		var flange := MeshInstance3D.new()
		var fcyl := CylinderMesh.new()
		fcyl.top_radius = 0.24
		fcyl.bottom_radius = 0.24
		fcyl.height = 0.09
		flange.mesh = fcyl
		flange.material_override = MAT_HAZARD_YELLOW
		flange.position = Vector3(_leak_x + dx, 3.98, 0.0)
		flange.rotation_degrees.z = 90.0
		add_child(flange)

	var nozzle := MeshInstance3D.new()
	var ncyl := CylinderMesh.new()
	ncyl.top_radius = 0.19
	ncyl.bottom_radius = 0.13
	ncyl.height = 0.28
	nozzle.mesh = ncyl
	nozzle.material_override = pipe_mat
	nozzle.position = Vector3(_leak_x, 3.86, 0.0)
	add_child(nozzle)

	# Translucent animated vertical water stream (90 deg downpour from Y=3.84 -> 0.05)
	var p_start := Vector3(_leak_x, 3.84, 0.0)
	var p_ctrl := Vector3(_leak_x, 1.95, 0.0)
	var p_end := Vector3(_leak_x, 0.05, 0.0)
	var stream_mi := MeshInstance3D.new()
	stream_mi.mesh = _build_stream_array_mesh(p_start, p_ctrl, p_end, 0.11, 0.30, 16, 14)
	stream_mi.material_override = stream_mat
	add_child(stream_mi)

	# Emitter 1: Falling droplets / spray streaking down from ceiling crack
	add_child(_make_falling_droplets(p_start, Vector3.DOWN, 6.2, 10.5, 36))

	# Emitter 2: Floor impact splash ring bubbling & misting upward
	add_child(_make_impact_splash_ring(Vector3(_leak_x, 0.08, 0.0), 40))

	# Tight vertical lane blocker trigger
	var jet_area := Area3D.new()
	jet_area.name = "JetCoreArea"
	jet_area.collision_layer = 2
	jet_area.collision_mask = 1
	jet_area.position = Vector3(_leak_x, 1.35, 0.0)
	jet_area.body_entered.connect(_on_jet_core_entered)
	add_child(jet_area)

	var jcol := CollisionShape3D.new()
	var jcyl := CylinderShape3D.new()
	jcyl.radius = 0.58
	jcyl.height = 2.7
	jcol.shape = jcyl
	jet_area.add_child(jcol)

	_build_puddle_zone(Vector3(_leak_x, 0.042, 0.0), puddle_radius)


func _build_diagonal_leak(pipe_mat: Material, stream_mat: Material, wall_sign: float) -> void:
	# wall_sign = -1 (left upper wall at X=-4.52, Y=3.2m shooting diagonally to X=+1.55)
	_push_local_dir = Vector3(-wall_sign, 0.0, 0.0)
	var wall_x: float = wall_sign * 4.88
	var crack_pos := Vector3(wall_sign * 4.45, 3.18, 0.0)
	var impact_x: float = -wall_sign * 1.55

	# Upper-wall industrial riser & longitudinal pipe at Y = 3.2m
	var wall_pipe := MeshInstance3D.new()
	var wpcyl := CylinderMesh.new()
	wpcyl.top_radius = 0.16
	wpcyl.bottom_radius = 0.16
	wpcyl.height = 3.6
	wall_pipe.mesh = wpcyl
	wall_pipe.material_override = pipe_mat
	wall_pipe.position = Vector3(wall_x, 3.20, 0.0)
	wall_pipe.rotation_degrees.x = 90.0
	add_child(wall_pipe)

	var riser := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.14
	rcyl.bottom_radius = 0.14
	rcyl.height = 1.6
	riser.mesh = rcyl
	riser.material_override = pipe_mat
	riser.position = Vector3(wall_x, 3.65, 0.0)
	add_child(riser)

	# Cracked split elbow angled diagonally downward (~44 deg)
	var elbow := MeshInstance3D.new()
	var ecyl := CylinderMesh.new()
	ecyl.top_radius = 0.15
	ecyl.bottom_radius = 0.19
	ecyl.height = 0.56
	elbow.mesh = ecyl
	elbow.material_override = pipe_mat
	elbow.position = Vector3(wall_sign * 4.62, 3.18, 0.0)
	elbow.rotation_degrees.z = -wall_sign * 48.0
	add_child(elbow)

	var flange := MeshInstance3D.new()
	var fcyl := CylinderMesh.new()
	fcyl.top_radius = 0.24
	fcyl.bottom_radius = 0.24
	fcyl.height = 0.10
	flange.mesh = fcyl
	flange.material_override = MAT_HAZARD_YELLOW
	flange.position = crack_pos + Vector3(wall_sign * 0.08, 0.05, 0.0)
	flange.rotation_degrees.z = -wall_sign * 48.0
	add_child(flange)

	# Parabolic gravity-curved diagonal water stream from upper-wall crack to opposite lane floor
	var p_ctrl := Vector3(wall_sign * 0.65, 2.38, 0.0)
	var p_end := Vector3(impact_x, 0.05, 0.0)
	var stream_mi := MeshInstance3D.new()
	stream_mi.mesh = _build_stream_array_mesh(crack_pos, p_ctrl, p_end, 0.11, 0.28, 18, 14)
	stream_mi.material_override = stream_mat
	add_child(stream_mi)

	# Emitter 1: Falling diagonal droplets / spray from crack
	var spray_dir := Vector3(-wall_sign * 0.72, -0.69, 0.0).normalized()
	add_child(_make_falling_droplets(crack_pos, spray_dir, 6.8, 10.6, 40))

	# Emitter 2: Floor impact splash ring on opposite lane
	add_child(_make_impact_splash_ring(Vector3(impact_x, 0.08, 0.0), 42))

	# Lower stream + impact Area3D (leaves high wall side clear to drift underneath!)
	var jet_area := Area3D.new()
	jet_area.name = "JetCoreArea"
	jet_area.collision_layer = 2
	jet_area.collision_mask = 1
	jet_area.position = Vector3(-wall_sign * 0.92, 0.72, 0.0)
	jet_area.body_entered.connect(_on_jet_core_entered)
	add_child(jet_area)

	var jcol := CollisionShape3D.new()
	var jbox := BoxShape3D.new()
	jbox.size = Vector3(1.85, 1.35, 0.78)
	jcol.shape = jbox
	jet_area.add_child(jcol)

	_build_puddle_zone(Vector3(-wall_sign * 1.25, 0.042, 0.0), puddle_radius)


func _build_stream_array_mesh(
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	r_top: float,
	r_bot: float,
	rings: int,
	radial_segs: int
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_verts: Array[Array] = []
	var ring_normals: Array[Array] = []

	for r_i: int in range(rings + 1):
		var t: float = float(r_i) / float(rings)
		var omt: float = 1.0 - t
		var pos: Vector3 = (omt * omt) * p0 + (2.0 * omt * t) * p1 + (t * t) * p2
		var tang: Vector3 = (2.0 * omt * (p1 - p0) + 2.0 * t * (p2 - p1)).normalized()
		if tang.length_squared() < 0.001:
			tang = Vector3.DOWN

		var ref_up: Vector3 = Vector3.BACK if absf(tang.dot(Vector3.BACK)) < 0.9 else Vector3.RIGHT
		var side_a: Vector3 = tang.cross(ref_up).normalized()
		var side_b: Vector3 = tang.cross(side_a).normalized()
		var radius: float = lerpf(r_top, r_bot, t)

		var verts: Array[Vector3] = []
		var norms: Array[Vector3] = []
		for s_i: int in range(radial_segs + 1):
			var ang: float = (float(s_i) / float(radial_segs)) * TAU
			var nrm: Vector3 = (side_a * cos(ang) + side_b * sin(ang)).normalized()
			verts.append(pos + nrm * radius)
			norms.append(nrm)
		ring_verts.append(verts)
		ring_normals.append(norms)

	for r_i: int in range(rings):
		var v0: float = float(r_i) / float(rings)
		var v1: float = float(r_i + 1) / float(rings)
		for s_i: int in range(radial_segs):
			var u0: float = float(s_i) / float(radial_segs)
			var u1: float = float(s_i + 1) / float(radial_segs)

			var a: Vector3 = ring_verts[r_i][s_i]
			var b: Vector3 = ring_verts[r_i][s_i + 1]
			var c: Vector3 = ring_verts[r_i + 1][s_i]
			var d: Vector3 = ring_verts[r_i + 1][s_i + 1]

			var na: Vector3 = ring_normals[r_i][s_i]
			var nb: Vector3 = ring_normals[r_i][s_i + 1]
			var nc: Vector3 = ring_normals[r_i + 1][s_i]
			var nd: Vector3 = ring_normals[r_i + 1][s_i + 1]

			st.set_normal(na); st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_normal(nc); st.set_uv(Vector2(u0, v1)); st.add_vertex(c)
			st.set_normal(nb); st.set_uv(Vector2(u1, v0)); st.add_vertex(b)

			st.set_normal(nb); st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_normal(nc); st.set_uv(Vector2(u0, v1)); st.add_vertex(c)
			st.set_normal(nd); st.set_uv(Vector2(u1, v1)); st.add_vertex(d)

	return st.commit()


func _build_puddle_zone(local_pos: Vector3, radius: float) -> void:
	var puddle_mi := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = radius
	pcyl.bottom_radius = radius * 1.04
	pcyl.height = 0.022
	puddle_mi.mesh = pcyl
	puddle_mi.material_override = MAT_WATER_PUDDLE
	puddle_mi.position = local_pos
	puddle_mi.scale = Vector3(1.0, 1.0, 1.25)
	add_child(puddle_mi)

	var puddle_area := Area3D.new()
	puddle_area.name = "PuddleArea"
	puddle_area.collision_layer = 2
	puddle_area.collision_mask = 1
	puddle_area.position = Vector3(local_pos.x, local_pos.y + 0.35, local_pos.z)
	puddle_area.body_entered.connect(_on_puddle_entered)
	puddle_area.body_exited.connect(_on_puddle_exited)
	add_child(puddle_area)

	var pcol := CollisionShape3D.new()
	var pcyl_shape := CylinderShape3D.new()
	pcyl_shape.radius = radius
	pcyl_shape.height = 0.85
	pcol.shape = pcyl_shape
	puddle_area.add_child(pcol)


func _make_falling_droplets(local_pos: Vector3, dir: Vector3, v_min: float, v_max: float, count: int) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = "FallingDroplets"
	gp.position = local_pos
	gp.amount = count
	gp.lifetime = 0.62
	gp.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.14
	pm.direction = dir.normalized()
	pm.spread = 16.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.scale_min = 0.75
	pm.scale_max = 1.4
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.09, 0.22)
	qm.material = _make_particle_water_mat()
	gp.draw_pass_1 = qm
	return gp


func _make_impact_splash_ring(local_pos: Vector3, count: int) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = "ImpactSplashRing"
	gp.position = local_pos
	gp.amount = count
	gp.lifetime = 0.52
	gp.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.06
	pm.emission_ring_radius = 0.42
	pm.emission_ring_inner_radius = 0.15
	pm.direction = Vector3.UP
	pm.spread = 68.0
	pm.initial_velocity_min = 2.4
	pm.initial_velocity_max = 5.2
	pm.gravity = Vector3(0.0, -12.0, 0.0)
	pm.scale_min = 0.85
	pm.scale_max = 1.65
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.16)
	qm.material = _make_particle_water_mat()
	gp.draw_pass_1 = qm
	return gp


func _make_particle_water_mat() -> StandardMaterial3D:
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.80, 0.96, 1.0, 0.82)
	smat.emission_enabled = true
	smat.emission = Color(0.50, 0.88, 1.0, 1.0)
	smat.emission_energy_multiplier = 1.1
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return smat


func _on_puddle_entered(body: Node3D) -> void:
	if body.has_method("enter_puddle_zone"):
		body.enter_puddle_zone(self)


func _on_puddle_exited(body: Node3D) -> void:
	if body.has_method("exit_puddle_zone"):
		body.exit_puddle_zone(self)


func _on_jet_core_entered(body: Node3D) -> void:
	if body.has_method("trigger_water_jet_hit"):
		var world_push: Vector3 = global_transform.basis * _push_local_dir
		body.trigger_water_jet_hit(global_position, world_push, false)
