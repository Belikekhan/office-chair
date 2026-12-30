class_name RestroomSegment
extends Node3D

signal restroom_breached
signal restroom_exited

enum ModuleKind {
	ENTRANCE,
	STRAIGHT_MEDIUM,
	WIDE_PLAZA,
	CURVE_LEFT_45,
	CURVE_RIGHT_45,
	CURVE_LEFT_60,
	CURVE_RIGHT_60,
	EXIT,
}

const NPC_SCENE: PackedScene = preload("res://scenes/OfficeNPC.tscn")
const NPC_SCRIPT = preload("res://scripts/office_npc.gd")
const PIPE_WATER_SCENE: PackedScene = preload("res://scenes/obstacles/BrokenPipeWater.tscn")
const PIPE_WATER_SCRIPT = preload("res://scripts/broken_pipe_water.gd")
const EXTINGUISHER_SCENE: PackedScene = preload("res://scenes/obstacles/FireExtinguisherLeak.tscn")
const EXTINGUISHER_SCRIPT = preload("res://scripts/fire_extinguisher_leak.gd")
const WET_SIGN_FALL_SCENE: PackedScene = preload("res://scenes/obstacles/WetFloorFallingSign.tscn")
const WET_SIGN_SCENE: PackedScene = preload("res://assets/models/wet-floor-sign-d39967.glb")
const COOLER_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Water_Cooler_5Gal.glb")
const BIN_SCENE: PackedScene = preload("res://assets/models/toxsam/bin_01.glb")
const BOX_SCENE: PackedScene = preload("res://assets/models/cardboard-delivery-box-59cc68.glb")
const OBSTACLE_HAZARD_SCRIPT = preload("res://scripts/obstacle_hazard.gd")
const COFFEE_CUP_SCENE: PackedScene = preload("res://scenes/CoffeeCup.tscn")

const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")
const MAT_WINDOW_GLASS: Material = preload("res://materials/window_shatter_glass.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")
const MAT_CHEVRON: Material = preload("res://materials/chevron_glow.tres")
const MAT_CEILING: Material = preload("res://materials/pbr_ceiling.tres")
const MAT_LIGHT_OFFICE: Material = preload("res://materials/fluorescent_light.tres")

const TRACK_HALF_WIDTH: float = 5.0

static var _cached_tile_mat: StandardMaterial3D = null
static var _cached_wall_tile_mat: StandardMaterial3D = null
static var _cached_ceiling_mat: StandardMaterial3D = null
static var _cached_stall_mat: StandardMaterial3D = null
static var _cached_counter_mat: StandardMaterial3D = null
static var _cached_mirror_mat: StandardMaterial3D = null
static var _cached_door_mat: StandardMaterial3D = null
static var _cached_sign_mat: StandardMaterial3D = null
static var _cached_light_mat: StandardMaterial3D = null

var module_kind: ModuleKind = ModuleKind.STRAIGHT_MEDIUM
var sample_points: Array[Vector3] = []
var base_floor_y: float = 0.0
var end_pos_local: Vector3 = Vector3(0.0, 0.0, -58.0)
var end_yaw_local: float = 0.0

var _player_ref: Node3D = null
var _add_checkpoint: bool = false
var _variant_idx: int = 0
var _built: bool = false
var _entrance_breached: bool = false
var _exit_breached: bool = false
var _checkpoint_hit: bool = false

var _in_door_left: RigidBody3D = null
var _in_door_right: RigidBody3D = null
var _in_particles: GPUParticles3D = null
var _out_door_left: RigidBody3D = null
var _out_door_right: RigidBody3D = null
var _out_particles: GPUParticles3D = null
var _npcs: Array[Node3D] = []


static func get_module_params(kind: ModuleKind) -> Dictionary:
	match kind:
		ModuleKind.ENTRANCE:
			return {"length": 54.0, "delta_yaw": 0.0, "substeps": 9}
		ModuleKind.EXIT:
			return {"length": 54.0, "delta_yaw": 0.0, "substeps": 9}
		ModuleKind.WIDE_PLAZA:
			return {"length": 68.0, "delta_yaw": 0.0, "substeps": 12}
		ModuleKind.CURVE_LEFT_45:
			return {"length": 58.0, "delta_yaw": deg_to_rad(45.0), "substeps": 10}
		ModuleKind.CURVE_RIGHT_45:
			return {"length": 58.0, "delta_yaw": deg_to_rad(-45.0), "substeps": 10}
		ModuleKind.CURVE_LEFT_60:
			return {"length": 64.0, "delta_yaw": deg_to_rad(60.0), "substeps": 12}
		ModuleKind.CURVE_RIGHT_60:
			return {"length": 64.0, "delta_yaw": deg_to_rad(-60.0), "substeps": 12}
		_:
			return {"length": 58.0, "delta_yaw": 0.0, "substeps": 10}


