class_name TrackSegment
extends Node3D

signal floor_transition(atrium_active: bool, target_floor_y: float)

enum SegmentType {
	STRAIGHT,
	CURVE_LEFT_45,
	CURVE_RIGHT_45,
	CURVE_LEFT_90,
	CURVE_RIGHT_90,
	WIDE_PLAZA,
	NARROW_CORRIDOR,
	NARROW_CURVE_LEFT_45,
	NARROW_CURVE_RIGHT_45,
	JUMP_STRAIGHT,
	LOW_SLIDE_LEFT,
	LOW_SLIDE_RIGHT,
	MEZZANINE_UP,
	DOWN_STAIRS,
	BALCONY_WINDOW_DROP,
	SIDE_WINDOW_DROP_LEFT,
	SIDE_WINDOW_DROP_RIGHT,
	HIGH_FLOOR_JUMP,
	LOW_FLOOR_JUMP,
	SPLIT_UP_DOWN,
	CURVE_LEFT_135,
	CURVE_RIGHT_135,
	CURVE_RAIL_LEFT,
	CURVE_RAIL_RIGHT,
}

const FLOOR_JUMP_DELTA_Y: float = 9.0

const StageConfigScript = preload("res://scripts/stage_config.gd")

const MAT_CUBICLE: Material = preload("res://materials/pbr_cubicle.tres")
const MAT_WATER_PUDDLE: Material = preload("res://materials/water_puddle.tres")
const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_LEATHER: Material = preload("res://materials/exec_leather.tres")
const MAT_WOOD: Material = preload("res://materials/desk_wood.tres")
const MAT_SPREADSHEET: Material = preload("res://materials/monitor_spreadsheet.tres")
const MAT_CHEVRON: Material = preload("res://materials/chevron_glow.tres")
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")
const MAT_SLIDE: Material = preload("res://materials/slide_surface.tres")
const MAT_RAMP_DECK: Material = preload("res://materials/ramp_deck.tres")
const MAT_FLOOR_CORP: Material = preload("res://materials/pbr_floor.tres")
const MAT_FLOOR_90S: Material = preload("res://materials/pbr_floor_90s.tres")
const MAT_FLOOR_BACKROOMS: Material = preload("res://materials/pbr_floor_backrooms.tres")
const MAT_STAIR_TREAD: Material = preload("res://materials/stair_tread.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")
const MAT_WINDOW_GLASS: Material = preload("res://materials/window_shatter_glass.tres")

# Stage 1 (Corporate HQ) assets
const LAMP_DESK_SCENE: PackedScene = preload("res://assets/models/polyhaven/desk_lamp_arm_01/desk_lamp_arm_01_1k.gltf")
const TABLE_SCENE: PackedScene = preload("res://assets/models/polyhaven/coffee_table_round_01/coffee_table_round_01_1k.gltf")
const ARMCHAIR_PH_SCENE: PackedScene = preload("res://assets/models/polyhaven/ArmChair_01/ArmChair_01_1k.gltf")
const PLANT_PH_SCENE: PackedScene = preload("res://assets/models/polyhaven/planter_box_01/planter_box_01_1k.gltf")
const PLANT_TS_SCENE: PackedScene = preload("res://assets/models/toxsam/banana_plant.glb")
const BIN_TS_SCENE: PackedScene = preload("res://assets/models/toxsam/bin_01.glb")
const BENCH_TS_SCENE: PackedScene = preload("res://assets/models/toxsam/bench_01.glb")
const MUG_TS_SCENE: PackedScene = preload("res://assets/models/toxsam/coffeemug.glb")
const PRINTER_SCENE: PackedScene = preload("res://assets/models/multifunction-printer-3aa70b.glb")
const BOX_SCENE: PackedScene = preload("res://assets/models/cardboard-delivery-box-59cc68.glb")
const SIGN_SCENE: PackedScene = preload("res://assets/models/wet-floor-sign-d39967.glb")
const CHAIR_MODEL_SCENE: PackedScene = preload("res://assets/models/task-chair-ccd944.glb")

# Stage 2 (90s IT Floor) assets from assets/NewAssets/Office_Cubicle_Pack/glTF
const RETRO_WORKSTATION_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Assembly_Cubicle_Workstation.glb")
const RETRO_WALL_120_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Cubicle_Wall_120.glb")
const RETRO_POST_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Cubicle_Corner_Post.glb")
const RETRO_DESK_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Desk_Office_Standard.glb")
const RETRO_CHAIR_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Chair_Swivel_90s.glb")
const RETRO_CABINET_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Cabinet_File_4Drawer.glb")
const RETRO_COOLER_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Water_Cooler_5Gal.glb")
const RETRO_PRINTER_SCENE: PackedScene = preload("res://assets/NewAssets/Office_Cubicle_Pack/glTF/Printer_DotMatrix.glb")

# Stage 3 (Backrooms Archive) assets from assets/NewAssets/GLB
const BR_HALFWALL_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_23_HalfWall_Partition.glb")
const BR_WALL_DOOR_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_09_Wall_Doorway.glb")
const BR_WALL_VENT_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_27_WallVent.glb")
const BR_WALL_UTILITY_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_26_UtilityWallPanel.glb")
const BR_WALL_STRAIGHT_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_01_Wall_Straight.glb")
const BR_PILLAR_SQ_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_21_Pillar_Square.glb")
const BR_PILLAR_VAR_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_22_Pillar_Var.glb")
const BR_DIVIDER_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/PROP_04_OfficeDivider.glb")
const BR_DOOR_CLOSED_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/MOD_11_Door_Closed.glb")
const BR_ELEC_BOX_SCENE: PackedScene = preload("res://assets/NewAssets/GLB/PROP_02_ElectricalBox.glb")

const NPC_SCENE: PackedScene = preload("res://scenes/OfficeNPC.tscn")
const NPC_SCRIPT = preload("res://scripts/office_npc.gd")
const HAZARD_SCRIPT: GDScript = preload("res://scripts/obstacle_hazard.gd")
const WATER_SPILL_SCRIPT: GDScript = preload("res://scripts/water_spill.gd")
const CHECKPOINT_SCRIPT: GDScript = preload("res://scripts/checkpoint_gate.gd")
const JUMP_RAMP_SCRIPT: GDScript = preload("res://scripts/jump_ramp.gd")
const SLIDE_ZONE_SCRIPT: GDScript = preload("res://scripts/slide_zone.gd")
const STAIR_ZONE_SCRIPT: GDScript = preload("res://scripts/stair_zone.gd")
const BREAKABLE_WINDOW_SCRIPT: GDScript = preload("res://scripts/breakable_window.gd")
const GRIND_RAIL_SCRIPT: GDScript = preload("res://scripts/grind_rail.gd")
const MYSTERY_POWERUP_SCENE: PackedScene = preload("res://scenes/pickups/MysteryPowerUp.tscn")

var segment_type: SegmentType = SegmentType.STRAIGHT
var start_pos: Vector3 = Vector3.ZERO
var start_yaw: float = 0.0
var end_pos: Vector3 = Vector3.ZERO
var end_yaw: float = 0.0
var sample_points: Array[Vector3] = []
var base_floor_y: float = 0.0
var _stage_id: int = 0


static func compute_end(p_start: Vector3, p_yaw: float, p_type: SegmentType, p_base_y: float = 0.0) -> Dictionary:
	var length: float = 24.0
	var radius: float = 24.0
	var delta_yaw: float = 0.0
	var substeps: int = 6

	match p_type:
		SegmentType.STRAIGHT, SegmentType.JUMP_STRAIGHT:
			length = 24.0
			substeps = 6
		SegmentType.NARROW_CORRIDOR:
			length = 28.0
			substeps = 7
		SegmentType.WIDE_PLAZA:
			length = 28.0
			substeps = 7
		SegmentType.NARROW_CURVE_LEFT_45:
			radius = 26.0
			delta_yaw = deg_to_rad(45.0)
			substeps = 6
		SegmentType.NARROW_CURVE_RIGHT_45:
			radius = 26.0
			delta_yaw = deg_to_rad(-45.0)
			substeps = 6
		SegmentType.MEZZANINE_UP:
			length = 20.0
			substeps = 6
		SegmentType.DOWN_STAIRS:
			length = 24.0
			substeps = 6
		SegmentType.BALCONY_WINDOW_DROP:
			length = 28.0
			substeps = 7
		SegmentType.HIGH_FLOOR_JUMP:
			length = 74.0
			substeps = 10
		SegmentType.LOW_FLOOR_JUMP:
			length = 78.0
			substeps = 10
		SegmentType.SPLIT_UP_DOWN:
			length = 44.0
			substeps = 11
		SegmentType.SIDE_WINDOW_DROP_LEFT:
			radius = 24.0
			delta_yaw = deg_to_rad(45.0)
			substeps = 7
		SegmentType.SIDE_WINDOW_DROP_RIGHT:
			radius = 24.0
			delta_yaw = deg_to_rad(-45.0)
			substeps = 7
		SegmentType.CURVE_LEFT_45:
			radius = 26.0
			delta_yaw = deg_to_rad(45.0)
			substeps = 5
		SegmentType.CURVE_RIGHT_45:
			radius = 26.0
			delta_yaw = deg_to_rad(-45.0)
			substeps = 5
		SegmentType.CURVE_LEFT_90:
			radius = 22.0
			delta_yaw = deg_to_rad(90.0)
			substeps = 8
		SegmentType.CURVE_RIGHT_90:
			radius = 22.0
			delta_yaw = deg_to_rad(-90.0)
			substeps = 8
		SegmentType.CURVE_LEFT_135:
			radius = 24.0
			delta_yaw = deg_to_rad(135.0)
			substeps = 12
		SegmentType.CURVE_RIGHT_135:
			radius = 24.0
			delta_yaw = deg_to_rad(-135.0)
			substeps = 12
		SegmentType.CURVE_RAIL_LEFT:
			radius = 24.0
			delta_yaw = deg_to_rad(75.0)
			substeps = 10
		SegmentType.CURVE_RAIL_RIGHT:
			radius = 24.0
			delta_yaw = deg_to_rad(-75.0)
			substeps = 10
		SegmentType.LOW_SLIDE_LEFT:
			radius = 28.0
			delta_yaw = deg_to_rad(60.0)
			substeps = 8
		SegmentType.LOW_SLIDE_RIGHT:
			radius = 28.0
			delta_yaw = deg_to_rad(-60.0)
			substeps = 8

	var mid_sample: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, 0.5, p_base_y)
	var end_sample: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, 1.0, p_base_y)
	return {
		"end_pos": end_sample["pos"],
		"end_yaw": end_sample["yaw"],
		"mid_pos": mid_sample["pos"],
		"length": length,
		"radius": radius,
		"delta_yaw": delta_yaw,
		"substeps": substeps,
	}


static func _sample_at(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float,
	t: float,
	p_base_y: float = 0.0
) -> Dictionary:
	var y: float = p_start.y
	if p_type == SegmentType.MEZZANINE_UP:
		y = lerpf(p_start.y, p_base_y + 1.65, t)
	elif p_type == SegmentType.BALCONY_WINDOW_DROP:
		if t <= 0.41:
			y = p_start.y
		else:
			y = lerpf(p_start.y, p_base_y, clampf((t - 0.41) / 0.35, 0.0, 1.0))
	elif p_type == SegmentType.SIDE_WINDOW_DROP_LEFT or p_type == SegmentType.SIDE_WINDOW_DROP_RIGHT:
		if t <= 0.38:
			y = p_start.y
		else:
			y = lerpf(p_start.y, p_base_y, clampf((t - 0.38) / 0.36, 0.0, 1.0))
	elif p_type == SegmentType.DOWN_STAIRS:
		if t <= 0.104:
			y = p_start.y
		elif t >= 0.875:
			y = p_base_y
		else:
			var st: float = (t - 0.104) / (0.875 - 0.104)
			y = lerpf(p_start.y, p_base_y, st)
	elif p_type == SegmentType.HIGH_FLOOR_JUMP:
		if t <= 0.27:
			y = p_start.y
		elif t >= 0.44:
			y = p_start.y + FLOOR_JUMP_DELTA_Y
		else:
			y = lerpf(p_start.y, p_start.y + FLOOR_JUMP_DELTA_Y, clampf((t - 0.27) / 0.17, 0.0, 1.0))
	elif p_type == SegmentType.LOW_FLOOR_JUMP:
		if t <= 0.16:
			y = p_start.y
		elif t >= 0.35:
			y = p_start.y - FLOOR_JUMP_DELTA_Y
		else:
			y = lerpf(p_start.y, p_start.y - FLOOR_JUMP_DELTA_Y, clampf((t - 0.16) / 0.19, 0.0, 1.0))
	elif p_type == SegmentType.LOW_SLIDE_LEFT or p_type == SegmentType.LOW_SLIDE_RIGHT:
		if p_start.y > p_base_y + 0.05:
			y = lerpf(p_start.y, p_base_y, 0.5 - 0.5 * cos(t * PI))
		else:
			y = p_base_y

	if absf(delta_yaw) < 0.001:
		var fwd: Vector3 = Vector3(-sin(p_yaw), 0.0, -cos(p_yaw))
		var p: Vector3 = p_start + fwd * (length * t)
		p.y = y
		return {"pos": p, "yaw": p_yaw}

	var cur_yaw: float = p_yaw + delta_yaw * t
	var start_right: Vector3 = Vector3(cos(p_yaw), 0.0, -sin(p_yaw))
	var cur_right: Vector3 = Vector3(cos(cur_yaw), 0.0, -sin(cur_yaw))

	var pos_xz: Vector3
	if delta_yaw > 0.0:
		var center: Vector3 = p_start - start_right * radius
		pos_xz = center + cur_right * radius
	else:
		var center: Vector3 = p_start + start_right * radius
		pos_xz = center - cur_right * radius
	pos_xz.y = y
	return {"pos": pos_xz, "yaw": cur_yaw}


