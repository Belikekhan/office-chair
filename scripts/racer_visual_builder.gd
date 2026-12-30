class_name RacerVisualBuilder
extends RefCounted

const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_LEATHER: Material = preload("res://materials/exec_leather.tres")
const MAT_RUBBER: Material = preload("res://materials/wheel_rubber.tres")
const MAT_WOOD: Material = preload("res://materials/desk_wood.tres")
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")

const TEX_SHIRT_NORM: Texture2D = preload("res://assets/textures/shirt/normal.jpg")
const TEX_TROUSERS_NORM: Texture2D = preload("res://assets/textures/trousers/normal.jpg")

const RADIAL_SEGS: int = 28
const RINGS_COUNT: int = 12
const LOFT_RADIAL_SEGS: int = 32

static var _mesh_cache: Dictionary = {}


static func apply_selection(visual_root: Node3D, char_id: String, chair_id: String) -> Dictionary:
	var char_data: Dictionary = CustomizationManager.get_character_data(char_id)
	var chair_data: Dictionary = CustomizationManager.get_chair_data(chair_id)

	var chair_pivot: Node3D = visual_root.get_node_or_null("ChairPivot") as Node3D
	if chair_pivot == null:
		chair_pivot = Node3D.new()
		chair_pivot.name = "ChairPivot"
		visual_root.add_child(chair_pivot)

	var chair_root: Node3D = chair_pivot.get_node_or_null("ExecutiveChair") as Node3D
	if chair_root == null:
		var legacy_chair: Node3D = visual_root.get_node_or_null("ExecutiveChair") as Node3D
		if legacy_chair != null:
			legacy_chair.reparent(chair_pivot, false)
			chair_root = legacy_chair
		else:
			chair_root = Node3D.new()
			chair_root.name = "ExecutiveChair"
			chair_pivot.add_child(chair_root)

	for child: Node in chair_root.get_children():
		chair_root.remove_child(child)
		child.queue_free()

	var casters: Array[MeshInstance3D] = _build_chair(chair_root, chair_id)

	var character_pivot: Node3D = visual_root.get_node_or_null("CharacterPivot") as Node3D
	if character_pivot == null:
		character_pivot = Node3D.new()
		character_pivot.name = "CharacterPivot"
		visual_root.add_child(character_pivot)

	var worker_body: Node3D = character_pivot.get_node_or_null("WorkerBody") as Node3D
	if worker_body == null:
		var legacy_worker: Node3D = visual_root.get_node_or_null("WorkerBody") as Node3D
		if legacy_worker != null:
			legacy_worker.reparent(character_pivot, false)
			worker_body = legacy_worker
		else:
			worker_body = _create_worker_body_rig()
			character_pivot.add_child(worker_body)
	else:
		_ensure_curved_worker_body(worker_body)

	var seat_offset: float = float(chair_data.get("seat_height_offset", 0.0))
	var base_worker_y: float = 0.46 + seat_offset
	var base_worker_z: float = 0.03
	if chair_id == "bean_bag":
		# Nest cleanly into the bean bag cushion without the front bulge clipping shins/torso
		base_worker_y = 0.41
		base_worker_z = -0.05
		worker_body.rotation_degrees = Vector3(8.0, 0.0, 0.0)
	else:
		worker_body.rotation_degrees = Vector3.ZERO
	worker_body.position = Vector3(0.0, base_worker_y, base_worker_z)
	character_pivot.position = Vector3.ZERO

	_style_character(worker_body, char_data)

	var base_hip_pitch: float = 10.0
	if chair_id == "short_chair":
		base_hip_pitch = 24.0
	elif chair_id == "bean_bag":
		base_hip_pitch = 18.0
	elif chair_id == "plastic_stool":
		base_hip_pitch = 8.0

	return {
		"chair_pivot": chair_pivot,
		"character_pivot": character_pivot,
		"executive_chair": chair_root,
		"worker_body": worker_body,
		"casters": casters,
		"base_worker_y": base_worker_y,
		"base_hip_pitch": base_hip_pitch,
	}


static func _make_mat(color: Color, roughness: float = 0.55, metallic: float = 0.0, emission_strength: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_strength > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_strength
	return mat


static func _make_fabric_mat(color: Color, roughness: float, normal_tex: Texture2D, normal_scale: float, uv_scale: float) -> StandardMaterial3D:
	var mat := _make_mat(color, roughness, 0.0)
	mat.normal_enabled = true
	mat.normal_texture = normal_tex
	mat.normal_scale = normal_scale
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.uv1_triplanar_sharpness = 4.0
	return mat


static func _make_skin_mat(color: Color) -> StandardMaterial3D:
	var mat := _make_mat(color, 0.55, 0.0)
	mat.subsurf_scatter_enabled = true
	mat.subsurf_scatter_strength = 0.18
	return mat


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = RADIAL_SEGS, rings: int = RINGS_COUNT) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = maxi(radial_segs, 24)
	cm.rings = maxi(rings, 12)
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_capsule(parent: Node3D, radius: float, h: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = RADIAL_SEGS, rings: int = RINGS_COUNT) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = h
	cm.radial_segments = maxi(radial_segs, 24)
	cm.rings = maxi(rings, 12)
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, radius: float, h: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = RADIAL_SEGS, rings: int = RINGS_COUNT) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = h
	sm.radial_segments = maxi(radial_segs, 24)
	sm.rings = maxi(rings, 12)
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO, rings: int = 28, ring_segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = maxi(rings, 24)
	tm.ring_segments = maxi(ring_segs, 12)
	mi.mesh = tm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_cyl_between(parent: Node3D, p_top: Vector3, p_bot: Vector3, top_r: float, bot_r: float, mat: Material, radial_segs: int = RADIAL_SEGS, rings: int = RINGS_COUNT) -> MeshInstance3D:
	var delta: Vector3 = p_top - p_bot
	var h: float = maxf(delta.length(), 0.001)
	var dir: Vector3 = delta / h
	var mi := _add_cyl(parent, top_r, bot_r, h, (p_top + p_bot) * 0.5, mat, Vector3.ZERO, radial_segs, rings)
	if dir.is_equal_approx(Vector3.DOWN):
		mi.basis = Basis(Quaternion(Vector3.RIGHT, PI))
	elif not dir.is_equal_approx(Vector3.UP):
		mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi


static func _add_capsule_between(parent: Node3D, p_a: Vector3, p_b: Vector3, radius: float, mat: Material, radial_segs: int = 24, rings: int = 12) -> MeshInstance3D:
	var delta: Vector3 = p_a - p_b
	var seg_len: float = maxf(delta.length(), 0.001)
	var dir: Vector3 = delta / seg_len
	var mi := _add_capsule(parent, radius, seg_len + radius * 2.0, (p_a + p_b) * 0.5, mat, Vector3.ONE, Vector3.ZERO, radial_segs, rings)
	if dir.is_equal_approx(Vector3.DOWN):
		mi.basis = Basis(Quaternion(Vector3.RIGHT, PI))
	elif not dir.is_equal_approx(Vector3.UP):
		mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi


static func _build_five_star_casters(root: Node3D, leg_radius: float, leg_y: float, wheel_r: float) -> Array[MeshInstance3D]:
	var casters: Array[MeshInstance3D] = []
	var base := Node3D.new()
	base.name = "ChairBase"
	root.add_child(base)

	_add_cyl(base, 0.052, 0.064, 0.06, Vector3(0.0, leg_y + 0.01, 0.0), MAT_CHROME)
	var caster_group := Node3D.new()
	caster_group.name = "Casters"
	base.add_child(caster_group)

	for i: int in range(5):
		var ang: float = float(i) * TAU / 5.0
		var dir := Vector3(-sin(ang), 0.0, -cos(ang))
		_add_box(base, Vector3(0.038, 0.028, leg_radius), dir * (leg_radius * 0.5) + Vector3(0.0, leg_y, 0.0), MAT_CHROME, Vector3(0.0, rad_to_deg(ang), 0.0))
		var wheel := _add_cyl(caster_group, wheel_r, wheel_r, 0.032, dir * (leg_radius - 0.02) + Vector3(0.0, wheel_r, 0.0), MAT_RUBBER, Vector3(0.0, 0.0, 90.0))
		casters.append(wheel)
	return casters


static func _build_chair(chair_root: Node3D, chair_id: String) -> Array[MeshInstance3D]:
	match chair_id:
		"bean_bag":
			_build_bean_bag(chair_root)
			return []
		"plastic_stool":
			_build_plastic_stool(chair_root)
			return []
		"short_chair":
			return _build_short_chair(chair_root)
		"gaming_chair":
			return _build_gaming_chair(chair_root)
		_:
			return _build_office_chair(chair_root)