static func _sample_arc(p_start: Vector3, p_yaw: float, length: float, delta_yaw: float, t: float) -> Dictionary:
	if absf(delta_yaw) < 0.0005:
		var fwd := Vector3(-sin(p_yaw), 0.0, -cos(p_yaw))
		return {"pos": p_start + fwd * (length * t), "yaw": p_yaw}

	var radius: float = length / absf(delta_yaw)
	var cur_yaw: float = p_yaw + delta_yaw * t
	var start_right := Vector3(cos(p_yaw), 0.0, -sin(p_yaw))
	var cur_right := Vector3(cos(cur_yaw), 0.0, -sin(cur_yaw))

	var pos_xz: Vector3
	if delta_yaw > 0.0:
		var center: Vector3 = p_start - start_right * radius
		pos_xz = center + cur_right * radius
	else:
		var center: Vector3 = p_start + start_right * radius
		pos_xz = center - cur_right * radius
	pos_xz.y = p_start.y
	return {"pos": pos_xz, "yaw": cur_yaw}


static func compute_end(p_start: Vector3, p_yaw: float, kind: ModuleKind) -> Dictionary:
	var prm: Dictionary = get_module_params(kind)
	var length: float = float(prm["length"])
	var delta_yaw: float = float(prm["delta_yaw"])
	var mid_s: Dictionary = _sample_arc(p_start, p_yaw, length, delta_yaw, 0.5)
	var end_s: Dictionary = _sample_arc(p_start, p_yaw, length, delta_yaw, 1.0)
	return {
		"mid_pos": mid_s["pos"],
		"end_pos": end_s["pos"],
		"end_yaw": end_s["yaw"],
		"length": length,
		"delta_yaw": delta_yaw,
		"substeps": int(prm["substeps"]),
	}


static func _half_width_at(kind: ModuleKind, t: float) -> float:
	if kind == ModuleKind.WIDE_PLAZA:
		return TRACK_HALF_WIDTH + 3.6 * sin(t * PI) # Swells smoothly up to 8.6m half-width (17.2m wide!)
	if kind == ModuleKind.ENTRANCE and t < 0.02:
		return 6.0
	if kind == ModuleKind.EXIT and t > 0.98:
		return 6.0
	return TRACK_HALF_WIDTH


func _ready() -> void:
	if not _built:
		_build_module()


func setup(
	player_ref: Node3D,
	p_base_y: float = 0.0,
	p_kind: ModuleKind = ModuleKind.ENTRANCE,
	p_add_checkpoint: bool = false,
	p_variant_idx: int = 0
) -> void:
	_player_ref = player_ref
	base_floor_y = p_base_y
	module_kind = p_kind
	_add_checkpoint = p_add_checkpoint
	_variant_idx = p_variant_idx
	_build_module()

	for npc: Node3D in _npcs:
		if is_instance_valid(npc) and npc.has_method("configure"):
			var mode_val: int = int(npc.get_meta("washroom_mode", NPC_SCRIPT.BehaviorMode.WASHROOM_SINK))
			npc.call("configure", mode_val, _player_ref)


func _ensure_shared_materials() -> void:
	if _cached_tile_mat != null:
		return

	var floor_img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	floor_img.fill(Color(0.86, 0.89, 0.92, 1.0))
	for y: int in range(128):
		for x: int in range(128):
			if (x % 64 < 3) or (y % 64 < 3):
				floor_img.set_pixel(x, y, Color(0.55, 0.59, 0.64, 1.0))
			else:
				var checker_tint: float = 0.91 if (((x >> 6) + (y >> 6)) % 2 == 0) else 0.86
				floor_img.set_pixel(x, y, Color(checker_tint, checker_tint + 0.02, checker_tint + 0.04, 1.0))
	_cached_tile_mat = StandardMaterial3D.new()
	_cached_tile_mat.albedo_texture = ImageTexture.create_from_image(floor_img)
	_cached_tile_mat.roughness = 0.15
	_cached_tile_mat.metallic = 0.08
	_cached_tile_mat.uv1_triplanar = true
	_cached_tile_mat.uv1_scale = Vector3(0.75, 0.75, 0.75)

	var wall_img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	wall_img.fill(Color(0.82, 0.86, 0.89, 1.0))
	for y: int in range(128):
		for x: int in range(128):
			if (x % 32 < 2) or (y % 32 < 2):
				wall_img.set_pixel(x, y, Color(0.62, 0.66, 0.70, 1.0))
			elif y > 100 and y < 110:
				wall_img.set_pixel(x, y, Color(0.32, 0.60, 0.68, 1.0))
	_cached_wall_tile_mat = StandardMaterial3D.new()
	_cached_wall_tile_mat.albedo_texture = ImageTexture.create_from_image(wall_img)
	_cached_wall_tile_mat.roughness = 0.24
	_cached_wall_tile_mat.uv1_triplanar = true
	_cached_wall_tile_mat.uv1_scale = Vector3(0.65, 0.65, 0.65)

	_cached_ceiling_mat = StandardMaterial3D.new()
	_cached_ceiling_mat.albedo_color = Color(0.84, 0.87, 0.90, 1.0)
	_cached_ceiling_mat.roughness = 0.72

	_cached_stall_mat = StandardMaterial3D.new()
	_cached_stall_mat.albedo_color = Color(0.32, 0.39, 0.45, 1.0)
	_cached_stall_mat.roughness = 0.48
	_cached_stall_mat.metallic = 0.08

	_cached_counter_mat = StandardMaterial3D.new()
	_cached_counter_mat.albedo_color = Color(0.88, 0.90, 0.92, 1.0)
	_cached_counter_mat.roughness = 0.18
	_cached_counter_mat.metallic = 0.05

	_cached_mirror_mat = StandardMaterial3D.new()
	_cached_mirror_mat.albedo_color = Color(0.82, 0.90, 0.95, 1.0)
	_cached_mirror_mat.metallic = 0.94
	_cached_mirror_mat.roughness = 0.06

	_cached_door_mat = StandardMaterial3D.new()
	_cached_door_mat.albedo_color = Color(0.26, 0.44, 0.56, 1.0)
	_cached_door_mat.roughness = 0.32

	_cached_sign_mat = StandardMaterial3D.new()
	_cached_sign_mat.albedo_color = Color(0.10, 0.52, 0.78, 1.0)
	_cached_sign_mat.emission_enabled = true
	_cached_sign_mat.emission = Color(0.25, 0.78, 1.0, 1.0)
	_cached_sign_mat.emission_energy_multiplier = 1.65

	_cached_light_mat = StandardMaterial3D.new()
	_cached_light_mat.albedo_color = Color(0.89, 0.97, 1.0, 1.0)
	_cached_light_mat.emission_enabled = true
	_cached_light_mat.emission = Color(0.886, 0.965, 1.0, 1.0)
	_cached_light_mat.emission_energy_multiplier = 2.0