func build(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	_is_safe: bool,
	add_checkpoint: bool,
	player_ref: Node3D = null,
	stage_id: int = 0,
	p_base_y: float = 0.0,
	p_hazard_chance: float = -1.0
) -> void:
	segment_type = p_type
	start_pos = p_start
	start_yaw = p_yaw
	base_floor_y = p_base_y
	_stage_id = stage_id
	_cached_player_ref = player_ref

	var info: Dictionary = compute_end(p_start, p_yaw, p_type, base_floor_y)
	end_pos = info["end_pos"]
	end_yaw = info["end_yaw"]
	var length: float = info["length"]
	var radius: float = info["radius"]
	var delta_yaw: float = info["delta_yaw"]
	var substeps: int = info["substeps"]

	var exit_marker := Marker3D.new()
	exit_marker.name = "ExitPoint"
	exit_marker.position = end_pos
	exit_marker.rotation = Vector3(0.0, end_yaw, 0.0)
	add_child(exit_marker)

	sample_points.clear()
	for i: int in range(substeps + 1):
		var t: float = float(i) / float(substeps)
		var s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t, base_floor_y)
		sample_points.append(s["pos"])

	if p_type != SegmentType.HIGH_FLOOR_JUMP and p_type != SegmentType.LOW_FLOOR_JUMP and p_type != SegmentType.SPLIT_UP_DOWN:
		_build_cubicle_barriers(p_start, p_yaw, p_type, length, radius, delta_yaw, substeps, player_ref)

	if p_type == SegmentType.CURVE_LEFT_90 or p_type == SegmentType.CURVE_RIGHT_90 or p_type == SegmentType.NARROW_CURVE_LEFT_45 or p_type == SegmentType.NARROW_CURVE_RIGHT_45 or p_type == SegmentType.CURVE_LEFT_135 or p_type == SegmentType.CURVE_RIGHT_135 or p_type == SegmentType.CURVE_RAIL_LEFT or p_type == SegmentType.CURVE_RAIL_RIGHT:
		_build_turn_chevrons(p_start, p_yaw, p_type, length, radius, delta_yaw)

	if p_type == SegmentType.CURVE_LEFT_90 or p_type == SegmentType.CURVE_RIGHT_90 or p_type == SegmentType.CURVE_LEFT_135 or p_type == SegmentType.CURVE_RIGHT_135:
		_build_curved_grind_rails(p_start, p_yaw, p_type, length, radius, delta_yaw, substeps, false)
	elif p_type == SegmentType.CURVE_RAIL_LEFT or p_type == SegmentType.CURVE_RAIL_RIGHT:
		_build_curved_grind_rails(p_start, p_yaw, p_type, length, radius, delta_yaw, substeps, true)

	if p_type == SegmentType.JUMP_STRAIGHT:
		var ramp_s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, 0.48, base_floor_y)
		_build_jump_ramp(ramp_s["pos"], ramp_s["yaw"])
	elif p_type == SegmentType.LOW_SLIDE_LEFT or p_type == SegmentType.LOW_SLIDE_RIGHT:
		_build_low_slide_deck(p_start, p_yaw, p_type, length, radius, delta_yaw, substeps)
	elif p_type == SegmentType.MEZZANINE_UP:
		_build_mezzanine_ramp(p_start, p_yaw, p_type, length, radius, delta_yaw, substeps)
	elif p_type == SegmentType.DOWN_STAIRS:
		_build_down_stairs(p_start, p_yaw, length)
	elif p_type == SegmentType.BALCONY_WINDOW_DROP:
		_build_balcony_window_drop(p_start, p_yaw, length)
	elif p_type == SegmentType.SIDE_WINDOW_DROP_LEFT or p_type == SegmentType.SIDE_WINDOW_DROP_RIGHT:
		_build_side_window_drop(p_start, p_yaw, p_type, length, radius, delta_yaw)
	elif p_type == SegmentType.HIGH_FLOOR_JUMP:
		_build_high_floor_jump(p_start, p_yaw, length)
	elif p_type == SegmentType.LOW_FLOOR_JUMP:
		_build_low_floor_jump(p_start, p_yaw, length)
	elif p_type == SegmentType.SPLIT_UP_DOWN:
		_build_split_up_down(p_start, p_yaw, length, substeps)
	elif p_start.y > base_floor_y + 0.05:
		_build_elevated_floor_deck(p_start, p_yaw, p_type, length, radius, delta_yaw, substeps)

	if add_checkpoint:
		var mid: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, 0.5, base_floor_y)
		_build_checkpoint_arch(mid["pos"], mid["yaw"], _half_width_at(p_type, 0.5))

	_build_overhead_lights(p_start, p_yaw, p_type, length, radius, delta_yaw)

	var hazard_prob: float = p_hazard_chance if p_hazard_chance >= 0.0 else 0.34
	var allow_hazards: bool = (
		not _is_safe
		and (
			p_type == SegmentType.STRAIGHT
			or p_type == SegmentType.WIDE_PLAZA
			or p_type == SegmentType.NARROW_CORRIDOR
			or p_type == SegmentType.NARROW_CURVE_LEFT_45
			or p_type == SegmentType.NARROW_CURVE_RIGHT_45
			or p_type == SegmentType.CURVE_LEFT_45
			or p_type == SegmentType.CURVE_RIGHT_45
			or p_type == SegmentType.CURVE_LEFT_90
			or p_type == SegmentType.CURVE_RIGHT_90
		)
	)
	if allow_hazards and randf() < hazard_prob:
		_populate_hazards(p_start, p_yaw, p_type, length, radius, delta_yaw, hazard_prob)

	if not _is_safe:
		_spawn_mystery_pickups(p_start, p_yaw, p_type, length, radius, delta_yaw)


func _spawn_mystery_pickups(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float
) -> void:
	var eligible: bool = (
		p_type == SegmentType.STRAIGHT
		or p_type == SegmentType.WIDE_PLAZA
		or p_type == SegmentType.NARROW_CORRIDOR
		or p_type == SegmentType.NARROW_CURVE_LEFT_45
		or p_type == SegmentType.NARROW_CURVE_RIGHT_45
		or p_type == SegmentType.CURVE_LEFT_45
		or p_type == SegmentType.CURVE_RIGHT_45
		or p_type == SegmentType.CURVE_LEFT_90
		or p_type == SegmentType.CURVE_RIGHT_90
		or p_type == SegmentType.CURVE_RAIL_LEFT
		or p_type == SegmentType.CURVE_RAIL_RIGHT
		or p_type == SegmentType.SPLIT_UP_DOWN
		or p_type == SegmentType.JUMP_STRAIGHT
		or p_type == SegmentType.LOW_SLIDE_LEFT
		or p_type == SegmentType.LOW_SLIDE_RIGHT
	)
	if not eligible:
		return
	var t_list: Array[float] = [0.36]
	if p_type == SegmentType.WIDE_PLAZA or p_type == SegmentType.CURVE_LEFT_90 or p_type == SegmentType.CURVE_RIGHT_90 or p_type == SegmentType.SPLIT_UP_DOWN:
		t_list = [0.30, 0.72]
	for idx: int in range(t_list.size()):
		var t: float = t_list[idx]
		var s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t, base_floor_y)
		var yaw: float = float(s["yaw"])
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var lat: float = (-1.6 if idx % 2 == 0 else 1.6) if p_type != SegmentType.WIDE_PLAZA else (-2.2 if idx == 0 else 2.2)
		if p_type == SegmentType.SPLIT_UP_DOWN:
			lat = -2.2 if idx == 0 else 2.2
		var pu := MYSTERY_POWERUP_SCENE.instantiate() as Area3D
		pu.position = (s["pos"] as Vector3) + right * lat + Vector3(0.0, 0.82, 0.0)
		add_child(pu)


func _half_width_at(p_type: SegmentType, t: float) -> float:
	if p_type == SegmentType.WIDE_PLAZA:
		return 6.0 + 4.2 * sin(t * PI) # Swells wide up to 20.4m across
	if p_type == SegmentType.NARROW_CORRIDOR:
		return 6.0 - 2.35 * sin(t * PI) # Pinches tight down to 7.3m narrow aisle
	if p_type == SegmentType.NARROW_CURVE_LEFT_45 or p_type == SegmentType.NARROW_CURVE_RIGHT_45:
		return 6.0 - 2.0 * sin(t * PI) # Tight 8.0m curved choke point
	return 6.0


func _build_overhead_lights(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float
) -> void:
	var light_col: Color = Color(0.86, 0.78, 0.58, 1.0) if _stage_id == StageConfigScript.StageId.BACKROOMS else Color(0.78, 0.84, 0.92, 1.0)
	for t: float in [0.22, 0.72]:
		var s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t, base_floor_y)
		var pos: Vector3 = s["pos"]
		var omni := OmniLight3D.new()
		omni.light_color = light_col
		omni.light_energy = 1.70
		omni.omni_range = 14.0
		omni.omni_attenuation = 1.65
		omni.shadow_enabled = false
		omni.position = Vector3(pos.x, pos.y + 4.0, pos.z)
		add_child(omni)


func _build_cubicle_barriers(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float,
	substeps: int,
	player_ref: Node3D
) -> void:
	for i: int in range(substeps):
		var t0: float = float(i) / float(substeps)
		var t1: float = float(i + 1) / float(substeps)
		var s0: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t0, base_floor_y)
		var s1: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t1, base_floor_y)

		var p0: Vector3 = s0["pos"]
		var y0: float = s0["yaw"]
		var p1: Vector3 = s1["pos"]
		var y1: float = s1["yaw"]

		var r0: Vector3 = Vector3(cos(y0), 0.0, -sin(y0))
		var r1: Vector3 = Vector3(cos(y1), 0.0, -sin(y1))
		var hw0: float = _half_width_at(p_type, t0)
		var hw1: float = _half_width_at(p_type, t1)

		for side: float in [-1.0, 1.0]:
			var e0: Vector3 = p0 + r0 * (hw0 * side)
			var e1: Vector3 = p1 + r1 * (hw1 * side)
			_create_barrier_panel(e0, e1, side, i, p_type, player_ref)


func _create_barrier_panel(
	e0: Vector3,
	e1: Vector3,
	side: float,
	bay_idx: int,
	p_type: SegmentType,
	player_ref: Node3D
) -> void:
	var seg: Vector3 = e1 - e0
	var seg_len: float = Vector2(seg.x, seg.z).length() + 0.45
	var mid: Vector3 = (e0 + e1) * 0.5
	var wall_yaw: float = atan2(-seg.x, -seg.z)

	var body := StaticBody3D.new()
	body.collision_layer = 16 # Layer 5: TrackWalls
	body.collision_mask = 0
	body.position = mid
	body.rotation = Vector3(0.0, wall_yaw, 0.0)
	add_child(body)

	# Continuous invisible racing guardrail collider
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var is_drop_seg: bool = (
		p_type == SegmentType.BALCONY_WINDOW_DROP
		or p_type == SegmentType.SIDE_WINDOW_DROP_LEFT
		or p_type == SegmentType.SIDE_WINDOW_DROP_RIGHT
	)
	shape.size = Vector3(0.32, 5.6, seg_len)
	col.shape = shape
	if is_drop_seg:
		col.position = Vector3(0.0, 2.5 - mid.y, 0.0)
	else:
		col.position = Vector3(0.0, 2.5, 0.0)
	body.add_child(col)

	if p_type == SegmentType.LOW_SLIDE_LEFT or p_type == SegmentType.LOW_SLIDE_RIGHT:
		_build_low_slide_rail(body, seg_len, side)
		return
	if is_drop_seg and bay_idx < 3:
		_build_balcony_railing(body, seg_len)
		return
	if is_drop_seg and mid.y > base_floor_y + 0.05:
		body.position.y = base_floor_y
		col.position = Vector3(0.0, 2.5, 0.0)

	match _stage_id:
		StageConfigScript.StageId.RETRO_90S:
			_build_retro_cubicle_bay(body, seg_len, side, player_ref)
		StageConfigScript.StageId.BACKROOMS:
			_build_backrooms_bay(body, seg_len, side, bay_idx, player_ref)
		_:
			_build_corporate_cubicle_bay(body, seg_len, side, player_ref)


