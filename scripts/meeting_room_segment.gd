class_name MeetingRoomSegment
extends Node3D

signal boardroom_breached
signal screen_breached

const NPC_SCENE: PackedScene = preload("res://scenes/OfficeNPC.tscn")
const NPC_SCRIPT = preload("res://scripts/office_npc.gd")
const MUG_TS_SCENE: PackedScene = preload("res://assets/models/toxsam/coffeemug.glb")
const CHAIR_MODEL_SCENE: PackedScene = preload("res://assets/models/task-chair-ccd944.glb")
const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_WOOD: Material = preload("res://materials/desk_wood.tres")
const MAT_SPREADSHEET: Material = preload("res://materials/monitor_spreadsheet.tres")
const MAT_CHEVRON: Material = preload("res://materials/chevron_glow.tres")
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")
const MAT_WINDOW_GLASS: Material = preload("res://materials/window_shatter_glass.tres")
const MAT_CUBICLE: Material = preload("res://materials/pbr_cubicle.tres")
const MAT_CEILING: Material = preload("res://materials/pbr_ceiling.tres")
const MAT_LIGHT: Material = preload("res://materials/fluorescent_light.tres")

const SEGMENT_LENGTH: float = 128.0

var sample_points: Array[Vector3] = []
var base_floor_y: float = 0.0

var _player_ref: Node3D = null
var _doors_breached: bool = false
var _screen_breached: bool = false

var _door_left: RigidBody3D = null
var _door_right: RigidBody3D = null
var _breach_particles: GPUParticles3D = null
var _screen_intact: Node3D = null
var _screen_rigid_left: RigidBody3D = null
var _screen_rigid_right: RigidBody3D = null
var _screen_particles: GPUParticles3D = null
var _npcs: Array[Node3D] = []
var _scatter_groups: Array[Array] = []


func _ready() -> void:
	_build_boardroom()


func setup(player_ref: Node3D, p_base_y: float = 0.0) -> void:
	_player_ref = player_ref
	base_floor_y = p_base_y
	sample_points.clear()
	var table_pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -5.5),
		Vector3(0.0, 0.89, -9.2),
		Vector3(0.0, 0.89, -24.0),
		Vector3(0.0, 0.89, -48.0),
		Vector3(0.0, 0.89, -72.0),
		Vector3(0.0, 0.89, -96.0),
		Vector3(0.0, 0.89, -119.2),
		Vector3(0.0, 0.0, -123.0),
		Vector3(0.0, 0.0, -SEGMENT_LENGTH),
	]
	for tp: Vector3 in table_pts:
		sample_points.append(to_global(tp))
	for npc: Node3D in _npcs:
		if is_instance_valid(npc) and npc.has_method("configure"):
			npc.call("configure", NPC_SCRIPT.BehaviorMode.MEETING, _player_ref)