func _build_module() -> void:
	_built = true
	_ensure_shared_materials()

	for child: Node in get_children():
		if child.name == "ExitPoint":
			continue
		remove_child(child)
		child.queue_free()
	_npcs.clear()
	_in_door_left = null
	_in_door_right = null
	_in_particles = null
	_out_door_left = null
	_out_door_right = null
	_out_particles = null

	var prm: Dictionary = get_module_params(module_kind)
	var length: float = float(prm["length"])
	var delta_yaw: float = float(prm["delta_yaw"])
	var substeps: int = int(prm["substeps"])

	var end_info: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, 1.0)
	end_pos_local = end_info["pos"]
	end_yaw_local = float(end_info["yaw"])

	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	if exit_marker == null:
		exit_marker = Marker3D.new()
		exit_marker.name = "ExitPoint"
		add_child(exit_marker)
	exit_marker.position = end_pos_local
	exit_marker.rotation = Vector3(0.0, end_yaw_local, 0.0)

	sample_points.clear()
	for i: int in range(substeps + 1):
		var t: float = float(i) / float(substeps)
		var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
		sample_points.append(to_global(s["pos"]))

	_build_corridor_substeps(length, delta_yaw, substeps)

	if module_kind == ModuleKind.ENTRANCE:
		_build_entrance_doorway()
	elif module_kind == ModuleKind.EXIT:
		_build_exit_doorway(-(length - 4.2))
	elif module_kind == ModuleKind.CURVE_LEFT_60 or module_kind == ModuleKind.CURVE_RIGHT_60:
		_build_turn_chevrons(length, delta_yaw)

	if _add_checkpoint and module_kind != ModuleKind.ENTRANCE and module_kind != ModuleKind.EXIT:
		var mid_s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, 0.5)
		_build_hydration_checkpoint(mid_s["pos"], float(mid_s["yaw"]))

	_populate_obstacles(length, delta_yaw)