func _build_corporate_cubicle_bay(body: StaticBody3D, seg_len: float, side: float, player_ref: Node3D) -> void:
	var wall_h: float = 1.22
	var front_len: float = seg_len * 0.68
	var front_center_z: float = -seg_len * 0.16

	# Trackside front grey wall (leaves ~1.25m open entrance gap)
	var front_wall := MeshInstance3D.new()
	var fw_mesh := BoxMesh.new()
	fw_mesh.size = Vector3(0.14, wall_h, front_len)
	front_wall.mesh = fw_mesh
	front_wall.material_override = MAT_CUBICLE
	front_wall.position = Vector3(0.0, wall_h * 0.5, front_center_z)
	body.add_child(front_wall)

	var front_cap := MeshInstance3D.new()
	var fc_mesh := BoxMesh.new()
	fc_mesh.size = Vector3(0.17, 0.045, front_len)
	front_cap.mesh = fc_mesh
	front_cap.material_override = MAT_CHROME
	front_cap.position = Vector3(0.0, wall_h + 0.02, front_center_z)
	body.add_child(front_cap)

	var door_post := MeshInstance3D.new()
	var dp_mesh := BoxMesh.new()
	dp_mesh.size = Vector3(0.17, wall_h + 0.04, 0.07)
	door_post.mesh = dp_mesh
	door_post.material_override = MAT_CHROME
	door_post.position = Vector3(0.0, (wall_h + 0.04) * 0.5, front_center_z + front_len * 0.5)
	body.add_child(door_post)

	# Side divider grey wall
	var div_mi := MeshInstance3D.new()
	var div_mesh := BoxMesh.new()
	div_mesh.size = Vector3(2.58, wall_h, 0.14)
	div_mi.mesh = div_mesh
	div_mi.material_override = MAT_CUBICLE
	div_mi.position = Vector3(side * 1.28, wall_h * 0.5, -seg_len * 0.46)
	body.add_child(div_mi)

	var div_cap := MeshInstance3D.new()
	var dc_mesh := BoxMesh.new()
	dc_mesh.size = Vector3(2.58, 0.045, 0.17)
	div_cap.mesh = dc_mesh
	div_cap.material_override = MAT_CHROME
	div_cap.position = Vector3(side * 1.28, wall_h + 0.02, -seg_len * 0.46)
	body.add_child(div_cap)

	# Continuous back grey spine
	var back_wall := MeshInstance3D.new()
	var bw_mesh := BoxMesh.new()
	bw_mesh.size = Vector3(0.14, wall_h, seg_len)
	back_wall.mesh = bw_mesh
	back_wall.material_override = MAT_CUBICLE
	back_wall.position = Vector3(side * 2.55, wall_h * 0.5, 0.0)
	body.add_child(back_wall)

	var back_cap := MeshInstance3D.new()
	var bc_mesh := BoxMesh.new()
	bc_mesh.size = Vector3(0.17, 0.045, seg_len)
	back_cap.mesh = bc_mesh
	back_cap.material_override = MAT_CHROME
	back_cap.position = Vector3(side * 2.55, wall_h + 0.02, 0.0)
	body.add_child(back_cap)

	# L-shaped wooden desk
	var desk_main := MeshInstance3D.new()
	var dm_mesh := BoxMesh.new()
	dm_mesh.size = Vector3(0.74, 0.06, 1.95)
	desk_main.mesh = dm_mesh
	desk_main.material_override = MAT_WOOD
	desk_main.position = Vector3(side * 0.52, 0.74, -0.35)
	body.add_child(desk_main)

	var desk_return := MeshInstance3D.new()
	var dr_mesh := BoxMesh.new()
	dr_mesh.size = Vector3(1.15, 0.06, 0.70)
	desk_return.mesh = dr_mesh
	desk_return.material_override = MAT_WOOD
	desk_return.position = Vector3(side * 1.38, 0.74, -1.18)
	body.add_child(desk_return)

	for lz: float in [-1.18, 0.50]:
		var leg := MeshInstance3D.new()
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.62, 0.72, 0.07)
		leg.mesh = leg_mesh
		leg.material_override = MAT_CHROME
		leg.position = Vector3(side * 0.52, 0.36, lz)
		body.add_child(leg)

	var mon_facing: float = -90.0 if side < 0.0 else 90.0
	for m_idx: int in range(2):
		var mz: float = -0.74 + float(m_idx) * 0.62
		var m_angle: float = 16.0 if m_idx == 0 else -16.0
		var mon_group := Node3D.new()
		mon_group.position = Vector3(side * 0.36, 0.77, mz)
		mon_group.rotation_degrees.y = mon_facing + m_angle * side
		body.add_child(mon_group)

		var stand := MeshInstance3D.new()
		var st_mesh := BoxMesh.new()
		st_mesh.size = Vector3(0.06, 0.22, 0.08)
		stand.mesh = st_mesh
		stand.material_override = MAT_CHROME
		stand.position = Vector3(0.0, 0.11, 0.02)
		mon_group.add_child(stand)

		var bezel := MeshInstance3D.new()
		var bz_mesh := BoxMesh.new()
		bz_mesh.size = Vector3(0.58, 0.34, 0.03)
		bezel.mesh = bz_mesh
		bezel.material_override = MAT_LEATHER
		bezel.position = Vector3(0.0, 0.32, 0.0)
		mon_group.add_child(bezel)

		var screen := MeshInstance3D.new()
		var sc_mesh := QuadMesh.new()
		sc_mesh.size = Vector2(0.54, 0.30)
		screen.mesh = sc_mesh
		screen.material_override = MAT_SPREADSHEET
		screen.position = Vector3(0.0, 0.32, -0.017)
		screen.rotation_degrees.y = 180.0
		mon_group.add_child(screen)

	var kb := MeshInstance3D.new()
	var kb_mesh := BoxMesh.new()
	kb_mesh.size = Vector3(0.18, 0.02, 0.44)
	kb.mesh = kb_mesh
	kb.material_override = MAT_LEATHER
	kb.position = Vector3(side * 0.70, 0.78, -0.44)
	body.add_child(kb)

	var papers := MeshInstance3D.new()
	var pp_mesh := BoxMesh.new()
	pp_mesh.size = Vector3(0.24, 0.04, 0.30)
	papers.mesh = pp_mesh
	papers.material_override = MAT_PAPER
	papers.position = Vector3(side * 1.32, 0.79, -1.16)
	papers.rotation_degrees.y = 14.0
	body.add_child(papers)

	var mug := MUG_TS_SCENE.instantiate() as Node3D
	mug.position = Vector3(side * 0.68, 0.77, 0.24)
	mug.scale = Vector3.ONE * 1.3
	body.add_child(mug)

	if randf() < 0.4:
		var lamp := LAMP_DESK_SCENE.instantiate() as Node3D
		lamp.position = Vector3(side * 0.42, 0.77, 0.46)
		lamp.scale = Vector3.ONE * 0.85
		body.add_child(lamp)

	_maybe_spawn_npc(body, seg_len, side, player_ref, CHAIR_MODEL_SCENE)


func _build_retro_cubicle_bay(body: StaticBody3D, seg_len: float, side: float, player_ref: Node3D) -> void:
	# Stage 2: Authentic 90s Office_Cubicle_Pack workstation + connected beige walls
	var ws := RETRO_WORKSTATION_SCENE.instantiate() as Node3D
	ws.position = Vector3(side * 1.05, 0.0, -0.25)
	ws.rotation_degrees.y = -90.0 if side < 0.0 else 90.0
	ws.scale = Vector3.ONE * 0.96
	body.add_child(ws)

	# Connected front partial cubicle wall (2 x 1.2m = 2.4m, leaving open entrance at +Z)
	for wi: int in range(2):
		var wall := RETRO_WALL_120_SCENE.instantiate() as Node3D
		wall.position = Vector3(0.0, 0.0, -seg_len * 0.34 + float(wi) * 1.2)
		wall.rotation_degrees.y = 90.0
		wall.scale = Vector3(1.0, 0.85, 1.0)
		body.add_child(wall)

	var post := RETRO_POST_SCENE.instantiate() as Node3D
	post.position = Vector3(0.0, 0.0, -seg_len * 0.34 + 1.82)
	post.scale = Vector3(1.0, 0.85, 1.0)
	body.add_child(post)

	# Back spine panels connecting retro cubicles
	for bi: int in range(3):
		var bwall := RETRO_WALL_120_SCENE.instantiate() as Node3D
		bwall.position = Vector3(side * 2.25, 0.0, -seg_len * 0.35 + float(bi) * 1.2)
		bwall.rotation_degrees.y = 90.0
		bwall.scale = Vector3(1.0, 0.85, 1.0)
		body.add_child(bwall)

	_maybe_spawn_npc(body, seg_len, side, player_ref, null)


func _build_backrooms_bay(
	body: StaticBody3D,
	seg_len: float,
	side: float,
	bay_idx: int,
	player_ref: Node3D
) -> void:
	# Stage 3: Backrooms Vol2 GLB modular yellow-wallpaper corridors & half-walls
	var wall_node: Node3D
	if bay_idx % 3 == 0:
		wall_node = BR_WALL_DOOR_SCENE.instantiate() as Node3D
	elif bay_idx % 3 == 1:
		wall_node = BR_HALFWALL_SCENE.instantiate() as Node3D
	else:
		wall_node = (BR_WALL_VENT_SCENE if randf() < 0.5 else BR_WALL_UTILITY_SCENE).instantiate() as Node3D

	wall_node.position = Vector3(0.0, 0.0, 0.0)
	wall_node.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
	wall_node.scale = Vector3(seg_len / 4.0, 1.25, 1.0)
	body.add_child(wall_node)

	# Outer backrooms alcove wall & utility details behind the partition
	var back_wall := BR_WALL_STRAIGHT_SCENE.instantiate() as Node3D
	back_wall.position = Vector3(side * 3.2, 0.0, 0.0)
	back_wall.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
	back_wall.scale = Vector3(seg_len / 4.0, 1.25, 1.0)
	body.add_child(back_wall)

	if bay_idx % 2 == 0:
		var elec := BR_ELEC_BOX_SCENE.instantiate() as Node3D
		elec.position = Vector3(side * 3.05, 1.4, 0.0)
		elec.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
		body.add_child(elec)

	# Occasional cheering office worker lost in the Backrooms doorway!
	if bay_idx % 3 == 0 and randf() < 0.55:
		var npc := NPC_SCENE.instantiate() as Node3D
		npc.position = Vector3(side * 0.85, 0.0, 0.0)
		npc.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
		body.add_child(npc)
		npc.configure(NPC_SCRIPT.BehaviorMode.CHEERING, player_ref)


func _maybe_spawn_npc(
	body: StaticBody3D,
	seg_len: float,
	side: float,
	player_ref: Node3D,
	chair_scene: PackedScene
) -> void:
	if randf() >= 0.60:
		return
	var npc := NPC_SCENE.instantiate() as Node3D
	var is_working: bool = randf() < 0.70
	if is_working:
		if chair_scene != null:
			var chair_prop := chair_scene.instantiate() as Node3D
			chair_prop.position = Vector3(side * 1.34, 0.0, -0.42)
			chair_prop.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
			body.add_child(chair_prop)

		npc.position = Vector3(side * 1.28, 0.0, -0.42)
		npc.rotation_degrees.y = -90.0 if side < 0.0 else 90.0
		body.add_child(npc)
		npc.configure(NPC_SCRIPT.BehaviorMode.WORKING, player_ref)
	else:
		npc.position = Vector3(side * 0.95, 0.0, seg_len * 0.32)
		npc.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
		body.add_child(npc)
		npc.configure(NPC_SCRIPT.BehaviorMode.CHEERING, player_ref)


