class_name FinishLineSegment
extends Node3D

signal outdoor_entered
signal finish_crossed(body: Node3D)

const MAT_FLOOR_CORP: Material = preload("res://materials/pbr_floor.tres")
const MAT_CEILING: Material = preload("res://materials/pbr_ceiling.tres")
const MAT_LIGHT: Material = preload("res://materials/fluorescent_light.tres")
const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_CUBICLE: Material = preload("res://materials/pbr_cubicle.tres")
const MAT_WINDOW_GLASS: Material = preload("res://materials/window_shatter_glass.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")
const FLAG_SHADER: Shader = preload("res://materials/flag_wave.gdshader")

const SEGMENT_LENGTH: float = 54.0
const LOBBY_DOOR_Z: float = -5.5
const FINISH_LINE_Z: float = -16.5
const STOP_TARGET_Z: float = -19.0
const BANNER_Z: float = -22.8

var sample_points: Array[Vector3] = []
var base_floor_y: float = 0.0

var _built: bool = false
var _door_breached: bool = false
var _crossed_ids: Dictionary = {}
var _door_left: RigidBody3D = null
var _door_right: RigidBody3D = null
var _glass_burst: GPUParticles3D = null
var _fireworks: Array[Dictionary] = []
var _fireworks_active: bool = false


func _ready() -> void:
	if not _built and not has_meta("defer_build"):
		_build_finish_plaza()


func setup(p_base_y: float = 0.0) -> void:
	base_floor_y = p_base_y
	_built = false
	_build_finish_plaza()


func _process(delta: float) -> void:
	if not _fireworks_active:
		return
	for fw: Dictionary in _fireworks:
		fw["timer"] = float(fw["timer"]) - delta
		var light: OmniLight3D = fw["light"]
		if is_instance_valid(light):
			light.light_energy = maxf(light.light_energy - 14.0 * delta, 0.0)
		if float(fw["timer"]) <= 0.0:
			fw["timer"] = randf_range(1.25, 1.95)
			var gp: GPUParticles3D = fw["particles"]
			if is_instance_valid(gp):
				gp.restart()
				gp.emitting = true
			if is_instance_valid(light):
				light.light_energy = 7.5


func trigger_fireworks() -> void:
	if _fireworks_active:
		return
	_fireworks_active = true
	for i: int in range(_fireworks.size()):
		var fw: Dictionary = _fireworks[i]
		fw["timer"] = float(i) * 0.28
		var gp: GPUParticles3D = fw["particles"]
		var light: OmniLight3D = fw["light"]
		if i < 2 and is_instance_valid(gp):
			gp.restart()
			gp.emitting = true
			if is_instance_valid(light):
				light.light_energy = 8.0


func get_stop_world_transform() -> Transform3D:
	var stop_node := get_node_or_null("StopTarget") as Marker3D
	if stop_node != null:
		return stop_node.global_transform
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, STOP_TARGET_Z))


func get_banner_world_position() -> Vector3:
	return to_global(Vector3(0.0, 4.4, BANNER_Z))


func _build_finish_plaza() -> void:
	if _built:
		return
	_built = true

	for child: Node in get_children():
		if child.name == "ExitPoint" or child.name == "StopTarget":
			continue
		remove_child(child)
		child.queue_free()
	_fireworks.clear()
	_crossed_ids.clear()
	_door_breached = false
	_fireworks_active = false

	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	if exit_marker == null:
		exit_marker = Marker3D.new()
		exit_marker.name = "ExitPoint"
		add_child(exit_marker)
	exit_marker.position = Vector3(0.0, 0.0, -SEGMENT_LENGTH)
	exit_marker.rotation = Vector3.ZERO

	var stop_marker := get_node_or_null("StopTarget") as Marker3D
	if stop_marker == null:
		stop_marker = Marker3D.new()
		stop_marker.name = "StopTarget"
		add_child(stop_marker)
	stop_marker.position = Vector3(0.0, 0.0, STOP_TARGET_Z)
	stop_marker.rotation = Vector3.ZERO

	sample_points.clear()
	for i: int in range(10):
		var z_local: float = -float(i) * (SEGMENT_LENGTH / 9.0)
		sample_points.append(to_global(Vector3(0.0, 0.0, z_local)))

	_build_lobby_exit_section()
	_build_outdoor_plaza_floor_and_sidewalks()
	_build_freedom_arch_and_banner()
	_build_waving_flag()
	_build_fireworks()
	_build_finish_trigger()


