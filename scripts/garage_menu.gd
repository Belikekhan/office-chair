class_name GarageMenu
extends Node3D

const RacerVisualBuilderScript = preload("res://scripts/racer_visual_builder.gd")
const StageConfigScript = preload("res://scripts/stage_config.gd")
const UIThemeBuilderScript = preload("res://scripts/ui_theme_builder.gd")
const GarageCameraScript = preload("res://scripts/garage_camera.gd")
const MUG_TS_SCENE: PackedScene = preload("res://assets/models/toxsam/coffeemug.glb")

const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_GLASS: Material = preload("res://materials/window_shatter_glass.tres")
const MAT_LIGHT: Material = preload("res://materials/fluorescent_light.tres")
const MAT_SPREADSHEET: Material = preload("res://materials/monitor_spreadsheet.tres")
const MAT_PAPER: Material = preload("res://materials/paper_sheet.tres")

const TABLE_ORDER: Array[String] = [
	"hardworking_employee",
	"boss",
	"hr",
	"chill_guy",
	"manager",
]

const CHIP_SHORT_NAMES: Dictionary = {
	"hardworking_employee": "Employee",
	"boss": "The Boss",
	"manager": "Manager",
	"hr": "HR",
	"chill_guy": "Chill Guy",
}

const SEAT_TRANSFORMS: Dictionary = {
	"boss": {"pos": Vector3(0.0, 0.0, -5.08), "yaw_deg": 180.0},
	"hardworking_employee": {"pos": Vector3(-1.54, 0.0, -1.95), "yaw_deg": -90.0},
	"manager": {"pos": Vector3(-1.54, 0.0, 1.85), "yaw_deg": -90.0},
	"hr": {"pos": Vector3(1.54, 0.0, -1.95), "yaw_deg": 90.0},
	"chill_guy": {"pos": Vector3(1.54, 0.0, 1.85), "yaw_deg": 90.0},
}

var _seat_rigs: Dictionary = {} # char_id -> { "root": Node3D, "visual": Node3D, "worker": Node3D, "chair_root": Node3D, "hip_pitch": float, "phase": float }
var _attendee_buttons: Dictionary = {}
var _chair_buttons: Dictionary = {}
var _selection_ring: MeshInstance3D = null
var _meeting_elapsed: float = 0.0
var _time: float = 0.0
var _prev_char_id: String = ""

@onready var conference_table_root: Node3D = $ConferenceRoom/ConferenceTable
@onready var seats_root: Node3D = $SeatsRoot
@onready var camera_targets: Node3D = $CameraTargets
@onready var garage_camera: GarageCameraScript = $GarageCamera
@onready var active_spotlight: SpotLight3D = $ActiveSpotlight

@onready var ui_root: Control = $HUD/UIRoot
@onready var rec_dot_label: Label = $HUD/UIRoot/TopLeftRecPill/HBox/RecDot
@onready var timer_label: Label = $HUD/UIRoot/TopLeftRecPill/HBox/TimerLabel

@onready var char_name_label: Label = $HUD/UIRoot/RightSidebar/VBox/EmployeeCard/VBox/CharNameLabel
@onready var char_desc_label: Label = $HUD/UIRoot/RightSidebar/VBox/EmployeeCard/VBox/CharDescLabel

@onready var chair_list: VBoxContainer = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/ChairList
@onready var chair_desc_label: Label = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/ChairDescLabel
@onready var speed_bar: ProgressBar = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/SpeedRow/SpeedBar
@onready var speed_val_label: Label = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/SpeedRow/Header/SpeedValLabel
@onready var slide_bar: ProgressBar = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/SlideRow/SlideBar
@onready var slide_val_label: Label = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/SlideRow/Header/SlideValLabel
@onready var handling_bar: ProgressBar = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/HandlingRow/HandlingBar
@onready var handling_val_label: Label = $HUD/UIRoot/RightSidebar/VBox/ChairSelectorCard/VBox/HandlingRow/Header/HandlingValLabel