func _build_turn_chevrons(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float
) -> void:
	for t: float in [0.12, 0.42, 0.72]:
		var s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t, base_floor_y)
		var pos: Vector3 = s["pos"]
		var yaw: float = s["yaw"]

		var arrow := Node3D.new()
		arrow.position = Vector3(pos.x, pos.y + 0.025, pos.z)
		arrow.rotation = Vector3(0.0, yaw + signf(delta_yaw) * 0.25, 0.0)
		add_child(arrow)

		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.28, 0.02, 1.6)
			bar.mesh = bm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.52, 0.0, 0.0)
			bar.rotation_degrees.y = arm * 34.0
			arrow.add_child(bar)


func _build_plaza_island(mid_pos: Vector3, yaw: float) -> void:
	var island := Node3D.new()
	island.position = mid_pos
	island.rotation = Vector3(0.0, yaw, 0.0)
	add_child(island)

	if _stage_id == StageConfigScript.StageId.BACKROOMS:
		var pillar := BR_PILLAR_VAR_SCENE.instantiate() as Node3D
		pillar.scale = Vector3(2.2, 1.25, 2.2)
		island.add_child(pillar)
	elif _stage_id == StageConfigScript.StageId.RETRO_90S:
		var ws := RETRO_WORKSTATION_SCENE.instantiate() as Node3D
		ws.scale = Vector3.ONE * 1.1
		island.add_child(ws)
	else:
		var table := TABLE_SCENE.instantiate() as Node3D
		table.scale = Vector3.ONE * 1.65
		island.add_child(table)

		var plant := PLANT_TS_SCENE.instantiate() as Node3D
		plant.position = Vector3(0.0, 0.81, 0.0)
		plant.scale = Vector3.ONE * 1.05
		island.add_child(plant)

		for side: float in [-1.0, 1.0]:
			var chair := ARMCHAIR_PH_SCENE.instantiate() as Node3D
			chair.position = Vector3(side * 2.0, 0.0, 0.0)
			chair.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
			chair.scale = Vector3.ONE * 1.15
			island.add_child(chair)

	var hazard := Area3D.new()
	hazard.set_script(HAZARD_SCRIPT)
	hazard.set("is_heavy", true)
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.4
	cyl.height = 1.8
	col.shape = cyl
	col.position = Vector3(0.0, 0.9, 0.0)
	hazard.add_child(col)
	island.add_child(hazard)


func _build_checkpoint_arch(pos: Vector3, yaw: float, half_w: float = 6.0) -> void:
	var gate := Area3D.new()
	gate.set_script(CHECKPOINT_SCRIPT)
	gate.position = pos
	gate.rotation = Vector3(0.0, yaw, 0.0)
	add_child(gate)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half_w * 2.0 - 0.4, 3.2, 1.4)
	col.shape = box
	col.position = Vector3(0.0, 1.6, 0.0)
	gate.add_child(col)

	var post_x: float = half_w - 0.55
	for side: float in [-post_x, post_x]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.3, 3.4, 0.3)
		post.mesh = pm
		post.material_override = MAT_CHEVRON
		post.position = Vector3(side, 1.7, 0.0)
		gate.add_child(post)

	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half_w * 2.0 - 0.8, 0.32, 0.25)
	banner.mesh = bm
	banner.material_override = MAT_CHEVRON
	banner.position = Vector3(0.0, 3.35, 0.0)
	gate.add_child(banner)


func _build_low_slide_rail(body: StaticBody3D, seg_len: float, side: float) -> void:
	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.24, 1.06, seg_len)
	rail.mesh = rm
	rail.material_override = MAT_SLIDE
	rail.position = Vector3(0.0, 0.53, 0.0)
	body.add_child(rail)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.28, 0.07, seg_len)
	cap.mesh = cm
	cap.material_override = MAT_CHROME
	cap.position = Vector3(0.0, 1.08, 0.0)
	body.add_child(cap)

	var glow := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.06, 0.08, seg_len)
	glow.mesh = gm
	glow.material_override = MAT_CHEVRON
	glow.position = Vector3(-side * 0.13, 0.96, 0.0)
	body.add_child(glow)


func _get_stage_floor_mat() -> Material:
	match _stage_id:
		StageConfigScript.StageId.RETRO_90S:
			return MAT_FLOOR_90S
		StageConfigScript.StageId.BACKROOMS:
			return MAT_FLOOR_BACKROOMS
		_:
			return MAT_FLOOR_CORP


func _build_jump_ramp(pos: Vector3, yaw: float) -> void:
	var ramp_root := Node3D.new()
	ramp_root.position = pos
	ramp_root.rotation = Vector3(0.0, yaw, 0.0)
	add_child(ramp_root)

	var slope_angle: float = atan2(0.92, 4.6)
	var wedge_body := StaticBody3D.new()
	wedge_body.collision_layer = 8 # Floor
	wedge_body.collision_mask = 0
	wedge_body.position = Vector3(0.0, 0.295, 0.0)
	wedge_body.rotation = Vector3(slope_angle, 0.0, 0.0)
	ramp_root.add_child(wedge_body)

	var col := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(3.8, 0.30, 4.70)
	col.shape = ramp_box
	wedge_body.add_child(col)
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(3.8, 0.10, 4.70)
	deck.mesh = dm
	deck.material_override = _get_stage_floor_mat()
	deck.position = Vector3(0.0, 0.42, 0.0)
	deck.rotation = Vector3(slope_angle, 0.0, 0.0)
	ramp_root.add_child(deck)

	var back_wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.8, 0.92, 0.16)
	back_wall.mesh = bm
	back_wall.material_override = MAT_CHROME
	back_wall.position = Vector3(0.0, 0.46, -2.22)
	ramp_root.add_child(back_wall)

	for rx: float in [-1.84, 1.84]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.12, 0.18, 4.70)
		rail.mesh = rm
		rail.material_override = MAT_HAZARD_YELLOW
		rail.position = Vector3(rx, 0.48, 0.0)
		rail.rotation = Vector3(slope_angle, 0.0, 0.0)
		ramp_root.add_child(rail)

	for cz: float in [1.1, 0.0, -1.1]:
		var chev := Node3D.new()
		var cy: float = 0.48 + (-cz / 4.6) * 0.92
		chev.position = Vector3(0.0, cy + 0.02, cz)
		chev.rotation = Vector3(slope_angle, 0.0, 0.0)
		ramp_root.add_child(chev)
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var barm := BoxMesh.new()
			barm.size = Vector3(0.24, 0.03, 1.05)
			bar.mesh = barm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.40, 0.0, 0.0)
			bar.rotation_degrees.y = arm * 34.0
			chev.add_child(bar)

	var trigger := Area3D.new()
	trigger.set_script(JUMP_RAMP_SCRIPT)
	trigger.set("jump_velocity", 9.0)
	trigger.set("forward_boost", 5.5)
	trigger.position = Vector3(0.0, 0.98, -1.75)
	ramp_root.add_child(trigger)

	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(3.8, 1.35, 1.35)
	tcol.shape = tbox
	trigger.add_child(tcol)


func _build_low_slide_deck(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float,
	substeps: int
) -> void:
	var bank_sign: float = 1.0 if delta_yaw > 0.0 else -1.0
	var half_w: float = 5.9
	for i: int in range(substeps):
		var t0: float = float(i) / float(substeps)
		var t1: float = float(i + 1) / float(substeps)
		var s0: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t0, base_floor_y)
		var s1: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t1, base_floor_y)

		var p0: Vector3 = s0["pos"]
		var p1: Vector3 = s1["pos"]
		var y0_yaw: float = s0["yaw"]
		var y1_yaw: float = s1["yaw"]
		var lift0: float = 0.0 if i == 0 else 0.48
		var lift1: float = 0.0 if i == substeps - 1 else 0.48
		p0.y = maxf(p0.y, base_floor_y + lift0)
		p1.y = maxf(p1.y, base_floor_y + lift1)

		var bank0_deg: float = bank_sign * (0.0 if i == 0 else 4.5)
		var bank1_deg: float = bank_sign * (0.0 if i == substeps - 1 else 4.5)
		var dy0: float = sin(deg_to_rad(bank0_deg)) * half_w
		var dy1: float = sin(deg_to_rad(bank1_deg)) * half_w

		var r0: Vector3 = Vector3(cos(y0_yaw), 0.0, -sin(y0_yaw)) * half_w
		var r1: Vector3 = Vector3(cos(y1_yaw), 0.0, -sin(y1_yaw)) * half_w

		var l0_top := p0 - r0 + Vector3(0.0, -dy0, 0.0)
		var r0_top := p0 + r0 + Vector3(0.0, dy0, 0.0)
		var l1_top := p1 - r1 + Vector3(0.0, -dy1, 0.0)
		var r1_top := p1 + r1 + Vector3(0.0, dy1, 0.0)

		var col_body := StaticBody3D.new()
		col_body.collision_layer = 8
		col_body.collision_mask = 0
		add_child(col_body)

		var col := CollisionShape3D.new()
		var prism := ConvexPolygonShape3D.new()
		prism.points = PackedVector3Array([
			l0_top, r0_top, l1_top, r1_top,
			l0_top - Vector3(0.0, 0.25, 0.0),
			r0_top - Vector3(0.0, 0.25, 0.0),
			l1_top - Vector3(0.0, 0.25, 0.0),
			r1_top - Vector3(0.0, 0.25, 0.0),
		])
		col.shape = prism
		col_body.add_child(col)

		var seg: Vector3 = p1 - p0
		var horiz_len: float = Vector2(seg.x, seg.z).length()
		var slab_len: float = horiz_len + 0.16
		var seg_yaw: float = atan2(-seg.x, -seg.z)
		var slope_pitch: float = atan2(seg.y, maxf(horiz_len, 0.01))
		var bank_deg: float = (bank0_deg + bank1_deg) * 0.5
		var deck_basis := Basis.from_euler(Vector3(slope_pitch, seg_yaw, deg_to_rad(bank_deg)))
		var mid: Vector3 = (p0 + p1) * 0.5

		var vis_root := Node3D.new()
		vis_root.position = mid + deck_basis.y * -0.09
		vis_root.basis = deck_basis
		add_child(vis_root)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(11.8, 0.18, slab_len)
		mi.mesh = bm
		mi.material_override = _get_stage_floor_mat()
		vis_root.add_child(mi)

		for sx: float in [-2.6, 2.6]:
			var strip := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.22, 0.03, slab_len * 0.85)
			strip.mesh = sm
			strip.material_override = MAT_CHEVRON
			strip.position = Vector3(sx, 0.10, 0.0)
			vis_root.add_child(strip)

		var zone := Area3D.new()
		zone.set_script(SLIDE_ZONE_SCRIPT)
		zone.set("flow_yaw", seg_yaw)
		zone.set("bank_deg", bank_deg)
		zone.position = mid + Vector3(0.0, 1.0, 0.0)
		zone.rotation = Vector3(0.0, seg_yaw, 0.0)
		add_child(zone)

		var zcol := CollisionShape3D.new()
		var zbox := BoxShape3D.new()
		zbox.size = Vector3(11.6, 2.2, slab_len)
		zcol.shape = zbox
		zone.add_child(zcol)


func _build_mezzanine_ramp(
	p_start: Vector3,
	p_yaw: float,
	_p_type: SegmentType,
	length: float,
	_radius: float,
	_delta_yaw: float,
	substeps: int
) -> void:
	var target_y: float = base_floor_y + 1.65
	var dy: float = target_y - p_start.y
	var slope_pitch: float = atan2(dy, length)
	var ramp_len: float = sqrt(length * length + dy * dy)
	var fwd: Vector3 = Vector3(-sin(p_yaw), 0.0, -cos(p_yaw))
	var mid: Vector3 = p_start + fwd * (length * 0.5)
	mid.y = (p_start.y + target_y) * 0.5
	var deck_basis := Basis.from_euler(Vector3(slope_pitch, p_yaw, 0.0))

	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.position = mid + deck_basis.y * -0.14
	body.basis = deck_basis
	add_child(body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(11.8, 0.28, ramp_len)
	col.shape = box
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(11.8, 0.28, ramp_len)
	mi.mesh = bm
	mi.material_override = _get_stage_floor_mat()
	body.add_child(mi)

	for i: int in range(substeps):
		if i % 2 != 0:
			continue
		var z_local: float = ((float(i) + 0.5) / float(substeps) - 0.5) * -ramp_len
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var barm := BoxMesh.new()
			barm.size = Vector3(0.28, 0.03, 1.2)
			bar.mesh = barm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.45, 0.15, z_local)
			bar.rotation_degrees.y = arm * 34.0
			body.add_child(bar)