func _build_lobby_exit_section() -> void:
	# Indoor lobby floor (Z: 0 -> -5.5) & roof
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 8
	floor_body.collision_mask = 0
	floor_body.position = Vector3(0.0, -0.2, LOBBY_DOOR_Z * 0.5)
	add_child(floor_body)
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(13.0, 0.4, absf(LOBBY_DOOR_Z) + 0.4)
	fcol.shape = fbox
	floor_body.add_child(fcol)
	var fmi := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(13.0, 0.4, absf(LOBBY_DOOR_Z) + 0.4)
	fmi.mesh = fm
	fmi.material_override = MAT_FLOOR_CORP
	floor_body.add_child(fmi)

	var ceil_mi := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(14.0, 0.24, absf(LOBBY_DOOR_Z) + 0.5)
	ceil_mi.mesh = cm
	ceil_mi.material_override = MAT_CEILING
	ceil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ceil_mi.position = Vector3(0.0, 4.42, LOBBY_DOOR_Z * 0.5)
	add_child(ceil_mi)

	# Building exterior facade columns & dark corporate tower upper stories above lobby exit
	var facade_mat := StandardMaterial3D.new()
	facade_mat.albedo_color = Color(0.11, 0.15, 0.22, 1.0)
	facade_mat.metallic = 0.25
	facade_mat.roughness = 0.42

	var win_lit_mat := StandardMaterial3D.new()
	win_lit_mat.albedo_color = Color(0.55, 0.82, 0.98, 1.0)
	win_lit_mat.emission_enabled = true
	win_lit_mat.emission = Color(0.42, 0.76, 0.96, 1.0)
	win_lit_mat.emission_energy_multiplier = 1.45

	for side: float in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		wall.collision_layer = 16
		wall.collision_mask = 0
		wall.position = Vector3(side * 6.0, 2.4, LOBBY_DOOR_Z)
		add_child(wall)
		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(2.4, 4.8, 0.6)
		wcol.shape = wbox
		wall.add_child(wcol)
		var wmi := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(2.4, 4.8, 0.55)
		wmi.mesh = wm
		wmi.material_override = facade_mat
		wall.add_child(wmi)

	# Tall dark corporate HQ exterior tower wall rising above lobby exit (Z = LOBBY_DOOR_Z)
	var upper_tower := MeshInstance3D.new()
	var utm := BoxMesh.new()
	utm.size = Vector3(28.0, 14.0, 1.2)
	upper_tower.mesh = utm
	upper_tower.material_override = facade_mat
	upper_tower.position = Vector3(0.0, 11.4, LOBBY_DOOR_Z + 0.35)
	add_child(upper_tower)

	for wy: float in [6.4, 9.2, 12.0, 14.8]:
		var win_strip := MeshInstance3D.new()
		var wsm := BoxMesh.new()
		wsm.size = Vector3(24.0, 0.72, 0.14)
		win_strip.mesh = wsm
		win_strip.material_override = win_lit_mat
		win_strip.position = Vector3(0.0, wy, LOBBY_DOOR_Z - 0.30)
		add_child(win_strip)

	# Overhead lobby exit transom + glowing green EXIT sign
	var header := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(10.0, 1.3, 0.48)
	header.mesh = hm
	header.material_override = MAT_CHROME
	header.position = Vector3(0.0, 4.15, LOBBY_DOOR_Z)
	add_child(header)

	var exit_sign_mat := StandardMaterial3D.new()
	exit_sign_mat.albedo_color = Color(0.10, 0.85, 0.35, 1.0)
	exit_sign_mat.emission_enabled = true
	exit_sign_mat.emission = Color(0.18, 0.95, 0.45, 1.0)
	exit_sign_mat.emission_energy_multiplier = 2.0
	var sign_panel := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(4.2, 0.55, 0.10)
	sign_panel.mesh = sm
	sign_panel.material_override = exit_sign_mat
	sign_panel.position = Vector3(0.0, 3.85, LOBBY_DOOR_Z + 0.25)
	add_child(sign_panel)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "BUILDING EXIT -> FREEDOM"
	sign_lbl.font_size = 44
	sign_lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
	sign_lbl.outline_size = 7
	sign_lbl.position = Vector3(0.0, 3.85, LOBBY_DOOR_Z + 0.32)
	add_child(sign_lbl)

	# Breakable glass double exit doors
	_door_left = _make_glass_door(-2.3, LOBBY_DOOR_Z)
	_door_right = _make_glass_door(2.3, LOBBY_DOOR_Z)

	var burst := GPUParticles3D.new()
	burst.position = Vector3(0.0, 1.8, LOBBY_DOOR_Z - 0.2)
	burst.amount = 46
	burst.lifetime = 1.6
	burst.one_shot = true
	burst.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.45, -1.0)
	pm.spread = 48.0
	pm.initial_velocity_min = 9.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.angular_velocity_min = -320.0
	pm.angular_velocity_max = 320.0
	burst.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.28, 0.28)
	qm.material = MAT_WINDOW_GLASS
	burst.draw_pass_1 = qm
	add_child(burst)
	_glass_burst = burst

	var trig := Area3D.new()
	trig.name = "LobbyExitTrigger"
	trig.collision_layer = 2
	trig.collision_mask = 1 | 2
	trig.position = Vector3(0.0, 1.6, LOBBY_DOOR_Z + 1.2)
	trig.body_entered.connect(_on_lobby_exit_breached)
	add_child(trig)
	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(11.0, 3.6, 2.8)
	tcol.shape = tbox
	trig.add_child(tcol)