@onready var attendee_row: HBoxContainer = $HUD/UIRoot/BottomCallBar/HBox/AttendeeRow
@onready var back_button: Button = $HUD/UIRoot/BottomCallBar/HBox/BackButton
@onready var race_button: Button = $HUD/UIRoot/BottomCallBar/HBox/RaceNowButton


func _ready() -> void:
	_build_boardroom_props()
	_spawn_all_seated_attendees()
	_apply_meeting_ui_styles()
	_populate_buttons()
	AudioManager.play_main_theme(-12.0)

	back_button.pressed.connect(_on_back_pressed)
	race_button.pressed.connect(_on_race_pressed)

	_prev_char_id = CustomizationManager.selected_character_id
	_refresh_selection_state(true, false)
	UIThemeBuilderScript.attach_button_juice(ui_root)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		_cycle_attendee(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right"):
		_cycle_attendee(1)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	_meeting_elapsed += delta

	var mins: int = int(_meeting_elapsed / 60.0)
	var secs: int = int(_meeting_elapsed) % 60
	timer_label.text = "%02d:%02d" % [mins, secs]
	rec_dot_label.modulate.a = 0.45 + 0.55 * absf(sin(_meeting_elapsed * 2.6))

	_animate_seated_attendees()


func _cycle_attendee(step: int) -> void:
	var idx: int = TABLE_ORDER.find(CustomizationManager.selected_character_id)
	if idx < 0:
		idx = 0
	var next_idx: int = posmod(idx + step, TABLE_ORDER.size())
	_on_character_selected(TABLE_ORDER[next_idx])


func _build_boardroom_props() -> void:
	var mahogany := StandardMaterial3D.new()
	mahogany.albedo_color = Color(0.22, 0.10, 0.06, 1.0)
	mahogany.metallic = 0.08
	mahogany.roughness = 0.14
	mahogany.clearcoat_enabled = true
	mahogany.clearcoat = 0.5

	var laptop_mat := StandardMaterial3D.new()
	laptop_mat.albedo_color = Color(0.22, 0.25, 0.30, 1.0)
	laptop_mat.metallic = 0.72
	laptop_mat.roughness = 0.28

	# 10m x 2.2m Polished Conference Table (Z: -4.6 to +4.6, tabletop at Y = 0.76)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(2.2, 0.09, 9.2)
	top.mesh = tm
	top.material_override = mahogany
	top.position = Vector3(0.0, 0.715, 0.0)
	conference_table_root.add_child(top)

	# Frosted glass inlay strip along center
	var inlay := MeshInstance3D.new()
	var im := BoxMesh.new()
	im.size = Vector3(0.76, 0.015, 8.4)
	inlay.mesh = im
	inlay.material_override = MAT_GLASS
	inlay.position = Vector3(0.0, 0.765, 0.0)
	conference_table_root.add_child(inlay)

	# Chrome table pedestals
	for pz: float in [-3.4, 0.0, 3.4]:
		var ped := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.12
		pm.bottom_radius = 0.34
		pm.height = 0.68
		ped.mesh = pm
		ped.material_override = MAT_CHROME
		ped.position = Vector3(0.0, 0.34, pz)
		conference_table_root.add_child(ped)

	# Laptops, folders & coffee mugs neatly placed per seat on the tabletop (Y = 0.76)
	for pos_item: Array in [
		[Vector3(0.0, 0.76, -4.15), 180.0],
		[Vector3(-0.72, 0.76, -1.95), -90.0],
		[Vector3(-0.72, 0.76, 1.85), -90.0],
		[Vector3(0.72, 0.76, -1.95), 90.0],
		[Vector3(0.72, 0.76, 1.85), 90.0],
	]:
		var lpos: Vector3 = pos_item[0]
		var lyaw: float = pos_item[1]
		var prop_group := Node3D.new()
		prop_group.position = lpos
		prop_group.rotation_degrees.y = lyaw
		conference_table_root.add_child(prop_group)

		var lbase := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		lbm.size = Vector3(0.36, 0.02, 0.25)
		lbase.mesh = lbm
		lbase.material_override = laptop_mat
		lbase.position = Vector3(0.0, 0.01, 0.0)
		prop_group.add_child(lbase)

		var llid := MeshInstance3D.new()
		var llm := BoxMesh.new()
		llm.size = Vector3(0.36, 0.23, 0.018)
		llid.mesh = llm
		llid.material_override = MAT_SPREADSHEET
		llid.position = Vector3(0.0, 0.12, -0.115)
		llid.rotation_degrees.x = -18.0
		prop_group.add_child(llid)

		var mug := MUG_TS_SCENE.instantiate() as Node3D
		mug.scale = Vector3.ONE * 0.9
		mug.position = Vector3(0.28, 0.0, 0.04)
		prop_group.add_child(mug)

		var pad := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.22, 0.012, 0.28)
		pad.mesh = pm
		pad.material_override = MAT_PAPER
		pad.position = Vector3(-0.30, 0.008, 0.02)
		pad.rotation_degrees.y = 12.0
		prop_group.add_child(pad)

	# Glowing "Q4 SYNERGY" Projector Screen on the back wall behind The Boss
	var screen_frame := MeshInstance3D.new()
	var sfm := BoxMesh.new()
	sfm.size = Vector3(4.8, 2.35, 0.08)
	screen_frame.mesh = sfm
	screen_frame.material_override = MAT_CHROME
	screen_frame.position = Vector3(0.0, 2.15, -7.22)
	conference_table_root.add_child(screen_frame)

	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.14, 0.16, 0.28, 1.0)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.30, 0.34, 0.65, 1.0)
	screen_mat.emission_energy_multiplier = 1.4

	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(4.55, 2.10, 0.04)
	screen.mesh = sm
	screen.material_override = screen_mat
	screen.position = Vector3(0.0, 2.15, -7.17)
	conference_table_root.add_child(screen)

	var screen_lbl := Label3D.new()
	screen_lbl.text = "Q4 SYNERGY\n▲ +0.02%   |   CHAIR DRIFT: BANNED"
	screen_lbl.font_size = 44
	screen_lbl.modulate = Color(0.96, 0.98, 1.0, 1.0)
	screen_lbl.outline_size = 6
	screen_lbl.position = Vector3(0.0, 2.28, -7.12)
	conference_table_root.add_child(screen_lbl)

	# Ceiling fluorescent panels + glass wall mullions
	for cz: float in [-4.5, -1.5, 1.5, 4.5]:
		var troffer := MeshInstance3D.new()
		var trm := BoxMesh.new()
		trm.size = Vector3(2.8, 0.06, 0.85)
		troffer.mesh = trm
		troffer.material_override = MAT_LIGHT
		troffer.position = Vector3(0.0, 4.18, cz)
		conference_table_root.add_child(troffer)

		for sx: float in [-5.18, 5.18]:
			var mullion := MeshInstance3D.new()
			var mm := BoxMesh.new()
			mm.size = Vector3(0.16, 4.2, 0.16)
			mullion.mesh = mm
			mullion.material_override = MAT_CHROME
			mullion.position = Vector3(sx, 2.1, cz)
			conference_table_root.add_child(mullion)

	# Subtle glowing Teams-indigo ring around the active employee's chair base
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = UIThemeBuilderScript.TEAMS_PURPLE
	ring_mat.emission_enabled = true
	ring_mat.emission = UIThemeBuilderScript.TEAMS_PURPLE_HOVER
	ring_mat.emission_energy_multiplier = 2.6

	_selection_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.56
	rm.outer_radius = 0.63
	_selection_ring.mesh = rm
	_selection_ring.material_override = ring_mat
	_selection_ring.position = Vector3(0.0, 0.015, 0.0)
	conference_table_root.add_child(_selection_ring)