func _build_boardroom() -> void:
	var exit_marker := get_node_or_null("ExitPoint") as Marker3D
	if exit_marker == null:
		exit_marker = Marker3D.new()
		exit_marker.name = "ExitPoint"
		add_child(exit_marker)
	exit_marker.position = Vector3(0.0, 0.0, -SEGMENT_LENGTH)

	var mahogany_mat := StandardMaterial3D.new()
	mahogany_mat.albedo_color = Color(0.24, 0.10, 0.06, 1.0)
	mahogany_mat.metallic = 0.08
	mahogany_mat.roughness = 0.14

	var dark_carpet_mat := StandardMaterial3D.new()
	dark_carpet_mat.albedo_color = Color(0.11, 0.14, 0.19, 1.0)
	dark_carpet_mat.roughness = 0.85

	var door_wood_mat := StandardMaterial3D.new()
	door_wood_mat.albedo_color = Color(0.32, 0.16, 0.09, 1.0)
	door_wood_mat.roughness = 0.35

	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = Color(0.75, 0.10, 0.10, 1.0)
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(0.95, 0.18, 0.12, 1.0)
	sign_mat.emission_energy_multiplier = 1.6

	var screen_glow_mat := StandardMaterial3D.new()
	screen_glow_mat.albedo_color = Color(0.92, 0.96, 1.0, 1.0)
	screen_glow_mat.emission_enabled = true
	screen_glow_mat.emission = Color(0.85, 0.93, 1.0, 1.0)
	screen_glow_mat.emission_energy_multiplier = 1.8

	# Continuous executive carpet runner under the boardroom (Z: 0 to -128)
	var floor_mi := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(11.8, 0.04, SEGMENT_LENGTH)
	floor_mi.mesh = floor_box
	floor_mi.material_override = dark_carpet_mat
	floor_mi.position = Vector3(0.0, 0.02, -SEGMENT_LENGTH * 0.5)
	add_child(floor_mi)

	# Acoustic Drop-Ceiling Roof matching starting OfficeRoom (pbr_ceiling + fluorescent troffers + vents)
	var ceil_mi := MeshInstance3D.new()
	var ceil_box := BoxMesh.new()
	ceil_box.size = Vector3(24.0, 0.24, SEGMENT_LENGTH)
	ceil_mi.mesh = ceil_box
	ceil_mi.material_override = MAT_CEILING
	ceil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ceil_mi.position = Vector3(0.0, 4.42, -SEGMENT_LENGTH * 0.5)
	add_child(ceil_mi)

	for gz: int in range(1, 26):
		var lz_panel: float = -float(gz) * 4.8 + 1.2
		for gx: int in [-1, 0, 1]:
			var lx_panel: float = float(gx) * 4.8 + 0.6
			if (gx + gz) % 2 == 0:
				var light_mi := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(1.14, 0.04, 2.34)
				light_mi.mesh = lm
				light_mi.material_override = MAT_LIGHT
				light_mi.position = Vector3(lx_panel, 4.28, lz_panel)
				add_child(light_mi)
			elif gx == 0 and gz % 2 == 1:
				var vent_mi := MeshInstance3D.new()
				var vm := BoxMesh.new()
				vm.size = Vector3(1.15, 0.14, 1.15)
				vent_mi.mesh = vm
				vent_mi.material_override = MAT_CHROME
				vent_mi.position = Vector3(lx_panel, 4.23, lz_panel)
				add_child(vent_mi)

	# Continuous side guardrail colliders + frosted boardroom glass walls (X = +-6.0)
	for side: float in [-1.0, 1.0]:
		var wall_body := StaticBody3D.new()
		wall_body.collision_layer = 16
		wall_body.collision_mask = 0
		wall_body.position = Vector3(side * 6.0, 0.0, -SEGMENT_LENGTH * 0.5)
		add_child(wall_body)

		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(0.35, 5.4, SEGMENT_LENGTH)
		wcol.shape = wbox
		wcol.position = Vector3(0.0, 2.5, 0.0)
		wall_body.add_child(wcol)

		# Frosted glass executive partition + wooden baseboard
		var base_mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.9, SEGMENT_LENGTH)
		base_mi.mesh = bm
		base_mi.material_override = MAT_CUBICLE
		base_mi.position = Vector3(0.0, 0.45, 0.0)
		wall_body.add_child(base_mi)

		var glass_mi := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.08, 3.4, SEGMENT_LENGTH)
		glass_mi.mesh = gm
		glass_mi.material_override = MAT_WINDOW_GLASS
		glass_mi.position = Vector3(0.0, 2.60, 0.0)
		wall_body.add_child(glass_mi)

		for mz: float in [-56.0, -44.0, -32.0, -20.0, -8.0, 4.0, 16.0, 28.0, 40.0, 52.0]:
			var mullion := MeshInstance3D.new()
			var mm := BoxMesh.new()
			mm.size = Vector3(0.18, 4.3, 0.16)
			mullion.mesh = mm
			mullion.material_override = MAT_CHROME
			mullion.position = Vector3(0.0, 2.15, mz)
			wall_body.add_child(mullion)

	# Overhead boardroom warm & cool accent pools
	for lz: float in [-10.0, -28.0, -46.0, -64.0, -82.0, -100.0, -118.0]:
		var omni := OmniLight3D.new()
		omni.light_color = Color(0.84, 0.82, 0.78, 1.0)
		omni.light_energy = 1.95
		omni.omni_range = 15.0
		omni.omni_attenuation = 1.5
		omni.shadow_enabled = false
		omni.position = Vector3(0.0, 4.1, lz)
		add_child(omni)

	# --- 1. Breakable Entrance Double Doors (Z = -4.5) ---
	_build_entrance_doors(door_wood_mat, sign_mat)

	# --- 2. Entry Ramp (Z: -5.5 -> -9.2, Y: 0.0 -> 0.88) ---
	var ramp_len: float = 3.7
	var ramp_h: float = 0.88
	var entry_pitch: float = atan2(ramp_h, ramp_len)
	var entry_slab_len: float = sqrt(ramp_len * ramp_len + ramp_h * ramp_h)
	var entry_body := StaticBody3D.new()
	entry_body.collision_layer = 8
	entry_body.collision_mask = 0
	entry_body.position = Vector3(0.0, ramp_h * 0.5 - 0.10, -7.35)
	entry_body.rotation = Vector3(entry_pitch, 0.0, 0.0)
	add_child(entry_body)

	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(5.6, 0.22, entry_slab_len)
	ecol.shape = ebox
	entry_body.add_child(ecol)

	var emi := MeshInstance3D.new()
	var emm := BoxMesh.new()
	emm.size = Vector3(5.6, 0.22, entry_slab_len)
	emi.mesh = emm
	emi.material_override = mahogany_mat
	entry_body.add_child(emi)

	# Glowing chevron guide onto table
	for arm: float in [-1.0, 1.0]:
		var bar := MeshInstance3D.new()
		var barm := BoxMesh.new()
		barm.size = Vector3(0.24, 0.03, 1.2)
		bar.mesh = barm
		bar.material_override = MAT_CHEVRON
		bar.position = Vector3(arm * 0.42, 0.12, 0.0)
		bar.rotation_degrees.y = arm * 34.0
		entry_body.add_child(bar)

	# --- 3. Giant Polished Mahogany & Glass Conference Table (Z: -9.2 to -119.2, len 110m, width 5.6m) ---
	var table_len: float = 110.0
	var table_z_mid: float = -64.2
	var table_body := StaticBody3D.new()
	table_body.collision_layer = 8
	table_body.collision_mask = 0
	table_body.position = Vector3(0.0, ramp_h - 0.12, table_z_mid)
	add_child(table_body)

	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(5.6, 0.24, table_len)
	tcol.shape = tbox
	table_body.add_child(tcol)

	var tmi := MeshInstance3D.new()
	var tmm := BoxMesh.new()
	tmm.size = Vector3(5.6, 0.24, table_len)
	tmi.mesh = tmm
	tmi.material_override = mahogany_mat
	table_body.add_child(tmi)

	# Glossy center glass inlay strip + chrome pedestals underneath
	var inlay := MeshInstance3D.new()
	var inm := BoxMesh.new()
	inlay.mesh = inm
	inm.size = Vector3(2.1, 0.02, table_len - 1.2)
	inlay.material_override = MAT_WINDOW_GLASS
	inlay.position = Vector3(0.0, 0.125, 0.0)
	table_body.add_child(inlay)

	for pz: float in [-48.0, -32.0, -16.0, 0.0, 16.0, 32.0, 48.0]:
		for px: float in [-1.8, 1.8]:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.12
			lm.bottom_radius = 0.20
			lm.height = ramp_h - 0.12
			leg.mesh = lm
			leg.material_override = MAT_CHROME
			leg.position = Vector3(px, -(ramp_h - 0.12) * 0.5, pz)
			table_body.add_child(leg)

	# Scatterable table props (laptops, folders, mugs) in 3 triggerable clusters
	_build_table_props(ramp_h)

	# Boardroom table surface detector for mahogany wood roll audio
	var table_zone := Area3D.new()
	table_zone.name = "BoardroomTableZone"
	table_zone.collision_layer = 2
	table_zone.collision_mask = 1
	table_zone.position = Vector3(0.0, ramp_h + 0.85, table_z_mid)
	table_zone.body_entered.connect(_on_table_zone_entered)
	table_zone.body_exited.connect(_on_table_zone_exited)
	add_child(table_zone)

	var tzcol := CollisionShape3D.new()
	var tzbox := BoxShape3D.new()
	tzbox.size = Vector3(5.6, 1.8, table_len)
	tzcol.shape = tzbox
	table_zone.add_child(tzcol)

	# --- 4. Panicking Meeting NPCs along both sides of the table (26 NPCs) ---
	var npc_zs: Array[float] = [-12.0, -20.5, -29.0, -37.5, -46.0, -54.5, -63.0, -71.5, -80.0, -88.5, -97.0, -105.5, -114.0]
	for nz: float in npc_zs:
		for side: float in [-1.0, 1.0]:
			var chair := CHAIR_MODEL_SCENE.instantiate() as Node3D
			chair.position = Vector3(side * 3.45, 0.0, nz)
			chair.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
			chair.scale = Vector3.ONE * 1.15
			add_child(chair)

			var npc := NPC_SCENE.instantiate() as Node3D
			npc.position = Vector3(side * 3.38, 0.0, nz)
			npc.rotation_degrees.y = 90.0 if side > 0.0 else -90.0
			add_child(npc)
			npc.configure(NPC_SCRIPT.BehaviorMode.MEETING, _player_ref)
			_npcs.append(npc)

	# --- 5. Exit Ramp + Breakable Projector Screen (Z: -119.2 -> -123.0) ---
	var exit_len: float = 3.8
	var exit_pitch: float = atan2(-ramp_h, exit_len)
	var exit_slab_len: float = sqrt(exit_len * exit_len + ramp_h * ramp_h)
	var exit_body := StaticBody3D.new()
	exit_body.collision_layer = 8
	exit_body.collision_mask = 0
	exit_body.position = Vector3(0.0, ramp_h * 0.5 - 0.10, -121.1)
	exit_body.rotation = Vector3(exit_pitch, 0.0, 0.0)
	add_child(exit_body)

	var xcol := CollisionShape3D.new()
	var xbox := BoxShape3D.new()
	xbox.size = Vector3(5.6, 0.22, exit_slab_len)
	xcol.shape = xbox
	exit_body.add_child(xcol)

	var xmi := MeshInstance3D.new()
	var xmm := BoxMesh.new()
	xmm.size = Vector3(5.6, 0.22, exit_slab_len)
	xmi.mesh = xmm
	xmi.material_override = mahogany_mat
	exit_body.add_child(xmi)

	_build_projector_exit(screen_glow_mat)