static func _build_office_chair(root: Node3D) -> Array[MeshInstance3D]:
	var casters: Array[MeshInstance3D] = _build_five_star_casters(root, 0.30, 0.078, 0.038)
	_add_cyl(root, 0.028, 0.034, 0.29, Vector3(0.0, 0.235, 0.0), MAT_CHROME)

	var seat := Node3D.new()
	seat.name = "SeatAssembly"
	seat.position = Vector3(0.0, 0.41, 0.0)
	root.add_child(seat)

	_add_box(seat, Vector3(0.18, 0.06, 0.20), Vector3(0.0, -0.05, 0.02), MAT_CHROME)
	_add_box(seat, Vector3(0.46, 0.075, 0.44), Vector3.ZERO, MAT_LEATHER)
	_add_cyl(seat, 0.042, 0.042, 0.45, Vector3(0.0, -0.005, -0.21), MAT_LEATHER, Vector3(0.0, 0.0, 90.0))
	_add_box(seat, Vector3(0.075, 0.26, 0.042), Vector3(0.0, 0.11, 0.23), MAT_CHROME)
	_add_box(seat, Vector3(0.38, 0.34, 0.065), Vector3(0.0, 0.26, 0.22), MAT_LEATHER, Vector3(8.0, 0.0, 0.0))
	_add_box(seat, Vector3(0.35, 0.14, 0.075), Vector3(0.0, 0.17, 0.19), MAT_LEATHER)

	for sx: float in [-0.27, 0.27]:
		_add_box(seat, Vector3(0.035, 0.19, 0.045), Vector3(sx, 0.11, 0.02), MAT_CHROME)
		_add_box(seat, Vector3(0.072, 0.038, 0.28), Vector3(sx, 0.21, -0.02), MAT_LEATHER)

	return casters


static func _build_bean_bag(root: Node3D) -> void:
	var bag_mat := _make_mat(Color(0.62, 0.17, 0.20, 1.0), 0.94, 0.0)
	var seam_mat := _make_mat(Color(0.42, 0.10, 0.12, 1.0), 0.96, 0.0)
	var base_mat := _make_mat(Color(0.16, 0.14, 0.15, 1.0), 0.92, 0.0)

	_add_cyl(root, 0.44, 0.48, 0.04, Vector3(0.0, 0.02, 0.02), base_mat)
	_add_sphere(root, 0.46, 0.92, Vector3(0.0, 0.22, 0.03), bag_mat, Vector3(1.12, 0.56, 1.15))
	_add_sphere(root, 0.26, 0.52, Vector3(0.0, 0.42, 0.24), bag_mat, Vector3(1.10, 0.92, 0.92), Vector3(-18.0, 0.0, 0.0))
	for sx: float in [-0.28, 0.28]:
		_add_sphere(root, 0.20, 0.40, Vector3(sx, 0.28, -0.05), bag_mat, Vector3(0.95, 0.72, 1.10))
	_add_box(root, Vector3(0.03, 0.24, 0.76), Vector3(0.0, 0.30, 0.08), seam_mat, Vector3(10.0, 0.0, 0.0))


static func _build_plastic_stool(root: Node3D) -> void:
	var plastic_mat := _make_mat(Color(0.88, 0.26, 0.20, 1.0), 0.22, 0.05)
	plastic_mat.clearcoat_enabled = true
	plastic_mat.clearcoat = 0.65
	var hole_mat := _make_mat(Color(0.10, 0.11, 0.13, 1.0), 0.85, 0.0)

	_add_box(root, Vector3(0.40, 0.055, 0.40), Vector3(0.0, 0.455, 0.0), plastic_mat)
	_add_cyl(root, 0.23, 0.23, 0.052, Vector3(0.0, 0.455, 0.0), plastic_mat)
	_add_box(root, Vector3(0.11, 0.060, 0.038), Vector3(0.0, 0.456, 0.0), hole_mat)

	for lx: float in [-1.0, 1.0]:
		for lz: float in [-1.0, 1.0]:
			var pos := Vector3(lx * 0.165, 0.225, lz * 0.165)
			var rot := Vector3(-lz * 8.5, 0.0, lx * 8.5)
			_add_cyl(root, 0.028, 0.020, 0.46, pos, plastic_mat, rot)

	for rpos: Array in [
		[Vector3(0.32, 0.026, 0.026), Vector3(0.0, 0.16, 0.17)],
		[Vector3(0.32, 0.026, 0.026), Vector3(0.0, 0.16, -0.17)],
		[Vector3(0.026, 0.026, 0.32), Vector3(0.17, 0.16, 0.0)],
		[Vector3(0.026, 0.026, 0.32), Vector3(-0.17, 0.16, 0.0)],
	]:
		_add_box(root, rpos[0], rpos[1], plastic_mat)


static func _build_short_chair(root: Node3D) -> Array[MeshInstance3D]:
	var casters: Array[MeshInstance3D] = _build_five_star_casters(root, 0.22, 0.062, 0.030)
	var wood_pad := _make_mat(Color(0.55, 0.36, 0.21, 1.0), 0.42, 0.0)
	var mini_cushion := _make_mat(Color(0.16, 0.18, 0.22, 1.0), 0.55, 0.0)

	_add_cyl(root, 0.026, 0.030, 0.12, Vector3(0.0, 0.13, 0.0), MAT_CHROME)
	_add_cyl(root, 0.21, 0.20, 0.055, Vector3(0.0, 0.22, 0.0), wood_pad)
	_add_cyl(root, 0.19, 0.19, 0.036, Vector3(0.0, 0.255, 0.0), mini_cushion)
	_add_box(root, Vector3(0.045, 0.12, 0.03), Vector3(0.0, 0.27, 0.19), MAT_CHROME)
	_add_box(root, Vector3(0.24, 0.11, 0.045), Vector3(0.0, 0.34, 0.19), mini_cushion)
	return casters


static func _build_gaming_chair(root: Node3D) -> Array[MeshInstance3D]:
	var casters: Array[MeshInstance3D] = _build_five_star_casters(root, 0.32, 0.078, 0.040)
	var dark_pu := _make_mat(Color(0.09, 0.10, 0.13, 1.0), 0.42, 0.08)
	var accent_red := _make_mat(Color(0.84, 0.14, 0.20, 1.0), 0.38, 0.1)
	var rgb_cyan := _make_mat(Color(0.16, 0.92, 1.0, 1.0), 0.2, 0.1, 2.8)
	var rgb_mag := _make_mat(Color(0.96, 0.22, 0.88, 1.0), 0.2, 0.1, 2.6)

	_add_cyl(root, 0.030, 0.036, 0.31, Vector3(0.0, 0.24, 0.0), dark_pu)

	var seat := Node3D.new()
	seat.name = "SeatAssembly"
	seat.position = Vector3(0.0, 0.43, 0.0)
	root.add_child(seat)

	_add_box(seat, Vector3(0.44, 0.08, 0.46), Vector3.ZERO, dark_pu)
	for sx: float in [-0.24, 0.24]:
		_add_box(seat, Vector3(0.08, 0.11, 0.45), Vector3(sx, 0.035, 0.0), accent_red, Vector3(0.0, 0.0, signf(-sx) * 14.0))
		_add_box(seat, Vector3(0.025, 0.03, 0.44), Vector3(sx * 1.12, 0.05, 0.0), rgb_cyan)

	_add_box(seat, Vector3(0.08, 0.28, 0.045), Vector3(0.0, 0.14, 0.24), MAT_CHROME)
	_add_box(seat, Vector3(0.38, 0.64, 0.075), Vector3(0.0, 0.42, 0.23), dark_pu, Vector3(9.0, 0.0, 0.0))
	for sx: float in [-0.22, 0.22]:
		_add_box(seat, Vector3(0.085, 0.58, 0.11), Vector3(sx, 0.42, 0.20), accent_red, Vector3(9.0, signf(-sx) * 16.0, 0.0))
		_add_box(seat, Vector3(0.028, 0.58, 0.03), Vector3(sx * 1.15, 0.42, 0.21), rgb_mag, Vector3(9.0, 0.0, 0.0))

	_add_box(seat, Vector3(0.24, 0.12, 0.065), Vector3(0.0, 0.65, 0.18), accent_red, Vector3(9.0, 0.0, 0.0))
	_add_box(seat, Vector3(0.28, 0.11, 0.065), Vector3(0.0, 0.18, 0.18), accent_red, Vector3(9.0, 0.0, 0.0))

	for sx: float in [-0.29, 0.29]:
		_add_box(seat, Vector3(0.038, 0.20, 0.048), Vector3(sx, 0.11, 0.02), dark_pu)
		_add_box(seat, Vector3(0.078, 0.040, 0.28), Vector3(sx, 0.22, -0.02), dark_pu)

	return casters


# ------------------------------------------------------------------------------
# Smooth Organic Loft & Sculpting Helpers (CC0 Procedural Humanoid Anatomy)
# ------------------------------------------------------------------------------

static func _add_tri_outward(st: SurfaceTool, v0: Vector3, n0: Vector3, uv0: Vector2, v1: Vector3, n1: Vector3, uv1: Vector2, v2: Vector3, n2: Vector3, uv2: Vector2, outward_hint: Vector3) -> void:
	# Godot 4 front faces use CW winding, so (v1 - v0) x (v2 - v0) points opposite to outward_hint.
	if (v1 - v0).cross(v2 - v0).dot(outward_hint) <= 0.0:
		st.set_normal(n0); st.set_uv(uv0); st.add_vertex(v0)
		st.set_normal(n1); st.set_uv(uv1); st.add_vertex(v1)
		st.set_normal(n2); st.set_uv(uv2); st.add_vertex(v2)
	else:
		st.set_normal(n0); st.set_uv(uv0); st.add_vertex(v0)
		st.set_normal(n2); st.set_uv(uv2); st.add_vertex(v2)
		st.set_normal(n1); st.set_uv(uv1); st.add_vertex(v1)


