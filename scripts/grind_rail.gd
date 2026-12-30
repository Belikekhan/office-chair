class_name GrindRail
extends Node3D

@export var rail_side_sign: float = 1.0
@export var glow_color: Color = Color(1.0, 0.62, 0.12, 1.0)

var rail_path: Path3D = null
var _trigger_area: Area3D = null
var _visual_root: Node3D = null
var _total_length: float = 1.0


func setup_from_points(
	local_points: PackedVector3Array,
	p_side_sign: float = 1.0,
	p_glow_color: Color = Color(1.0, 0.62, 0.12, 1.0)
) -> void:
	rail_side_sign = p_side_sign
	glow_color = p_glow_color

	for child: Node in get_children():
		child.queue_free()

	rail_path = Path3D.new()
	rail_path.name = "RailPath"
	var curve := Curve3D.new()
	curve.bake_interval = 0.4

	var count: int = local_points.size()
	for i: int in range(count):
		var pt: Vector3 = local_points[i]
		var prev_pt: Vector3 = local_points[maxi(i - 1, 0)]
		var next_pt: Vector3 = local_points[mini(i + 1, count - 1)]
		var tangent: Vector3 = (next_pt - prev_pt)
		if tangent.length_squared() > 0.0001:
			var handle_len: float = minf(tangent.length() * 0.22, 2.2)
			var dir: Vector3 = tangent.normalized()
			var pt_in: Vector3 = Vector3.ZERO if i == 0 else -dir * handle_len
			var pt_out: Vector3 = Vector3.ZERO if i == count - 1 else dir * handle_len
			curve.add_point(pt, pt_in, pt_out)
		else:
			curve.add_point(pt)

	rail_path.curve = curve
	add_child(rail_path)
	_total_length = maxf(curve.get_baked_length(), 1.0)

	_visual_root = Node3D.new()
	_visual_root.name = "RailVisuals"
	add_child(_visual_root)

	_trigger_area = Area3D.new()
	_trigger_area.name = "GrindTrigger"
	_trigger_area.collision_layer = 2
	_trigger_area.collision_mask = 1
	_trigger_area.body_entered.connect(_on_body_entered)
	add_child(_trigger_area)

	_build_visuals_and_triggers(curve)


func _build_visuals_and_triggers(curve: Curve3D) -> void:
	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.84, 0.88, 0.94, 1.0)
	chrome_mat.metallic = 0.9
	chrome_mat.roughness = 0.16

	var neon_mat := StandardMaterial3D.new()
	neon_mat.albedo_color = glow_color
	neon_mat.emission_enabled = true
	neon_mat.emission = glow_color
	neon_mat.emission_energy_multiplier = 2.8
	neon_mat.roughness = 0.25

	var step: float = 0.9
	var steps: int = maxi(int(ceil(_total_length / step)), 2)
	for i: int in range(steps):
		var d0: float = (float(i) / float(steps)) * _total_length
		var d1: float = (float(i + 1) / float(steps)) * _total_length
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var seg: Vector3 = p1 - p0
		var seg_len: float = seg.length()
		if seg_len < 0.05:
			continue
		var mid: Vector3 = (p0 + p1) * 0.5
		var dir: Vector3 = seg / seg_len
		var seg_basis := Basis.looking_at(dir, Vector3.UP)

		# Sleek top cylindrical grind pipe
		var pipe := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.095
		cyl.bottom_radius = 0.095
		cyl.height = seg_len + 0.06
		cyl.radial_segments = 10
		pipe.mesh = cyl
		pipe.material_override = chrome_mat
		pipe.position = mid
		pipe.basis = seg_basis * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		_visual_root.add_child(pipe)

		# Neon glowing under-strip
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.08, 0.06, seg_len + 0.05)
		strip.mesh = sm
		strip.material_override = neon_mat
		strip.position = mid - Vector3(0.0, 0.11, 0.0)
		strip.basis = seg_basis
		_visual_root.add_child(strip)

		# Support stanchion every ~3.6m
		if i % 4 == 0 or i == steps - 1:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.045
			pm.bottom_radius = 0.065
			pm.height = 0.9
			post.mesh = pm
			post.material_override = chrome_mat
			post.position = p0 - Vector3(0.0, 0.48, 0.0)
			_visual_root.add_child(post)

		# Generous Area3D pickup collider along every second step
		if i % 2 == 0:
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.55, 1.55, seg_len * 2.25)
			col.shape = box
			col.position = mid + Vector3(0.0, 0.35, 0.0)
			col.basis = seg_basis
			_trigger_area.add_child(col)


func get_entry_info(world_pos: Vector3) -> Dictionary:
	if rail_path == null or rail_path.curve == null:
		return {"progress": 0.0, "length": 0.0, "point": world_pos, "tangent": Vector3.FORWARD}
	var curve: Curve3D = rail_path.curve
	var local_pt: Vector3 = rail_path.to_local(world_pos)
	var offset: float = curve.get_closest_offset(local_pt)
	var sample: Dictionary = sample_at_distance(offset)
	sample["progress"] = offset
	sample["length"] = _total_length
	return sample


func sample_at_distance(dist: float) -> Dictionary:
	if rail_path == null or rail_path.curve == null:
		return {"point": global_position, "tangent": Vector3.FORWARD}
	var curve: Curve3D = rail_path.curve
	var d: float = clampf(dist, 0.0, _total_length)
	var d0: float = maxf(d - 0.35, 0.0)
	var d1: float = minf(d + 0.35, _total_length)
	var p_center: Vector3 = rail_path.to_global(curve.sample_baked(d))
	var p_prev: Vector3 = rail_path.to_global(curve.sample_baked(d0))
	var p_next: Vector3 = rail_path.to_global(curve.sample_baked(d1))
	var tang: Vector3 = (p_next - p_prev)
	if tang.length_squared() < 0.0001:
		tang = -global_transform.basis.z
	else:
		tang = tang.normalized()
	return {"point": p_center, "tangent": tang}


func _on_body_entered(body: Node3D) -> void:
	if body != null and body.has_method("start_grind"):
		body.call("start_grind", self)