func _build_entrance_doors(door_wood_mat: Material, sign_mat: Material) -> void:
	# Door frame surround (leaves center 5.6m wide clear once smashed)
	for sx: float in [-4.4, 4.4]:
		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(3.0, 3.6, 0.35)
		wall.mesh = wm
		wall.material_override = MAT_CUBICLE
		wall.position = Vector3(sx, 1.8, -4.5)
		add_child(wall)

	var header := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(6.2, 0.72, 0.42)
	header.mesh = hm
	header.material_override = MAT_CHROME
	header.position = Vector3(0.0, 3.32, -4.5)
	add_child(header)

	var plaque := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(4.8, 0.42, 0.08)
	plaque.mesh = pm
	plaque.material_override = sign_mat
	plaque.position = Vector3(0.0, 3.32, -4.25)
	add_child(plaque)

	var plaque_lbl := Label3D.new()
	plaque_lbl.text = "EXECUTIVE BOARDROOM - DO NOT DISTURB"
	plaque_lbl.font_size = 38
	plaque_lbl.modulate = Color(1.0, 0.96, 0.88, 1.0)
	plaque_lbl.outline_size = 6
	plaque_lbl.position = Vector3(0.0, 3.32, -4.18)
	add_child(plaque_lbl)

	# Two RigidBody3D glass-and-wood double doors (frozen until player breaches)
	_door_left = _make_door_half(-1.42, door_wood_mat)
	_door_right = _make_door_half(1.42, door_wood_mat)

	# Breach Trigger Area3D
	var breach_area := Area3D.new()
	breach_area.name = "BreachTrigger"
	breach_area.collision_layer = 2
	breach_area.collision_mask = 1
	breach_area.position = Vector3(0.0, 1.4, -3.7)
	breach_area.body_entered.connect(_on_door_breach_entered)
	add_child(breach_area)

	var bcol := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(6.2, 2.8, 1.8)
	bcol.shape = bbox
	breach_area.add_child(bcol)

	# Glass & paper burst particles on door impact
	_breach_particles = _make_burst_particles(Vector3(0.0, 1.5, -4.6), Color(0.86, 0.96, 1.0, 0.92), 36)
	add_child(_breach_particles)