func _make_glass_door(x_off: float, z_pos: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 8
	rb.mass = 8.0
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.position = Vector3(x_off, 1.72, z_pos)
	add_child(rb)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.5, 3.4, 0.14)
	col.shape = box
	rb.add_child(col)

	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(4.45, 3.35, 0.10)
	glass.mesh = gm
	glass.material_override = MAT_WINDOW_GLASS
	rb.add_child(glass)

	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.2, 0.14, 0.16)
	bar.mesh = bm
	bar.material_override = MAT_CHROME
	bar.position = Vector3(0.0, -0.35, 0.0)
	rb.add_child(bar)
	return rb


func _on_lobby_exit_breached(body: Node3D) -> void:
	if body == null:
		return
	if not _door_breached:
		_door_breached = true
		var basis_w: Basis = global_transform.basis
		if is_instance_valid(_door_left) and _door_left.freeze:
			_door_left.freeze = false
			_door_left.apply_central_impulse(basis_w * Vector3(-6.5, 4.5, -24.0) * _door_left.mass)
			_door_left.apply_torque_impulse(basis_w * Vector3(3.0, 5.2, 2.0) * _door_left.mass)
		if is_instance_valid(_door_right) and _door_right.freeze:
			_door_right.freeze = false
			_door_right.apply_central_impulse(basis_w * Vector3(6.5, 4.5, -24.0) * _door_right.mass)
			_door_right.apply_torque_impulse(basis_w * Vector3(-3.0, -5.2, -2.0) * _door_right.mass)
		if is_instance_valid(_glass_burst):
			_glass_burst.restart()
			_glass_burst.emitting = true
		AudioManager.play_door_break()
		AudioManager.play_glass_break()
	if body is ChairRacer:
		outdoor_entered.emit()


