class_name OfficeRoom
extends Node3D

const StageConfigScript = preload("res://scripts/stage_config.gd")

const ROOM_SNAP: float = 24.0
const PILLAR_HALF_COUNT: int = 3  # 7x7 grid spaced 24m (-72..+72)
const LIGHT_HALF_COUNT: int = 12  # Alternating office troffer tiles spaced 4.8m
const CUBICLE_SPACING: float = 4.2
const CUBICLE_HALF_COUNT: int = 13 # 27x27 = 729 outer bays (-54..+54m)
const TRACK_CLEARANCE_SQ: float = 169.0 # 13m clearance from track centerline

const MAT_FLOOR_CORP: Material = preload("res://materials/pbr_floor.tres")
const MAT_FLOOR_90S: Material = preload("res://materials/pbr_floor_90s.tres")
const MAT_FLOOR_BACKROOMS: Material = preload("res://materials/pbr_floor_backrooms.tres")
const MAT_CUBICLE_CORP: Material = preload("res://materials/pbr_cubicle.tres")
const MAT_WALL_BACKROOMS: Material = preload("res://materials/pbr_backrooms_wall.tres")

var _stage_id: int = 0
var floor_elevation_y: float = 0.0
var _atrium_mode: bool = false
var _pillars: Array[MeshInstance3D] = []
var _cubicle_local_offsets: Array[Vector3] = []
var _cubicle_yaws: Array[float] = []
var _part_mat_90s: StandardMaterial3D
var _light_mat_backrooms: StandardMaterial3D

@onready var floor_body: StaticBody3D = $FloorBody
@onready var floor_col: CollisionShape3D = $FloorBody/CollisionShape3D
@onready var floor_mesh: MeshInstance3D = $FloorMesh
@onready var ceiling_mesh: MeshInstance3D = $CeilingMesh
@onready var perimeter_enclosure: Node3D = $PerimeterEnclosure
@onready var pillars_root: Node3D = $PillarsRoot
@onready var lights_multi: MultiMeshInstance3D = $CeilingLightsMulti
@onready var vents_multi: MultiMeshInstance3D = $CeilingVentsMulti
@onready var outer_partitions_multi: MultiMeshInstance3D = $OuterPartitionsMulti
@onready var outer_side_walls_multi: MultiMeshInstance3D = $OuterSideWallsMulti
@onready var outer_desks_multi: MultiMeshInstance3D = $OuterDesksMulti
@onready var outer_monitors_multi: MultiMeshInstance3D = $OuterMonitorsMulti
@onready var outer_chairs_multi: MultiMeshInstance3D = $OuterChairsMulti
@onready var outer_plants_multi: MultiMeshInstance3D = $OuterPlantsMulti