func _spawn_all_seated_attendees() -> void:
	for i: int in range(TABLE_ORDER.size()):
		var cid: String = TABLE_ORDER[i]
		var spec: Dictionary = SEAT_TRANSFORMS[cid]
		var seat_root := Node3D.new()
		seat_root.name = "Seat_" + cid
		seat_root.position = spec["pos"]
		seat_root.rotation_degrees.y = float(spec["yaw_deg"])
		seats_root.add_child(seat_root)

		var visual := Node3D.new()
		visual.name = "VisualRoot"
		seat_root.add_child(visual)

		var chair_id: String = CustomizationManager.selected_chair_id if cid == CustomizationManager.selected_character_id else "office_chair"
		var vis_info: Dictionary = RacerVisualBuilderScript.apply_selection(visual, cid, chair_id)
		_seat_rigs[cid] = {
			"root": seat_root,
			"visual": visual,
			"worker": vis_info.get("worker_body", null),
			"chair_root": vis_info.get("executive_chair", null),
			"hip_pitch": float(vis_info.get("base_hip_pitch", 10.0)),
			"phase": float(i) * 1.25,
		}


func _animate_seated_attendees() -> void:
	for cid: String in TABLE_ORDER:
		var rig: Dictionary = _seat_rigs.get(cid, {})
		var worker := rig.get("worker", null) as Node3D
		if worker == null or not is_instance_valid(worker):
			continue
		var phase: float = float(rig.get("phase", 0.0))
		var hip_pitch: float = float(rig.get("hip_pitch", 10.0))
		var is_focused: bool = cid == CustomizationManager.selected_character_id

		var torso := worker.get_node_or_null("TorsoPivot") as Node3D
		var head := worker.get_node_or_null("TorsoPivot/HeadPivot") as Node3D
		var arm_l := worker.get_node_or_null("TorsoPivot/ArmLeftPivot") as Node3D
		var arm_r := worker.get_node_or_null("TorsoPivot/ArmRightPivot") as Node3D
		var hip_l := worker.get_node_or_null("HipLeftPivot") as Node3D
		var hip_r := worker.get_node_or_null("HipRightPivot") as Node3D

		if torso != null:
			var base_lean: float = 11.0 if cid == "chill_guy" else (-4.0 if cid == "boss" else -2.0)
			torso.rotation_degrees.x = base_lean + sin(_time * 1.6 + phase) * 2.2
			torso.rotation_degrees.z = sin(_time * 0.9 + phase) * 1.5
		if head != null:
			var look_amp: float = 12.0 if is_focused else 8.0
			head.rotation_degrees.y = sin(_time * 1.15 + phase) * look_amp
			head.rotation_degrees.x = sin(_time * 2.1 + phase) * 3.5
		if arm_l != null:
			arm_l.rotation_degrees.x = 6.0 + sin(_time * 2.8 + phase) * 3.5
		if arm_r != null:
			arm_r.rotation_degrees.x = 6.0 + cos(_time * 2.5 + phase) * 3.5
		if hip_l != null:
			hip_l.rotation_degrees = Vector3(hip_pitch, 6.0, 3.0)
		if hip_r != null:
			hip_r.rotation_degrees = Vector3(hip_pitch, -6.0, -3.0)