func _make_door_half(x_offset: float, wood_mat: Material) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 8
	rb.mass = 8.0
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.position = Vector3(x_offset, 1.45, -4.5)
	add_child(rb)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.75, 2.85, 0.14)
	col.shape = box
	rb.add_child(col)

	var frame_mi := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(2.75, 2.85, 0.12)
	frame_mi.mesh = fm
	frame_mi.material_override = wood_mat
	rb.add_child(frame_mi)

	var glass_mi := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(2.05, 1.85, 0.15)
	glass_mi.mesh = gm
	glass_mi.material_override = MAT_WINDOW_GLASS
	glass_mi.position = Vector3(0.0, 0.25, 0.0)
	rb.add_child(glass_mi)

	var handle := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.08, 0.55, 0.24)
	handle.mesh = hm
	handle.material_override = MAT_CHROME
	handle.position = Vector3(-signf(x_offset) * 1.15, 0.0, 0.0)
	rb.add_child(handle)
	return rb


func _build_table_props(table_y: float) -> void:
	var laptop_mat := StandardMaterial3D.new()
	laptop_mat.albedo_color = Color(0.22, 0.25, 0.30, 1.0)
	laptop_mat.metallic = 0.75
	laptop_mat.roughness = 0.28

	var cluster_zs: Array[float] = [-15.0, -28.0, -41.0, -54.0, -67.0, -80.0, -93.0, -106.0]
	for idx: int in range(cluster_zs.size()):
		var cz: float = cluster_zs[idx]
		var bodies: Array = []

		for px: float in [-1.5, 0.0, 1.5]:
			var rb := RigidBody3D.new()
			rb.collision_layer = 0
			rb.collision_mask = 8
			rb.mass = 1.5
			rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			rb.freeze = true
			rb.position = Vector3(px, table_y + 0.14, cz + randf_range(-0.9, 0.9))
			add_child(rb)

			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.45, 0.25, 0.45)
			col.shape = box
			rb.add_child(col)

			if absf(px) > 0.5:
				# Open Laptop
				var base := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.42, 0.03, 0.30)
				base.mesh = bm
				base.material_override = laptop_mat
				base.position = Vector3(0.0, -0.08, 0.0)
				rb.add_child(base)

				var lid := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(0.42, 0.28, 0.02)
				lid.mesh = lm
				lid.material_override = MAT_SPREADSHEET
				lid.position = Vector3(0.0, 0.05, -0.14)
				lid.rotation_degrees.x = -18.0
				rb.add_child(lid)
			else:
				# Center paper stack + coffee mug
				var stack := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(0.32, 0.09, 0.40)
				stack.mesh = sm
				stack.material_override = MAT_PAPER
				stack.position = Vector3(-0.18, -0.06, 0.0)
				rb.add_child(stack)

				var mug := MUG_TS_SCENE.instantiate() as Node3D
				mug.scale = Vector3.ONE * 1.15
				mug.position = Vector3(0.18, -0.10, 0.0)
				rb.add_child(mug)

			bodies.append(rb)

		_scatter_groups.append(bodies)

		var zone := Area3D.new()
		zone.collision_layer = 2
		zone.collision_mask = 1
		zone.position = Vector3(0.0, table_y + 0.7, cz)
		zone.body_entered.connect(_on_prop_cluster_entered.bind(idx))
		add_child(zone)

		var zcol := CollisionShape3D.new()
		var zbox := BoxShape3D.new()
		zbox.size = Vector3(5.2, 1.4, 2.2)
		zcol.shape = zbox
		zone.add_child(zcol)