static func _build_loft_mesh(cache_key: String, rings_spec: Array, radial_segs: int = LOFT_RADIAL_SEGS, cap_bottom: bool = true, cap_top: bool = true) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh

	var r_count: int = rings_spec.size()
	var grid: Array = []
	for r_i: int in range(r_count):
		var spec: Dictionary = rings_spec[r_i]
		var center: Vector3 = spec.get("c", Vector3.ZERO)
		var rx: float = float(spec.get("rx", 0.1))
		var rzf: float = float(spec.get("rz_f", spec.get("rz", 0.1)))
		var rzb: float = float(spec.get("rz_b", spec.get("rz", 0.1)))
		var pec: float = float(spec.get("pec", 0.0))
		var spine_groove: float = float(spec.get("spine", 0.0))
		var nose_bump: float = float(spec.get("nose", 0.0))
		var brow_bump: float = float(spec.get("brow", 0.0))
		var pinch_x: float = float(spec.get("pinch_x", 0.0))

		var ring_pts: Array[Vector3] = []
		for s_i: int in range(radial_segs):
			var ang: float = (float(s_i) / float(radial_segs)) * TAU
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var rz: float = rzf if sa < 0.0 else rzb
			var x: float = ca * rx
			var z: float = sa * rz
			if pinch_x != 0.0:
				x *= 1.0 + pinch_x * absf(sa)
			if pec != 0.0 and sa < 0.0:
				var front_w: float = maxf(-sa, 0.0)
				var chest_lobe: float = sin(clampf(absf(ca) * 1.15, 0.0, 1.0) * PI)
				z -= pec * front_w * (0.35 + 0.65 * chest_lobe)
			if spine_groove != 0.0 and sa > 0.3:
				var back_center: float = pow(maxf(1.0 - absf(ca) * 2.2, 0.0), 2.0)
				z -= spine_groove * back_center * sa
			if nose_bump != 0.0 and sa < -0.75:
				var center_f: float = pow(maxf(1.0 - absf(ca) * 4.5, 0.0), 2.0)
				z -= nose_bump * center_f
			if brow_bump != 0.0 and sa < -0.45:
				var brow_f: float = pow(maxf(-sa - 0.45, 0.0) / 0.55, 1.4) * (0.5 + 0.5 * sin(clampf(absf(ca) * 1.35, 0.0, 1.0) * PI))
				z -= brow_bump * brow_f
			ring_pts.append(center + Vector3(x, 0.0, z))
		grid.append(ring_pts)

	var norms: Array = []
	for r_i: int in range(r_count):
		var r_norms: Array[Vector3] = []
		var r_prev: int = maxi(r_i - 1, 0)
		var r_next: int = mini(r_i + 1, r_count - 1)
		for s_i: int in range(radial_segs):
			var s_prev: int = (s_i - 1 + radial_segs) % radial_segs
			var s_next: int = (s_i + 1) % radial_segs
			var tang_s: Vector3 = grid[r_i][s_next] - grid[r_i][s_prev]
			var tang_r: Vector3 = grid[r_next][s_i] - grid[r_prev][s_i]
			var n: Vector3 = tang_r.cross(tang_s)
			if n.length_squared() < 1e-8:
				var c: Vector3 = rings_spec[r_i].get("c", Vector3.ZERO)
				n = (grid[r_i][s_i] - c)
			r_norms.append(n.normalized())
		norms.append(r_norms)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r_i: int in range(r_count - 1):
		var v0: float = float(r_i) / float(r_count - 1)
		var v1: float = float(r_i + 1) / float(r_count - 1)
		for s_i: int in range(radial_segs):
			var s_next: int = (s_i + 1) % radial_segs
			var u0: float = float(s_i) / float(radial_segs)
			var u1: float = float(s_i + 1) / float(radial_segs)

			var a: Vector3 = grid[r_i][s_i]
			var b: Vector3 = grid[r_i][s_next]
			var c: Vector3 = grid[r_i + 1][s_i]
			var d: Vector3 = grid[r_i + 1][s_next]

			var na: Vector3 = norms[r_i][s_i]
			var nb: Vector3 = norms[r_i][s_next]
			var nc: Vector3 = norms[r_i + 1][s_i]
			var nd: Vector3 = norms[r_i + 1][s_next]

			_add_tri_outward(st, a, na, Vector2(u0, v0), b, nb, Vector2(u1, v0), c, nc, Vector2(u0, v1), na + nb + nc)
			_add_tri_outward(st, b, nb, Vector2(u1, v0), d, nd, Vector2(u1, v1), c, nc, Vector2(u0, v1), nb + nd + nc)

	if cap_bottom and r_count > 0:
		var bot_c: Vector3 = rings_spec[0].get("c", Vector3.ZERO) - Vector3(0.0, 0.004, 0.0)
		for s_i: int in range(radial_segs):
			var s_next: int = (s_i + 1) % radial_segs
			var a: Vector3 = grid[0][s_i]
			var b: Vector3 = grid[0][s_next]
			_add_tri_outward(st, bot_c, Vector3.DOWN, Vector2(0.5, 0.5), a, Vector3.DOWN, Vector2(0.0, 0.0), b, Vector3.DOWN, Vector2(1.0, 0.0), Vector3.DOWN)

	if cap_top and r_count > 0:
		var top_idx: int = r_count - 1
		var top_c: Vector3 = rings_spec[top_idx].get("c", Vector3.ZERO) + Vector3(0.0, 0.004, 0.0)
		for s_i: int in range(radial_segs):
			var s_next: int = (s_i + 1) % radial_segs
			var a: Vector3 = grid[top_idx][s_i]
			var b: Vector3 = grid[top_idx][s_next]
			_add_tri_outward(st, top_c, Vector3.UP, Vector2(0.5, 0.5), b, Vector3.UP, Vector2(1.0, 1.0), a, Vector3.UP, Vector2(0.0, 1.0), Vector3.UP)

	st.index()
	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


static func _get_pelvis_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, -0.022, 0.004), "rx": 0.085, "rz_f": 0.062, "rz_b": 0.072},
		{"c": Vector3(0.0, 0.002, 0.002), "rx": 0.148, "rz_f": 0.096, "rz_b": 0.114},
		{"c": Vector3(0.0, 0.036, 0.000), "rx": 0.160, "rz_f": 0.102, "rz_b": 0.114},
		{"c": Vector3(0.0, 0.072, 0.000), "rx": 0.148, "rz_f": 0.096, "rz_b": 0.100},
		{"c": Vector3(0.0, 0.102, 0.000), "rx": 0.136, "rz_f": 0.090, "rz_b": 0.092},
	]
	return _build_loft_mesh("pelvis_v4", rings)


static func _get_belt_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, -0.020, 0.000), "rx": 0.146, "rz_f": 0.098, "rz_b": 0.100},
		{"c": Vector3(0.0, -0.013, 0.000), "rx": 0.156, "rz_f": 0.107, "rz_b": 0.108},
		{"c": Vector3(0.0, 0.013, 0.000), "rx": 0.156, "rz_f": 0.107, "rz_b": 0.108},
		{"c": Vector3(0.0, 0.020, 0.000), "rx": 0.146, "rz_f": 0.098, "rz_b": 0.100},
	]
	return _build_loft_mesh("belt_v4", rings)


static func _get_torso_mesh() -> ArrayMesh:
	# Continuous contoured anatomical torso from belt (y=0) to neck base (y=0.49)
	var rings: Array = [
		{"c": Vector3(0.0, -0.006, 0.000), "rx": 0.134, "rz_f": 0.088, "rz_b": 0.090},
		{"c": Vector3(0.0, 0.036, -0.002), "rx": 0.138, "rz_f": 0.093, "rz_b": 0.093, "spine": 0.006},
		{"c": Vector3(0.0, 0.105, -0.004), "rx": 0.142, "rz_f": 0.096, "rz_b": 0.094, "spine": 0.009},
		{"c": Vector3(0.0, 0.185, -0.002), "rx": 0.160, "rz_f": 0.106, "rz_b": 0.098, "spine": 0.010},
		{"c": Vector3(0.0, 0.270, 0.000), "rx": 0.180, "rz_f": 0.114, "rz_b": 0.104, "pec": 0.012, "spine": 0.010},
		{"c": Vector3(0.0, 0.345, 0.001), "rx": 0.194, "rz_f": 0.115, "rz_b": 0.105, "pec": 0.016, "spine": 0.009},
		{"c": Vector3(0.0, 0.402, 0.002), "rx": 0.190, "rz_f": 0.105, "rz_b": 0.098, "pec": 0.010, "spine": 0.007},
		{"c": Vector3(0.0, 0.442, 0.002), "rx": 0.156, "rz_f": 0.088, "rz_b": 0.086},
		{"c": Vector3(0.0, 0.474, 0.002), "rx": 0.098, "rz_f": 0.072, "rz_b": 0.072},
		{"c": Vector3(0.0, 0.496, 0.002), "rx": 0.068, "rz_f": 0.064, "rz_b": 0.066},
	]
	return _build_loft_mesh("torso_v4", rings)


static func _get_head_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, 0.072, -0.020), "rx": 0.028, "rz_f": 0.036, "rz_b": 0.026},
		{"c": Vector3(0.0, 0.088, -0.016), "rx": 0.052, "rz_f": 0.068, "rz_b": 0.048},
		{"c": Vector3(0.0, 0.116, -0.010), "rx": 0.072, "rz_f": 0.086, "rz_b": 0.070},
		{"c": Vector3(0.0, 0.150, -0.004), "rx": 0.082, "rz_f": 0.096, "rz_b": 0.088, "nose": 0.010},
		{"c": Vector3(0.0, 0.180, -0.002), "rx": 0.086, "rz_f": 0.098, "rz_b": 0.098, "nose": 0.022},
		{"c": Vector3(0.0, 0.212, 0.000), "rx": 0.088, "rz_f": 0.098, "rz_b": 0.105, "brow": 0.009},
		{"c": Vector3(0.0, 0.246, 0.002), "rx": 0.086, "rz_f": 0.094, "rz_b": 0.106},
		{"c": Vector3(0.0, 0.278, 0.004), "rx": 0.072, "rz_f": 0.080, "rz_b": 0.090},
		{"c": Vector3(0.0, 0.300, 0.005), "rx": 0.044, "rz_f": 0.050, "rz_b": 0.056},
		{"c": Vector3(0.0, 0.310, 0.005), "rx": 0.014, "rz_f": 0.016, "rz_b": 0.018},
	]
	return _build_loft_mesh("head_v3", rings)