func _build_down_stairs(p_start: Vector3, p_yaw: float, _length: float) -> void:
	var stairs_root := Node3D.new()
	stairs_root.position = Vector3(p_start.x, base_floor_y, p_start.z)
	stairs_root.rotation = Vector3(0.0, p_yaw, 0.0)
	add_child(stairs_root)

	var top_y: float = maxf(p_start.y - base_floor_y, 1.35)

	# Top flat landing (z: 0.0 to -2.5)
	var top_body := StaticBody3D.new()
	top_body.collision_layer = 8
	top_body.collision_mask = 0
	top_body.position = Vector3(0.0, top_y - 0.12, -1.25)
	stairs_root.add_child(top_body)

	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(11.8, 0.24, 2.50)
	tcol.shape = tbox
	top_body.add_child(tcol)

	var tmi := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(11.8, 0.24, 2.50)
	tmi.mesh = tm
	tmi.material_override = MAT_STAIR_TREAD
	top_body.add_child(tmi)

	# Smooth sloped invisible ramp collider for the 18.5m staircase (z: -2.5 to -21.0)
	var stair_len: float = 18.5
	var slope_pitch: float = atan2(-top_y, stair_len)
	var slope_len: float = sqrt(stair_len * stair_len + top_y * top_y)

	var stair_body := StaticBody3D.new()
	stair_body.collision_layer = 8
	stair_body.collision_mask = 0
	stair_body.position = Vector3(0.0, top_y * 0.5 - 0.12, -11.75)
	stair_body.rotation = Vector3(slope_pitch, 0.0, 0.0)
	stairs_root.add_child(stair_body)

	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(11.8, 0.24, slope_len)
	scol.shape = sbox
	stair_body.add_child(scol)

	# 24 crisp visual stair steps + yellow non-slip nosing strips
	var step_count: int = 24
	var step_depth: float = stair_len / float(step_count)
	var step_drop: float = top_y / float(step_count)
	for k: int in range(step_count):
		var step_y_top: float = top_y - float(k + 1) * step_drop
		var step_z: float = -2.5 - (float(k) + 0.5) * step_depth

		var tread := MeshInstance3D.new()
		var trm := BoxMesh.new()
		trm.size = Vector3(11.8, step_drop + 0.16, step_depth + 0.06)
		tread.mesh = trm
		tread.material_override = MAT_STAIR_TREAD
		tread.position = Vector3(0.0, step_y_top - (step_drop + 0.16) * 0.5, step_z)
		stairs_root.add_child(tread)

		var nosing := MeshInstance3D.new()
		var nm := BoxMesh.new()
		nm.size = Vector3(11.4, 0.026, 0.085)
		nosing.mesh = nm
		nosing.material_override = MAT_HAZARD_YELLOW
		nosing.position = Vector3(0.0, step_y_top + 0.005, step_z - step_depth * 0.44)
		stairs_root.add_child(nosing)

	# Chrome staircase handrails on both edges
	for sx: float in [-5.65, 5.65]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.09, 0.09, slope_len)
		rail.mesh = rm
		rail.material_override = MAT_CHROME
		rail.position = Vector3(sx, top_y * 0.5 + 0.85, -11.75)
		rail.rotation = Vector3(slope_pitch, 0.0, 0.0)
		stairs_root.add_child(rail)

	# Bottom landing visual pad (z: -21.0 to -24.0)
	var bot_mi := MeshInstance3D.new()
	var botm := BoxMesh.new()
	botm.size = Vector3(11.8, 0.03, 3.1)
	bot_mi.mesh = botm
	bot_mi.material_override = MAT_STAIR_TREAD
	bot_mi.position = Vector3(0.0, 0.015, -22.5)
	stairs_root.add_child(bot_mi)

	# Trigger zone across the staircase for hilarious bouncing animation + slowdown
	var zone := Area3D.new()
	zone.set_script(STAIR_ZONE_SCRIPT)
	zone.position = Vector3(0.0, top_y * 0.5 + 0.9, -11.75)
	stairs_root.add_child(zone)

	var zcol := CollisionShape3D.new()
	var zbox := BoxShape3D.new()
	zbox.size = Vector3(11.6, 2.4, stair_len)
	zcol.shape = zbox
	zone.add_child(zcol)


func _build_elevated_floor_deck(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float,
	substeps: int
) -> void:
	for i: int in range(substeps):
		var t0: float = float(i) / float(substeps)
		var t1: float = float(i + 1) / float(substeps)
		var p0: Vector3 = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t0, base_floor_y)["pos"]
		var p1: Vector3 = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t1, base_floor_y)["pos"]
		var seg: Vector3 = p1 - p0
		var slab_len: float = Vector2(seg.x, seg.z).length() + 0.28
		var seg_yaw: float = atan2(-seg.x, -seg.z)
		var mid: Vector3 = (p0 + p1) * 0.5

		var body := StaticBody3D.new()
		body.collision_layer = 8
		body.collision_mask = 0
		body.position = Vector3(mid.x, mid.y - 0.10, mid.z)
		body.rotation = Vector3(0.0, seg_yaw, 0.0)
		add_child(body)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(11.8, 0.20, slab_len)
		col.shape = box
		body.add_child(col)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(11.8, 0.20, slab_len)
		mi.mesh = bm
		mi.material_override = _get_stage_floor_mat()
		body.add_child(mi)


func _build_balcony_railing(body: StaticBody3D, seg_len: float) -> void:
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.08, 1.05, seg_len)
	glass.mesh = gm
	glass.material_override = MAT_WINDOW_GLASS
	glass.position = Vector3(0.0, 0.525, 0.0)
	body.add_child(glass)

	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.14, 0.08, seg_len)
	rail.mesh = rm
	rail.material_override = MAT_CHROME
	rail.position = Vector3(0.0, 1.06, 0.0)
	body.add_child(rail)

	for pz: float in [-seg_len * 0.42, seg_len * 0.42]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.10, 1.08, 0.10)
		post.mesh = pm
		post.material_override = MAT_CHROME
		post.position = Vector3(0.0, 0.54, pz)
		body.add_child(post)


func _build_balcony_window_drop(p_start: Vector3, p_yaw: float, _length: float) -> void:
	var balc_root := Node3D.new()
	balc_root.position = Vector3(p_start.x, base_floor_y, p_start.z)
	balc_root.rotation = Vector3(0.0, p_yaw, 0.0)
	add_child(balc_root)

	var balc_y: float = maxf(p_start.y - base_floor_y, 1.65)
	var balc_len: float = 11.5

	# Elevated balcony floor slab (z: 0.0 to -11.5)
	var deck_body := StaticBody3D.new()
	deck_body.collision_layer = 8
	deck_body.collision_mask = 0
	deck_body.position = Vector3(0.0, balc_y - 0.12, -balc_len * 0.5)
	balc_root.add_child(deck_body)

	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(11.8, 0.24, balc_len)
	dcol.shape = dbox
	deck_body.add_child(dcol)

	var dmi := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(11.8, 0.24, balc_len)
	dmi.mesh = dm
	dmi.material_override = _get_stage_floor_mat()
	deck_body.add_child(dmi)

	# Support columns under balcony edge
	for px: float in [-5.65, 5.65]:
		var col_mesh := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.32, balc_y, 0.32)
		col_mesh.mesh = cm
		col_mesh.material_override = MAT_CHROME
		col_mesh.position = Vector3(px, balc_y * 0.5, -balc_len + 0.2)
		balc_root.add_child(col_mesh)

	# Glowing floor arrows directing through the balcony window
	for cz: float in [-3.5, -7.5]:
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.28, 0.03, 1.4)
			bar.mesh = bm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.45, balc_y + 0.02, cz)
			bar.rotation_degrees.y = arm * 34.0
			balc_root.add_child(bar)

	# Glass Window Ceiling / Skylight Canopy overhead (z: -0.5 to -11.2, y = balc_y + 2.65)
	var ceil_h: float = 2.65
	var ceil_y: float = balc_y + ceil_h
	var sky_glass := MeshInstance3D.new()
	var sgm := BoxMesh.new()
	sgm.size = Vector3(11.2, 0.05, 8.2)
	sky_glass.mesh = sgm
	sky_glass.material_override = MAT_WINDOW_GLASS
	sky_glass.position = Vector3(0.0, ceil_y, -4.6)
	balc_root.add_child(sky_glass)

	for rx: float in [-5.65, 5.65]:
		var srail := MeshInstance3D.new()
		var srm := BoxMesh.new()
		srm.size = Vector3(0.14, 0.14, 10.9)
		srail.mesh = srm
		srail.material_override = MAT_CHROME
		srail.position = Vector3(rx, ceil_y, -5.9)
		balc_root.add_child(srail)

	for rz: float in [-0.6, -4.2, -7.8, -11.2]:
		var beam := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(11.5, 0.12, 0.12)
		beam.mesh = rbm
		beam.material_override = MAT_CHROME
		beam.position = Vector3(0.0, ceil_y, rz)
		balc_root.add_child(beam)

	# Breakable front balcony window + shatterable front skylight pane at z = -11.2
	_spawn_window_wall(
		balc_root,
		Vector3(0.0, balc_y, -11.2),
		0.0,
		11.2,
		ceil_h,
		4.6,
		5.4,
		0.0,
		"BALCONY BREAK! +2s",
		true
	)

	# Lower floor landing target strips (z: -18.5 to -23.5, Y = 0.02)
	for lz: float in [-18.5, -22.5]:
		for arm: float in [-1.0, 1.0]:
			var lbar := MeshInstance3D.new()
			var lbm := BoxMesh.new()
			lbm.size = Vector3(0.32, 0.025, 1.6)
			lbar.mesh = lbm
			lbar.material_override = MAT_CHEVRON
			lbar.position = Vector3(arm * 0.55, 0.02, lz)
			lbar.rotation_degrees.y = arm * 34.0
			balc_root.add_child(lbar)


func _build_side_window_drop(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float
) -> void:
	var top_y: float = maxf(p_start.y, base_floor_y + 1.65)
	var half_w: float = 5.9
	# Build elevated curved floor up to the side-window break edge (substeps 0..2, t: 0.0 -> 0.42)
	var elev_steps: int = 3
	for i: int in range(elev_steps):
		var t0: float = (float(i) / float(elev_steps)) * 0.42
		var t1: float = (float(i + 1) / float(elev_steps)) * 0.42
		var s0: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t0, base_floor_y)
		var s1: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t1, base_floor_y)
		var p0: Vector3 = Vector3(s0["pos"].x, top_y, s0["pos"].z)
		var p1: Vector3 = Vector3(s1["pos"].x, top_y, s1["pos"].z)
		var r0: Vector3 = Vector3(cos(s0["yaw"]), 0.0, -sin(s0["yaw"])) * half_w
		var r1: Vector3 = Vector3(cos(s1["yaw"]), 0.0, -sin(s1["yaw"])) * half_w

		var col_body := StaticBody3D.new()
		col_body.collision_layer = 8
		col_body.collision_mask = 0
		add_child(col_body)

		var col := CollisionShape3D.new()
		var prism := ConvexPolygonShape3D.new()
		prism.points = PackedVector3Array([
			p0 - r0, p0 + r0, p1 - r1, p1 + r1,
			p0 - r0 - Vector3(0.0, 0.25, 0.0),
			p0 + r0 - Vector3(0.0, 0.25, 0.0),
			p1 - r1 - Vector3(0.0, 0.25, 0.0),
			p1 + r1 - Vector3(0.0, 0.25, 0.0),
		])
		col.shape = prism
		col_body.add_child(col)

		var seg: Vector3 = p1 - p0
		var slab_len: float = Vector2(seg.x, seg.z).length() + 0.14
		var seg_yaw: float = atan2(-seg.x, -seg.z)
		var mid: Vector3 = (p0 + p1) * 0.5
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(11.8, 0.22, slab_len)
		mi.mesh = bm
		mi.material_override = _get_stage_floor_mat()
		mi.position = Vector3(mid.x, top_y - 0.11, mid.z)
		mi.rotation = Vector3(0.0, seg_yaw, 0.0)
		add_child(mi)

	# Place the breakable side-turn window right at the drop ledge (t = 0.41)
	var edge_s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, 0.41, base_floor_y)
	var edge_pos: Vector3 = edge_s["pos"]
	edge_pos.y = top_y
	var edge_yaw: float = edge_s["yaw"]
	var turn_sign: float = 1.0 if delta_yaw > 0.0 else -1.0

	for px: float in [-5.65, 5.65]:
		var pr: Vector3 = Vector3(cos(edge_yaw), 0.0, -sin(edge_yaw)) * px
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.32, top_y - base_floor_y, 0.32)
		pillar.mesh = pm
		pillar.material_override = MAT_CHROME
		pillar.position = Vector3(edge_pos.x + pr.x, (top_y + base_floor_y) * 0.5, edge_pos.z + pr.z)
		pillar.rotation = Vector3(0.0, edge_yaw, 0.0)
		add_child(pillar)

	_spawn_window_wall(
		self,
		edge_pos,
		edge_yaw,
		11.4,
		2.65,
		4.4,
		5.2,
		22.0 * turn_sign,
		"SIDE WINDOW BREAK! +2s",
		false
	)

	# Glowing landing chevron strips on the lower side floor (base_floor_y + 0.02)
	for lt: float in [0.68, 0.86]:
		var ls: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, lt, base_floor_y)
		var lpos: Vector3 = ls["pos"]
		var arrow := Node3D.new()
		arrow.position = Vector3(lpos.x, base_floor_y + 0.02, lpos.z)
		arrow.rotation = Vector3(0.0, ls["yaw"], 0.0)
		add_child(arrow)
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.30, 0.025, 1.5)
			bar.mesh = bm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.52, 0.0, 0.0)
			bar.rotation_degrees.y = arm * 34.0
			arrow.add_child(bar)