func _build_projector_exit(screen_glow_mat: Material) -> void:
	_screen_intact = Node3D.new()
	_screen_intact.position = Vector3(0.0, 1.85, -121.6)
	add_child(_screen_intact)

	var screen_mi := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(5.2, 2.5, 0.08)
	screen_mi.mesh = sm
	screen_mi.material_override = screen_glow_mat
	_screen_intact.add_child(screen_mi)

	var lbl := Label3D.new()
	lbl.text = "Q4 SYNERGY ↓\n(-99.4%)"
	lbl.font_size = 56
	lbl.modulate = Color(0.86, 0.12, 0.12, 1.0)
	lbl.outline_size = 8
	lbl.position = Vector3(0.0, 0.18, 0.08)
	_screen_intact.add_child(lbl)

	# Red downward crash bar chart graphic
	for bi: int in range(4):
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var bh: float = 1.15 - float(bi) * 0.24
		bm.size = Vector3(0.45, bh, 0.04)
		bar.mesh = bm
		bar.material_override = MAT_CHEVRON
		bar.position = Vector3(-1.2 + float(bi) * 0.8, -0.55 + bh * 0.5, 0.06)
		_screen_intact.add_child(bar)

	_screen_rigid_left = _make_screen_half(-1.3, screen_glow_mat)
	_screen_rigid_right = _make_screen_half(1.3, screen_glow_mat)
	_screen_particles = _make_burst_particles(Vector3(0.0, 1.75, -121.6), Color(1.0, 0.98, 0.92, 0.95), 32)
	add_child(_screen_particles)

	var trig := Area3D.new()
	trig.name = "ScreenTrigger"
	trig.collision_layer = 2
	trig.collision_mask = 1
	trig.position = Vector3(0.0, 1.5, -121.2)
	trig.body_entered.connect(_on_screen_breach_entered)
	add_child(trig)

	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(5.8, 2.8, 1.8)
	scol.shape = sbox
	trig.add_child(scol)