func _apply_meeting_ui_styles() -> void:
	var italic_font: SystemFont = UIThemeBuilderScript.make_italic_font()
	var mono_font: SystemFont = UIThemeBuilderScript.make_mono_font()
	char_desc_label.add_theme_font_override("font", italic_font)
	chair_desc_label.add_theme_font_override("font", italic_font)
	timer_label.add_theme_font_override("font", mono_font)
	speed_val_label.add_theme_font_override("font", mono_font)
	slide_val_label.add_theme_font_override("font", mono_font)
	handling_val_label.add_theme_font_override("font", mono_font)

	_apply_teams_btn(
		back_button,
		UIThemeBuilderScript.TEAMS_BUBBLE_BG,
		UIThemeBuilderScript.TEAMS_BORDER,
		Color("#3A3A3D"),
		UIThemeBuilderScript.TEAMS_PURPLE
	)
	_apply_teams_btn(
		race_button,
		UIThemeBuilderScript.TEAMS_PURPLE,
		UIThemeBuilderScript.TEAMS_PURPLE,
		UIThemeBuilderScript.TEAMS_PURPLE_HOVER,
		Color(0.66, 0.68, 0.98, 1.0)
	)


func _apply_teams_btn(btn: Button, bg: Color, border: Color, hover_bg: Color, hover_border: Color) -> void:
	btn.add_theme_stylebox_override("normal", UIThemeBuilderScript.make_panel_style(bg, border, 1, 6, 10.0, 6.0))
	btn.add_theme_stylebox_override("hover", UIThemeBuilderScript.make_panel_style(hover_bg, hover_border, 1, 6, 10.0, 6.0))
	btn.add_theme_stylebox_override("pressed", UIThemeBuilderScript.make_panel_style(bg.darkened(0.22), hover_border, 1, 6, 10.0, 6.0))
	btn.add_theme_stylebox_override("focus", UIThemeBuilderScript.make_panel_style(hover_bg, hover_border, 1, 6, 10.0, 6.0))