func _build_outdoor_plaza_floor_and_sidewalks() -> void:
	var out_len: float = SEGMENT_LENGTH - absf(LOBBY_DOOR_Z) + 28.0
	var out_z_mid: float = LOBBY_DOOR_Z - out_len * 0.5

	# Wet night corporate plaza asphalt so streetlamps, arch & fireworks reflect
	var asphalt_mat := StandardMaterial3D.new()
	asphalt_mat.albedo_color = Color(0.08, 0.10, 0.13, 1.0)
	asphalt_mat.metallic = 0.12
	asphalt_mat.roughness = 0.24

	var sidewalk_mat := StandardMaterial3D.new()
	sidewalk_mat.albedo_color = Color(0.18, 0.20, 0.24, 1.0)
	sidewalk_mat.roughness = 0.55

	var planter_ground_mat := StandardMaterial3D.new()
	planter_ground_mat.albedo_color = Color(0.06, 0.11, 0.10, 1.0)
	planter_ground_mat.roughness = 0.90

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.18, 0.13, 0.10, 1.0)
	trunk_mat.roughness = 0.9

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.07, 0.19, 0.14, 1.0)
	leaf_mat.roughness = 0.78

	var lamp_glow_mat := StandardMaterial3D.new()
	lamp_glow_mat.albedo_color = Color(1.0, 0.92, 0.76, 1.0)
	lamp_glow_mat.emission_enabled = true
	lamp_glow_mat.emission = Color(1.0, 0.86, 0.58, 1.0)
	lamp_glow_mat.emission_energy_multiplier = 2.4

	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_color = Color(0.05, 0.07, 0.11, 1.0)
	tower_mat.metallic = 0.35
	tower_mat.roughness = 0.35

	var office_win_warm := StandardMaterial3D.new()
	office_win_warm.albedo_color = Color(1.0, 0.86, 0.55, 1.0)
	office_win_warm.emission_enabled = true
	office_win_warm.emission = Color(1.0, 0.82, 0.45, 1.0)
	office_win_warm.emission_energy_multiplier = 1.65

	var office_win_cyan := StandardMaterial3D.new()
	office_win_cyan.albedo_color = Color(0.42, 0.80, 1.0, 1.0)
	office_win_cyan.emission_enabled = true
	office_win_cyan.emission = Color(0.32, 0.75, 1.0, 1.0)
	office_win_cyan.emission_energy_multiplier = 1.55

	# Wide solid night street floor collider (layer 8) + glossy wet asphalt roadway
	var street_body := StaticBody3D.new()
	street_body.collision_layer = 8
	street_body.collision_mask = 0
	street_body.position = Vector3(0.0, -0.20, out_z_mid)
	add_child(street_body)
	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(64.0, 0.4, out_len)
	scol.shape = sbox
	street_body.add_child(scol)
	var smi := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(14.4, 0.4, out_len)
	smi.mesh = sm
	smi.material_override = asphalt_mat
	street_body.add_child(smi)

	# Road center line markings
	for dz: int in range(1, 13):
		var dash := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.24, 0.02, 2.2)
		dash.mesh = dm
		dash.material_override = MAT_HAZARD_YELLOW if dz % 2 == 0 else MAT_CUBICLE
		dash.position = Vector3(0.0, 0.015, LOBBY_DOOR_Z - float(dz) * 5.2)
		add_child(dash)

	for side: float in [-1.0, 1.0]:
		var walk := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(6.5, 0.48, out_len)
		walk.mesh = wm
		walk.material_override = sidewalk_mat
		walk.position = Vector3(side * 10.45, -0.18, out_z_mid)
		add_child(walk)

		var lawn := MeshInstance3D.new()
		var lwm := BoxMesh.new()
		lwm.size = Vector3(28.0, 0.42, out_len)
		lawn.mesh = lwm
		lawn.material_override = planter_ground_mat
		lawn.position = Vector3(side * 27.5, -0.20, out_z_mid)
		add_child(lawn)

		# Guardrails past lobby exit keeping racers neatly inside the street plaza
		var curb_wall := StaticBody3D.new()
		curb_wall.collision_layer = 16
		curb_wall.collision_mask = 0
		curb_wall.position = Vector3(side * 7.2, 1.8, out_z_mid)
		add_child(curb_wall)
		var ccol := CollisionShape3D.new()
		var cbox := BoxShape3D.new()
		cbox.size = Vector3(0.4, 4.0, out_len)
		ccol.shape = cbox
		curb_wall.add_child(ccol)

		# Illuminated corporate plaza streetlamps & dark manicured trees
		for lz: float in [-11.0, -23.0, -35.0, -47.0]:
			var lamp := Node3D.new()
			lamp.position = Vector3(side * 8.2, 0.06, lz)
			add_child(lamp)
			var pole := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.07
			pm.bottom_radius = 0.10
			pm.height = 5.4
			pole.mesh = pm
			pole.material_override = MAT_CHROME
			pole.position = Vector3(0.0, 2.7, 0.0)
			lamp.add_child(pole)
			var arm := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(1.1, 0.10, 0.14)
			arm.mesh = am
			arm.material_override = MAT_CHROME
			arm.position = Vector3(-side * 0.5, 5.35, 0.0)
			lamp.add_child(arm)
			var bulb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.55, 0.10, 0.28)
			bulb.mesh = bm
			bulb.material_override = lamp_glow_mat
			bulb.position = Vector3(-side * 0.9, 5.26, 0.0)
			lamp.add_child(bulb)
			var llight := OmniLight3D.new()
			llight.light_color = Color(1.0, 0.88, 0.68, 1.0)
			llight.light_energy = 2.6
			llight.omni_range = 18.0
			llight.omni_attenuation = 1.35
			llight.shadow_enabled = false
			llight.position = Vector3(-side * 0.9, 4.9, 0.0)
			lamp.add_child(llight)

		for tz: float in [-16.0, -29.0, -42.0]:
			var tree := Node3D.new()
			tree.position = Vector3(side * 10.6, 0.06, tz)
			add_child(tree)
			var trunk := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.15
			tm.bottom_radius = 0.22
			tm.height = 2.2
			trunk.mesh = tm
			trunk.material_override = trunk_mat
			trunk.position = Vector3(0.0, 1.1, 0.0)
			tree.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crm := SphereMesh.new()
			crm.radius = 1.45
			crm.height = 2.7
			crown.mesh = crm
			crown.material_override = leaf_mat
			crown.position = Vector3(0.0, 2.9, 0.0)
			tree.add_child(crown)

		# Surrounding night corporate skyscrapers flanking the street
		for bz_i: int in range(3):
			var bz: float = -16.0 - float(bz_i) * 18.0
			var bh: float = 24.0 + float((bz_i + (1 if side > 0.0 else 0)) % 3) * 6.0
			var bldg := MeshInstance3D.new()
			var bmesh := BoxMesh.new()
			bmesh.size = Vector3(11.0, bh, 14.0)
			bldg.mesh = bmesh
			bldg.material_override = tower_mat
			bldg.position = Vector3(side * 21.5, bh * 0.5 - 0.2, bz)
			add_child(bldg)

			for wy: float in [4.0, 8.0, 12.0, 16.0, 20.0]:
				if wy >= bh - 1.5:
					continue
				var wrow := MeshInstance3D.new()
				var wrm := BoxMesh.new()
				wrm.size = Vector3(0.14, 0.75, 11.2)
				wrow.mesh = wrm
				wrow.material_override = office_win_cyan if (int(wy) + bz_i) % 2 == 0 else office_win_warm
				wrow.position = Vector3(side * 15.92, wy, bz)
				add_child(wrow)

	# Far night skyline backdrop tower across the end of the avenue
	var sky_tower := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(44.0, 34.0, 10.0)
	sky_tower.mesh = stm
	sky_tower.material_override = tower_mat
	sky_tower.position = Vector3(0.0, 16.5, -78.0)
	add_child(sky_tower)
	for wy: float in [5.0, 9.5, 14.0, 18.5, 23.0, 27.5]:
		var srow := MeshInstance3D.new()
		var srm := BoxMesh.new()
		srm.size = Vector3(38.0, 0.85, 0.18)
		srow.mesh = srm
		srow.material_override = office_win_warm if int(wy) % 2 == 0 else office_win_cyan
		srow.position = Vector3(0.0, wy, -72.9)
		add_child(srow)

	# Cool evening rim fill around the finish banner so the standing hero & sign read crisply at night
	for sz: float in [-14.0, -23.0]:
		var plaza_fill := OmniLight3D.new()
		plaza_fill.light_color = Color(0.75, 0.86, 1.0, 1.0)
		plaza_fill.light_energy = 1.65
		plaza_fill.omni_range = 24.0
		plaza_fill.omni_attenuation = 1.35
		plaza_fill.shadow_enabled = false
		plaza_fill.position = Vector3(0.0, 7.2, sz)
		add_child(plaza_fill)