func _make_screen_half(x_offset: float, mat: Material) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 8
	rb.mass = 4.0
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.visible = false
	rb.position = Vector3(x_offset, 1.85, -121.6)
	add_child(rb)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.5, 2.4, 0.1)
	col.shape = box
	rb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.5, 2.4, 0.08)
	mi.mesh = bm
	mi.material_override = mat
	rb.add_child(mi)
	return rb


func _make_burst_particles(pos: Vector3, color: Color, amount: int) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.position = pos
	gp.emitting = false
	gp.one_shot = true
	gp.explosiveness = 0.92
	gp.amount = amount
	gp.lifetime = 1.4

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.0, 0.35, -1.0)
	pmat.spread = 48.0
	pmat.initial_velocity_min = 9.0
	pmat.initial_velocity_max = 22.0
	pmat.gravity = Vector3(0.0, -14.0, 0.0)
	pmat.angular_velocity_min = -260.0
	pmat.angular_velocity_max = 260.0
	gp.process_material = pmat

	var qm := QuadMesh.new()
	qm.size = Vector2(0.28, 0.36)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = color
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = color
	smat.emission_energy_multiplier = 0.6
	qm.material = smat
	gp.draw_pass_1 = qm
	return gp


func _on_door_breach_entered(body: Node3D) -> void:
	if _doors_breached or not (body is ChairRacer):
		return
	_doors_breached = true

	var basis_world: Basis = global_transform.basis
	if is_instance_valid(_door_left):
		_door_left.freeze = false
		_door_left.apply_central_impulse(basis_world * Vector3(-6.5, 4.8, -28.0) * _door_left.mass)
		_door_left.apply_torque_impulse(basis_world * Vector3(3.5, 5.2, 2.0) * _door_left.mass)
	if is_instance_valid(_door_right):
		_door_right.freeze = false
		_door_right.apply_central_impulse(basis_world * Vector3(6.5, 4.8, -28.0) * _door_right.mass)
		_door_right.apply_torque_impulse(basis_world * Vector3(-3.5, -5.2, -2.0) * _door_right.mass)
	if is_instance_valid(_breach_particles):
		_breach_particles.restart()
		_breach_particles.emitting = true

	AudioManager.play_door_break()
	AudioManager.play_glass_break()
	boardroom_breached.emit()