static func _get_hair_crown_mesh() -> ArrayMesh:
	# Full natural hair crown & swept hairline sitting proudly outside the cranium
	var rings: Array = [
		{"c": Vector3(0.0, 0.232, 0.002), "rx": 0.090, "rz_f": 0.102, "rz_b": 0.112},
		{"c": Vector3(0.0, 0.250, 0.000), "rx": 0.093, "rz_f": 0.106, "rz_b": 0.115},
		{"c": Vector3(0.0, 0.276, 0.002), "rx": 0.088, "rz_f": 0.098, "rz_b": 0.108},
		{"c": Vector3(0.0, 0.300, 0.004), "rx": 0.070, "rz_f": 0.078, "rz_b": 0.086},
		{"c": Vector3(0.0, 0.318, 0.005), "rx": 0.042, "rz_f": 0.048, "rz_b": 0.052},
		{"c": Vector3(0.0, 0.326, 0.005), "rx": 0.014, "rz_f": 0.016, "rz_b": 0.018},
	]
	return _build_loft_mesh("hair_crown_v4", rings)


static func _get_shin_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, -0.342, 0.0), "rx": 0.046, "rz_f": 0.049, "rz_b": 0.049},
		{"c": Vector3(0.0, -0.290, 0.0), "rx": 0.048, "rz_f": 0.050, "rz_b": 0.054},
		{"c": Vector3(0.0, -0.195, 0.004), "rx": 0.058, "rz_f": 0.058, "rz_b": 0.068},
		{"c": Vector3(0.0, -0.090, 0.002), "rx": 0.061, "rz_f": 0.061, "rz_b": 0.065},
		{"c": Vector3(0.0, 0.000, 0.0), "rx": 0.058, "rz_f": 0.058, "rz_b": 0.058},
	]
	return _build_loft_mesh("shin_v4", rings, 28)


static func _get_shoe_upper_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, -0.008, -0.032), "rx": 0.052, "rz_f": 0.132, "rz_b": 0.098, "pinch_x": -0.25},
		{"c": Vector3(0.0, 0.008, -0.025), "rx": 0.051, "rz_f": 0.125, "rz_b": 0.094, "pinch_x": -0.26},
		{"c": Vector3(0.0, 0.025, -0.008), "rx": 0.044, "rz_f": 0.092, "rz_b": 0.075, "pinch_x": -0.18},
		{"c": Vector3(0.0, 0.040, 0.014), "rx": 0.036, "rz_f": 0.042, "rz_b": 0.044},
		{"c": Vector3(0.0, 0.052, 0.016), "rx": 0.033, "rz_f": 0.035, "rz_b": 0.036},
	]
	return _build_loft_mesh("shoe_upper_v4", rings, 28)


static func _get_shoe_sole_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, -0.022, -0.032), "rx": 0.051, "rz_f": 0.134, "rz_b": 0.098, "pinch_x": -0.26},
		{"c": Vector3(0.0, -0.008, -0.032), "rx": 0.053, "rz_f": 0.136, "rz_b": 0.100, "pinch_x": -0.25},
	]
	return _build_loft_mesh("shoe_sole_v3", rings, 28)