func _build_corridor_substeps(length: float, delta_yaw: float, substeps: int) -> void:
	for i: int in range(substeps):
		var t0: float = float(i) / float(substeps)
		var t1: float = float(i + 1) / float(substeps)
		var s0: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t0)
		var s1: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t1)

		var p0: Vector3 = s0["pos"]
		var y0: float = float(s0["yaw"])
		var p1: Vector3 = s1["pos"]
		var y1: float = float(s1["yaw"])
		var seg: Vector3 = p1 - p0
		var seg_len: float = seg.length()
		var mid: Vector3 = (p0 + p1) * 0.5
		var seg_yaw: float = atan2(-seg.x, -seg.z)

		var hw0: float = _half_width_at(module_kind, t0)
		var hw1: float = _half_width_at(module_kind, t1)
		var max_hw: float = maxf(hw0, hw1)

		# Floor collider (layer 8) + glossy ceramic tile mesh widened to match corridor width
		var floor_body := StaticBody3D.new()
		floor_body.collision_layer = 8
		floor_body.collision_mask = 0
		floor_body.position = mid + Vector3(0.0, -0.095, 0.0)
		floor_body.rotation = Vector3(0.0, seg_yaw, 0.0)
		add_child(floor_body)

		var fcol := CollisionShape3D.new()
		var fbox := BoxShape3D.new()
		fbox.size = Vector3(max_hw * 2.0 + 1.8, 0.20, seg_len + 0.65)
		fcol.shape = fbox
		floor_body.add_child(fcol)

		var floor_mi := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(max_hw * 2.0 + 1.1, 0.03, seg_len + 0.55)
		floor_mi.mesh = fm
		floor_mi.material_override = _cached_tile_mat
		floor_mi.position = mid + Vector3(0.0, 0.015, 0.0)
		floor_mi.rotation = Vector3(0.0, seg_yaw, 0.0)
		add_child(floor_mi)

		# Drop ceiling slab matching starting OfficeRoom acoustic tile roof
		var ceil_mi := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(max_hw * 2.0 + 4.4, 0.22, seg_len + 0.65)
		ceil_mi.mesh = cm
		ceil_mi.material_override = MAT_CEILING
		ceil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ceil_mi.position = mid + Vector3(0.0, 4.38, 0.0)
		ceil_mi.rotation = Vector3(0.0, seg_yaw, 0.0)
		add_child(ceil_mi)

		var seg_right := Vector3(cos(seg_yaw), 0.0, -sin(seg_yaw))
		if i % 2 == 1:
			for lx: float in [-3.4, 0.6, 4.6]:
				if absf(lx) > max_hw + 0.2:
					continue
				var fixture := MeshInstance3D.new()
				var fxm := BoxMesh.new()
				fxm.size = Vector3(1.14, 0.04, 2.34)
				fixture.mesh = fxm
				fixture.material_override = MAT_LIGHT_OFFICE
				fixture.position = mid + seg_right * lx + Vector3(0.0, 4.25, 0.0)
				fixture.rotation = Vector3(0.0, seg_yaw, 0.0)
				add_child(fixture)

			if i == 1 or i == 5 or i == 9:
				var omni := OmniLight3D.new()
				omni.light_color = Color(0.886, 0.965, 1.0, 1.0)
				omni.light_energy = 1.9
				omni.omni_range = 16.5 if module_kind == ModuleKind.WIDE_PLAZA else 14.5
				omni.omni_attenuation = 1.4
				omni.shadow_enabled = false
				omni.position = mid + Vector3(0.0, 3.85, 0.0)
				add_child(omni)
		else:
			var vent := MeshInstance3D.new()
			var vm := BoxMesh.new()
			vm.size = Vector3(1.15, 0.14, 1.15)
			vent.mesh = vm
			vent.material_override = MAT_CHROME
			vent.position = mid + seg_right * (0.6 if (i % 4 == 0) else -2.6) + Vector3(0.0, 4.20, 0.0)
			vent.rotation = Vector3(0.0, seg_yaw, 0.0)
			add_child(vent)

		var r0 := Vector3(cos(y0), 0.0, -sin(y0))
		var r1 := Vector3(cos(y1), 0.0, -sin(y1))
		var is_entry_bay: bool = (module_kind == ModuleKind.ENTRANCE and i == 0)
		var is_exit_bay: bool = (module_kind == ModuleKind.EXIT and i == substeps - 1)

		for side: float in [-1.0, 1.0]:
			var e0: Vector3 = p0 + r0 * (hw0 * side)
			var e1: Vector3 = p1 + r1 * (hw1 * side)
			_make_wall_panel(e0, e1, 0.50, 4.4, false)

			var ow0: Vector3 = p0 + r0 * ((hw0 + 0.95) * side)
			var ow1: Vector3 = p1 + r1 * ((hw1 + 0.95) * side)
			_make_wall_panel(ow0, ow1, 0.24, 4.2, true)

			if is_entry_bay or is_exit_bay:
				continue

			var bay_seg: Vector3 = e1 - e0
			var bay_mid: Vector3 = (e0 + e1) * 0.5
			var bay_yaw: float = atan2(-bay_seg.x, -bay_seg.z)
			var bay_len: float = bay_seg.length()
			var flip_bays: bool = (_variant_idx % 2 == 1)
			var use_sinks: bool = ((i < 4) and ((side < 0.0) != flip_bays)) or ((i >= 5 and i < 9) and ((side > 0.0) != flip_bays))
			if use_sinks:
				_build_sink_bay_unit(bay_mid, bay_yaw, bay_len, side, (i == 1 or i == 3 or i == 6))
			else:
				var has_npc: bool = (i == 2 or i == 6 or i == 8)
				_build_stall_bay_unit(bay_mid, bay_yaw, bay_len, side, i, has_npc)


func _build_wide_plaza_center_island(length: float) -> void:
	# Central double-sided wash station island inside WIDE_PLAZA (Z: -25 to -43)
	var z_mid: float = -length * 0.5
	var island_len: float = 18.0
	var island := StaticBody3D.new()
	island.collision_layer = 16
	island.collision_mask = 0
	island.position = Vector3(0.0, 0.0, z_mid)
	add_child(island)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 3.2, island_len)
	col.shape = box
	col.position = Vector3(0.0, 1.5, 0.0)
	island.add_child(col)

	var divider := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.32, 2.35, island_len)
	divider.mesh = dm
	divider.material_override = _cached_wall_tile_mat
	divider.position = Vector3(0.0, 1.18, 0.0)
	island.add_child(divider)

	for side: float in [-1.0, 1.0]:
		var counter := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.85, 0.84, island_len - 0.6)
		counter.mesh = cm
		counter.material_override = _cached_counter_mat
		counter.position = Vector3(side * 0.58, 0.42, 0.0)
		island.add_child(counter)

		var mirror := MeshInstance3D.new()
		var mm := BoxMesh.new()
		mm.size = Vector3(0.05, 1.20, island_len - 1.2)
		mirror.mesh = mm
		mirror.material_override = _cached_mirror_mat
		mirror.position = Vector3(side * 0.20, 1.65, 0.0)
		island.add_child(mirror)

		for dz: float in [-5.5, 0.0, 5.5]:
			var basin := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.28
			bm.bottom_radius = 0.18
			bm.height = 0.12
			basin.mesh = bm
			basin.material_override = MAT_CHROME
			basin.position = Vector3(side * 0.62, 0.88, dz)
			island.add_child(basin)

		var npc := NPC_SCENE.instantiate() as Node3D
		npc.position = Vector3(side * 1.18, 0.02, -3.0 * side)
		npc.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
		npc.set_meta("washroom_mode", NPC_SCRIPT.BehaviorMode.WASHROOM_SINK)
		island.add_child(npc)
		_npcs.append(npc)