func _spawn_window_wall(
	parent_node: Node3D,
	pos: Vector3,
	yaw: float,
	w: float,
	h: float,
	jump_vel: float,
	fwd_boost: float,
	side_turn_deg: float,
	banner_text: String,
	include_ceiling_glass: bool
) -> Area3D:
	var win := Area3D.new()
	win.set_script(BREAKABLE_WINDOW_SCRIPT)
	win.set("jump_velocity", jump_vel)
	win.set("forward_boost", fwd_boost)
	win.set("side_turn_deg", side_turn_deg)
	win.set("banner_text", banner_text)
	win.set("glass_width", w)
	win.set("glass_height", h)
	win.set("include_ceiling_glass", include_ceiling_glass)
	win.position = pos
	win.rotation = Vector3(0.0, yaw, 0.0)
	parent_node.add_child(win)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w + 0.4, h + 0.6, 1.5)
	col.shape = box
	col.position = Vector3(0.0, h * 0.5, 0.0)
	win.add_child(col)

	var intact := Node3D.new()
	win.add_child(intact)
	win.set("intact_root", intact)

	# 4 large architectural glass panes + chrome mullions
	var pane_w: float = w / 4.0
	for pi: int in range(4):
		var px: float = -w * 0.5 + (float(pi) + 0.5) * pane_w
		var pane := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(pane_w - 0.12, h - 0.12, 0.06)
		pane.mesh = pm
		pane.material_override = MAT_WINDOW_GLASS
		pane.position = Vector3(px, h * 0.5, 0.0)
		intact.add_child(pane)

	for mi: int in range(5):
		var mx: float = -w * 0.5 + float(mi) * pane_w
		var mullion := MeshInstance3D.new()
		var mm := BoxMesh.new()
		mm.size = Vector3(0.11, h, 0.14)
		mullion.mesh = mm
		mullion.material_override = MAT_CHROME
		mullion.position = Vector3(mx, h * 0.5, 0.0)
		intact.add_child(mullion)

	for ry: float in [0.06, h * 0.5, h]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w + 0.1, 0.10, 0.14)
		bar.mesh = bm
		bar.material_override = MAT_CHROME
		bar.position = Vector3(0.0, ry, 0.0)
		intact.add_child(bar)

	if include_ceiling_glass:
		var canopy := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(w, 0.06, 3.0)
		canopy.mesh = cm
		canopy.material_override = MAT_WINDOW_GLASS
		canopy.position = Vector3(0.0, h, 1.5)
		intact.add_child(canopy)

	# Glowing target frame accents so player sees the breakable window clearly
	for sx: float in [-2.0, 2.0]:
		var accent := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.14, h * 0.65, 0.12)
		accent.mesh = am
		accent.material_override = MAT_CHEVRON
		accent.position = Vector3(sx, h * 0.5, 0.04)
		intact.add_child(accent)
	return win


func _build_tall_jump_corridor(root: Node3D, total_len: float, min_y: float, max_y: float) -> void:
	var h: float = (max_y - min_y) + 7.5
	var mid_y: float = (min_y + max_y) * 0.5 + 3.0
	for side: float in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		wall.collision_layer = 16
		wall.collision_mask = 0
		wall.position = Vector3(side * 6.0, mid_y, -total_len * 0.5)
		root.add_child(wall)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.45, h, total_len + 0.6)
		col.shape = box
		wall.add_child(col)

		var glass := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.08, h * 0.72, total_len)
		glass.mesh = gm
		glass.material_override = MAT_WINDOW_GLASS
		glass.position = Vector3(-side * 0.08, -1.2, 0.0)
		wall.add_child(glass)


func _build_high_floor_jump(p_start: Vector3, p_yaw: float, length: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(p_start.x, 0.0, p_start.z)
	root.rotation = Vector3(0.0, p_yaw, 0.0)
	add_child(root)

	var old_y: float = p_start.y
	var new_y: float = old_y + FLOOR_JUMP_DELTA_Y
	_build_tall_jump_corridor(root, length, old_y, new_y)

	# 1. Entry runway (Z: 0 -> -4.0)
	var entry_body := StaticBody3D.new()
	entry_body.collision_layer = 8
	entry_body.collision_mask = 0
	entry_body.position = Vector3(0.0, old_y - 0.12, -2.0)
	root.add_child(entry_body)
	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(11.8, 0.24, 4.2)
	ecol.shape = ebox
	entry_body.add_child(ecol)
	var emi := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(11.8, 0.24, 4.2)
	emi.mesh = em
	emi.material_override = _get_stage_floor_mat()
	entry_body.add_child(emi)

	# 2. Full-Width 5x Higher Mega Ramp (Z: -4.0 -> -20.0, rise = 4.6m = 5 * 0.92m, width = 11.8m!)
	var ramp_run: float = 16.0
	var ramp_rise: float = 4.6
	var slope_angle: float = atan2(ramp_rise, ramp_run)
	var slab_len: float = sqrt(ramp_run * ramp_run + ramp_rise * ramp_rise)
	var ramp_thick: float = 0.40

	var ramp_body := StaticBody3D.new()
	ramp_body.collision_layer = 8
	ramp_body.collision_mask = 0
	ramp_body.position = Vector3(0.0, old_y + ramp_rise * 0.5 - ramp_thick * 0.5 * cos(slope_angle), -12.0)
	ramp_body.rotation = Vector3(slope_angle, 0.0, 0.0)
	root.add_child(ramp_body)

	var rcol := CollisionShape3D.new()
	var rbox := BoxShape3D.new()
	rbox.size = Vector3(11.8, ramp_thick, slab_len)
	rcol.shape = rbox
	ramp_body.add_child(rcol)

	var rmi := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(11.8, ramp_thick, slab_len)
	rmi.mesh = rm
	rmi.material_override = _get_stage_floor_mat()
	ramp_body.add_child(rmi)

	for rx: float in [-5.75, 5.75]:
		var rail := MeshInstance3D.new()
		var rlm := BoxMesh.new()
		rlm.size = Vector3(0.24, 0.32, slab_len)
		rail.mesh = rlm
		rail.material_override = MAT_HAZARD_YELLOW
		rail.position = Vector3(rx, 0.28, 0.0)
		ramp_body.add_child(rail)

	for cz: float in [5.5, 2.0, -1.5, -5.0]:
		var chev := Node3D.new()
		chev.position = Vector3(0.0, ramp_thick * 0.5 + 0.025, cz)
		ramp_body.add_child(chev)
		for arm: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var barm := BoxMesh.new()
			barm.size = Vector3(0.38, 0.03, 1.75)
			bar.mesh = barm
			bar.material_override = MAT_CHEVRON
			bar.position = Vector3(arm * 0.65, 0.0, 0.0)
			bar.rotation_degrees.y = arm * 34.0
			chev.add_child(bar)

	# Glowing launch arch at ramp lip (Z = -19.5)
	for sx: float in [-5.5, 5.5]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.32, 3.6, 0.32)
		post.mesh = pm
		post.material_override = MAT_CHROME
		post.position = Vector3(sx, old_y + ramp_rise + 1.8, -19.5)
		root.add_child(post)
	var arch_lbl := Label3D.new()
	arch_lbl.text = "UPPER FLOOR LAUNCH ^"
	arch_lbl.font_size = 44
	arch_lbl.modulate = Color(0.25, 0.90, 1.0, 1.0)
	arch_lbl.outline_size = 8
	arch_lbl.position = Vector3(0.0, old_y + ramp_rise + 3.4, -19.5)
	root.add_child(arch_lbl)

	# Full-width MegaJumpTrigger (100% unmissable!)
	var launch_area := Area3D.new()
	launch_area.name = "MegaHighJumpTrigger"
	launch_area.collision_layer = 2
	launch_area.collision_mask = 1
	launch_area.position = Vector3(0.0, old_y + ramp_rise + 1.6, -19.5)
	launch_area.body_entered.connect(func(body: Node3D) -> void:
		if launch_area.has_meta("triggered") or not (body is ChairRacer):
			return
		launch_area.set_meta("triggered", true)
		(body as ChairRacer).trigger_mega_jump(19.2, 7.5, new_y)
		floor_transition.emit(true, new_y)
	)
	root.add_child(launch_area)
	var lcol := CollisionShape3D.new()
	var lbox := BoxShape3D.new()
	lbox.size = Vector3(12.2, 4.5, 3.4)
	lcol.shape = lbox
	launch_area.add_child(lcol)

	# 3. Upper Floor Landing Runway (Z: -30.0 -> -74.0, Y = new_y)
	var land_len: float = 44.2
	var land_body := StaticBody3D.new()
	land_body.collision_layer = 8
	land_body.collision_mask = 0
	land_body.position = Vector3(0.0, new_y - 0.12, -52.0)
	root.add_child(land_body)
	var lncol := CollisionShape3D.new()
	var lnbox := BoxShape3D.new()
	lnbox.size = Vector3(11.8, 0.24, land_len)
	lncol.shape = lnbox
	land_body.add_child(lncol)
	var lnmi := MeshInstance3D.new()
	var lnm := BoxMesh.new()
	lnm.size = Vector3(11.8, 0.24, land_len)
	lnmi.mesh = lnm
	lnmi.material_override = _get_stage_floor_mat()
	land_body.add_child(lnmi)

	# Giant Upper-Floor Breakable Glass Window Wall at Z = -35.5
	var win: Area3D = _spawn_window_wall(
		root,
		Vector3(0.0, new_y, -35.5),
		0.0,
		11.6,
		6.2,
		1.4,
		4.2,
		0.0,
		"UPPER FLOOR BREACH! +3s",
		false
	)
	win.connect("window_shattered", func() -> void:
		if is_instance_valid(_player_ref_for_jump()) and _player_ref_for_jump() is ChairRacer:
			(_player_ref_for_jump() as ChairRacer).min_floor_y = new_y
		floor_transition.emit(false, new_y)
	)

	# Fallback landing zone trigger ensuring Upper Floor always activates cleanly
	var land_trig := Area3D.new()
	land_trig.collision_layer = 2
	land_trig.collision_mask = 1
	land_trig.position = Vector3(0.0, new_y + 2.2, -52.0)
	land_trig.body_entered.connect(func(body: Node3D) -> void:
		if body is ChairRacer:
			(body as ChairRacer).min_floor_y = new_y
			floor_transition.emit(false, new_y)
	)
	root.add_child(land_trig)
	var ltcol := CollisionShape3D.new()
	var ltbox := BoxShape3D.new()
	ltbox.size = Vector3(11.8, 5.0, 18.0)
	ltcol.shape = ltbox
	land_trig.add_child(ltcol)