static func _get_hand_mesh(side_sign: float) -> ArrayMesh:
	var key := "hand_v2_%s" % ("L" if side_sign < 0.0 else "R")
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var ix: float = -side_sign
	var rings: Array = [
		{"c": Vector3(0.0, 0.004, 0.038), "rx": 0.028, "rz_f": 0.016},
		{"c": Vector3(ix * 0.004, 0.002, 0.016), "rx": 0.034, "rz_f": 0.022},
		{"c": Vector3(ix * 0.006, -0.004, -0.010), "rx": 0.036, "rz_f": 0.022},
		{"c": Vector3(0.0, -0.016, -0.034), "rx": 0.032, "rz_f": 0.018},
		{"c": Vector3(0.0, -0.036, -0.046), "rx": 0.026, "rz_f": 0.014},
		{"c": Vector3(0.0, -0.056, -0.040), "rx": 0.019, "rz_f": 0.011},
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 24
	var grid: Array = []
	for r_i: int in range(rings.size()):
		var spec: Dictionary = rings[r_i]
		var c: Vector3 = spec["c"]
		var rx: float = float(spec["rx"])
		var ry: float = float(spec["rz_f"])
		var prev_c: Vector3 = rings[maxi(r_i - 1, 0)]["c"]
		var next_c: Vector3 = rings[mini(r_i + 1, rings.size() - 1)]["c"]
		var fwd: Vector3 = (next_c - prev_c).normalized()
		var up_n: Vector3 = fwd.cross(Vector3.RIGHT).normalized()
		var right_n: Vector3 = up_n.cross(fwd).normalized()
		var pts: Array[Vector3] = []
		for s_i: int in range(segs):
			var ang: float = (float(s_i) / float(segs)) * TAU
			pts.append(c + right_n * (cos(ang) * rx) + up_n * (sin(ang) * ry))
		grid.append(pts)

	var norms: Array = []
	for r_i: int in range(rings.size()):
		var r_norms: Array[Vector3] = []
		var rp: int = maxi(r_i - 1, 0)
		var rn: int = mini(r_i + 1, rings.size() - 1)
		for s_i: int in range(segs):
			var sp: int = (s_i - 1 + segs) % segs
			var sn: int = (s_i + 1) % segs
			var ts: Vector3 = grid[r_i][sn] - grid[r_i][sp]
			var tang_r: Vector3 = grid[rn][s_i] - grid[rp][s_i]
			var n: Vector3 = tang_r.cross(ts)
			if n.length_squared() < 1e-8:
				n = grid[r_i][s_i] - rings[r_i]["c"]
			r_norms.append(n.normalized())
		norms.append(r_norms)

	for r_i: int in range(rings.size() - 1):
		for s_i: int in range(segs):
			var sn: int = (s_i + 1) % segs
			var a: Vector3 = grid[r_i][s_i]
			var b: Vector3 = grid[r_i][sn]
			var c: Vector3 = grid[r_i + 1][s_i]
			var d: Vector3 = grid[r_i + 1][sn]
			var na: Vector3 = norms[r_i][s_i]
			var nb: Vector3 = norms[r_i][sn]
			var nc: Vector3 = norms[r_i + 1][s_i]
			var nd: Vector3 = norms[r_i + 1][sn]
			_add_tri_outward(st, a, na, Vector2.ZERO, c, nc, Vector2.ZERO, b, nb, Vector2.ZERO, na + nb + nc)
			_add_tri_outward(st, b, nb, Vector2.ZERO, c, nc, Vector2.ZERO, d, nd, Vector2.ZERO, nb + nd + nc)

	var tip_c: Vector3 = rings[rings.size() - 1]["c"] + Vector3(0.0, -0.004, 0.001)
	var tip_n := Vector3(0.0, -1.0, 0.2).normalized()
	var top_i: int = rings.size() - 1
	for s_i: int in range(segs):
		var sn: int = (s_i + 1) % segs
		var a: Vector3 = grid[top_i][s_i]
		var b: Vector3 = grid[top_i][sn]
		_add_tri_outward(st, tip_c, tip_n, Vector2.ZERO, a, tip_n, Vector2.ZERO, b, tip_n, Vector2.ZERO, tip_n)

	st.index()
	var mesh: ArrayMesh = st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func _get_tie_blade_mesh() -> ArrayMesh:
	var rings: Array = [
		{"c": Vector3(0.0, -0.295, -0.022), "rx": 0.004, "rz_f": 0.004, "rz_b": 0.004},
		{"c": Vector3(0.0, -0.255, -0.028), "rx": 0.028, "rz_f": 0.006, "rz_b": 0.006},
		{"c": Vector3(0.0, -0.175, -0.036), "rx": 0.025, "rz_f": 0.007, "rz_b": 0.007},
		{"c": Vector3(0.0, -0.085, -0.030), "rx": 0.020, "rz_f": 0.007, "rz_b": 0.007},
		{"c": Vector3(0.0, 0.000, 0.000), "rx": 0.013, "rz_f": 0.006, "rz_b": 0.006},
	]
	return _build_loft_mesh("tie_blade_v4", rings, 24)


static func _get_collar_flap_mesh(side_sign: float) -> ArrayMesh:
	var key := "collar_flap_v3_%s" % ("L" if side_sign < 0.0 else "R")
	var rings: Array = [
		{"c": Vector3(side_sign * 0.056, -0.028, -0.056), "rx": 0.008, "rz_f": 0.005, "rz_b": 0.005},
		{"c": Vector3(side_sign * 0.044, -0.012, -0.068), "rx": 0.024, "rz_f": 0.007, "rz_b": 0.007},
		{"c": Vector3(side_sign * 0.038, 0.006, -0.058), "rx": 0.026, "rz_f": 0.008, "rz_b": 0.008},
		{"c": Vector3(side_sign * 0.048, 0.018, -0.032), "rx": 0.020, "rz_f": 0.008, "rz_b": 0.008},
	]
	return _build_loft_mesh(key, rings, 24)


static func _get_lapel_mesh(side_sign: float) -> ArrayMesh:
	var key := "lapel_v3_%s" % ("L" if side_sign < 0.0 else "R")
	var rings: Array = [
		{"c": Vector3(side_sign * 0.020, 0.245, -0.110), "rx": 0.007, "rz_f": 0.007, "rz_b": 0.007},
		{"c": Vector3(side_sign * 0.046, 0.315, -0.124), "rx": 0.018, "rz_f": 0.008, "rz_b": 0.008},
		{"c": Vector3(side_sign * 0.060, 0.382, -0.120), "rx": 0.022, "rz_f": 0.008, "rz_b": 0.008},
		{"c": Vector3(side_sign * 0.060, 0.448, -0.090), "rx": 0.020, "rz_f": 0.008, "rz_b": 0.008},
		{"c": Vector3(side_sign * 0.050, 0.480, -0.054), "rx": 0.013, "rz_f": 0.007, "rz_b": 0.007},
	]
	return _build_loft_mesh(key, rings, 24)


static func _get_rounded_board_mesh(cache_key: String, half_w: float, half_len: float, half_t: float, corner_r: float) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh

	# Rounded rectangle perimeter in XZ plane, beveled slightly at top and bottom Y
	var pts_2d: Array[Vector2] = []
	var arc_segs: int = 6
	var cw: float = half_w - corner_r
	var cl: float = half_len - corner_r
	var corners: Array = [
		[Vector2(cw, cl), 0.0],
		[Vector2(-cw, cl), PI * 0.5],
		[Vector2(-cw, -cl), PI],
		[Vector2(cw, -cl), PI * 1.5],
	]
	for corner: Array in corners:
		var center2: Vector2 = corner[0]
		var a0: float = corner[1]
		for k: int in range(arc_segs + 1):
			var a: float = a0 + (float(k) / float(arc_segs)) * (PI * 0.5)
			pts_2d.append(center2 + Vector2(cos(a), sin(a)) * corner_r)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_pts: int = pts_2d.size()
	var layers: Array = [
		[-half_t, 0.90],
		[-half_t * 0.5, 1.0],
		[half_t * 0.5, 1.0],
		[half_t, 0.90],
	]
	var grid: Array = []
	for layer: Array in layers:
		var ly: float = layer[0]
		var ls: float = layer[1]
		var ring: Array[Vector3] = []
		for p: Vector2 in pts_2d:
			ring.append(Vector3(p.x * ls, ly, p.y * ls))
		grid.append(ring)

	for r_i: int in range(layers.size() - 1):
		for s_i: int in range(n_pts):
			var sn: int = (s_i + 1) % n_pts
			var a: Vector3 = grid[r_i][s_i]
			var b: Vector3 = grid[r_i][sn]
			var c: Vector3 = grid[r_i + 1][s_i]
			var d: Vector3 = grid[r_i + 1][sn]
			var out_n: Vector3 = Vector3(pts_2d[s_i].x, 0.0, pts_2d[s_i].y).normalized()
			_add_tri_outward(st, a, out_n, Vector2.ZERO, c, out_n, Vector2.ZERO, b, out_n, Vector2.ZERO, out_n)
			_add_tri_outward(st, b, out_n, Vector2.ZERO, c, out_n, Vector2.ZERO, d, out_n, Vector2.ZERO, out_n)

	var bot_c := Vector3(0.0, -half_t, 0.0)
	var top_c := Vector3(0.0, half_t, 0.0)
	var top_l: int = layers.size() - 1
	for s_i: int in range(n_pts):
		var sn: int = (s_i + 1) % n_pts
		var ba: Vector3 = grid[0][s_i]
		var bb: Vector3 = grid[0][sn]
		_add_tri_outward(st, bot_c, Vector3.DOWN, Vector2.ZERO, ba, Vector3.DOWN, Vector2.ZERO, bb, Vector3.DOWN, Vector2.ZERO, Vector3.DOWN)
		var ta: Vector3 = grid[top_l][s_i]
		var tb: Vector3 = grid[top_l][sn]
		_add_tri_outward(st, top_c, Vector3.UP, Vector2.ZERO, ta, Vector3.UP, Vector2.ZERO, tb, Vector3.UP, Vector2.ZERO, Vector3.UP)

	st.index()
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


# ------------------------------------------------------------------------------
# Character Styling & Accessories (5 Variations)
# ------------------------------------------------------------------------------

static func _style_character(worker_body: Node3D, char_data: Dictionary) -> void:
	var colors: Dictionary = char_data.get("outfit_colors", {})
	var accessory: String = str(char_data.get("accessory_type", "glasses"))

	var shirt_col: Color = colors.get("shirt", Color.WHITE)
	var trousers_col: Color = colors.get("trousers", Color(0.14, 0.16, 0.21))
	var tie_col: Color = colors.get("tie", Color(0.18, 0.20, 0.26))
	var hair_col: Color = colors.get("hair", Color(0.16, 0.12, 0.10))
	var skin_col: Color = colors.get("skin", Color(0.92, 0.74, 0.62))
	var shoe_col: Color = colors.get("shoes", Color(0.08, 0.08, 0.10))
	var accent_col: Color = colors.get("accent", Color(0.24, 0.28, 0.34))

	var mat_shirt := _make_fabric_mat(shirt_col, 0.75, TEX_SHIRT_NORM, 0.32, 4.5)
	var mat_trousers := _make_fabric_mat(trousers_col, 0.76, TEX_TROUSERS_NORM, 0.38, 4.0)
	var mat_tie := _make_mat(tie_col, 0.42, 0.05)
	var mat_hair := _make_mat(hair_col, 0.58)
	var mat_skin := _make_skin_mat(skin_col)
	var shoe_rough: float = 0.46 if accessory == "headphones" else 0.26
	var shoe_metal: float = 0.0 if accessory == "headphones" else 0.08
	var mat_shoes := _make_mat(shoe_col, shoe_rough, shoe_metal)
	var mat_accent := _make_mat(accent_col, 0.52)

	# Trousers & Hip Joints
	for npath: String in [
		"Pelvis",
		"HipLeftPivot/HipCapLeft",
		"HipLeftPivot/ThighLeft",
		"HipLeftPivot/KneeLeftPivot/KneeCap",
		"HipLeftPivot/KneeLeftPivot/ShinLeft",
		"HipRightPivot/HipCapRight",
		"HipRightPivot/ThighRight",
		"HipRightPivot/KneeRightPivot/KneeCap",
		"HipRightPivot/KneeRightPivot/ShinRight",
	]:
		var m := worker_body.get_node_or_null(npath) as MeshInstance3D
		if m != null:
			m.material_override = mat_trousers

	# Belt (hidden under Chill Guy's casual hoodie)
	var show_belt: bool = accessory != "headphones"
	var belt_m := worker_body.get_node_or_null("Belt") as MeshInstance3D
	var buckle_m := worker_body.get_node_or_null("BeltBuckle") as MeshInstance3D
	if belt_m != null:
		belt_m.visible = show_belt
	if buckle_m != null:
		buckle_m.visible = show_belt

	# Shoes
	for npath: String in [
		"HipLeftPivot/KneeLeftPivot/ShoeGroup/ShoeSole",
		"HipLeftPivot/KneeLeftPivot/ShoeGroup/ShoeHeel",
		"HipLeftPivot/KneeLeftPivot/ShoeGroup/ShoeUpper",
		"HipRightPivot/KneeRightPivot/ShoeGroup/ShoeSole",
		"HipRightPivot/KneeRightPivot/ShoeGroup/ShoeHeel",
		"HipRightPivot/KneeRightPivot/ShoeGroup/ShoeUpper",
	]:
		var m := worker_body.get_node_or_null(npath) as MeshInstance3D
		if m != null:
			m.material_override = mat_shoes

	# Shirt / Jacket & Upper Sleeves
	for npath: String in [
		"TorsoPivot/Waist",
		"TorsoPivot/UpperChest",
		"TorsoPivot/ShoulderCapLeft",
		"TorsoPivot/ShoulderCapRight",
		"TorsoPivot/CollarBand",
		"TorsoPivot/CollarLeft",
		"TorsoPivot/CollarRight",
		"TorsoPivot/ArmLeftPivot/UpperArmLeft",
		"TorsoPivot/ArmRightPivot/UpperArmRight",
	]:
		var m := worker_body.get_node_or_null(npath) as MeshInstance3D
		if m != null:
			m.material_override = mat_shirt

	var rolled_sleeves: bool = (accessory == "lanyard")
	var forearm_mat: Material = mat_skin if rolled_sleeves else mat_shirt
	for npath: String in [
		"TorsoPivot/ArmLeftPivot/ElbowLeft",
		"TorsoPivot/ArmLeftPivot/ForearmLeft",
		"TorsoPivot/ArmRightPivot/ElbowRight",
		"TorsoPivot/ArmRightPivot/ForearmRight",
	]:
		var m := worker_body.get_node_or_null(npath) as MeshInstance3D
		if m != null:
			m.material_override = forearm_mat

	var show_collar: bool = accessory != "headphones"
	for cname: String in ["TorsoPivot/CollarLeft", "TorsoPivot/CollarRight"]:
		var cm := worker_body.get_node_or_null(cname) as MeshInstance3D
		if cm != null:
			cm.visible = show_collar

	for side_item: Array in [["Left", -1.0], ["Right", 1.0]]:
		var sname: String = side_item[0]
		var sx: float = side_item[1]
		var cuff := worker_body.get_node_or_null("TorsoPivot/Arm%sPivot/Cuff%s" % [sname, sname]) as MeshInstance3D
		if cuff != null:
			cuff.material_override = mat_shirt
			cuff.visible = (accessory != "headphones")
			var elbow_p := Vector3(sx * 0.055, -0.215, 0.025)
			var wrist_p := Vector3(sx * 0.072, -0.315, -0.170)
			var dir: Vector3 = (elbow_p - wrist_p).normalized()
			if rolled_sleeves:
				cuff.position = elbow_p.lerp(wrist_p, 0.18)
				cuff.scale = Vector3(1.28, 1.0, 1.28)
			else:
				cuff.position = wrist_p.lerp(elbow_p, 0.10)
				cuff.scale = Vector3.ONE
			cuff.basis = Basis(Quaternion(Vector3.UP, dir))

	# Skin
	for npath: String in [
		"TorsoPivot/ArmLeftPivot/HandLeft",
		"TorsoPivot/ArmLeftPivot/ThumbLeft",
		"TorsoPivot/ArmRightPivot/HandRight",
		"TorsoPivot/ArmRightPivot/ThumbRight",
		"TorsoPivot/HeadPivot/Neck",
		"TorsoPivot/HeadPivot/Cranium",
		"TorsoPivot/HeadPivot/Jaw",
		"TorsoPivot/HeadPivot/EarLeft",
		"TorsoPivot/HeadPivot/EarRight",
	]:
		var m := worker_body.get_node_or_null(npath) as MeshInstance3D
		if m != null:
			m.material_override = mat_skin

	# Hair
	for npath: String in [
		"TorsoPivot/HeadPivot/HairCrown",
		"TorsoPivot/HeadPivot/HairBack",
		"TorsoPivot/HeadPivot/BrowLeft",
		"TorsoPivot/HeadPivot/BrowRight",
	]:
		var m := worker_body.get_node_or_null(npath) as MeshInstance3D
		if m != null:
			m.material_override = mat_hair

	# Tie (hidden for Chill Guy hoodie)
	var show_tie: bool = accessory != "headphones"
	var tie_knot := worker_body.get_node_or_null("TorsoPivot/TieKnot") as MeshInstance3D
	var tie_blade := worker_body.get_node_or_null("TorsoPivot/TiePivot/TieBlade") as MeshInstance3D
	if tie_knot != null:
		tie_knot.visible = show_tie
		tie_knot.material_override = mat_tie
	if tie_blade != null:
		tie_blade.visible = show_tie
		tie_blade.material_override = mat_tie

	# Clear and rebuild character signature accessories
	var torso := worker_body.get_node("TorsoPivot") as Node3D
	var head := worker_body.get_node("TorsoPivot/HeadPivot") as Node3D
	var arm_r := worker_body.get_node("TorsoPivot/ArmRightPivot") as Node3D
	for host: Node3D in [torso, head, arm_r]:
		var old := host.get_node_or_null("AccessoryRoot")
		if old != null:
			host.remove_child(old)
			old.queue_free()

	var head_acc := Node3D.new()
	head_acc.name = "AccessoryRoot"
	head.add_child(head_acc)

	var torso_acc := Node3D.new()
	torso_acc.name = "AccessoryRoot"
	torso.add_child(torso_acc)

	match accessory:
		"glasses":
			var frame_mat := _make_mat(Color(0.08, 0.09, 0.11, 1.0), 0.30, 0.25)
			var lens_mat := _make_mat(Color(0.75, 0.90, 1.0, 0.32), 0.06, 0.1)
			lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for gx: float in [-0.035, 0.035]:
				_add_torus(head_acc, 0.018, 0.022, Vector3(gx, 0.194, -0.099), frame_mat, Vector3(1.12, 0.85, 1.0), Vector3(90.0, 0.0, 0.0))
				_add_cyl(head_acc, 0.019, 0.019, 0.004, Vector3(gx, 0.194, -0.099), lens_mat, Vector3(90.0, 0.0, 0.0))
				var side_s: float = signf(gx)
				_add_capsule_between(head_acc, Vector3(gx + side_s * 0.022, 0.196, -0.097), Vector3(side_s * 0.086, 0.190, 0.002), 0.0026, frame_mat)
			_add_capsule_between(head_acc, Vector3(-0.014, 0.198, -0.101), Vector3(0.014, 0.198, -0.101), 0.0028, frame_mat)
		"sunglasses":
			var shade_mat := _make_mat(Color(0.04, 0.04, 0.06, 1.0), 0.08, 0.78)
			var gold_mat := _make_mat(Color(0.90, 0.75, 0.22, 1.0), 0.20, 0.85)
			var suit_lapel_mat := _make_fabric_mat(shirt_col.lightened(0.09), 0.58, TEX_SHIRT_NORM, 0.25, 4.5)
			for gx: float in [-0.036, 0.036]:
				var side_s: float = signf(gx)
				_add_cyl(head_acc, 0.024, 0.024, 0.007, Vector3(gx, 0.194, -0.101), shade_mat, Vector3(90.0, side_s * -8.0, 0.0))
				_add_torus(head_acc, 0.021, 0.025, Vector3(gx, 0.194, -0.101), gold_mat, Vector3(1.10, 0.88, 1.0), Vector3(90.0, side_s * -8.0, 0.0))
				_add_capsule_between(head_acc, Vector3(gx + side_s * 0.024, 0.200, -0.098), Vector3(side_s * 0.086, 0.192, 0.002), 0.0030, gold_mat)
			_add_capsule_between(head_acc, Vector3(-0.042, 0.214, -0.104), Vector3(0.042, 0.214, -0.104), 0.0032, gold_mat)
			for lx: float in [-1.0, 1.0]:
				_add_mesh(torso_acc, _get_lapel_mesh(lx), Vector3.ZERO, suit_lapel_mat)
			_add_sphere(torso_acc, 0.008, 0.016, Vector3(-0.056, 0.372, -0.125), gold_mat, Vector3(1.0, 1.0, 0.6))
		"lanyard":
			var strap_mat := _make_mat(Color(0.10, 0.56, 0.90, 1.0), 0.55)
			var badge_mat := _make_mat(Color(0.96, 0.97, 0.99, 1.0), 0.40)
			for lx: float in [-1.0, 1.0]:
				_add_capsule_between(torso_acc, Vector3(lx * 0.064, 0.478, -0.052), Vector3(lx * 0.042, 0.370, -0.124), 0.007, strap_mat)
				_add_capsule_between(torso_acc, Vector3(lx * 0.042, 0.370, -0.124), Vector3(0.0, 0.245, -0.120), 0.007, strap_mat)
			_add_mesh(torso_acc, _get_rounded_board_mesh("id_badge_v1", 0.036, 0.048, 0.006, 0.008), Vector3(0.0, 0.195, -0.122), badge_mat, Vector3.ONE, Vector3(90.0, 0.0, 0.0))
			_add_cyl(torso_acc, 0.014, 0.014, 0.014, Vector3(0.0, 0.245, -0.122), MAT_CHROME, Vector3(90.0, 0.0, 0.0))
		"clipboard":
			for lx: float in [-1.0, 1.0]:
				_add_mesh(torso_acc, _get_lapel_mesh(lx), Vector3.ZERO, mat_accent)
			var arm_acc := Node3D.new()
			arm_acc.name = "AccessoryRoot"
			arm_r.add_child(arm_acc)
			var cb_rot := Vector3(14.0, -14.0, 6.0)
			var cb_pos := Vector3(0.068, -0.340, -0.255)
			_add_mesh(arm_acc, _get_rounded_board_mesh("cb_board_v1", 0.095, 0.132, 0.008, 0.016), cb_pos, MAT_WOOD, Vector3.ONE, cb_rot)
			_add_mesh(arm_acc, _get_rounded_board_mesh("cb_paper_v1", 0.078, 0.110, 0.004, 0.008), cb_pos + Vector3(0.0, 0.010, 0.0), MAT_PAPER, Vector3.ONE, cb_rot)
			_add_cyl(arm_acc, 0.013, 0.013, 0.058, cb_pos + Vector3(0.0, 0.022, 0.092), MAT_CHROME, cb_rot + Vector3(0.0, 0.0, 90.0))
		"headphones":
			var hood_mat := _make_fabric_mat(shirt_col.darkened(0.18), 0.78, TEX_SHIRT_NORM, 0.35, 4.5)
			_add_torus(torso_acc, 0.068, 0.112, Vector3(0.0, 0.466, 0.026), hood_mat, Vector3(1.05, 0.85, 1.18), Vector3(24.0, 0.0, 0.0))
			_add_sphere(torso_acc, 0.105, 0.18, Vector3(0.0, 0.432, 0.092), hood_mat, Vector3(1.12, 0.68, 0.92), Vector3(-18.0, 0.0, 0.0))
			for dx: float in [-0.036, 0.036]:
				_add_capsule_between(torso_acc, Vector3(dx, 0.455, -0.090), Vector3(dx * 0.94, 0.375, -0.136), 0.007, MAT_PAPER)
				_add_capsule_between(torso_acc, Vector3(dx * 0.94, 0.375, -0.136), Vector3(dx * 0.90, 0.305, -0.132), 0.007, MAT_PAPER)
				_add_sphere(torso_acc, 0.009, 0.022, Vector3(dx * 0.90, 0.300, -0.132), MAT_CHROME)
			var hp_band := _make_mat(Color(0.14, 0.15, 0.18, 1.0), 0.32, 0.25)
			_add_torus(torso_acc, 0.088, 0.106, Vector3(0.0, 0.480, 0.010), hp_band, Vector3(1.04, 0.82, 1.06), Vector3(18.0, 0.0, 0.0))
			for hx: float in [-0.096, 0.096]:
				_add_cyl(torso_acc, 0.044, 0.044, 0.034, Vector3(hx, 0.458, -0.055), mat_accent, Vector3(0.0, 0.0, 90.0))
				_add_torus(torso_acc, 0.026, 0.044, Vector3(hx - signf(hx) * 0.012, 0.458, -0.055), hp_band, Vector3.ONE, Vector3(0.0, 0.0, 90.0))


# ------------------------------------------------------------------------------
# Curved Humanoid Rig Construction & Upgrade
# ------------------------------------------------------------------------------

static func _clear_non_pivot_children(node: Node3D, keep_names: Array[String]) -> void:
	for child: Node in node.get_children():
		if child.name in keep_names:
			continue
		node.remove_child(child)
		child.queue_free()


static func _ensure_curved_worker_body(wb: Node3D) -> void:
	if wb.has_meta("curved_humanoid_v6"):
		return

	_clear_non_pivot_children(wb, ["HipLeftPivot", "HipRightPivot", "TorsoPivot"])

	for sname: String in ["Left", "Right"]:
		var hip := wb.get_node_or_null("Hip%sPivot" % sname) as Node3D
		if hip != null:
			_clear_non_pivot_children(hip, ["Knee%sPivot" % sname])
			var knee := hip.get_node_or_null("Knee%sPivot" % sname) as Node3D
			if knee != null:
				_clear_non_pivot_children(knee, [])

	var torso := wb.get_node_or_null("TorsoPivot") as Node3D
	if torso != null:
		_clear_non_pivot_children(torso, ["ArmLeftPivot", "ArmRightPivot", "HeadPivot", "TiePivot"])
		for sname: String in ["Left", "Right"]:
			var ap := torso.get_node_or_null("Arm%sPivot" % sname) as Node3D
			if ap != null:
				_clear_non_pivot_children(ap, [])
		var hp := torso.get_node_or_null("HeadPivot") as Node3D
		if hp != null:
			_clear_non_pivot_children(hp, [])
		var tp := torso.get_node_or_null("TiePivot") as Node3D
		if tp != null:
			_clear_non_pivot_children(tp, [])

	_populate_worker_body_rig(wb)


static func _create_worker_body_rig() -> Node3D:
	var wb := Node3D.new()
	wb.name = "WorkerBody"

	for sname: String in ["Left", "Right"]:
		var hip := Node3D.new()
		hip.name = "Hip%sPivot" % sname
		wb.add_child(hip)
		var knee := Node3D.new()
		knee.name = "Knee%sPivot" % sname
		hip.add_child(knee)

	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	wb.add_child(torso)

	var tie_p := Node3D.new()
	tie_p.name = "TiePivot"
	torso.add_child(tie_p)

	for sname: String in ["Left", "Right"]:
		var ap := Node3D.new()
		ap.name = "Arm%sPivot" % sname
		torso.add_child(ap)

	var hp := Node3D.new()
	hp.name = "HeadPivot"
	torso.add_child(hp)

	_populate_worker_body_rig(wb)
	return wb


static func _populate_worker_body_rig(wb: Node3D) -> void:
	var dummy_mat := _make_mat(Color.WHITE, 0.75)
	var belt_mat := _make_mat(Color(0.14, 0.09, 0.06, 1.0), 0.36)
	var eye_mat := _make_mat(Color(0.10, 0.11, 0.14, 1.0), 0.15)

	# Contoured Pelvis & Belt
	_add_mesh(wb, _get_pelvis_mesh(), Vector3.ZERO, dummy_mat).name = "Pelvis"
	_add_mesh(wb, _get_belt_mesh(), Vector3(0.0, 0.104, 0.0), belt_mat).name = "Belt"
	_add_capsule(wb, 0.017, 0.048, Vector3(0.0, 0.104, -0.106), MAT_CHROME, Vector3(1.0, 1.0, 0.48), Vector3(0.0, 0.0, 90.0)).name = "BeltBuckle"

	# Legs, Rounded Hip Caps, Knees, Calves & Sleek Dress Shoes
	for side_name: Array in [["Left", -1.0], ["Right", 1.0]]:
		var sname: String = side_name[0]
		var sx: float = side_name[1]
		var hip := wb.get_node("Hip%sPivot" % sname) as Node3D
		hip.position = Vector3(sx * 0.105, 0.036, -0.015)

		_add_sphere(hip, 0.076, 0.152, Vector3.ZERO, dummy_mat, Vector3(1.0, 0.90, 1.0)).name = "HipCap%s" % sname
		var thigh := _add_cyl(hip, 0.076, 0.058, 0.405, Vector3(0.0, 0.0, -0.202), dummy_mat, Vector3(90.0, 0.0, 0.0))
		thigh.name = "Thigh%s" % sname
		thigh.scale = Vector3(1.0, 1.0, 0.90)

		var knee := hip.get_node("Knee%sPivot" % sname) as Node3D
		knee.position = Vector3(0.0, 0.0, -0.40)

		_add_sphere(knee, 0.059, 0.118, Vector3.ZERO, dummy_mat).name = "KneeCap"
		_add_mesh(knee, _get_shin_mesh(), Vector3.ZERO, dummy_mat).name = "Shin%s" % sname

		var sg := Node3D.new()
		sg.name = "ShoeGroup"
		sg.position = Vector3(0.0, -0.382, -0.018)
		knee.add_child(sg)
		_add_mesh(sg, _get_shoe_sole_mesh(), Vector3.ZERO, dummy_mat).name = "ShoeSole"
		_add_cyl(sg, 0.042, 0.040, 0.020, Vector3(0.0, -0.022, 0.048), dummy_mat, Vector3.ZERO, 24).name = "ShoeHeel"
		_add_mesh(sg, _get_shoe_upper_mesh(), Vector3.ZERO, dummy_mat).name = "ShoeUpper"

	# Contoured Torso, Blended Shoulders, Collar & Sculpted Tie
	var torso := wb.get_node("TorsoPivot") as Node3D
	torso.position = Vector3(0.0, 0.104, 0.002)

	_add_mesh(torso, _get_torso_mesh(), Vector3.ZERO, dummy_mat).name = "UpperChest"
	_add_sphere(torso, 0.052, 0.104, Vector3(-0.178, 0.394, 0.0), dummy_mat, Vector3(0.95, 0.95, 0.92)).name = "ShoulderCapLeft"
	_add_sphere(torso, 0.052, 0.104, Vector3(0.178, 0.394, 0.0), dummy_mat, Vector3(0.95, 0.95, 0.92)).name = "ShoulderCapRight"

	_add_cyl(torso, 0.066, 0.075, 0.048, Vector3(0.0, 0.492, 0.002), dummy_mat).name = "CollarBand"
	_add_mesh(torso, _get_collar_flap_mesh(-1.0), Vector3(0.0, 0.484, 0.0), dummy_mat).name = "CollarLeft"
	_add_mesh(torso, _get_collar_flap_mesh(1.0), Vector3(0.0, 0.484, 0.0), dummy_mat).name = "CollarRight"

	_add_sphere(torso, 0.018, 0.036, Vector3(0.0, 0.468, -0.088), dummy_mat, Vector3(0.85, 0.92, 0.58)).name = "TieKnot"
	var tie_p := torso.get_node("TiePivot") as Node3D
	tie_p.position = Vector3(0.0, 0.455, -0.098)
	_add_mesh(tie_p, _get_tie_blade_mesh(), Vector3.ZERO, dummy_mat).name = "TieBlade"

	# Tapered Arms, Rounded Elbows, Curved Hands Gripping Armrests
	for side_name: Array in [["Left", -1.0], ["Right", 1.0]]:
		var sname: String = side_name[0]
		var sx: float = side_name[1]
		var ap := torso.get_node("Arm%sPivot" % sname) as Node3D
		ap.position = Vector3(sx * 0.178, 0.394, 0.0)

		var elbow_p := Vector3(sx * 0.062, -0.215, 0.025)
		var wrist_p := Vector3(sx * 0.080, -0.312, -0.170)

		var uarm := _add_cyl_between(ap, Vector3.ZERO, elbow_p, 0.054, 0.043, dummy_mat)
		uarm.name = "UpperArm%s" % sname

		_add_sphere(ap, 0.043, 0.086, elbow_p, dummy_mat).name = "Elbow%s" % sname

		var farm := _add_cyl_between(ap, elbow_p, wrist_p, 0.043, 0.032, dummy_mat)
		farm.name = "Forearm%s" % sname

		var cuff := _add_cyl_between(ap, wrist_p.lerp(elbow_p, 0.18), wrist_p, 0.036, 0.035, dummy_mat)
		cuff.name = "Cuff%s" % sname

		var hand := _add_mesh(ap, _get_hand_mesh(sx), wrist_p + Vector3(0.0, -0.008, -0.036), dummy_mat)
		hand.name = "Hand%s" % sname

		var thumb := _add_capsule_between(
			ap,
			wrist_p + Vector3(-sx * 0.018, -0.004, -0.016),
			wrist_p + Vector3(-sx * 0.032, -0.022, -0.046),
			0.010,
			dummy_mat
		)
		thumb.name = "Thumb%s" % sname

	# Smooth Oval Head, Jaw, Neck, Ears & Sculpted Hair
	var hp := torso.get_node("HeadPivot") as Node3D
	hp.position = Vector3(0.0, 0.488, 0.002)

	_add_cyl(hp, 0.053, 0.064, 0.105, Vector3(0.0, 0.042, 0.002), dummy_mat, Vector3(-4.0, 0.0, 0.0)).name = "Neck"
	_add_mesh(hp, _get_head_mesh(), Vector3.ZERO, dummy_mat).name = "Cranium"
	_add_sphere(hp, 0.022, 0.048, Vector3(-0.087, 0.180, 0.010), dummy_mat, Vector3(0.36, 0.88, 0.65), Vector3(-10.0, 0.0, 6.0)).name = "EarLeft"
	_add_sphere(hp, 0.022, 0.048, Vector3(0.087, 0.180, 0.010), dummy_mat, Vector3(0.36, 0.88, 0.65), Vector3(-10.0, 0.0, -6.0)).name = "EarRight"

	_add_sphere(hp, 0.009, 0.018, Vector3(-0.033, 0.194, -0.091), eye_mat, Vector3(1.0, 0.9, 0.6)).name = "EyeLeft"
	_add_sphere(hp, 0.009, 0.018, Vector3(0.033, 0.194, -0.091), eye_mat, Vector3(1.0, 0.9, 0.6)).name = "EyeRight"
	_add_capsule_between(hp, Vector3(-0.046, 0.211, -0.093), Vector3(-0.019, 0.214, -0.096), 0.0042, dummy_mat).name = "BrowLeft"
	_add_capsule_between(hp, Vector3(0.046, 0.211, -0.093), Vector3(0.019, 0.214, -0.096), 0.0042, dummy_mat).name = "BrowRight"

	_add_mesh(hp, _get_hair_crown_mesh(), Vector3.ZERO, dummy_mat).name = "HairCrown"
	_add_sphere(hp, 0.078, 0.150, Vector3(0.0, 0.224, 0.048), dummy_mat, Vector3(0.95, 1.0, 0.85)).name = "HairBack"

	wb.set_meta("curved_humanoid_v6", true)


static func create_fire_extinguisher_prop() -> Dictionary:
	var root := Node3D.new()
	root.name = "PowerUpFireExtinguisher"

	var red_mat := _make_mat(Color(0.84, 0.10, 0.10, 1.0), 0.24, 0.35)
	var nozzle_mat := _make_mat(Color(0.10, 0.11, 0.13, 1.0), 0.45, 0.15)
	var label_mat := _make_mat(Color(0.96, 0.94, 0.86, 1.0), 0.55)

	# Cylindrical tank mounted beside right side, pointed backward (+Z)
	_add_cyl(root, 0.088, 0.088, 0.46, Vector3(0.0, 0.0, 0.04), red_mat, Vector3(90.0, 0.0, 0.0), 24).name = "TankBody"
	_add_sphere(root, 0.088, 0.12, Vector3(0.0, 0.0, -0.19), red_mat, Vector3(1.0, 1.0, 0.65)).name = "TankCapFront"
	_add_sphere(root, 0.088, 0.12, Vector3(0.0, 0.0, 0.27), red_mat, Vector3(1.0, 1.0, 0.65)).name = "TankCapBack"
	_add_cyl(root, 0.090, 0.090, 0.14, Vector3(0.0, 0.0, 0.03), label_mat, Vector3(90.0, 0.0, 0.0), 24).name = "TankLabelBand"
	_add_cyl(root, 0.032, 0.032, 0.08, Vector3(0.0, 0.0, 0.33), MAT_CHROME, Vector3(90.0, 0.0, 0.0), 16).name = "ValveHead"
	_add_cyl(root, 0.024, 0.064, 0.18, Vector3(0.0, 0.0, 0.45), nozzle_mat, Vector3(90.0, 0.0, 0.0), 20).name = "NozzleHorn"

	# High-pressure white CO2 smoke/foam blast shooting backward (+Z)
	var gp := GPUParticles3D.new()
	gp.name = "CO2BlastParticles"
	gp.position = Vector3(0.0, 0.0, 0.54)
	gp.amount = 54
	gp.lifetime = 0.42
	gp.explosiveness = 0.0
	gp.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.06
	pm.direction = Vector3(0.0, 0.08, 1.0)
	pm.spread = 18.0
	pm.initial_velocity_min = 9.5
	pm.initial_velocity_max = 15.5
	pm.gravity = Vector3(0.0, 1.4, 0.0)
	pm.scale_min = 0.75
	pm.scale_max = 1.95
	gp.process_material = pm

	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smoke_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.78)

	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = smoke_mat
	gp.draw_pass_1 = sm
	root.add_child(gp)

	return {"root": root, "particles": gp}