func _build_turn_chevrons(length: float, delta_yaw: float) -> void:
	var sign_x: float = -1.0 if delta_yaw > 0.0 else 1.0
	for t: float in [0.14, 0.28, 0.44]:
		var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
		var root := Node3D.new()
		root.position = s["pos"] + Vector3(0.0, 0.04, 0.0)
		root.rotation = Vector3(0.0, float(s["yaw"]), 0.0)
		add_child(root)

		for bar_idx: int in range(2):
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.28, 0.02, 1.35)
			bar.mesh = bm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(0.0, 0.0, -0.35 + float(bar_idx) * 0.70)
			bar.rotation_degrees.y = sign_x * (-34.0 if bar_idx == 0 else 34.0)
			root.add_child(bar)


func _make_wall_panel(e0: Vector3, e1: Vector3, width: float, height: float, visual_tiled: bool) -> void:
	var seg: Vector3 = e1 - e0
	var seg_len: float = seg.length() + 0.42
	var mid: Vector3 = (e0 + e1) * 0.5
	var wall_yaw: float = atan2(-seg.x, -seg.z)

	if not visual_tiled:
		var body := StaticBody3D.new()
		body.collision_layer = 16
		body.collision_mask = 0
		body.position = mid + Vector3(0.0, height * 0.48, 0.0)
		body.rotation = Vector3(0.0, wall_yaw, 0.0)
		add_child(body)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, height, seg_len)
		col.shape = box
		body.add_child(col)
	else:
		var mesh_inst := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, height, seg_len)
		mesh_inst.mesh = bm
		mesh_inst.material_override = _cached_wall_tile_mat
		mesh_inst.position = mid + Vector3(0.0, height * 0.5, 0.0)
		mesh_inst.rotation = Vector3(0.0, wall_yaw, 0.0)
		add_child(mesh_inst)


func _build_sink_bay_unit(wall_mid: Vector3, bay_yaw: float, bay_len: float, side: float, spawn_npc: bool) -> void:
	var bay_root := Node3D.new()
	bay_root.position = wall_mid
	bay_root.rotation = Vector3(0.0, bay_yaw, 0.0)
	add_child(bay_root)

	var x_counter: float = side * 0.52
	var x_wall: float = side * 0.88

	var cabinet := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.72, 0.82, bay_len + 0.1)
	cabinet.mesh = cbm
	cabinet.material_override = _cached_counter_mat
	cabinet.position = Vector3(x_counter, 0.41, 0.0)
	bay_root.add_child(cabinet)

	var top_slab := MeshInstance3D.new()
	var tsm := BoxMesh.new()
	tsm.size = Vector3(0.84, 0.08, bay_len + 0.12)
	top_slab.mesh = tsm
	top_slab.material_override = MAT_CHROME
	top_slab.position = Vector3(x_counter - side * 0.04, 0.85, 0.0)
	bay_root.add_child(top_slab)

	var mirror := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.06, 1.35, bay_len - 0.35)
	mirror.mesh = mm
	mirror.material_override = _cached_mirror_mat
	mirror.position = Vector3(x_wall, 1.88, 0.0)
	bay_root.add_child(mirror)

	for dz: float in [-1.4, 1.4]:
		var basin := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.27
		bm.bottom_radius = 0.17
		bm.height = 0.12
		basin.mesh = bm
		basin.material_override = MAT_CHROME
		basin.position = Vector3(x_counter - side * 0.05, 0.90, dz)
		bay_root.add_child(basin)

		var faucet := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.18, 0.22, 0.06)
		faucet.mesh = fm
		faucet.material_override = MAT_CHROME
		faucet.position = Vector3(x_counter + side * 0.22, 1.02, dz)
		bay_root.add_child(faucet)

	if spawn_npc:
		var npc := NPC_SCENE.instantiate() as Node3D
		npc.position = Vector3(-side * 0.16, 0.02, 0.0)
		npc.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
		npc.set_meta("washroom_mode", NPC_SCRIPT.BehaviorMode.WASHROOM_SINK)
		bay_root.add_child(npc)
		_npcs.append(npc)
	else:
		var dryer := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.24, 0.34, 0.28)
		dryer.mesh = dm
		dryer.material_override = MAT_CHROME
		dryer.position = Vector3(x_wall - side * 0.12, 1.35, 0.0)
		bay_root.add_child(dryer)