func _build_low_floor_jump(p_start: Vector3, p_yaw: float, length: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(p_start.x, 0.0, p_start.z)
	root.rotation = Vector3(0.0, p_yaw, 0.0)
	add_child(root)

	var old_y: float = p_start.y
	var new_y: float = old_y - FLOOR_JUMP_DELTA_Y
	_build_tall_jump_corridor(root, length, new_y, old_y)

	# 1. Upper Floor Runway (Z: 0 -> -7.0) + Gentle Kick Lip (Z: -7.0 -> -12.0, +0.6m rise)
	var top_body := StaticBody3D.new()
	top_body.collision_layer = 8
	top_body.collision_mask = 0
	top_body.position = Vector3(0.0, old_y - 0.12, -3.5)
	root.add_child(top_body)
	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(11.8, 0.24, 7.2)
	tcol.shape = tbox
	top_body.add_child(tcol)
	var tmi := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(11.8, 0.24, 7.2)
	tmi.mesh = tm
	tmi.material_override = _get_stage_floor_mat()
	top_body.add_child(tmi)

	var kick_run: float = 5.0
	var kick_rise: float = 0.6
	var kick_angle: float = atan2(kick_rise, kick_run)
	var kick_len: float = sqrt(kick_run * kick_run + kick_rise * kick_rise)
	var kick_body := StaticBody3D.new()
	kick_body.collision_layer = 8
	kick_body.collision_mask = 0
	kick_body.position = Vector3(0.0, old_y + kick_rise * 0.5 - 0.14 * cos(kick_angle), -9.5)
	kick_body.rotation = Vector3(kick_angle, 0.0, 0.0)
	root.add_child(kick_body)
	var kcol := CollisionShape3D.new()
	var kbox := BoxShape3D.new()
	kbox.size = Vector3(11.8, 0.28, kick_len)
	kcol.shape = kbox
	kick_body.add_child(kcol)
	var kmi := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(11.8, 0.28, kick_len)
	kmi.mesh = km
	kmi.material_override = _get_stage_floor_mat()
	kick_body.add_child(kmi)

	var drop_lbl := Label3D.new()
	drop_lbl.text = "LOWER FLOOR DROP v"
	drop_lbl.font_size = 44
	drop_lbl.modulate = Color(1.0, 0.72, 0.20, 1.0)
	drop_lbl.outline_size = 8
	drop_lbl.position = Vector3(0.0, old_y + kick_rise + 3.2, -12.0)
	root.add_child(drop_lbl)

	# Full-width MegaDropTrigger at drop edge (Z = -12.0)
	var drop_area := Area3D.new()
	drop_area.name = "MegaLowJumpTrigger"
	drop_area.collision_layer = 2
	drop_area.collision_mask = 1
	drop_area.position = Vector3(0.0, old_y + kick_rise + 1.5, -12.0)
	drop_area.body_entered.connect(func(body: Node3D) -> void:
		if drop_area.has_meta("triggered") or not (body is ChairRacer):
			return
		drop_area.set_meta("triggered", true)
		(body as ChairRacer).trigger_mega_jump(8.2, 6.0, new_y)
		floor_transition.emit(true, new_y)
	)
	root.add_child(drop_area)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(12.2, 4.5, 3.4)
	dcol.shape = dbox
	drop_area.add_child(dcol)

	# 2. Lower Floor Landing Runway (Z: -24.0 -> -78.0, Y = new_y)
	var land_len: float = 54.2
	var land_body := StaticBody3D.new()
	land_body.collision_layer = 8
	land_body.collision_mask = 0
	land_body.position = Vector3(0.0, new_y - 0.12, -51.0)
	root.add_child(land_body)
	var lncol := CollisionShape3D.new()
	var lnbox := BoxShape3D.new()
	lnbox.size = Vector3(11.8, 0.24, land_len)
	lncol.shape = lnbox
	land_body.add_child(lncol)
	var lnmi := MeshInstance3D.new()
	var lnm := BoxMesh.new()
	lnm.size = Vector3(11.8, 0.24, land_len)
	lnmi.mesh = lnm
	lnmi.material_override = _get_stage_floor_mat()
	land_body.add_child(lnmi)

	# Giant Lower-Floor Breakable Glass Skylight + Window Wall at Z = -28.0
	var win: Area3D = _spawn_window_wall(
		root,
		Vector3(0.0, new_y, -28.0),
		0.0,
		11.6,
		7.8,
		0.0,
		4.5,
		0.0,
		"LOWER FLOOR BREACH! +3s",
		true
	)
	win.connect("window_shattered", func() -> void:
		if is_instance_valid(_player_ref_for_jump()) and _player_ref_for_jump() is ChairRacer:
			(_player_ref_for_jump() as ChairRacer).min_floor_y = new_y
		floor_transition.emit(false, new_y)
	)

	var land_trig := Area3D.new()
	land_trig.collision_layer = 2
	land_trig.collision_mask = 1
	land_trig.position = Vector3(0.0, new_y + 2.2, -45.0)
	land_trig.body_entered.connect(func(body: Node3D) -> void:
		if body is ChairRacer:
			(body as ChairRacer).min_floor_y = new_y
			floor_transition.emit(false, new_y)
	)
	root.add_child(land_trig)
	var ltcol := CollisionShape3D.new()
	var ltbox := BoxShape3D.new()
	ltbox.size = Vector3(11.8, 5.0, 26.0)
	ltcol.shape = ltbox
	land_trig.add_child(ltcol)


var _cached_player_ref: Node3D = null


func _player_ref_for_jump() -> Node3D:
	return _cached_player_ref


func _build_curved_grind_rails(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float,
	substeps: int,
	dual_rail_deck: bool
) -> void:
	var turn_sign: float = 1.0 if delta_yaw > 0.0 else -1.0
	var rail_specs: Array[Dictionary] = []
	if dual_rail_deck:
		# Dual curved chair-grinding railings (inner cyan & outer amber) + center slide strip
		rail_specs = [
			{"offset": -turn_sign * 2.5, "side": -turn_sign, "color": Color(0.22, 0.86, 1.0, 1.0)},
			{"offset": turn_sign * 2.5, "side": turn_sign, "color": Color(1.0, 0.62, 0.14, 1.0)},
		]
	else:
		# Single curved inner-apex grind railing on 90° and 135° curves
		rail_specs = [
			{"offset": -turn_sign * 3.0, "side": -turn_sign, "color": Color(1.0, 0.68, 0.14, 1.0)},
		]

	for spec: Dictionary in rail_specs:
		var pts := PackedVector3Array()
		var lat_off: float = float(spec["offset"])
		var pt_count: int = maxi(substeps, 8)
		for i: int in range(pt_count + 1):
			var t: float = lerpf(0.08, 0.92, float(i) / float(pt_count))
			var u: float = float(i) / float(pt_count)
			var s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t, base_floor_y)
			var pos: Vector3 = s["pos"]
			var yaw: float = float(s["yaw"])
			var right := Vector3(cos(yaw), 0.0, -sin(yaw))
			var lift: float = 0.16 + 0.30 * sin(u * PI)
			pts.append(pos + right * lat_off + Vector3(0.0, lift, 0.0))

		var rail := Node3D.new()
		rail.set_script(GRIND_RAIL_SCRIPT)
		add_child(rail)
		rail.call("setup_from_points", pts, float(spec["side"]), spec["color"])

	if dual_rail_deck:
		# Sleek banked curved slide strip down the centerline between the two curved rails
		for i: int in range(substeps):
			var t0: float = float(i) / float(substeps)
			var t1: float = float(i + 1) / float(substeps)
			var s0: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t0, base_floor_y)
			var s1: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, t1, base_floor_y)
			var p0: Vector3 = s0["pos"]
			var p1: Vector3 = s1["pos"]
			var seg: Vector3 = p1 - p0
			var mid: Vector3 = (p0 + p1) * 0.5
			var seg_yaw: float = atan2(-seg.x, -seg.z)

			var strip := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(2.8, 0.03, seg.length() + 0.15)
			strip.mesh = sm
			strip.material_override = _get_stage_floor_mat()
			strip.position = mid + Vector3(0.0, 0.018, 0.0)
			strip.rotation = Vector3(0.0, seg_yaw, 0.0)
			add_child(strip)

			var zone := Area3D.new()
			zone.set_script(SLIDE_ZONE_SCRIPT)
			zone.set("flow_yaw", seg_yaw)
			zone.set("bank_deg", turn_sign * 4.5)
			zone.position = mid + Vector3(0.0, 0.9, 0.0)
			zone.rotation = Vector3(0.0, seg_yaw, 0.0)
			add_child(zone)
			var zcol := CollisionShape3D.new()
			var zbox := BoxShape3D.new()
			zbox.size = Vector3(3.0, 1.8, seg.length() + 0.2)
			zcol.shape = zbox
			zone.add_child(zcol)


func _build_split_up_down(p_start: Vector3, p_yaw: float, length: float, substeps: int) -> void:
	var root := Node3D.new()
	root.position = Vector3(p_start.x, 0.0, p_start.z)
	root.rotation = Vector3(0.0, p_yaw, 0.0)
	add_child(root)

	var y0: float = p_start.y
	_build_tall_jump_corridor(root, length, y0 - 4.2, y0 + 4.5)

	# Randomly pick Left-Up / Right-Down vs Left-Down / Right-Up
	var up_side: float = -1.0 if randf() > 0.5 else 1.0
	var down_side: float = -up_side

	# Entry & Exit Atrium triggers so OfficeRoom's flat floor opens cleanly for the -3.2m downward trench
	var enter_trig := Area3D.new()
	enter_trig.collision_layer = 2
	enter_trig.collision_mask = 1
	enter_trig.position = Vector3(0.0, y0 + 1.5, -1.6)
	enter_trig.body_entered.connect(func(body: Node3D) -> void:
		if body is ChairRacer:
			(body as ChairRacer).min_floor_y = minf((body as ChairRacer).min_floor_y, y0 - 3.6)
			floor_transition.emit(true, y0)
	)
	root.add_child(enter_trig)
	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(12.0, 3.2, 2.2)
	ecol.shape = ebox
	enter_trig.add_child(ecol)

	var exit_trig := Area3D.new()
	exit_trig.collision_layer = 2
	exit_trig.collision_mask = 1
	exit_trig.position = Vector3(0.0, y0 + 1.5, -length + 1.8)
	exit_trig.body_entered.connect(func(body: Node3D) -> void:
		if body is ChairRacer:
			(body as ChairRacer).min_floor_y = y0
			floor_transition.emit(false, y0)
	)
	root.add_child(exit_trig)
	var xcol := CollisionShape3D.new()
	var xbox := BoxShape3D.new()
	xbox.size = Vector3(12.0, 4.0, 2.6)
	xcol.shape = xbox
	exit_trig.add_child(xcol)

	# Split lane labels near entry (Z = -4.2)
	for lane_info: Array in [[up_side, "UPWARD ^", Color(0.25, 0.90, 1.0, 1.0)], [down_side, "DOWNWARD v", Color(1.0, 0.72, 0.20, 1.0)]]:
		var lbl := Label3D.new()
		lbl.text = String(lane_info[1])
		lbl.font_size = 38
		lbl.modulate = lane_info[2]
		lbl.outline_size = 7
		lbl.position = Vector3(float(lane_info[0]) * 3.0, y0 + 2.35, -4.2)
		root.add_child(lbl)

	# Central divider wall between left & right split dimensions (Z: -4.0 -> -40.0)
	var div_body := StaticBody3D.new()
	div_body.collision_layer = 16
	div_body.collision_mask = 0
	div_body.position = Vector3(0.0, y0 + 1.0, -length * 0.5)
	root.add_child(div_body)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(0.28, 9.6, length - 8.4)
	dcol.shape = dbox
	div_body.add_child(dcol)
	var dmi := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.20, 1.4, length - 8.4)
	dmi.mesh = dm
	dmi.material_override = MAT_CHROME
	dmi.position = Vector3(0.0, -0.4, 0.0)
	div_body.add_child(dmi)

	# Build sloped substep floor slabs for Upward (+3.2m) & Downward (-3.2m) halves
	var sky_rail_pts := PackedVector3Array()
	for i: int in range(substeps):
		var t0: float = float(i) / float(substeps)
		var t1: float = float(i + 1) / float(substeps)
		var u0: float = clampf((t0 - 0.08) / 0.84, 0.0, 1.0)
		var u1: float = clampf((t1 - 0.08) / 0.84, 0.0, 1.0)
		var z0: float = -length * t0
		var z1: float = -length * t1
		var dz: float = z0 - z1

		var up0: float = y0 + 3.2 * sin(u0 * PI)
		var up1: float = y0 + 3.2 * sin(u1 * PI)
		var dn0: float = y0 - 3.2 * sin(u0 * PI)
		var dn1: float = y0 - 3.2 * sin(u1 * PI)

		var floor_mat: Material = _get_stage_floor_mat()
		_build_split_half_slab(root, up_side * 3.05, z0, z1, dz, up0, up1, floor_mat, true)
		_build_split_half_slab(root, down_side * 3.05, z0, z1, dz, dn0, dn1, floor_mat, false)

		if t0 >= 0.08 and t0 <= 0.90:
			sky_rail_pts.append(Vector3(up_side * 3.05, up0 + 0.22 + 0.20 * sin(u0 * PI), z0))

	if sky_rail_pts.size() >= 3:
		var sky_rail := Node3D.new()
		sky_rail.set_script(GRIND_RAIL_SCRIPT)
		root.add_child(sky_rail)
		sky_rail.call("setup_from_points", sky_rail_pts, up_side, Color(0.25, 0.92, 1.0, 1.0))