static func create_resignation_prop() -> Dictionary:
	var root := Node3D.new()
	root.name = "PowerUpResignation"

	# Orbiting glowing golden "I QUIT" letter
	var orbit := Node3D.new()
	orbit.name = "LetterOrbit"
	orbit.position = Vector3(0.0, 0.95, 0.0)
	root.add_child(orbit)

	var paper_mat := _make_mat(Color(1.0, 0.96, 0.78, 1.0), 0.32, 0.12, 0.75)
	var letter := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.36, 0.46, 0.018)
	letter.mesh = lbm
	letter.material_override = paper_mat
	letter.position = Vector3(0.68, 0.12, 0.0)
	letter.rotation_degrees = Vector3(6.0, -24.0, -8.0)
	orbit.add_child(letter)

	var lbl_front := Label3D.new()
	lbl_front.text = "I QUIT"
	lbl_front.font_size = 48
	lbl_front.pixel_size = 0.0045
	lbl_front.modulate = Color(0.92, 0.16, 0.12, 1.0)
	lbl_front.outline_size = 6
	lbl_front.position = Vector3(0.0, 0.06, 0.014)
	letter.add_child(lbl_front)

	var lbl_back := Label3D.new()
	lbl_back.text = "I QUIT"
	lbl_back.font_size = 48
	lbl_back.pixel_size = 0.0045
	lbl_back.modulate = Color(0.92, 0.16, 0.12, 1.0)
	lbl_back.outline_size = 6
	lbl_back.position = Vector3(0.0, 0.06, -0.014)
	lbl_back.rotation_degrees.y = 180.0
	letter.add_child(lbl_back)

	# Glowing golden/white bubble immunity shield aura
	var shield_mat := StandardMaterial3D.new()
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shield_mat.albedo_color = Color(1.0, 0.88, 0.45, 0.22)

	var shield := MeshInstance3D.new()
	shield.name = "ImmunityShield"
	var sm := SphereMesh.new()
	sm.radius = 0.94
	sm.height = 1.88
	sm.radial_segments = 28
	sm.rings = 14
	shield.mesh = sm
	shield.material_override = shield_mat
	shield.position = Vector3(0.0, 0.82, 0.0)
	root.add_child(shield)

	# Fluttering white resignation papers
	var gp := GPUParticles3D.new()
	gp.name = "PaperAuraParticles"
	gp.position = Vector3(0.0, 0.85, 0.0)
	gp.amount = 24
	gp.lifetime = 0.85
	gp.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.68
	pm.direction = Vector3(0.0, 0.6, 0.8)
	pm.spread = 70.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 3.8
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.gravity = Vector3(0.0, -1.8, 0.0)
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.21)
	qm.material = MAT_PAPER
	gp.draw_pass_1 = qm
	root.add_child(gp)

	return {"root": root, "orbit": orbit, "shield": shield, "particles": gp}