func _build_stall_bay_unit(wall_mid: Vector3, bay_yaw: float, bay_len: float, side: float, bay_idx: int, spawn_npc: bool) -> void:
	var bay_root := Node3D.new()
	bay_root.position = wall_mid
	bay_root.rotation = Vector3(0.0, bay_yaw, 0.0)
	add_child(bay_root)

	var div := MeshInstance3D.new()
	var dvm := BoxMesh.new()
	dvm.size = Vector3(1.12, 1.82, 0.07)
	div.mesh = dvm
	div.material_override = _cached_stall_mat
	div.position = Vector3(side * 0.42, 1.18, bay_len * 0.48)
	bay_root.add_child(div)

	var is_ajar: bool = (bay_idx % 2 == 0)
	var door_pivot := Node3D.new()
	door_pivot.position = Vector3(-side * 0.08, 1.18, bay_len * 0.42)
	if is_ajar:
		door_pivot.rotation_degrees.y = side * -34.0
	bay_root.add_child(door_pivot)

	var door := MeshInstance3D.new()
	var drm := BoxMesh.new()
	drm.size = Vector3(0.06, 1.78, bay_len * 0.72)
	door.mesh = drm
	door.material_override = _cached_stall_mat
	door.position = Vector3(0.0, 0.0, -bay_len * 0.36)
	door_pivot.add_child(door)

	var lock := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.09, 0.12, 0.09)
	lock.mesh = lm
	lock.material_override = MAT_CHROME
	lock.position = Vector3(-side * 0.03, -0.05, -bay_len * 0.64)
	door_pivot.add_child(lock)

	var tp := MeshInstance3D.new()
	var tpm := CylinderMesh.new()
	tpm.top_radius = 0.09
	tpm.bottom_radius = 0.09
	tpm.height = 0.12
	tp.mesh = tpm
	tp.material_override = MAT_PAPER
	tp.position = Vector3(side * 0.30, 0.85, 0.4)
	tp.rotation_degrees.z = 90.0
	bay_root.add_child(tp)

	if spawn_npc:
		var npc := NPC_SCENE.instantiate() as Node3D
		var peek_x: float = -side * (0.20 if is_ajar else -0.14)
		var peek_y: float = 0.02 if is_ajar else 0.34
		npc.position = Vector3(peek_x, peek_y, 0.0)
		npc.rotation_degrees.y = 90.0 if side > 0.0 else -90.0
		npc.set_meta("washroom_mode", NPC_SCRIPT.BehaviorMode.WASHROOM_STALL)
		bay_root.add_child(npc)
		_npcs.append(npc)


func _populate_obstacles(length: float, delta_yaw: float) -> void:
	if module_kind == ModuleKind.ENTRANCE:
		_place_coffee_cup(length, delta_yaw, 0.44, 1.8)
		return
	if module_kind == ModuleKind.EXIT:
		_place_coffee_cup(length, delta_yaw, 0.64, -1.6)
		return
	if module_kind == ModuleKind.WIDE_PLAZA:
		_place_wet_falling_sign(length, delta_yaw, 0.48, -2.2, 1.0)
		_place_coffee_cup(length, delta_yaw, 0.36, 2.6)
		_place_coffee_cup(length, delta_yaw, 0.72, -2.6)
		return

	# Light hazard density: just 1 hazard + espresso pickup per interior module
	var pat: int = _variant_idx % 3
	if pat == 0:
		_place_wet_falling_sign(length, delta_yaw, 0.54, 1.8, -1.0)
		_place_coffee_cup(length, delta_yaw, 0.35, -1.8)
	elif pat == 1:
		_place_pipe_leak(length, delta_yaw, 0.52, PIPE_WATER_SCRIPT.JetMode.VERTICAL_DOWNPOUR, -1.5)
		_place_coffee_cup(length, delta_yaw, 0.35, 1.8)
	else:
		_place_extinguisher_leak(length, delta_yaw, 0.54, EXTINGUISHER_SCRIPT.SideMode.LEFT_SIDE, 4.55)
		_place_coffee_cup(length, delta_yaw, 0.35, 0.0)


func _place_coffee_cup(length: float, delta_yaw: float, t: float, lateral_x: float) -> void:
	var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
	var yaw: float = float(s["yaw"])
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var cup := COFFEE_CUP_SCENE.instantiate() as Area3D
	cup.position = (s["pos"] as Vector3) + right * lateral_x + Vector3(0.0, 0.65, 0.0)
	add_child(cup)


func _place_pipe_leak(length: float, delta_yaw: float, t: float, mode: int, leak_x: float) -> void:
	var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
	var pipe := PIPE_WATER_SCENE.instantiate() as Node3D
	pipe.position = s["pos"]
	pipe.rotation = Vector3(0.0, float(s["yaw"]), 0.0)
	add_child(pipe)
	pipe.call("setup", mode, leak_x)


func _place_extinguisher_leak(length: float, delta_yaw: float, t: float, side_mode: int, anchor_x: float) -> void:
	var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
	var ext := EXTINGUISHER_SCENE.instantiate() as Node3D
	ext.position = s["pos"]
	ext.rotation = Vector3(0.0, float(s["yaw"]), 0.0)
	add_child(ext)
	ext.call("setup", side_mode, anchor_x)


func _place_wet_falling_sign(length: float, delta_yaw: float, t: float, lateral_x: float, tip_dir: float) -> void:
	var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
	var yaw: float = float(s["yaw"])
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var wet := WET_SIGN_FALL_SCENE.instantiate() as Node3D
	wet.position = (s["pos"] as Vector3) + right * lateral_x
	wet.rotation = Vector3(0.0, yaw, 0.0)
	add_child(wet)
	wet.call("setup", 2.65, tip_dir)