func _populate_buttons() -> void:
	for cid: String in TABLE_ORDER:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(126, 38)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = String(CHIP_SHORT_NAMES.get(cid, cid))
		btn.add_theme_font_size_override("font_size", 12)
		btn.set_meta("custom_click_sfx", true)
		btn.pressed.connect(func() -> void: _on_character_selected(cid))
		attendee_row.add_child(btn)
		_attendee_buttons[cid] = btn

	for chid: String in CustomizationManager.CHAIR_ORDER:
		var chdata: Dictionary = CustomizationManager.get_chair_data(chid)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 31)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = String(chdata["name"])
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func() -> void: _on_chair_selected(chid))
		chair_list.add_child(btn)
		_chair_buttons[chid] = btn


func _on_character_selected(char_id: String) -> void:
	if char_id == CustomizationManager.selected_character_id:
		return
	_prev_char_id = CustomizationManager.selected_character_id
	CustomizationManager.select_character(char_id)
	_refresh_selection_state(false, true)


func _on_chair_selected(chair_id: String) -> void:
	CustomizationManager.select_chair(chair_id)
	_swap_chair_on_seat(CustomizationManager.selected_character_id, chair_id, true)
	_update_sidebar_and_chips()


func _swap_chair_on_seat(cid: String, chair_id: String, pop_anim: bool) -> void:
	var rig: Dictionary = _seat_rigs.get(cid, {})
	var visual := rig.get("visual", null) as Node3D
	if visual == null:
		return
	var vis_info: Dictionary = RacerVisualBuilderScript.apply_selection(visual, cid, chair_id)
	var chair_root := vis_info.get("executive_chair", null) as Node3D
	rig["worker"] = vis_info.get("worker_body", null)
	rig["chair_root"] = chair_root
	rig["hip_pitch"] = float(vis_info.get("base_hip_pitch", 10.0))
	_seat_rigs[cid] = rig

	if pop_anim and chair_root != null:
		chair_root.scale = Vector3(0.84, 0.76, 0.84)
		var tw: Tween = create_tween()
		tw.tween_property(chair_root, "scale", Vector3(1.06, 1.08, 1.06), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(chair_root, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _refresh_selection_state(instant_cam: bool, pop_chair: bool) -> void:
	var cid: String = CustomizationManager.selected_character_id
	var chid: String = CustomizationManager.selected_chair_id

	# Restore previous seat back to standard office chair so active chair moves onto the newly focused attendee
	if not _prev_char_id.is_empty() and _prev_char_id != cid:
		_swap_chair_on_seat(_prev_char_id, "office_chair", false)
	_swap_chair_on_seat(cid, chid, pop_chair)
	_prev_char_id = cid

	# Move spotlight & glow ring cleanly onto selected attendee
	var spec: Dictionary = SEAT_TRANSFORMS.get(cid, {"pos": Vector3.ZERO})
	var seat_pos: Vector3 = spec["pos"]
	if _selection_ring != null:
		_selection_ring.position = Vector3(seat_pos.x, 0.015, seat_pos.z)
	if active_spotlight != null:
		active_spotlight.position = Vector3(seat_pos.x, 3.45, seat_pos.z)

	# Glide Camera3D smoothly to selected employee's CamPoint
	var cam_marker := camera_targets.get_node_or_null("CamPoint_" + cid) as Marker3D
	var look_marker := camera_targets.get_node_or_null("Look_" + cid) as Marker3D
	if cam_marker != null and look_marker != null:
		garage_camera.focus_to(cam_marker.global_position, look_marker.global_position, 0.65, instant_cam)

	_update_sidebar_and_chips()


func _update_sidebar_and_chips() -> void:
	var cid: String = CustomizationManager.selected_character_id
	var chid: String = CustomizationManager.selected_chair_id

	var cdata: Dictionary = CustomizationManager.get_character_data(cid)
	var chdata: Dictionary = CustomizationManager.get_chair_data(chid)

	char_name_label.text = String(cdata["name"]).to_upper()
	char_desc_label.text = String(cdata["description"])

	chair_desc_label.text = String(chdata["description"])

	var speed_pct: float = clampf(float(chdata["speed_mult"]) * 100.0, 20.0, 140.0)
	var slide_pct: float = clampf((2.0 - float(chdata["drift_grip_mult"])) * 100.0, 20.0, 140.0)
	var handling_pct: float = clampf(float(chdata["handling_mult"]) * 100.0, 20.0, 140.0)

	speed_bar.value = speed_pct
	speed_val_label.text = "%d%%" % int(round(speed_pct))
	slide_bar.value = slide_pct
	slide_val_label.text = "%d%%" % int(round(slide_pct))
	handling_bar.value = handling_pct
	handling_val_label.text = "%d%%" % int(round(handling_pct))

	for key: String in _attendee_buttons.keys():
		var b: Button = _attendee_buttons[key]
		var short_name: String = String(CHIP_SHORT_NAMES.get(key, key))
		if key == cid:
			b.text = "● " + short_name
			_apply_teams_btn(
				b,
				Color("#32346E"),
				UIThemeBuilderScript.TEAMS_PURPLE_HOVER,
				Color("#3E4182"),
				Color(0.75, 0.78, 1.0, 1.0)
			)
		else:
			b.text = short_name
			_apply_teams_btn(
				b,
				UIThemeBuilderScript.TEAMS_BUBBLE_BG,
				UIThemeBuilderScript.TEAMS_BORDER,
				Color("#39393E"),
				UIThemeBuilderScript.TEAMS_PURPLE
			)

	for key: String in _chair_buttons.keys():
		var b: Button = _chair_buttons[key]
		var chname: String = String(CustomizationManager.get_chair_data(key)["name"])
		if key == chid:
			b.text = "%s   [ASSIGNED]" % chname
			_apply_teams_btn(
				b,
				Color("#32346E"),
				UIThemeBuilderScript.TEAMS_PURPLE_HOVER,
				Color("#3E4182"),
				Color(0.75, 0.78, 1.0, 1.0)
			)
		else:
			b.text = chname
			_apply_teams_btn(
				b,
				UIThemeBuilderScript.TEAMS_HEADER_BG,
				UIThemeBuilderScript.TEAMS_BORDER,
				UIThemeBuilderScript.TEAMS_BUBBLE_BG,
				UIThemeBuilderScript.TEAMS_PURPLE
			)


func _on_back_pressed() -> void:
	StageConfigScript.skip_menu_on_load = false
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _on_race_pressed() -> void:
	StageConfigScript.skip_menu_on_load = true
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