static func create_spring_jump_prop() -> Node3D:
	var root := Node3D.new()
	root.name = "PowerUpHydraulicSpring"

	var coil_mat := _make_mat(Color(0.22, 0.88, 1.0, 1.0), 0.16, 0.45, 1.8)
	var plate_mat := _make_mat(Color(0.95, 0.98, 1.0, 1.0), 0.25, 0.75)

	# Coiled hydraulic spring rings & glowing lift cylinder under the seat
	for i: int in range(5):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.085
		tm.outer_radius = 0.125
		ring.mesh = tm
		ring.material_override = coil_mat
		ring.position = Vector3(0.0, 0.11 + float(i) * 0.068, 0.0)
		ring.rotation_degrees.z = -6.0 if i % 2 == 0 else 6.0
		root.add_child(ring)

	_add_cyl(root, 0.14, 0.14, 0.032, Vector3(0.0, 0.085, 0.0), plate_mat, Vector3.ZERO, 24).name = "SpringBasePlate"
	_add_cyl(root, 0.14, 0.14, 0.032, Vector3(0.0, 0.405, 0.0), plate_mat, Vector3.ZERO, 24).name = "SpringTopPlate"
	return root


static func spawn_jump_shockwave_ring(parent_node: Node3D, world_pos: Vector3) -> void:
	var ring_mat := _make_mat(Color(0.25, 0.92, 1.0, 0.92), 0.15, 0.0, 3.0)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.38
	tm.outer_radius = 0.50
	ring.mesh = tm
	ring.material_override = ring_mat
	parent_node.add_child(ring)
	ring.global_position = world_pos + Vector3(0.0, 0.14, 0.0)

	var tw: Tween = ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.4, 1.0, 3.4), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.38)
	tw.chain().tween_callback(ring.queue_free)