func _build_split_half_slab(
	root: Node3D,
	center_x: float,
	z0: float,
	z1: float,
	dz: float,
	y_start: float,
	y_end: float,
	deck_mat: Material,
	is_high_lane: bool
) -> void:
	var dy: float = y_end - y_start
	var pitch: float = atan2(dy, dz)
	var slab_len: float = sqrt(dz * dz + dy * dy) + 0.14
	var mid_z: float = (z0 + z1) * 0.5
	var mid_y: float = (y_start + y_end) * 0.5

	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.position = Vector3(center_x, mid_y - 0.12 * cos(pitch), mid_z)
	body.rotation = Vector3(pitch, 0.0, 0.0)
	root.add_child(body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.65, 0.24, slab_len)
	col.shape = box
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.65, 0.24, slab_len)
	mi.mesh = bm
	mi.material_override = deck_mat
	body.add_child(mi)

	var glow := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.24, 0.03, slab_len * 0.9)
	glow.mesh = gm
	glow.material_override = MAT_CHEVRON if is_high_lane else MAT_HAZARD_YELLOW
	glow.position = Vector3(0.0, 0.13, 0.0)
	body.add_child(glow)


func _populate_hazards(
	p_start: Vector3,
	p_yaw: float,
	p_type: SegmentType,
	length: float,
	radius: float,
	delta_yaw: float,
	p_hazard_prob: float = 0.34
) -> void:
	var hazard_ts: Array[float] = [0.55]
	if p_type == SegmentType.WIDE_PLAZA:
		hazard_ts = [0.24]
	if p_hazard_prob >= 0.70:
		if p_type == SegmentType.WIDE_PLAZA:
			hazard_ts = [0.22, 0.52, 0.78]
		elif p_type == SegmentType.NARROW_CORRIDOR or p_type == SegmentType.NARROW_CURVE_LEFT_45 or p_type == SegmentType.NARROW_CURVE_RIGHT_45:
			hazard_ts = [0.34, 0.72]
		else:
			hazard_ts = [0.26, 0.54, 0.80]

	for ht: float in hazard_ts:
		var s: Dictionary = _sample_at(p_start, p_yaw, p_type, length, radius, delta_yaw, ht, base_floor_y)
		var pos: Vector3 = s["pos"]
		var yaw: float = s["yaw"]
		var right: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))
		var cur_hw: float = _half_width_at(p_type, ht)
		var max_slot: float = maxf(cur_hw - 2.3, 1.2)
		var lateral_slots: Array[float]
		if cur_hw < 4.5:
			lateral_slots = [-max_slot, max_slot]
		elif cur_hw > 7.5:
			lateral_slots = [-max_slot * 0.75, 0.0, max_slot * 0.75]
		else:
			lateral_slots = [-3.0, 0.0, 3.0]
		var chosen_slot: float = lateral_slots[randi() % lateral_slots.size()]
		_spawn_random_hazard(pos + right * chosen_slot, yaw)


func _spawn_random_hazard(pos: Vector3, yaw: float) -> void:
	var hazard := Area3D.new()
	hazard.set_script(HAZARD_SCRIPT)
	hazard.position = pos
	hazard.rotation = Vector3(0.0, yaw + randf_range(-0.35, 0.35), 0.0)
	add_child(hazard)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()

	if _stage_id == StageConfigScript.StageId.RETRO_90S:
		var rkind: int = randi() % 5
		match rkind:
			0:
				# 5-Gallon Water Cooler + Water Spill Puddle
				hazard.set("is_heavy", true)
				var vis := RETRO_COOLER_SCENE.instantiate() as Node3D
				vis.scale = Vector3.ONE * 1.45
				hazard.add_child(vis)
				box.size = Vector3(0.8, 2.0, 0.8)
				col.position = Vector3(0.0, 1.0, 0.0)
				_spawn_water_puddle(pos + Vector3(cos(yaw), 0.0, -sin(yaw)) * 1.65, 1.8)
			1:
				# 4-Drawer Steel Filing Cabinet
				hazard.set("is_heavy", true)
				var vis := RETRO_CABINET_SCENE.instantiate() as Node3D
				vis.scale = Vector3.ONE * 1.45
				hazard.add_child(vis)
				box.size = Vector3(0.85, 1.9, 1.05)
				col.position = Vector3(0.0, 0.95, 0.0)
			2:
				# Retro Office Desk + Dot-Matrix Printer
				hazard.set("is_heavy", true)
				var desk := RETRO_DESK_SCENE.instantiate() as Node3D
				desk.scale = Vector3.ONE * 1.25
				hazard.add_child(desk)
				var pr := RETRO_PRINTER_SCENE.instantiate() as Node3D
				pr.position = Vector3(0.0, 0.94, 0.0)
				pr.scale = Vector3.ONE * 1.4
				hazard.add_child(pr)
				box.size = Vector3(1.9, 1.35, 1.0)
				col.position = Vector3(0.0, 0.675, 0.0)
			3:
				# 90s Swivel Chair pair
				hazard.set("is_heavy", false)
				for cx: float in [-0.45, 0.45]:
					var ch := RETRO_CHAIR_SCENE.instantiate() as Node3D
					ch.position = Vector3(cx, 0.0, 0.0)
					ch.rotation_degrees.y = randf_range(-40.0, 40.0)
					ch.scale = Vector3.ONE * 1.35
					hazard.add_child(ch)
				box.size = Vector3(1.6, 1.25, 0.9)
				col.position = Vector3(0.0, 0.625, 0.0)
			4:
				_build_wet_floor_hazard(hazard, box, col, pos, yaw)
	elif _stage_id == StageConfigScript.StageId.BACKROOMS:
		var bkind: int = randi() % 5
		match bkind:
			0:
				# Backrooms Wallpaper Pillar
				hazard.set("is_heavy", true)
				var vis := BR_PILLAR_SQ_SCENE.instantiate() as Node3D
				vis.scale = Vector3(1.25, 1.25, 1.25)
				hazard.add_child(vis)
				box.size = Vector3(1.1, 2.5, 1.1)
				col.position = Vector3(0.0, 1.25, 0.0)
			1:
				# Backrooms Office Divider
				hazard.set("is_heavy", true)
				var vis := BR_DIVIDER_SCENE.instantiate() as Node3D
				vis.scale = Vector3.ONE * 1.35
				hazard.add_child(vis)
				box.size = Vector3(2.05, 2.15, 0.75)
				col.position = Vector3(0.0, 1.075, 0.0)
			2:
				# Backrooms Pillar Var + Electrical Box
				hazard.set("is_heavy", true)
				var vis := BR_PILLAR_VAR_SCENE.instantiate() as Node3D
				vis.scale = Vector3(1.25, 1.25, 1.25)
				hazard.add_child(vis)
				box.size = Vector3(1.15, 2.5, 1.15)
				col.position = Vector3(0.0, 1.25, 0.0)
			3:
				# Fallen/Propped Doorway Panel
				hazard.set("is_heavy", true)
				var vis := BR_DOOR_CLOSED_SCENE.instantiate() as Node3D
				vis.scale = Vector3(1.4, 1.1, 1.4)
				hazard.add_child(vis)
				box.size = Vector3(1.65, 2.2, 0.5)
				col.position = Vector3(0.0, 1.1, 0.0)
			4:
				_build_wet_floor_hazard(hazard, box, col, pos, yaw)
	else:
		var kind: int = randi() % 7
		match kind:
			0:
				_build_caution_barrier_hazard(hazard, box, col)
			1:
				hazard.set("is_heavy", true)
				var vis := PRINTER_SCENE.instantiate() as Node3D
				vis.scale = Vector3.ONE * 1.95
				hazard.add_child(vis)
				box.size = Vector3(1.5, 2.15, 1.45)
				col.position = Vector3(0.0, 1.075, 0.0)
			2:
				hazard.set("is_heavy", false)
				var vis := BIN_TS_SCENE.instantiate() as Node3D
				vis.scale = Vector3.ONE * 1.55
				hazard.add_child(vis)
				box.size = Vector3(1.18, 1.72, 1.15)
				col.position = Vector3(0.0, 0.86, 0.0)
			3, 4:
				_build_caution_barrier_hazard(hazard, box, col)
				_spawn_water_puddle(pos + Vector3(cos(yaw), 0.0, -sin(yaw)) * (1.85 if randf() > 0.5 else -1.85), 2.1)
			5, 6:
				_build_wet_floor_hazard(hazard, box, col, pos, yaw)

	col.shape = box
	hazard.add_child(col)


func _build_caution_barrier_hazard(hazard: Area3D, box: BoxShape3D, col: CollisionShape3D) -> void:
	hazard.set("is_heavy", true)
	for lx: float in [-1.15, 1.15]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.12, 0.96, 0.45)
		leg.mesh = lm
		leg.material_override = MAT_CHROME
		leg.position = Vector3(lx, 0.48, 0.0)
		hazard.add_child(leg)
	var rail_top := MeshInstance3D.new()
	var rtm := BoxMesh.new()
	rtm.size = Vector3(2.6, 0.26, 0.14)
	rail_top.mesh = rtm
	rail_top.material_override = MAT_HAZARD_YELLOW
	rail_top.position = Vector3(0.0, 0.82, 0.0)
	hazard.add_child(rail_top)
	var rail_mid := MeshInstance3D.new()
	var rmm := BoxMesh.new()
	rmm.size = Vector3(2.6, 0.18, 0.12)
	rail_mid.mesh = rmm
	rail_mid.material_override = MAT_HAZARD_YELLOW
	rail_mid.position = Vector3(0.0, 0.46, 0.0)
	hazard.add_child(rail_mid)
	box.size = Vector3(2.55, 1.0, 0.48)
	col.position = Vector3(0.0, 0.50, 0.0)


func _build_wet_floor_hazard(hazard: Area3D, box: BoxShape3D, col: CollisionShape3D, pos: Vector3, yaw: float) -> void:
	hazard.set("is_heavy", false)
	var wet_sign := SIGN_SCENE.instantiate() as Node3D
	wet_sign.scale = Vector3.ONE * 2.0
	hazard.add_child(wet_sign)
	box.size = Vector3(0.75, 1.25, 0.75)
	col.position = Vector3(0.0, 0.625, 0.0)
	var right_dir := Vector3(cos(yaw), 0.0, -sin(yaw))
	var puddle_offset: float = 1.65 if randf() > 0.5 else -1.65
	_spawn_water_puddle(pos + right_dir * puddle_offset, 2.0)


func _spawn_water_puddle(pos: Vector3, puddle_radius: float) -> void:
	var spill := Area3D.new()
	spill.set_script(WATER_SPILL_SCRIPT)
	spill.position = Vector3(pos.x, pos.y, pos.z)
	add_child(spill)

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = puddle_radius * 0.92
	cyl.height = 0.5
	col.shape = cyl
	col.position = Vector3(0.0, 0.25, 0.0)
	spill.add_child(col)

	var main_puddle := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = puddle_radius
	pm.bottom_radius = puddle_radius
	pm.height = 0.012
	main_puddle.mesh = pm
	main_puddle.material_override = MAT_WATER_PUDDLE
	main_puddle.position = Vector3(0.0, 0.012, 0.0)
	spill.add_child(main_puddle)

	for s_idx: int in range(2):
		var lobe := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		var lr: float = puddle_radius * (0.55 if s_idx == 0 else 0.42)
		lm.top_radius = lr
		lm.bottom_radius = lr
		lm.height = 0.012
		lobe.mesh = lm
		lobe.material_override = MAT_WATER_PUDDLE
		var ang: float = float(s_idx) * 2.2 + 0.6
		lobe.position = Vector3(cos(ang) * puddle_radius * 0.65, 0.013, sin(ang) * puddle_radius * 0.65)
		spill.add_child(lobe)