func _on_prop_cluster_entered(body: Node3D, idx: int) -> void:
	if not (body is ChairRacer) or idx < 0 or idx >= _scatter_groups.size():
		return
	var basis_world: Basis = global_transform.basis
	var scattered_any: bool = false
	var cluster_pos: Vector3 = global_position
	for rb_var: Variant in _scatter_groups[idx]:
		var rb := rb_var as RigidBody3D
		if is_instance_valid(rb) and rb.freeze:
			scattered_any = true
			cluster_pos = rb.global_position
			rb.freeze = false
			var imp := Vector3(randf_range(-5.5, 5.5), randf_range(4.2, 7.2), randf_range(-16.0, -9.0))
			rb.apply_central_impulse((basis_world * imp) * rb.mass)
			rb.apply_torque_impulse(Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)))
	if scattered_any:
		AudioManager.play_desk_clatter(1.0)


func _on_table_zone_entered(body: Node3D) -> void:
	if body is ChairRacer:
		(body as ChairRacer).set_on_boardroom_table(true)


func _on_table_zone_exited(body: Node3D) -> void:
	if body is ChairRacer:
		(body as ChairRacer).set_on_boardroom_table(false)


func _on_screen_breach_entered(body: Node3D) -> void:
	if _screen_breached or not (body is ChairRacer):
		return
	_screen_breached = true
	if is_instance_valid(_screen_intact):
		_screen_intact.visible = false
	var basis_world: Basis = global_transform.basis
	if is_instance_valid(_screen_rigid_left):
		_screen_rigid_left.visible = true
		_screen_rigid_left.freeze = false
		_screen_rigid_left.apply_central_impulse(basis_world * Vector3(-5.0, 4.5, -24.0) * _screen_rigid_left.mass)
	if is_instance_valid(_screen_rigid_right):
		_screen_rigid_right.visible = true
		_screen_rigid_right.freeze = false
		_screen_rigid_right.apply_central_impulse(basis_world * Vector3(5.0, 4.5, -24.0) * _screen_rigid_right.mass)
	if is_instance_valid(_screen_particles):
		_screen_particles.restart()
		_screen_particles.emitting = true
	var racer := body as ChairRacer
	racer.turbo_bonus_speed = maxf(racer.turbo_bonus_speed, 7.0)
	racer.turbo_timer = maxf(racer.turbo_timer, 0.85)
	AudioManager.play_glass_break()
	screen_breached.emit()