func _place_prop_obstacle(length: float, delta_yaw: float, t: float, lateral_x: float, prop_kind: int) -> void:
	var s: Dictionary = _sample_arc(Vector3.ZERO, 0.0, length, delta_yaw, t)
	var yaw: float = float(s["yaw"])
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))

	var haz := Area3D.new()
	haz.set_script(OBSTACLE_HAZARD_SCRIPT)
	haz.set("is_heavy", prop_kind == 0)
	haz.position = (s["pos"] as Vector3) + right * lateral_x
	haz.rotation = Vector3(0.0, yaw, 0.0)
	add_child(haz)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if prop_kind == 0:
		# Water cooler
		box.size = Vector3(1.1, 1.8, 1.1)
		col.position = Vector3(0.0, 0.9, 0.0)
		var mdl := COOLER_SCENE.instantiate() as Node3D
		mdl.scale = Vector3.ONE * 1.45
		haz.add_child(mdl)
	elif prop_kind == 1:
		# Trash bin
		box.size = Vector3(1.0, 1.1, 1.0)
		col.position = Vector3(0.0, 0.55, 0.0)
		var mdl := BIN_SCENE.instantiate() as Node3D
		mdl.scale = Vector3.ONE * 1.55
		haz.add_child(mdl)
	else:
		# Cardboard supply boxes
		box.size = Vector3(1.25, 1.1, 1.25)
		col.position = Vector3(0.0, 0.55, 0.0)
		var mdl := BOX_SCENE.instantiate() as Node3D
		mdl.scale = Vector3.ONE * 1.50
		haz.add_child(mdl)
	col.shape = box
	haz.add_child(col)


func _build_hydration_checkpoint(local_pos: Vector3, local_yaw: float) -> void:
	var arch := Node3D.new()
	arch.position = local_pos
	arch.rotation = Vector3(0.0, local_yaw, 0.0)
	add_child(arch)

	for sx: float in [-4.2, 4.2]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.28, 3.4, 0.28)
		post.mesh = pm
		post.material_override = MAT_CHROME
		post.position = Vector3(sx, 1.7, 0.0)
		arch.add_child(post)

	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(8.7, 0.55, 0.24)
	banner.mesh = bm
	banner.material_override = _cached_sign_mat
	banner.position = Vector3(0.0, 3.35, 0.0)
	arch.add_child(banner)

	var lbl := Label3D.new()
	lbl.text = "HYDRATION CHECKPOINT +7s"
	lbl.font_size = 38
	lbl.modulate = Color(0.95, 1.0, 1.0, 1.0)
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, 3.35, 0.16)
	arch.add_child(lbl)

	var area := Area3D.new()
	area.collision_layer = 2
	area.collision_mask = 1
	area.position = Vector3(0.0, 1.4, 0.0)
	area.body_entered.connect(_on_checkpoint_entered)
	arch.add_child(area)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.8, 2.8, 1.2)
	col.shape = box
	area.add_child(col)


func _on_checkpoint_entered(body: Node3D) -> void:
	if _checkpoint_hit or not (body is ChairRacer):
		return
	_checkpoint_hit = true
	(body as ChairRacer).pass_checkpoint(7.0)


func _build_wet_floor_cone(local_pos: Vector3, yaw_deg: float) -> void:
	var sign_inst := WET_SIGN_SCENE.instantiate() as Node3D
	sign_inst.position = local_pos
	sign_inst.scale = Vector3.ONE * 1.15
	sign_inst.rotation_degrees.y = yaw_deg
	add_child(sign_inst)


func _build_entrance_doorway() -> void:
	var z_door: float = -4.2
	for sx: float in [-5.85, 5.85]:
		var wall_body := StaticBody3D.new()
		wall_body.collision_layer = 16
		wall_body.collision_mask = 0
		wall_body.position = Vector3(sx, 2.05, z_door)
		add_child(wall_body)

		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(1.5, 4.2, 0.42)
		wcol.shape = wbox
		wall_body.add_child(wcol)

		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(1.5, 4.1, 0.32)
		wall.mesh = wm
		wall.material_override = _cached_wall_tile_mat
		wall_body.add_child(wall)

	var header := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(9.4, 1.1, 0.38)
	header.mesh = hm
	header.material_override = MAT_CHROME
	header.position = Vector3(0.0, 3.60, z_door)
	add_child(header)

	var plaque := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(4.5, 0.48, 0.08)
	plaque.mesh = pm
	plaque.material_override = _cached_sign_mat
	plaque.position = Vector3(0.0, 3.55, z_door + 0.21)
	add_child(plaque)

	var lbl := Label3D.new()
	lbl.text = "WASHROOM / RESTROOM"
	lbl.font_size = 42
	lbl.modulate = Color(0.95, 0.99, 1.0, 1.0)
	lbl.outline_size = 7
	lbl.position = Vector3(0.0, 3.55, z_door + 0.27)
	add_child(lbl)

	_in_door_left = _make_swing_door(-2.15, z_door, 4.25)
	_in_door_right = _make_swing_door(2.15, z_door, 4.25)

	var trig := Area3D.new()
	trig.name = "EntranceDoorTrigger"
	trig.collision_layer = 2
	trig.collision_mask = 1
	trig.position = Vector3(0.0, 1.5, z_door + 1.0)
	trig.body_entered.connect(_on_entrance_breach_entered)
	add_child(trig)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.0, 3.4, 2.4)
	col.shape = box
	trig.add_child(col)

	_in_particles = _make_paper_burst(Vector3(0.0, 1.6, z_door - 0.1))
	add_child(_in_particles)