func _build_freedom_arch_and_banner() -> void:
	# Painted checkered strip on asphalt at FINISH_LINE_Z
	var tile_w: float = 1.0
	for xi: int in range(-6, 6):
		for zi: int in range(2):
			var sq := MeshInstance3D.new()
			var sqm := BoxMesh.new()
			sqm.size = Vector3(tile_w, 0.02, 1.0)
			sq.mesh = sqm
			var is_white: bool = ((xi + zi) % 2 == 0)
			sq.material_override = MAT_PAPER if is_white else MAT_CUBICLE
			sq.position = Vector3((float(xi) + 0.5) * tile_w, 0.015, FINISH_LINE_Z + (float(zi) - 0.5) * 1.0)
			add_child(sq)

	# Towering Celebratory Freedom Arch & Billboard at BANNER_Z
	for side: float in [-1.0, 1.0]:
		var pylon := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.24
		pm.bottom_radius = 0.32
		pm.height = 6.2
		pylon.mesh = pm
		pylon.material_override = MAT_CHROME
		pylon.position = Vector3(side * 6.0, 3.1, BANNER_Z)
		add_child(pylon)

	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.06, 0.09, 0.16, 1.0)
	board_mat.emission_enabled = true
	board_mat.emission = Color(0.06, 0.16, 0.28, 1.0)
	board_mat.emission_energy_multiplier = 0.95
	board_mat.roughness = 0.28

	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(12.8, 2.2, 0.45)
	board.mesh = bm
	board.material_override = board_mat
	board.position = Vector3(0.0, 5.2, BANNER_Z)
	add_child(board)

	var trim := MeshInstance3D.new()
	var trm := BoxMesh.new()
	trm.size = Vector3(13.1, 0.22, 0.55)
	trim.mesh = trm
	trim.material_override = MAT_HAZARD_YELLOW
	trim.position = Vector3(0.0, 4.12, BANNER_Z)
	add_child(trim)

	var lbl_front := Label3D.new()
	lbl_front.text = "FINALLY I AM FREE!"
	lbl_front.font_size = 92
	lbl_front.modulate = Color(1.0, 0.94, 0.32, 1.0)
	lbl_front.outline_size = 14
	lbl_front.outline_modulate = Color(0.04, 0.14, 0.08, 1.0)
	lbl_front.position = Vector3(0.0, 5.22, BANNER_Z + 0.26)
	add_child(lbl_front)

	var lbl_back := Label3D.new()
	lbl_back.text = "FINALLY I AM FREE!"
	lbl_back.font_size = 92
	lbl_back.modulate = Color(1.0, 0.94, 0.32, 1.0)
	lbl_back.outline_size = 14
	lbl_back.outline_modulate = Color(0.04, 0.14, 0.08, 1.0)
	lbl_back.position = Vector3(0.0, 5.22, BANNER_Z - 0.26)
	lbl_back.rotation_degrees.y = 180.0
	add_child(lbl_back)