func _ready() -> void:
	_part_mat_90s = (MAT_CUBICLE_CORP as StandardMaterial3D).duplicate() as StandardMaterial3D
	_part_mat_90s.albedo_color = Color(0.80, 0.76, 0.65, 1.0)

	_light_mat_backrooms = (preload("res://materials/fluorescent_light.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	_light_mat_backrooms.albedo_color = Color(1.0, 0.96, 0.74, 1.0)
	_light_mat_backrooms.emission = Color(1.0, 0.92, 0.60, 1.0)
	_light_mat_backrooms.emission_energy_multiplier = 2.0

	_build_pillars()
	_build_ceiling_lights()
	_build_ceiling_vents()
	_build_outer_cubicles()
	setup_stage(_stage_id)


func setup_stage(stage_id: int) -> void:
	_stage_id = stage_id
	if not is_node_ready():
		return

	match _stage_id:
		StageConfigScript.StageId.RETRO_90S:
			floor_mesh.set_surface_override_material(0, MAT_FLOOR_90S)
			ceiling_mesh.position.y = 5.3
			lights_multi.position.y = 0.9
			vents_multi.position.y = 0.9
			outer_partitions_multi.material_override = _part_mat_90s
			outer_side_walls_multi.material_override = _part_mat_90s
			for p: MeshInstance3D in _pillars:
				p.material_override = _part_mat_90s
			outer_desks_multi.visible = true
			outer_monitors_multi.visible = true
			outer_chairs_multi.visible = true
			outer_plants_multi.visible = true
			lights_multi.material_override = null
		StageConfigScript.StageId.BACKROOMS:
			floor_mesh.set_surface_override_material(0, MAT_FLOOR_BACKROOMS)
			ceiling_mesh.position.y = 4.9
			lights_multi.position.y = 0.5
			vents_multi.position.y = 0.5
			outer_partitions_multi.material_override = MAT_WALL_BACKROOMS
			outer_side_walls_multi.material_override = MAT_WALL_BACKROOMS
			for p: MeshInstance3D in _pillars:
				p.material_override = MAT_WALL_BACKROOMS
			outer_desks_multi.visible = false
			outer_monitors_multi.visible = false
			outer_chairs_multi.visible = false
			outer_plants_multi.visible = false
			lights_multi.material_override = _light_mat_backrooms
		_:
			floor_mesh.set_surface_override_material(0, MAT_FLOOR_CORP)
			ceiling_mesh.position.y = 5.3
			lights_multi.position.y = 0.9
			vents_multi.position.y = 0.9
			outer_partitions_multi.material_override = MAT_CUBICLE_CORP
			outer_side_walls_multi.material_override = MAT_CUBICLE_CORP
			for p: MeshInstance3D in _pillars:
				p.material_override = MAT_CUBICLE_CORP
			outer_desks_multi.visible = true
			outer_monitors_multi.visible = true
			outer_chairs_multi.visible = true
			outer_plants_multi.visible = true
			lights_multi.material_override = null


func _build_pillars() -> void:
	var pillar_mesh := BoxMesh.new()
	pillar_mesh.size = Vector3(1.25, 5.2, 1.25)

	for gx: int in range(-PILLAR_HALF_COUNT, PILLAR_HALF_COUNT + 1):
		for gz: int in range(-PILLAR_HALF_COUNT, PILLAR_HALF_COUNT + 1):
			if gx == 0 and gz == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = pillar_mesh
			mi.material_override = MAT_CUBICLE_CORP
			mi.position = Vector3(float(gx) * ROOM_SNAP, 2.6, float(gz) * ROOM_SNAP)
			pillars_root.add_child(mi)
			_pillars.append(mi)


func _build_ceiling_lights() -> void:
	var light_mesh := BoxMesh.new()
	light_mesh.size = Vector3(1.14, 0.04, 2.34)
	light_mesh.material = preload("res://materials/fluorescent_light.tres")

	var transforms: Array[Transform3D] = []
	for gx: int in range(-LIGHT_HALF_COUNT, LIGHT_HALF_COUNT + 1):
		for gz: int in range(-LIGHT_HALF_COUNT, LIGHT_HALF_COUNT + 1):
			if (gx + gz) % 2 != 0:
				continue
			var pos := Vector3(float(gx) * 4.8 + 0.6, 4.19, float(gz) * 4.8)
			transforms.append(Transform3D(Basis.IDENTITY, pos))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = light_mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	lights_multi.multimesh = mm


func _build_ceiling_vents() -> void:
	var vent_mesh := BoxMesh.new()
	vent_mesh.size = Vector3(1.15, 0.14, 1.15)
	vent_mesh.material = preload("res://materials/exec_chrome.tres")

	var transforms: Array[Transform3D] = []
	for gx: int in range(-6, 7):
		for gz: int in range(-6, 7):
			if (gx + gz) % 2 == 0:
				continue
			var pos := Vector3(float(gx) * 9.6 + 0.6, 4.14, float(gz) * 9.6 + 1.8)
			transforms.append(Transform3D(Basis.IDENTITY, pos))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = vent_mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	vents_multi.multimesh = mm


func _build_outer_cubicles() -> void:
	var part_mesh := BoxMesh.new()
	part_mesh.size = Vector3(4.2, 1.24, 0.14)
	part_mesh.material = MAT_CUBICLE_CORP

	var side_wall_mesh := BoxMesh.new()
	side_wall_mesh.size = Vector3(0.14, 1.24, 2.8)
	side_wall_mesh.material = MAT_CUBICLE_CORP

	var desk_mesh := BoxMesh.new()
	desk_mesh.size = Vector3(2.3, 0.74, 0.88)
	desk_mesh.material = preload("res://materials/desk_wood.tres")

	var mon_mesh := BoxMesh.new()
	mon_mesh.size = Vector3(1.15, 0.36, 0.06)
	mon_mesh.material = preload("res://materials/monitor_spreadsheet.tres")

	var chair_mesh := BoxMesh.new()
	chair_mesh.size = Vector3(0.54, 0.92, 0.52)
	chair_mesh.material = preload("res://materials/exec_leather.tres")

	var plant_mesh := CylinderMesh.new()
	plant_mesh.top_radius = 0.32
	plant_mesh.bottom_radius = 0.20
	plant_mesh.height = 1.0
	plant_mesh.material = preload("res://materials/plant_green.tres")

	for gx: int in range(-CUBICLE_HALF_COUNT, CUBICLE_HALF_COUNT + 1):
		for gz: int in range(-CUBICLE_HALF_COUNT, CUBICLE_HALF_COUNT + 1):
			_cubicle_local_offsets.append(Vector3(float(gx) * CUBICLE_SPACING, 0.0, float(gz) * CUBICLE_SPACING))
			_cubicle_yaws.append(0.0 if (gz % 2 == 0) else PI)

	var count: int = _cubicle_local_offsets.size()
	_init_multimesh(outer_partitions_multi, part_mesh, count)
	_init_multimesh(outer_side_walls_multi, side_wall_mesh, count)
	_init_multimesh(outer_desks_multi, desk_mesh, count)
	_init_multimesh(outer_monitors_multi, mon_mesh, count)
	_init_multimesh(outer_chairs_multi, chair_mesh, count)
	_init_multimesh(outer_plants_multi, plant_mesh, count)


func _init_multimesh(node: MultiMeshInstance3D, mesh: Mesh, count: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	node.multimesh = mm


func set_atrium_mode(active: bool) -> void:
	_atrium_mode = active
	floor_col.set_deferred("disabled", active)
	floor_body.collision_layer = 0 if active else 8
	var show_shell: bool = not active
	floor_mesh.visible = show_shell
	ceiling_mesh.visible = show_shell
	perimeter_enclosure.visible = show_shell
	pillars_root.visible = show_shell
	lights_multi.visible = show_shell
	vents_multi.visible = show_shell
	outer_partitions_multi.visible = show_shell
	outer_side_walls_multi.visible = show_shell
	var show_furniture: bool = show_shell and (_stage_id != StageConfigScript.StageId.BACKROOMS)
	outer_desks_multi.visible = show_furniture
	outer_monitors_multi.visible = show_furniture
	outer_chairs_multi.visible = show_furniture
	outer_plants_multi.visible = show_furniture


func realign_elevation(new_y: float) -> void:
	floor_elevation_y = new_y
	global_position.y = floor_elevation_y


func update_around_player(player_pos: Vector3, track_points: Array[Vector3]) -> void:
	var snap_x: float = snappedf(player_pos.x, ROOM_SNAP)
	var snap_z: float = snappedf(player_pos.z, ROOM_SNAP)
	global_position = Vector3(snap_x, floor_elevation_y, snap_z)

	for p: MeshInstance3D in _pillars:
		var wp: Vector3 = p.global_position
		var clear: bool = true
		for tp: Vector3 in track_points:
			if absf(tp.y - floor_elevation_y) > 5.0:
				continue
			var dx: float = wp.x - tp.x
			var dz: float = wp.z - tp.z
			if dx * dx + dz * dz < 169.0:
				clear = false
				break
		p.visible = clear

	var zero_xform := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	var part_mm: MultiMesh = outer_partitions_multi.multimesh
	var side_mm: MultiMesh = outer_side_walls_multi.multimesh
	var desk_mm: MultiMesh = outer_desks_multi.multimesh
	var mon_mm: MultiMesh = outer_monitors_multi.multimesh
	var chair_mm: MultiMesh = outer_chairs_multi.multimesh
	var plant_mm: MultiMesh = outer_plants_multi.multimesh

	var wall_scale_y: float = 2.4 if _stage_id == StageConfigScript.StageId.BACKROOMS else 1.0
	var wall_y_center: float = 1.48 if _stage_id == StageConfigScript.StageId.BACKROOMS else 0.62

	for i: int in range(_cubicle_local_offsets.size()):
		var local_base: Vector3 = _cubicle_local_offsets[i]
		var wx: float = snap_x + local_base.x
		var wz: float = snap_z + local_base.z

		var clear: bool = true
		for tp: Vector3 in track_points:
			if absf(tp.y - floor_elevation_y) > 5.0:
				continue
			var dx: float = wx - tp.x
			var dz: float = wz - tp.z
			if dx * dx + dz * dz < TRACK_CLEARANCE_SQ:
				clear = false
				break

		if not clear:
			part_mm.set_instance_transform(i, zero_xform)
			side_mm.set_instance_transform(i, zero_xform)
			desk_mm.set_instance_transform(i, zero_xform)
			mon_mm.set_instance_transform(i, zero_xform)
			chair_mm.set_instance_transform(i, zero_xform)
			plant_mm.set_instance_transform(i, zero_xform)
			continue

		var rot := Basis(Vector3.UP, _cubicle_yaws[i])
		var wall_basis := rot.scaled(Vector3(1.0, wall_scale_y, 1.0))
		part_mm.set_instance_transform(i, Transform3D(wall_basis, local_base + rot * Vector3(0.0, wall_y_center, -1.45)))
		side_mm.set_instance_transform(i, Transform3D(wall_basis, local_base + rot * Vector3(-2.03, wall_y_center, -0.05)))

		if _stage_id != StageConfigScript.StageId.BACKROOMS:
			desk_mm.set_instance_transform(i, Transform3D(rot, local_base + rot * Vector3(0.0, 0.37, -0.92)))
			mon_mm.set_instance_transform(i, Transform3D(rot, local_base + rot * Vector3(0.0, 0.96, -1.06)))
			chair_mm.set_instance_transform(i, Transform3D(rot, local_base + rot * Vector3(0.0, 0.46, 0.05)))
			if i % 4 == 0:
				plant_mm.set_instance_transform(i, Transform3D(rot, local_base + rot * Vector3(1.55, 0.50, -0.95)))
			else:
				plant_mm.set_instance_transform(i, zero_xform)