func _build_exit_doorway(z_door: float) -> void:
	for sx: float in [-5.85, 5.85]:
		var wall_body := StaticBody3D.new()
		wall_body.collision_layer = 16
		wall_body.collision_mask = 0
		wall_body.position = Vector3(sx, 2.05, z_door)
		add_child(wall_body)

		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(1.5, 4.2, 0.42)
		wcol.shape = wbox
		wall_body.add_child(wcol)

		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(1.5, 4.1, 0.32)
		wall.mesh = wm
		wall.material_override = _cached_wall_tile_mat
		wall_body.add_child(wall)

	var header := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(9.4, 1.1, 0.38)
	header.mesh = hm
	header.material_override = MAT_CHROME
	header.position = Vector3(0.0, 3.60, z_door)
	add_child(header)

	var plaque := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(3.8, 0.44, 0.08)
	plaque.mesh = pm
	plaque.material_override = _cached_sign_mat
	plaque.position = Vector3(0.0, 3.55, z_door + 0.21)
	add_child(plaque)

	var lbl := Label3D.new()
	lbl.text = "EXIT -> CUBICLES"
	lbl.font_size = 38
	lbl.modulate = Color(0.95, 0.99, 1.0, 1.0)
	lbl.outline_size = 7
	lbl.position = Vector3(0.0, 3.55, z_door + 0.27)
	add_child(lbl)

	_out_door_left = _make_swing_door(-2.15, z_door, 4.25)
	_out_door_right = _make_swing_door(2.15, z_door, 4.25)

	var trig := Area3D.new()
	trig.name = "ExitDoorTrigger"
	trig.collision_layer = 2
	trig.collision_mask = 1
	trig.position = Vector3(0.0, 1.5, z_door + 1.0)
	trig.body_entered.connect(_on_exit_breach_entered)
	add_child(trig)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.0, 3.4, 2.4)
	col.shape = box
	trig.add_child(col)

	_out_particles = _make_paper_burst(Vector3(0.0, 1.6, z_door - 0.1))
	add_child(_out_particles)


func _make_swing_door(x_offset: float, z_pos: float, door_width: float = 2.55) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 8
	rb.mass = 7.5
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.position = Vector3(x_offset, 1.50, z_pos)
	add_child(rb)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(door_width, 2.95, 0.12)
	col.shape = box
	rb.add_child(col)

	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(door_width, 2.95, 0.10)
	panel.mesh = pm
	panel.material_override = _cached_door_mat
	rb.add_child(panel)

	var window := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(0.64, 1.25, 0.13)
	window.mesh = wm
	window.material_override = MAT_WINDOW_GLASS
	window.position = Vector3(-signf(x_offset) * 0.58, 0.35, 0.0)
	rb.add_child(window)

	var push_plate := MeshInstance3D.new()
	var ppm := BoxMesh.new()
	ppm.size = Vector3(0.36, 0.65, 0.14)
	push_plate.mesh = ppm
	push_plate.material_override = MAT_CHROME
	push_plate.position = Vector3(-signf(x_offset) * (door_width * 0.36), -0.05, 0.0)
	rb.add_child(push_plate)
	return rb


func _make_paper_burst(local_pos: Vector3) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.position = local_pos
	gp.amount = 30
	gp.lifetime = 1.4
	gp.one_shot = true
	gp.explosiveness = 0.92

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.4, -1.0)
	pm.spread = 46.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 18.0
	pm.gravity = Vector3(0.0, -12.0, 0.0)
	pm.angular_velocity_min = -260.0
	pm.angular_velocity_max = 260.0
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.24, 0.24)
	qm.material = MAT_PAPER
	gp.draw_pass_1 = qm
	return gp


func _blast_doors(left_door: RigidBody3D, right_door: RigidBody3D, burst: GPUParticles3D) -> void:
	var basis_world: Basis = global_transform.basis
	if is_instance_valid(left_door) and left_door.freeze:
		left_door.freeze = false
		left_door.apply_central_impulse(basis_world * Vector3(-6.2, 4.4, -26.0) * left_door.mass)
		left_door.apply_torque_impulse(basis_world * Vector3(3.2, 5.4, 1.8) * left_door.mass)
	if is_instance_valid(right_door) and right_door.freeze:
		right_door.freeze = false
		right_door.apply_central_impulse(basis_world * Vector3(6.2, 4.4, -26.0) * right_door.mass)
		right_door.apply_torque_impulse(basis_world * Vector3(-3.2, -5.4, -1.8) * right_door.mass)
	if is_instance_valid(burst):
		burst.restart()
		burst.emitting = true


func _on_entrance_breach_entered(body: Node3D) -> void:
	if _entrance_breached or not (body is ChairRacer):
		return
	_entrance_breached = true
	_blast_doors(_in_door_left, _in_door_right, _in_particles)
	AudioManager.play_door_break()
	restroom_breached.emit()


func _on_exit_breach_entered(body: Node3D) -> void:
	if _exit_breached or not (body is ChairRacer):
		return
	_exit_breached = true
	_blast_doors(_out_door_left, _out_door_right, _out_particles)
	AudioManager.play_door_break()
	restroom_exited.emit()