func _build_waving_flag() -> void:
	var pole_pos := Vector3(-6.4, 0.0, BANNER_Z - 1.2)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.12
	pm.height = 8.4
	pole.mesh = pm
	pole.material_override = MAT_CHROME
	pole.position = pole_pos + Vector3(0.0, 4.2, 0.0)
	add_child(pole)

	var finial := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.22
	fm.height = 0.44
	finial.mesh = fm
	finial.material_override = MAT_HAZARD_YELLOW
	finial.position = pole_pos + Vector3(0.0, 8.5, 0.0)
	add_child(finial)

	var flag_mat := ShaderMaterial.new()
	flag_mat.shader = FLAG_SHADER

	var flag_mesh := PlaneMesh.new()
	flag_mesh.size = Vector2(3.0, 1.75)
	flag_mesh.subdivide_width = 18
	flag_mesh.subdivide_depth = 10
	flag_mesh.orientation = PlaneMesh.FACE_Z

	var flag := MeshInstance3D.new()
	flag.name = "FreedomFlag"
	flag.mesh = flag_mesh
	flag.material_override = flag_mat
	flag.position = pole_pos + Vector3(1.52, 7.2, 0.0)
	add_child(flag)


func _build_fireworks() -> void:
	var configs: Array[Dictionary] = [
		{"pos": Vector3(-7.5, 9.5, BANNER_Z - 3.5), "color": Color(1.0, 0.85, 0.22, 1.0)},
		{"pos": Vector3(7.5, 10.2, BANNER_Z - 3.0), "color": Color(0.22, 0.92, 1.0, 1.0)},
		{"pos": Vector3(-3.5, 11.4, BANNER_Z - 7.5), "color": Color(1.0, 0.30, 0.68, 1.0)},
		{"pos": Vector3(4.2, 11.0, BANNER_Z - 8.5), "color": Color(0.25, 1.0, 0.48, 1.0)},
		{"pos": Vector3(0.0, 12.2, BANNER_Z - 11.0), "color": Color(1.0, 0.56, 0.18, 1.0)},
	]

	for cfg: Dictionary in configs:
		var pos: Vector3 = cfg["pos"]
		var col: Color = cfg["color"]

		var gp := GPUParticles3D.new()
		gp.position = pos
		gp.amount = 48
		gp.lifetime = 1.25
		gp.one_shot = true
		gp.explosiveness = 0.96
		gp.emitting = false

		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 0.3, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 6.5
		pm.initial_velocity_max = 13.5
		pm.gravity = Vector3(0.0, -7.5, 0.0)
		pm.damping_min = 1.2
		pm.damping_max = 2.4
		gp.process_material = pm

		var spk_mat := StandardMaterial3D.new()
		spk_mat.albedo_color = col
		spk_mat.emission_enabled = true
		spk_mat.emission = col
		spk_mat.emission_energy_multiplier = 4.2
		spk_mat.roughness = 0.2

		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.26
		sm.material = spk_mat
		gp.draw_pass_1 = sm
		add_child(gp)

		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = col
		light.light_energy = 0.0
		light.omni_range = 24.0
		light.shadow_enabled = false
		add_child(light)

		_fireworks.append({"particles": gp, "light": light, "timer": 0.0})


func _build_finish_trigger() -> void:
	var area := Area3D.new()
	area.name = "FinishTrigger"
	area.collision_layer = 2
	area.collision_mask = 1 | 2
	area.position = Vector3(0.0, 2.0, FINISH_LINE_Z)
	add_child(area)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14.0, 4.8, 2.8)
	col.shape = box
	area.add_child(col)

	area.body_entered.connect(func(body: Node3D) -> void:
		if body == null:
			return
		var id: int = body.get_instance_id()
		if _crossed_ids.has(id):
			return
		_crossed_ids[id] = true
		finish_crossed.emit(body)
	)
