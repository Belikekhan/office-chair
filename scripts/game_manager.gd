class_name GameManager
extends Node3D

const ChairRacerScript = preload("res://scripts/chair_racer.gd")
const TrackManagerScript = preload("res://scripts/track_manager.gd")
const OfficeRoomScript = preload("res://scripts/office_room.gd")
const RacingCameraScript = preload("res://scripts/racing_camera.gd")
const AIChairRacerScript = preload("res://scripts/ai_chair_racer.gd")
const RaceMinimapScript = preload("res://scripts/race_minimap.gd")
const SaveDataScript = preload("res://scripts/save_data.gd")
const StageConfigScript = preload("res://scripts/stage_config.gd")
const UIThemeBuilderScript = preload("res://scripts/ui_theme_builder.gd")
const MAT_DESK_WOOD: Material = preload("res://materials/desk_wood.tres")
const MAT_DESK_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_DESK_SCREEN: Material = preload("res://materials/monitor_spreadsheet.tres")
const MAT_DESK_PAPER: Material = preload("res://materials/paper_sheet.tres")
const DESK_MUG_SCENE: PackedScene = preload("res://assets/models/toxsam/coffeemug.glb")
const MOTION_BLUR_SHADER: Shader = preload("res://materials/radial_motion_blur.gdshader")

const TOAST_ITEMS: Array[Array] = [
	["Boss • Teams", "Quick 2-hour sync right now?"],
	["Calendar", "Meeting starting in 0 mins"],
	["HR Dept", "Can we chat at 4:55 PM?"],
	["IT Support", "Chair wheel warranty voided!"],
	["CEO • All Hands", "Great hustle! Return the monitor."],
]

enum GameState {
	MENU,
	TRANSITION,
	PLAYING,
	GAME_OVER,
}

var _stage_id: int = 0
var _game_state: GameState = GameState.MENU
var _pan_timer: float = 0.0
var _racer_started_in_pan: bool = false
var deadline_timer: float = 30.0
var is_game_over: bool = false
var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _toast_index: int = 0
var _next_dist_toast: float = 250.0
var _high_speed_toasted: bool = false
var _espresso_count: int = 0
var _bonus_score: int = 0
var _unread_chat_count: int = 0
var _top_speed_kmh: int = 0
var _stumble_toast_cooldown: float = 0.0
var _bw_intensity: float = 0.0
var _motion_blur_rect: ColorRect = null
var _motion_blur_mat: ShaderMaterial = null
var _motion_blur_val: float = 0.0
var _surge_fill_style: StyleBoxFlat

var _menu_panel: PanelContainer = null
var _menu_best_label: Label = null
var _menu_driver_label: Label = null
var _menu_chair_label: Label = null
var _menu_level_label: Label = null
var _menu_traits_label: Label = null
var _menu_start_btn: Button = null
var _menu_bgm_btn: Button = null
var _menu_sfx_btn: Button = null
var _start_desk_root: Node3D = null
var _start_desk_bodies: Array[RigidBody3D] = []
var _start_desk_papers: GPUParticles3D = null

var _ai_racers: Array[AIChairRacerScript] = []
var _race_elapsed: float = 0.0
var _player_spine_progress: float = 0.0
var _player_finished: bool = false
var _player_finish_time: float = 0.0
var _player_rank: int = 1
var _rank_label: Label = null
var _standings_label: Label = null
var _ai_bump_cooldown: float = 0.0
var _top_menu_popup: PanelContainer = null
var _top_sound_btn: Button = null
var _minimap_panel: PanelContainer = null
var _minimap: RaceMinimapScript = null

var _powerup_slot: VBoxContainer = null
var _powerup_tile: PanelContainer = null
var _powerup_tile_style: StyleBoxFlat = null
var _powerup_icon_label: Label = null
var _powerup_tag_label: Label = null
var _powerup_bar: ProgressBar = null
var _powerup_bar_fill: StyleBoxFlat = null
var _powerup_dot: Panel = null

@onready var racer: ChairRacerScript = $ChairRacer
@onready var track_manager: TrackManagerScript = $TrackManager
@onready var office_room: OfficeRoomScript = $OfficeRoom
@onready var camera: RacingCameraScript = $RacingCamera
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var speed_streaks: GPUParticles3D = $RacingCamera/SpringArm3D/Camera3D/SpeedStreaks

@onready var ui_root: Control = $HUD/UIRoot
@onready var bw_overlay: ColorRect = $HUD/UIRoot/BWOverlay
@onready var menu_button: Button = $HUD/UIRoot/TopLeftMenu
@onready var bgm_hud_btn: Button = $HUD/UIRoot/TopLeftBgmBtn
@onready var sfx_hud_btn: Button = $HUD/UIRoot/TopLeftSfxBtn
@onready var deadline_pill: Control = $HUD/UIRoot/DeadlinePill
@onready var dock_hud: Control = $HUD/UIRoot/DockHUD
@onready var stage_label: Label = $HUD/UIRoot/DeadlinePill/HBox/StageLabel
@onready var deadline_label: Label = $HUD/UIRoot/DeadlinePill/HBox/DeadlineLabel

@onready var toast_banner: PanelContainer = $HUD/UIRoot/ToastBanner
@onready var toast_sender_label: Label = $HUD/UIRoot/ToastBanner/HBox/TextVBox/ToastSenderLabel
@onready var toast_body_label: Label = $HUD/UIRoot/ToastBanner/HBox/TextVBox/ToastBodyLabel

@onready var speed_number_label: Label = $HUD/UIRoot/DockHUD/DockRow/VelocitySlot/Wrap/Tile/VBox/SpeedLine/SpeedNumberLabel
@onready var surge_bar: ProgressBar = $HUD/UIRoot/DockHUD/DockRow/VelocitySlot/Wrap/Tile/VBox/SurgeBar
@onready var distance_label: Label = $HUD/UIRoot/DockHUD/DockRow/CommuteSlot/Wrap/Tile/VBox/DistanceLabel
@onready var espresso_tile: Control = $HUD/UIRoot/DockHUD/DockRow/EspressoSlot/Wrap/Tile
@onready var espresso_badge_label: Label = $HUD/UIRoot/DockHUD/DockRow/EspressoSlot/Wrap/EspressoBadge/EspressoBadgeLabel
@onready var score_label: Label = $HUD/UIRoot/DockHUD/DockRow/MetricsSlot/Wrap/Tile/VBox/ScoreLabel
@onready var chat_tile: Control = $HUD/UIRoot/DockHUD/DockRow/ChatSlot/Wrap/Tile
@onready var chat_badge: PanelContainer = $HUD/UIRoot/DockHUD/DockRow/ChatSlot/Wrap/ChatBadge
@onready var chat_badge_label: Label = $HUD/UIRoot/DockHUD/DockRow/ChatSlot/Wrap/ChatBadge/ChatBadgeLabel
@onready var drift_banner_label: Label = $HUD/UIRoot/DriftBannerLabel

@onready var game_over_panel: Control = $HUD/UIRoot/GameOverOverlay
@onready var title_label: Label = $HUD/UIRoot/GameOverOverlay/Panel/VBox/TitleLabel
@onready var reason_label: Label = $HUD/UIRoot/GameOverOverlay/Panel/VBox/ReasonLabel
@onready var dist_val_label: Label = $HUD/UIRoot/GameOverOverlay/Panel/VBox/StatsTable/Grid/DistVal
@onready var speed_val_label: Label = $HUD/UIRoot/GameOverOverlay/Panel/VBox/StatsTable/Grid/SpeedVal
@onready var coffee_val_label: Label = $HUD/UIRoot/GameOverOverlay/Panel/VBox/StatsTable/Grid/CoffeeVal
@onready var best_val_label: Label = $HUD/UIRoot/GameOverOverlay/Panel/VBox/StatsTable/Grid/BestVal
@onready var play_again_button: Button = $HUD/UIRoot/GameOverOverlay/Panel/VBox/Buttons/PlayAgainButton
@onready var next_stage_button: Button = $HUD/UIRoot/GameOverOverlay/Panel/VBox/Buttons/NextStageButton
@onready var main_menu_button: Button = $HUD/UIRoot/GameOverOverlay/Panel/VBox/Buttons/MainMenuButton


func _ready() -> void:
	get_tree().paused = false
	game_over_panel.visible = false
	drift_banner_label.visible = false
	toast_banner.visible = false
	chat_badge.visible = false
	bw_overlay.visible = false
	_set_bw_intensity(0.0)

	_setup_hud_styles()
	_setup_motion_blur_overlay()
	_build_minimal_menu_ui()

	var skip_menu: bool = StageConfigScript.skip_menu_on_load
	StageConfigScript.skip_menu_on_load = false
	_game_state = GameState.PLAYING if skip_menu else GameState.MENU

	_apply_stage(StageConfigScript.selected_stage, false)

	if skip_menu:
		_game_state = GameState.PLAYING
		racer.set_showcase_mode(false)
		for ai: AIChairRacerScript in _ai_racers:
			if is_instance_valid(ai):
				ai.start_race()
		camera.setup(racer, false)
		_menu_panel.visible = false
		_set_gameplay_hud_visible(true)
	else:
		_game_state = GameState.MENU
		racer.set_showcase_mode(true)
		_build_start_desk()
		camera.setup(racer, true)
		_menu_panel.visible = true
		_menu_panel.modulate.a = 1.0
		_set_gameplay_hud_visible(false)
		AudioManager.stop_loops()
		AudioManager.play_main_theme(-10.0)

	racer.crashed.connect(_on_racer_crashed)
	racer.coffee_collected.connect(_on_coffee_collected)
	racer.checkpoint_passed.connect(_on_checkpoint_passed)
	racer.turbo_triggered.connect(_on_turbo_triggered)
	racer.wall_scraped.connect(_on_wall_scraped)
	racer.water_slipped.connect(_on_water_slipped)
	racer.ramp_jumped.connect(_on_ramp_jumped)
	racer.slide_entered.connect(_on_slide_entered)
	racer.stairs_entered.connect(_on_stairs_entered)
	racer.window_broken.connect(_on_window_broken)
	racer.grind_started.connect(_on_grind_started)
	racer.grind_points_earned.connect(_on_grind_points_earned)
	racer.grind_ended.connect(_on_grind_ended)
	racer.pipe_entered.connect(_on_pipe_entered)
	racer.pipe_exited.connect(_on_pipe_exited)
	racer.obstacle_stumbled.connect(_on_obstacle_stumbled)
	racer.water_jet_hit.connect(_on_water_jet_hit)
	racer.air_blasted.connect(_on_air_blasted)
	racer.mega_landed.connect(_on_mega_landed)
	racer.powerup_activated.connect(_on_powerup_activated)
	racer.powerup_expired.connect(_on_powerup_expired)

	track_manager.special_segment_approaching.connect(_on_special_segment_approaching)
	track_manager.boardroom_breached.connect(_on_boardroom_breached)
	track_manager.screen_breached.connect(_on_screen_breached)
	track_manager.restroom_breached.connect(_on_restroom_breached)
	track_manager.restroom_exited.connect(_on_restroom_exited)
	track_manager.atrium_mode_changed.connect(_on_atrium_mode_changed)
	track_manager.finish_line_crossed.connect(_on_finish_line_crossed)
	track_manager.outdoor_finish_entered.connect(_on_outdoor_finish_entered)

	menu_button.pressed.connect(_on_top_menu_icon_pressed)
	bgm_hud_btn.pressed.connect(_on_hud_bgm_toggled)
	bgm_hud_btn.visible = false
	sfx_hud_btn.pressed.connect(_on_hud_sfx_toggled)
	sfx_hud_btn.visible = false
	play_again_button.pressed.connect(_on_play_again_pressed)
	next_stage_button.pressed.connect(_on_next_stage_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	_sync_hud_audio_buttons()
	_refresh_menu_labels()
	_update_hud()


func _apply_stage(stage_id: int, rebuild_track: bool) -> void:
	_stage_id = stage_id
	StageConfigScript.selected_stage = stage_id
	var info: Dictionary = StageConfigScript.get_stage_info(_stage_id)

	stage_label.text = String(info.get("short_title", info["title"]))
	deadline_timer = float(info["deadline_start"])
	racer.set_stage_speed_mult(float(info["speed_mult"]))

	if world_env.environment != null:
		world_env.environment.fog_light_color = info["fog_color"]
		world_env.environment.ambient_light_energy = float(info["ambient_energy"])
		world_env.environment.tonemap_exposure = 0.94
		world_env.environment.fog_depth_begin = 28.0
		world_env.environment.fog_depth_end = 82.0
		world_env.environment.volumetric_fog_density = 0.009
	if dir_light != null:
		dir_light.light_color = Color(0.82, 0.81, 0.8, 1.0)
		dir_light.light_energy = 0.95

	var visual_theme: int = int(info.get("visual_theme", _stage_id))
	office_room.setup_stage(visual_theme)
	if rebuild_track:
		track_manager.rebuild_for_stage(_stage_id)
	else:
		track_manager.setup(racer, _stage_id)
	_spawn_ai_opponents()
	office_room.update_around_player(racer.global_position, track_manager.get_all_sample_points())
	_refresh_menu_labels()


func _set_gameplay_hud_visible(vis: bool) -> void:
	dock_hud.visible = vis
	deadline_pill.visible = vis
	menu_button.visible = vis
	bgm_hud_btn.visible = false
	sfx_hud_btn.visible = false
	if _minimap_panel != null:
		_minimap_panel.visible = vis
	if not vis and _top_menu_popup != null:
		_top_menu_popup.visible = false


func _build_minimal_menu_ui() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.name = "MainMenuOverlay"
	_menu_panel.anchor_left = 1.0
	_menu_panel.anchor_right = 1.0
	_menu_panel.anchor_top = 0.0
	_menu_panel.anchor_bottom = 0.0
	_menu_panel.offset_left = -336.0
	_menu_panel.offset_top = 18.0
	_menu_panel.offset_right = -18.0
	_menu_panel.offset_bottom = 336.0
	_menu_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu_panel.add_theme_stylebox_override("panel", UIThemeBuilderScript.make_panel_style(
		Color(0.05, 0.08, 0.14, 0.78),
		Color(1.0, 1.0, 1.0, 0.18),
		1,
		16,
		16.0,
		14.0
	))
	ui_root.add_child(_menu_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
	_menu_panel.add_child(vbox)

	# Compact Title + Best Score Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "CHAIR RUSH"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT)
	hdr.add_child(title_lbl)

	var best_pill := PanelContainer.new()
	best_pill.add_theme_stylebox_override("panel", UIThemeBuilderScript.make_panel_style(
		Color(0.09, 0.14, 0.24, 0.90),
		Color(0.22, 0.74, 0.97, 0.40),
		1,
		8,
		8.0,
		3.0
	))
	hdr.add_child(best_pill)

	_menu_best_label = Label.new()
	_menu_best_label.add_theme_font_override("font", UIThemeBuilderScript.make_mono_font())
	_menu_best_label.add_theme_font_size_override("font_size", 11)
	_menu_best_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_ACCENT)
	best_pill.add_child(_menu_best_label)

	# 3 Minimal Switchers: Driver, Chair, Level + Track Traits Pill
	_menu_driver_label = _add_switcher_row(vbox, "DRIVER", func(dir: int) -> void: _cycle_character(dir))
	_menu_chair_label = _add_switcher_row(vbox, "CHAIR", func(dir: int) -> void: _cycle_chair(dir))
	_menu_level_label = _add_switcher_row(vbox, "TRACK", func(dir: int) -> void: _cycle_stage(dir))

	var traits_pill := PanelContainer.new()
	traits_pill.add_theme_stylebox_override("panel", UIThemeBuilderScript.make_panel_style(
		Color(0.08, 0.12, 0.20, 0.85),
		Color(0.22, 0.74, 0.97, 0.24),
		1,
		8,
		8.0,
		4.0
	))
	vbox.add_child(traits_pill)

	_menu_traits_label = Label.new()
	_menu_traits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_traits_label.add_theme_font_override("font", UIThemeBuilderScript.make_mono_font())
	_menu_traits_label.add_theme_font_size_override("font_size", 10)
	_menu_traits_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_ACCENT)
	traits_pill.add_child(_menu_traits_label)

	# Primary Start Button
	_menu_start_btn = Button.new()
	_menu_start_btn.text = "START RACE"
	_menu_start_btn.custom_minimum_size = Vector2(0, 40)
	_menu_start_btn.add_theme_font_size_override("font_size", 15)
	_menu_start_btn.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
	UIThemeBuilderScript.apply_button_style_set(
		_menu_start_btn,
		Color(0.07, 0.42, 0.64, 0.96),
		UIThemeBuilderScript.COL_ACCENT,
		Color(0.11, 0.54, 0.80, 1.0),
		Color(0.65, 0.92, 1.0, 1.0)
	)
	_menu_start_btn.pressed.connect(_start_race_from_menu)
	vbox.add_child(_menu_start_btn)

	# Minimal Utility Footer Row
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	vbox.add_child(foot)

	_menu_bgm_btn = _make_util_btn("BGM", _on_hud_bgm_toggled)
	_menu_sfx_btn = _make_util_btn("SFX", _on_hud_sfx_toggled)
	var garage_btn := _make_util_btn("GARAGE", _on_open_garage_pressed)
	var quit_btn := _make_util_btn("QUIT", func() -> void: get_tree().quit())
	quit_btn.add_theme_color_override("font_color", UIThemeBuilderScript.COL_RED)
	for b: Button in [_menu_bgm_btn, _menu_sfx_btn, garage_btn, quit_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)

	UIThemeBuilderScript.attach_button_juice(_menu_panel)


func _add_switcher_row(parent: VBoxContainer, tag: String, on_step: Callable) -> Label:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UIThemeBuilderScript.make_panel_style(
		Color(0.09, 0.13, 0.21, 0.72),
		Color(1.0, 1.0, 1.0, 0.10),
		1,
		10,
		8.0,
		5.0
	))
	parent.add_child(box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.custom_minimum_size = Vector2(52, 0)
	tag_lbl.add_theme_font_size_override("font_size", 10)
	tag_lbl.add_theme_color_override("font_color", UIThemeBuilderScript.COL_MUTED)
	row.add_child(tag_lbl)

	var prev_btn := _make_arrow_btn("<", func() -> void: on_step.call(-1))
	row.add_child(prev_btn)

	var val_lbl := Label.new()
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.clip_text = true
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT)
	row.add_child(val_lbl)

	var next_btn := _make_arrow_btn(">", func() -> void: on_step.call(1))
	row.add_child(next_btn)
	return val_lbl


func _make_arrow_btn(sym: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = sym
	b.custom_minimum_size = Vector2(26, 26)
	b.add_theme_font_size_override("font_size", 12)
	UIThemeBuilderScript.apply_button_style_set(
		b,
		Color(0.13, 0.18, 0.28, 0.90),
		Color(1.0, 1.0, 1.0, 0.14),
		Color(0.18, 0.28, 0.42, 0.96),
		UIThemeBuilderScript.COL_ACCENT
	)
	b.pressed.connect(cb)
	return b


func _make_util_btn(lbl: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = lbl
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_size_override("font_size", 10)
	UIThemeBuilderScript.apply_button_style_set(
		b,
		Color(0.09, 0.13, 0.20, 0.80),
		Color(1.0, 1.0, 1.0, 0.12),
		Color(0.14, 0.20, 0.30, 0.95),
		UIThemeBuilderScript.COL_ACCENT
	)
	b.pressed.connect(cb)
	return b


func _cycle_character(dir: int) -> void:
	var order: Array[String] = CustomizationManager.CHARACTER_ORDER
	var idx: int = order.find(CustomizationManager.selected_character_id)
	idx = posmod(idx + dir, order.size())
	CustomizationManager.select_character(order[idx])
	racer.refresh_customization(true)
	_spawn_ai_opponents()
	_refresh_menu_labels()


func _cycle_chair(dir: int) -> void:
	var order: Array[String] = CustomizationManager.CHAIR_ORDER
	var idx: int = order.find(CustomizationManager.selected_chair_id)
	idx = posmod(idx + dir, order.size())
	CustomizationManager.select_chair(order[idx])
	racer.refresh_customization(true)
	_refresh_menu_labels()


func _cycle_stage(dir: int) -> void:
	var next_id: int = posmod(_stage_id + dir, StageConfigScript.get_stage_count())
	_apply_stage(next_id, true)


func _refresh_menu_labels() -> void:
	if _menu_panel == null:
		return
	var cdata: Dictionary = CustomizationManager.get_character_data()
	var chdata: Dictionary = CustomizationManager.get_chair_data()
	var sinfo: Dictionary = StageConfigScript.get_stage_info(_stage_id)
	_menu_driver_label.text = String(cdata["name"])
	_menu_chair_label.text = String(chdata["name"])
	_menu_level_label.text = String(sinfo.get("short_title", sinfo["title"]))
	if _menu_traits_label != null:
		_menu_traits_label.text = String(sinfo.get("traits", ""))
		_menu_traits_label.add_theme_color_override("font_color", sinfo.get("trait_color", UIThemeBuilderScript.COL_ACCENT) as Color)
	var best: int = SaveDataScript.load_best_score(_stage_id)
	_menu_best_label.text = "BEST %s" % UIThemeBuilderScript.format_int_commas(best)


func _start_race_from_menu() -> void:
	if _game_state != GameState.MENU:
		return
	_game_state = GameState.TRANSITION
	_pan_timer = 0.0
	_racer_started_in_pan = false
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tw: Tween = create_tween()
	tw.tween_property(_menu_panel, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _menu_panel.visible = false)

	racer.trigger_desk_flip_emote()
	_trigger_desk_flip()
	camera.start_race_pan(0.95)


func _build_start_desk() -> void:
	_start_desk_bodies.clear()
	_start_desk_root = Node3D.new()
	_start_desk_root.name = "StartWorkDesk"
	# Angled directly in front of the sideways-seated worker (rotated -42 deg around Y)
	_start_desk_root.position = Vector3(0.58, 0.0, -0.64)
	_start_desk_root.rotation_degrees = Vector3(0.0, -42.0, 0.0)
	add_child(_start_desk_root)

	# 1. Main Wooden Office Desk RigidBody3D
	var desk_rb := RigidBody3D.new()
	desk_rb.collision_layer = 0
	desk_rb.collision_mask = 8
	desk_rb.mass = 14.0
	desk_rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	desk_rb.freeze = true
	desk_rb.position = Vector3(0.0, 0.42, 0.0)
	_start_desk_root.add_child(desk_rb)
	_start_desk_bodies.append(desk_rb)

	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.32, 0.72, 0.68)
	dcol.shape = dbox
	desk_rb.add_child(dcol)

	var top_mi := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.32, 0.055, 0.68)
	top_mi.mesh = tm
	top_mi.material_override = MAT_DESK_WOOD
	top_mi.position = Vector3(0.0, 0.32, 0.0)
	desk_rb.add_child(top_mi)

	for lx: float in [-0.58, 0.58]:
		for lz: float in [-0.26, 0.26]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.05, 0.72, 0.05)
			leg.mesh = lm
			leg.material_override = MAT_DESK_CHROME
			leg.position = Vector3(lx, -0.06, lz)
			desk_rb.add_child(leg)

	var drawer := MeshInstance3D.new()
	var drm := BoxMesh.new()
	drm.size = Vector3(0.36, 0.44, 0.58)
	drawer.mesh = drm
	drawer.material_override = MAT_DESK_WOOD
	drawer.position = Vector3(0.42, 0.08, 0.0)
	desk_rb.add_child(drawer)

	# 2. Open Glowing Laptop RigidBody3D on top of desk
	var laptop_rb := RigidBody3D.new()
	laptop_rb.collision_layer = 0
	laptop_rb.collision_mask = 8
	laptop_rb.mass = 2.4
	laptop_rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	laptop_rb.freeze = true
	laptop_rb.position = Vector3(-0.04, 0.79, 0.04)
	_start_desk_root.add_child(laptop_rb)
	_start_desk_bodies.append(laptop_rb)

	var lcol := CollisionShape3D.new()
	var lbox := BoxShape3D.new()
	lbox.size = Vector3(0.38, 0.22, 0.28)
	lcol.shape = lbox
	lcol.position = Vector3(0.0, 0.10, 0.0)
	laptop_rb.add_child(lcol)

	var alum_mat := StandardMaterial3D.new()
	alum_mat.albedo_color = Color(0.22, 0.25, 0.30, 1.0)
	alum_mat.metallic = 0.75
	alum_mat.roughness = 0.28

	var lbase := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.36, 0.022, 0.25)
	lbase.mesh = lbm
	lbase.material_override = alum_mat
	laptop_rb.add_child(lbase)

	var kbd := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.31, 0.008, 0.13)
	kbd.mesh = km
	kbd.material_override = MAT_DESK_CHROME
	kbd.position = Vector3(0.0, 0.013, 0.01)
	laptop_rb.add_child(kbd)

	var lid_pivot := Node3D.new()
	lid_pivot.position = Vector3(0.0, 0.012, -0.12)
	lid_pivot.rotation_degrees.x = -20.0
	laptop_rb.add_child(lid_pivot)

	var lid := MeshInstance3D.new()
	var ldm := BoxMesh.new()
	ldm.size = Vector3(0.36, 0.24, 0.016)
	lid.mesh = ldm
	lid.material_override = alum_mat
	lid.position = Vector3(0.0, 0.12, 0.0)
	lid_pivot.add_child(lid)

	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.33, 0.20, 0.008)
	screen.mesh = sm
	screen.material_override = MAT_DESK_SCREEN
	screen.position = Vector3(0.0, 0.12, 0.009)
	lid_pivot.add_child(screen)

	# 3. Coffee Mug & Paper Stack RigidBody3Ds
	var mug_rb := RigidBody3D.new()
	mug_rb.collision_layer = 0
	mug_rb.collision_mask = 8
	mug_rb.mass = 0.8
	mug_rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	mug_rb.freeze = true
	mug_rb.position = Vector3(0.32, 0.78, 0.10)
	_start_desk_root.add_child(mug_rb)
	_start_desk_bodies.append(mug_rb)

	var mcol := CollisionShape3D.new()
	var mbox := BoxShape3D.new()
	mbox.size = Vector3(0.14, 0.14, 0.14)
	mcol.shape = mbox
	mug_rb.add_child(mcol)

	var mug_mdl := DESK_MUG_SCENE.instantiate() as Node3D
	mug_mdl.scale = Vector3.ONE * 0.85
	mug_rb.add_child(mug_mdl)

	var papers_rb := RigidBody3D.new()
	papers_rb.collision_layer = 0
	papers_rb.collision_mask = 8
	papers_rb.mass = 0.7
	papers_rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	papers_rb.freeze = true
	papers_rb.position = Vector3(-0.38, 0.80, -0.02)
	_start_desk_root.add_child(papers_rb)
	_start_desk_bodies.append(papers_rb)

	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.24, 0.06, 0.30)
	pcol.shape = pbox
	papers_rb.add_child(pcol)

	var pmesh := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.24, 0.055, 0.30)
	pmesh.mesh = pm
	pmesh.material_override = MAT_DESK_PAPER
	papers_rb.add_child(pmesh)

	# 4. Flying Office Paper Burst on Desk Flip
	_start_desk_papers = GPUParticles3D.new()
	_start_desk_papers.position = Vector3(0.0, 0.88, 0.0)
	_start_desk_papers.amount = 28
	_start_desk_papers.lifetime = 1.6
	_start_desk_papers.one_shot = true
	_start_desk_papers.explosiveness = 0.92
	_start_desk_papers.emitting = false

	var ppm := ParticleProcessMaterial.new()
	ppm.direction = Vector3(0.7, 1.0, -0.3).normalized()
	ppm.spread = 48.0
	ppm.initial_velocity_min = 4.5
	ppm.initial_velocity_max = 9.5
	ppm.gravity = Vector3(0.0, -8.5, 0.0)
	ppm.angular_velocity_min = -280.0
	ppm.angular_velocity_max = 280.0
	_start_desk_papers.process_material = ppm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.28)
	qm.material = MAT_DESK_PAPER
	_start_desk_papers.draw_pass_1 = qm
	_start_desk_root.add_child(_start_desk_papers)


func _trigger_desk_flip() -> void:
	if _start_desk_root == null:
		return
	for i: int in range(_start_desk_bodies.size()):
		var rb: RigidBody3D = _start_desk_bodies[i]
		if not is_instance_valid(rb):
			continue
		rb.freeze = false
		if i == 0:
			# Desk throws sideways (+X) and up into the air
			rb.apply_central_impulse(Vector3(6.2, 6.8, -2.8) * rb.mass)
			rb.apply_torque_impulse(Vector3(-3.2, 4.5, -8.4) * rb.mass)
		elif i == 1:
			# Laptop launches even higher off the flipping desk
			rb.apply_central_impulse(Vector3(7.4, 8.8, -2.2) * rb.mass)
			rb.apply_torque_impulse(Vector3(8.5, -6.0, -11.0) * rb.mass)
		else:
			# Mug & paper stack scatter sideways/upward
			rb.apply_central_impulse(Vector3(randf_range(5.2, 7.6), randf_range(7.2, 9.5), randf_range(-3.6, -1.2)) * rb.mass)
			rb.apply_torque_impulse(Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8)) * rb.mass)

	if is_instance_valid(_start_desk_papers):
		_start_desk_papers.restart()
		_start_desk_papers.emitting = true

	AudioManager.play_door_break()
	camera.add_shake(0.24)
	var desk_ref: Node3D = _start_desk_root
	_start_desk_root = null
	_start_desk_bodies.clear()
	get_tree().create_timer(3.5).timeout.connect(func() -> void:
		if is_instance_valid(desk_ref):
			desk_ref.queue_free()
	)


func _on_open_garage_pressed() -> void:
	AudioManager.stop_loops()
	get_tree().change_scene_to_file("res://scenes/GarageMenu.tscn")


func _setup_motion_blur_overlay() -> void:
	_motion_blur_mat = ShaderMaterial.new()
	_motion_blur_mat.shader = MOTION_BLUR_SHADER
	_motion_blur_mat.set_shader_parameter("blur_strength", 0.0)

	_motion_blur_rect = ColorRect.new()
	_motion_blur_rect.name = "MotionBlurOverlay"
	_motion_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_motion_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motion_blur_rect.material = _motion_blur_mat
	_motion_blur_rect.visible = false
	ui_root.add_child(_motion_blur_rect)
	ui_root.move_child(_motion_blur_rect, 0)


func _update_motion_blur(delta: float) -> void:
	if _motion_blur_mat == null or _motion_blur_rect == null:
		return
	var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
	var target_blur: float = 0.0
	if racer.is_mega_airborne:
		target_blur = 0.92
	elif racer.turbo_timer > 0.0:
		target_blur = 0.28
	_motion_blur_val = lerpf(_motion_blur_val, target_blur, clampf((10.0 if target_blur > _motion_blur_val else 6.5) * real_delta, 0.0, 1.0))
	_motion_blur_rect.visible = _motion_blur_val > 0.005
	_motion_blur_mat.set_shader_parameter("blur_strength", _motion_blur_val)


func _setup_hud_styles() -> void:
	var mono: SystemFont = UIThemeBuilderScript.make_mono_font()
	for lbl: Label in [
		distance_label, score_label, espresso_badge_label, chat_badge_label, deadline_label,
		speed_number_label, dist_val_label, speed_val_label, coffee_val_label, best_val_label,
	]:
		lbl.add_theme_font_override("font", mono)

	_surge_fill_style = UIThemeBuilderScript.make_panel_style(
		UIThemeBuilderScript.COL_ACCENT,
		UIThemeBuilderScript.COL_ACCENT,
		0,
		3,
		0.0,
		0.0
	)
	surge_bar.add_theme_stylebox_override("fill", _surge_fill_style)

	# Inject live Rank pill into DeadlinePill/HBox & Standings list into GameOverOverlay
	var pill_hbox: HBoxContainer = deadline_pill.get_node_or_null("HBox") as HBoxContainer
	if pill_hbox != null and _rank_label == null:
		var sep2 := Label.new()
		sep2.text = "|"
		sep2.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
		sep2.add_theme_font_size_override("font_size", 11)
		pill_hbox.add_child(sep2)

		_rank_label = Label.new()
		_rank_label.text = "POS 1/5"
		_rank_label.add_theme_font_override("font", mono)
		_rank_label.add_theme_font_size_override("font_size", 11)
		_rank_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_ACCENT)
		pill_hbox.add_child(_rank_label)

	var go_vbox: VBoxContainer = game_over_panel.get_node_or_null("Panel/VBox") as VBoxContainer
	var go_panel: PanelContainer = game_over_panel.get_node_or_null("Panel") as PanelContainer
	if go_panel != null:
		go_panel.custom_minimum_size = Vector2(305, 0)
	if go_vbox != null and _standings_label == null:
		_standings_label = Label.new()
		_standings_label.text = ""
		_standings_label.add_theme_font_override("font", mono)
		_standings_label.add_theme_font_size_override("font_size", 10)
		_standings_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT)
		go_vbox.add_child(_standings_label)
		var btns_node: Node = go_vbox.get_node_or_null("Buttons")
		if btns_node != null:
			go_vbox.move_child(_standings_label, btns_node.get_index())

	# Top-left compact icon Menu button + pause dropdown (Resume, Menu, Sound)
	menu_button.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_button.text = ""
	menu_button.offset_left = 14.0
	menu_button.offset_top = 14.0
	menu_button.offset_right = 50.0
	menu_button.offset_bottom = 50.0
	if menu_button.get_node_or_null("MenuIconBars") == null:
		var bars := Control.new()
		bars.name = "MenuIconBars"
		bars.set_anchors_preset(Control.PRESET_FULL_RECT)
		bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		menu_button.add_child(bars)
		for bar_y: float in [11.0, 17.0, 23.0]:
			var line := ColorRect.new()
			line.color = Color(0.92, 0.96, 1.0, 0.95)
			line.position = Vector2(10.0, bar_y)
			line.size = Vector2(16.0, 2.2)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bars.add_child(line)

	if _top_menu_popup == null:
		_top_menu_popup = PanelContainer.new()
		_top_menu_popup.name = "TopLeftDropdown"
		_top_menu_popup.process_mode = Node.PROCESS_MODE_ALWAYS
		_top_menu_popup.visible = false
		_top_menu_popup.offset_left = 14.0
		_top_menu_popup.offset_top = 56.0
		_top_menu_popup.offset_right = 156.0
		_top_menu_popup.offset_bottom = 172.0
		_top_menu_popup.add_theme_stylebox_override("panel", UIThemeBuilderScript.make_panel_style(
			Color(0.06, 0.09, 0.16, 0.94),
			Color(0.22, 0.74, 0.97, 0.34),
			1,
			10,
			8.0,
			8.0
		))
		ui_root.add_child(_top_menu_popup)

		var pop_v := VBoxContainer.new()
		pop_v.add_theme_constant_override("separation", 6)
		_top_menu_popup.add_child(pop_v)

		var pause_hdr := Label.new()
		pause_hdr.text = "PAUSED"
		pause_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pause_hdr.add_theme_font_override("font", mono)
		pause_hdr.add_theme_font_size_override("font_size", 10)
		pause_hdr.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)
		pop_v.add_child(pause_hdr)

		var pop_resume_btn := Button.new()
		pop_resume_btn.text = "RESUME"
		pop_resume_btn.custom_minimum_size = Vector2(124, 28)
		pop_resume_btn.add_theme_font_size_override("font_size", 11)
		UIThemeBuilderScript.apply_button_style_set(
			pop_resume_btn,
			Color(0.08, 0.34, 0.48, 0.94),
			UIThemeBuilderScript.COL_ACCENT,
			Color(0.12, 0.46, 0.66, 1.0),
			Color(0.65, 0.92, 1.0, 1.0)
		)
		pop_resume_btn.pressed.connect(func() -> void: _set_game_paused(false))
		pop_v.add_child(pop_resume_btn)

		var pop_menu_btn := Button.new()
		pop_menu_btn.text = "MENU"
		pop_menu_btn.custom_minimum_size = Vector2(124, 28)
		pop_menu_btn.add_theme_font_size_override("font_size", 11)
		UIThemeBuilderScript.apply_button_style_set(
			pop_menu_btn,
			Color(0.11, 0.16, 0.26, 0.92),
			Color(1.0, 1.0, 1.0, 0.14),
			Color(0.16, 0.24, 0.38, 0.98),
			UIThemeBuilderScript.COL_ACCENT
		)
		pop_menu_btn.pressed.connect(_on_main_menu_pressed)
		pop_v.add_child(pop_menu_btn)

		_top_sound_btn = Button.new()
		_top_sound_btn.text = "SOUND: ON"
		_top_sound_btn.custom_minimum_size = Vector2(124, 28)
		_top_sound_btn.add_theme_font_size_override("font_size", 11)
		UIThemeBuilderScript.apply_button_style_set(
			_top_sound_btn,
			Color(0.11, 0.16, 0.26, 0.92),
			Color(1.0, 1.0, 1.0, 0.14),
			Color(0.16, 0.24, 0.38, 0.98),
			UIThemeBuilderScript.COL_ACCENT
		)
		_top_sound_btn.pressed.connect(_on_top_sound_toggled)
		pop_v.add_child(_top_sound_btn)

		var sc := Shortcut.new()
		var kev := InputEventKey.new()
		kev.keycode = KEY_ESCAPE
		sc.events = [kev]
		menu_button.shortcut = sc
		menu_button.shortcut_in_tooltip = false

	# Bottom-left Minimal Track Map
	if _minimap_panel == null:
		_minimap_panel = PanelContainer.new()
		_minimap_panel.name = "MinimapPanel"
		_minimap_panel.anchor_left = 0.0
		_minimap_panel.anchor_right = 0.0
		_minimap_panel.anchor_top = 1.0
		_minimap_panel.anchor_bottom = 1.0
		_minimap_panel.offset_left = 14.0
		_minimap_panel.offset_top = -170.0
		_minimap_panel.offset_right = 170.0
		_minimap_panel.offset_bottom = -14.0
		_minimap_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_minimap_panel.add_theme_stylebox_override("panel", UIThemeBuilderScript.make_panel_style(
			Color(0.05, 0.08, 0.14, 0.80),
			Color(0.22, 0.74, 0.97, 0.26),
			1,
			12,
			6.0,
			6.0
		))
		ui_root.add_child(_minimap_panel)

		_minimap = RaceMinimapScript.new()
		_minimap.name = "RaceMinimap"
		_minimap.set_anchors_preset(Control.PRESET_FULL_RECT)
		_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_minimap_panel.add_child(_minimap)
		_minimap.setup(track_manager, racer, _ai_racers)

	# macOS Dock Active Power-Up App Slot
	var dock_row: HBoxContainer = dock_hud.get_node_or_null("DockRow") as HBoxContainer
	if dock_row != null and _powerup_slot == null:
		var div := ColorRect.new()
		div.custom_minimum_size = Vector2(1, 44)
		div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		div.color = Color(1, 1, 1, 0.18)
		dock_row.add_child(div)

		_powerup_slot = VBoxContainer.new()
		_powerup_slot.name = "PowerUpSlot"
		_powerup_slot.add_theme_constant_override("separation", 4)
		dock_row.add_child(_powerup_slot)

		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(60, 58)
		_powerup_slot.add_child(wrap)

		_powerup_tile = PanelContainer.new()
		_powerup_tile.set_anchors_preset(Control.PRESET_FULL_RECT)
		_powerup_tile_style = UIThemeBuilderScript.make_panel_style(
			Color(0.11, 0.15, 0.24, 0.85),
			Color(1.0, 1.0, 1.0, 0.22),
			1,
			14,
			6.0,
			5.0
		)
		_powerup_tile.add_theme_stylebox_override("panel", _powerup_tile_style)
		wrap.add_child(_powerup_tile)

		var pv := VBoxContainer.new()
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		pv.add_theme_constant_override("separation", 2)
		_powerup_tile.add_child(pv)

		_powerup_icon_label = Label.new()
		_powerup_icon_label.text = "?"
		_powerup_icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_powerup_icon_label.add_theme_font_size_override("font_size", 18)
		_powerup_icon_label.add_theme_color_override("font_color", Color(0.75, 0.84, 0.96, 0.72))
		pv.add_child(_powerup_icon_label)

		_powerup_tag_label = Label.new()
		_powerup_tag_label.text = "PWR"
		_powerup_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_powerup_tag_label.add_theme_font_override("font", mono)
		_powerup_tag_label.add_theme_font_size_override("font_size", 9)
		_powerup_tag_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.92, 0.72))
		pv.add_child(_powerup_tag_label)

		_powerup_bar = ProgressBar.new()
		_powerup_bar.custom_minimum_size = Vector2(0, 5)
		_powerup_bar.max_value = 1.0
		_powerup_bar.value = 0.0
		_powerup_bar.show_percentage = false
		var bar_bg := UIThemeBuilderScript.make_panel_style(Color(0.05, 0.07, 0.12, 0.85), Color(0, 0, 0, 0), 0, 3, 0.0, 0.0)
		_powerup_bar_fill = UIThemeBuilderScript.make_panel_style(UIThemeBuilderScript.COL_ACCENT, UIThemeBuilderScript.COL_ACCENT, 0, 3, 0.0, 0.0)
		_powerup_bar.add_theme_stylebox_override("background", bar_bg)
		_powerup_bar.add_theme_stylebox_override("fill", _powerup_bar_fill)
		pv.add_child(_powerup_bar)

		_powerup_dot = Panel.new()
		_powerup_dot.custom_minimum_size = Vector2(4, 4)
		_powerup_dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var dot_st := StyleBoxFlat.new()
		dot_st.bg_color = Color(1, 1, 1, 0.35)
		dot_st.set_corner_radius_all(2)
		_powerup_dot.add_theme_stylebox_override("panel", dot_st)
		_powerup_slot.add_child(_powerup_dot)
		_set_powerup_slot_idle()

	UIThemeBuilderScript.apply_button_style_set(
		play_again_button,
		Color(0.08, 0.34, 0.52, 0.96),
		UIThemeBuilderScript.COL_ACCENT,
		Color(0.12, 0.45, 0.68, 1.0),
		Color(0.55, 0.88, 1.0, 1.0)
	)
	UIThemeBuilderScript.attach_button_juice(ui_root)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F9:
		_debug_warp_to_finish()
		return
	if _game_state == GameState.MENU and event.is_action_pressed("ui_accept"):
		_start_race_from_menu()
	elif is_game_over and event.is_action_pressed("restart"):
		_on_play_again_pressed()


func _debug_warp_to_finish() -> void:
	if is_game_over or _player_finished:
		return
	if _game_state != GameState.PLAYING:
		_game_state = GameState.PLAYING
		_menu_panel.visible = false
		if is_instance_valid(_start_desk_root):
			_start_desk_root.queue_free()
			_start_desk_root = null
		racer.start_race()
		for ai: AIChairRacerScript in _ai_racers:
			if is_instance_valid(ai):
				ai.start_race()
		_set_gameplay_hud_visible(true)
	var xform: Transform3D = track_manager.get_finish_approach_transform()
	var fwd: Vector3 = -xform.basis.z
	var yaw: float = atan2(-fwd.x, -fwd.z)
	racer.is_ramp_airborne = false
	racer.is_window_airborne = false
	racer.is_mega_airborne = false
	racer.is_grinding = false
	racer.in_pipe_mode = false
	racer.min_floor_y = xform.origin.y - 2.0
	racer.global_position = xform.origin
	racer.heading_yaw = yaw
	racer.move_vel = fwd * 16.5
	racer.velocity = racer.move_vel
	_player_spine_progress = track_manager.get_progress_along_spine(racer.global_position, _player_spine_progress)
	track_manager.update_for_player(racer.global_position)
	camera.setup(racer, false)
	_trigger_corporate_toast("Debug (F9)", "Approaching Building Exit -> Freedom!")


func _process(delta: float) -> void:
	if _game_state == GameState.MENU:
		office_room.update_around_player(racer.global_position, track_manager.get_all_sample_points())
		return

	if _game_state == GameState.TRANSITION:
		_pan_timer += delta
		if not _racer_started_in_pan and _pan_timer >= 0.35:
			_racer_started_in_pan = true
			racer.start_race()
			for ai: AIChairRacerScript in _ai_racers:
				if is_instance_valid(ai):
					ai.start_race()
			AudioManager.reset_for_new_run()
		track_manager.update_for_player(racer.global_position)
		office_room.update_around_player(racer.global_position, track_manager.get_all_sample_points())
		if camera.mode == RacingCameraScript.CameraMode.RACING:
			_game_state = GameState.PLAYING
			_set_gameplay_hud_visible(true)
			var fade_ctrls: Array[Control] = [dock_hud, deadline_pill, menu_button]
			if _minimap_panel != null:
				fade_ctrls.append(_minimap_panel)
			for ctrl: Control in fade_ctrls:
				ctrl.modulate.a = 0.0
				var tw: Tween = create_tween()
				tw.tween_property(ctrl, "modulate:a", 1.0, 0.25)
		return

	if is_game_over:
		if not _player_finished and _bw_intensity < 1.0:
			var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
			_bw_intensity = minf(_bw_intensity + real_delta * 3.6, 1.0)
			_set_bw_intensity(_bw_intensity)
		return

	_race_elapsed += delta
	deadline_timer = minf(maxf(deadline_timer - delta, 0.0), 120.0)
	if _race_elapsed > 120.0:
		racer.crash("2:00 TIME LIMIT EXCEEDED!")
		return
	if deadline_timer <= 0.0:
		racer.crash("DEADLINE MISSED!")
		return

	_player_spine_progress = track_manager.get_progress_along_spine(racer.global_position, _player_spine_progress)
	track_manager.set_meta("player_spine_progress", _player_spine_progress)
	if not _player_finished and track_manager.total_track_length > 10.0 and _player_spine_progress >= track_manager.total_track_length:
		_on_finish_line_crossed(racer)
		return
	_handle_ai_bumps(delta)

	track_manager.update_for_player(racer.global_position)
	office_room.update_around_player(racer.global_position, track_manager.get_all_sample_points())

	# Safety net: keep min_floor_y synced with elevation zones and recover cleanly if ever escaping below track
	var nearest_pt: Vector3 = track_manager.get_closest_track_point()
	racer.min_floor_y = minf(racer.min_floor_y, nearest_pt.y - 2.0)
	if not racer.is_grinding and not racer.in_pipe_mode and racer.global_position.y < nearest_pt.y - 9.0:
		racer.global_position = nearest_pt + Vector3(0.0, 0.6, 0.0)
		racer.velocity = Vector3(racer.move_vel.x, 0.0, racer.move_vel.z)

	var speed: float = racer.get_speed()
	if racer.is_mega_airborne or speed >= 17.5:
		speed_streaks.emitting = true
		speed_streaks.amount_ratio = 1.0 if racer.is_mega_airborne else clampf((speed - 17.5) / 8.0, 0.2, 1.0)
	else:
		speed_streaks.emitting = false
	_update_motion_blur(delta)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			drift_banner_label.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_hide_toast_banner()
	if _stumble_toast_cooldown > 0.0:
		_stumble_toast_cooldown = maxf(_stumble_toast_cooldown - delta, 0.0)

	_update_hud()


func _format_compact_distance(dist_m: int) -> String:
	if dist_m >= 1000:
		return "%.1fkm" % (float(dist_m) / 1000.0)
	return "%dm" % dist_m


func _format_compact_score(val: int) -> String:
	if val >= 1000:
		return "%.1fk" % (float(val) / 1000.0)
	return str(val)


func _update_hud() -> void:
	var dist_m: int = int(racer.distance_traveled)
	var total_score: int = dist_m + _espresso_count * 25 + _bonus_score
	var speed_ms: float = racer.get_speed()
	var kmh: int = int(round(speed_ms * 3.6))
	_top_speed_kmh = maxi(_top_speed_kmh, kmh)

	distance_label.text = _format_compact_distance(dist_m)
	score_label.text = _format_compact_score(total_score)
	espresso_badge_label.text = str(_espresso_count)

	_player_rank = _compute_player_rank()
	var total_len: float = maxf(track_manager.total_track_length, 1.0)
	var pct: int = clampi(int(round((_player_spine_progress / total_len) * 100.0)), 0, 100)
	if _rank_label != null:
		_rank_label.text = "%s/5 %d%%" % [_ordinal(_player_rank), pct]
		_rank_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_GREEN if _player_rank == 1 else UIThemeBuilderScript.COL_AMBER)

	var rem_limit: float = maxf(120.0 - _race_elapsed, 0.0)
	var mins: int = int(_race_elapsed / 60.0)
	var secs: float = _race_elapsed - float(mins) * 60.0
	deadline_label.text = "%d:%04.1f / 2:00" % [mins, secs]

	if rem_limit < 15.0 or deadline_timer < 8.0:
		deadline_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_RED)
	else:
		deadline_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)

	# Speed App readout & color shifts
	speed_number_label.text = str(kmh)
	if racer.turbo_timer > 0.0 or kmh >= 92:
		speed_number_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_RED)
	elif kmh >= 72:
		speed_number_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)
	else:
		speed_number_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT)

	# Slim 6px Caffeine Surge bar inside Velocity tile
	if racer.turbo_timer > 0.0:
		surge_bar.value = 2.0
		_surge_fill_style.bg_color = UIThemeBuilderScript.COL_AMBER if int(Time.get_ticks_msec() / 110.0) % 2 == 0 else Color(1.0, 0.86, 0.25, 1.0)
	elif racer.is_drifting or racer.is_grinding:
		surge_bar.value = clampf(racer.drift_charge, 0.0, 2.0)
		_surge_fill_style.bg_color = UIThemeBuilderScript.COL_AMBER if (racer.get_drift_tier() >= 2 or racer.is_grinding) else UIThemeBuilderScript.COL_ACCENT
	else:
		surge_bar.value = lerpf(surge_bar.value, 0.0, 0.22)
		_surge_fill_style.bg_color = UIThemeBuilderScript.COL_ACCENT

	if _powerup_bar != null:
		if racer.active_powerup != -1 and racer.powerup_duration > 0.0:
			_powerup_bar.value = clampf(racer.powerup_timer / racer.powerup_duration, 0.0, 1.0)
		else:
			_powerup_bar.value = 0.0

	if racer.is_grinding:
		drift_banner_label.visible = true
		drift_banner_label.text = "RAIL GRINDING! +KPI"
		drift_banner_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)
	elif racer.is_drifting:
		var tier: int = racer.get_drift_tier()
		drift_banner_label.visible = true
		if tier >= 2:
			drift_banner_label.text = "SUPER DRIFT READY!"
			drift_banner_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)
		elif tier == 1:
			drift_banner_label.text = "MINI-TURBO READY!"
			drift_banner_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_ACCENT)
		else:
			drift_banner_label.text = "DRIFTING..."
			drift_banner_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.5, 1.0))
	elif _banner_timer <= 0.0:
		drift_banner_label.visible = false

	# Milestone corporate notifications
	if racer.distance_traveled >= _next_dist_toast:
		_next_dist_toast += 250.0
		_trigger_corporate_toast()
	elif kmh >= 86 and not _high_speed_toasted:
		_high_speed_toasted = true
		_trigger_corporate_toast("IT Support", "Chair warranty voided!")


func _pop_espresso_tile() -> void:
	espresso_tile.pivot_offset = espresso_tile.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(espresso_tile, "scale", Vector2(1.2, 1.2), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(espresso_tile, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _bounce_chat_dock_icon() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(chat_tile, "position:y", -14.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(chat_tile, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _trigger_corporate_toast(custom_sender: String = "", custom_body: String = "") -> void:
	if is_game_over:
		return
	var sender: String = custom_sender
	var body: String = custom_body
	if sender.is_empty():
		var pair: Array = TOAST_ITEMS[_toast_index]
		_toast_index = (_toast_index + 1) % TOAST_ITEMS.size()
		sender = String(pair[0])
		body = String(pair[1])

	_unread_chat_count += 1
	chat_badge.visible = true
	chat_badge_label.text = str(_unread_chat_count)
	_bounce_chat_dock_icon()

	toast_sender_label.text = sender
	toast_body_label.text = body
	toast_banner.visible = true
	toast_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	toast_banner.offset_left = 20.0
	toast_banner.offset_right = 300.0
	_toast_timer = 2.4

	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(toast_banner, "offset_left", -296.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(toast_banner, "offset_right", -16.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(toast_banner, "modulate:a", 1.0, 0.20)


func _hide_toast_banner() -> void:
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(toast_banner, "offset_left", 20.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(toast_banner, "offset_right", 300.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(toast_banner, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(func() -> void: toast_banner.visible = false)


func _show_banner(msg: String, color: Color, duration: float = 1.0) -> void:
	drift_banner_label.text = msg
	drift_banner_label.add_theme_color_override("font_color", color)
	drift_banner_label.visible = true
	_banner_timer = duration


func _on_coffee_collected(_points: int, time_bonus: float) -> void:
	_espresso_count += 1
	deadline_timer += time_bonus
	_pop_espresso_tile()
	_show_banner("ESPRESSO +1! +%.0fs" % time_bonus, UIThemeBuilderScript.COL_GREEN, 1.0)


func _on_checkpoint_passed(time_bonus: float) -> void:
	_espresso_count += 1
	deadline_timer += time_bonus
	_pop_espresso_tile()
	_show_banner("CHECKPOINT ESPRESSO +%.0fs!" % time_bonus, UIThemeBuilderScript.COL_ACCENT, 1.1)


func _on_turbo_triggered(tier: int) -> void:
	if tier >= 2:
		_show_banner("OVERTIME SUPER-TURBO!", UIThemeBuilderScript.COL_AMBER, 1.1)
		_trigger_corporate_toast()
	else:
		_show_banner("CAFFEINE MINI-TURBO!", UIThemeBuilderScript.COL_ACCENT, 1.0)


func _on_wall_scraped(intensity: float) -> void:
	camera.add_shake(intensity * 0.25)


func _on_water_slipped() -> void:
	camera.add_shake(0.18)
	_show_banner("SLIPPERY WATER SPILL!", UIThemeBuilderScript.COL_ACCENT, 1.1)


func _on_ramp_jumped() -> void:
	deadline_timer += 1.5
	camera.add_shake(0.16)
	_show_banner("360° STUNT FLIP! +1.5s", UIThemeBuilderScript.COL_AMBER, 1.1)


func _on_slide_entered() -> void:
	_show_banner("SLIDE FLOW!", UIThemeBuilderScript.COL_ACCENT, 0.95)


func _on_stairs_entered() -> void:
	camera.add_shake(0.12)
	_show_banner("STAIR BUMPIN'!", UIThemeBuilderScript.COL_AMBER, 1.1)


func _on_window_broken(banner_text: String) -> void:
	deadline_timer += 2.0
	camera.add_shake(0.30)
	_show_banner(banner_text, UIThemeBuilderScript.COL_ACCENT, 1.2)
	_trigger_corporate_toast("HR Dept", "Expense that window by Friday.")


func _on_special_segment_approaching(kind: String) -> void:
	if kind == "meeting":
		_trigger_corporate_toast("Calendar", "Board Meeting in 3... 2... 1...")
	elif kind == "vent":
		_trigger_corporate_toast("Facilities", "Ventilation Shaft B ahead! Carve 360°!")
	elif kind == "restroom":
		_trigger_corporate_toast("Facilities", "Washroom B ahead — watch for leaks!")
	elif kind == "high_jump":
		_trigger_corporate_toast("Facilities", "Full-width Sky Ramp ahead — aim for the glass!")
	elif kind == "low_jump":
		_trigger_corporate_toast("Safety", "Lower-floor drop ahead — brace for glass!")
	elif kind == "elevation":
		_trigger_corporate_toast("Facilities", "Executive Roller-Coaster Ramp ahead!")


func _on_boardroom_breached() -> void:
	deadline_timer += 4.5
	_bonus_score += 100
	camera.add_shake(0.55)
	_show_banner("BOARDROOM BREACHED! +100 KPI", UIThemeBuilderScript.COL_AMBER, 1.2)
	_trigger_corporate_toast("Boss", "WHO INVITED THEM?!")


func _on_screen_breached() -> void:
	deadline_timer += 4.0
	_bonus_score += 75
	camera.add_shake(0.40)
	_show_banner("Q4 SYNERGY SHATTERED! +75 KPI", UIThemeBuilderScript.COL_ACCENT, 1.2)


func _on_restroom_breached() -> void:
	deadline_timer += 6.0
	_bonus_score += 80
	camera.add_shake(0.45)
	_show_banner("WASHROOM BREACHED! +80 KPI", UIThemeBuilderScript.COL_ACCENT, 1.2)
	_trigger_corporate_toast("HR", "Urgent privacy violation in Washroom B!")


func _on_restroom_exited() -> void:
	deadline_timer += 4.0
	camera.add_shake(0.28)
	_show_banner("BACK TO WORK! +4s", UIThemeBuilderScript.COL_GREEN, 1.0)


func _on_water_jet_hit(is_heavy: bool) -> void:
	camera.add_shake(0.32 if is_heavy else 0.22)
	_show_banner("PIPE SPRAY! -SPEED", UIThemeBuilderScript.COL_ACCENT, 0.95)


func _on_air_blasted() -> void:
	camera.add_shake(0.24)
	_show_banner("CO2 AIR BLAST! -SPEED", Color(0.86, 0.95, 1.0, 1.0), 0.95)


func _on_mega_landed(_impact_speed: float) -> void:
	camera.trigger_mega_landing()
	_show_banner("FLOOR TOUCHDOWN!", UIThemeBuilderScript.COL_AMBER, 1.0)


func _set_powerup_slot_idle() -> void:
	if _powerup_tile == null:
		return
	_powerup_tile.modulate = Color(0.85, 0.88, 0.95, 0.52)
	_powerup_tile_style.bg_color = Color(0.09, 0.13, 0.21, 0.80)
	_powerup_tile_style.border_color = Color(1.0, 1.0, 1.0, 0.16)
	_powerup_icon_label.text = "?"
	_powerup_icon_label.add_theme_color_override("font_color", Color(0.75, 0.84, 0.96, 0.72))
	_powerup_tag_label.text = "PWR"
	_powerup_bar.value = 0.0
	if _powerup_dot != null:
		_powerup_dot.visible = false


func _on_powerup_activated(kind: int, _duration: float, icon_text: String, toast_msg: String) -> void:
	if _powerup_tile != null:
		_powerup_tile.modulate = Color.WHITE
		var col := Color(0.95, 0.28, 0.22, 1.0)
		var tag := "EXT"
		if kind == 1:
			col = Color(0.98, 0.80, 0.20, 1.0)
			tag = "QUIT"
		elif kind == 2:
			col = Color(0.22, 0.88, 1.0, 1.0)
			tag = "JUMP"
		_powerup_tile_style.bg_color = col.darkened(0.62)
		_powerup_tile_style.border_color = col
		_powerup_bar_fill.bg_color = col
		_powerup_icon_label.text = icon_text
		_powerup_icon_label.add_theme_color_override("font_color", Color.WHITE)
		_powerup_tag_label.text = tag
		_powerup_bar.value = 1.0
		if _powerup_dot != null:
			_powerup_dot.visible = true
		_powerup_tile.pivot_offset = _powerup_tile.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(_powerup_tile, "scale", Vector2(1.18, 1.18), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_powerup_tile, "scale", Vector2.ONE, 0.15)
	_trigger_corporate_toast("DOCK POWER-UP", toast_msg)
	_show_banner(toast_msg, UIThemeBuilderScript.COL_AMBER if kind == 1 else UIThemeBuilderScript.COL_ACCENT, 1.55)


func _on_powerup_expired(_kind: int) -> void:
	_set_powerup_slot_idle()


func _on_atrium_mode_changed(active: bool, floor_y: float) -> void:
	if active:
		if not office_room._atrium_mode:
			office_room.set_atrium_mode(true)
			_show_banner("HVAC SHAFT B — 360° PIPE DRIVE!", UIThemeBuilderScript.COL_ACCENT, 1.2)
	else:
		if office_room._atrium_mode or not is_equal_approx(office_room.floor_elevation_y, floor_y):
			office_room.realign_elevation(floor_y)
			office_room.set_atrium_mode(false)


func _on_pipe_entered() -> void:
	_trigger_corporate_toast("⚡ IT Dept", "Unauthorized entry into HVAC Shaft B!")


func _on_pipe_exited() -> void:
	camera.add_shake(0.18)
	_show_banner("DUCT EXIT! BACK TO WORK!", UIThemeBuilderScript.COL_GREEN, 1.0)


func _on_obstacle_stumbled(is_heavy: bool) -> void:
	camera.add_shake(0.36 if is_heavy else 0.20)
	if is_heavy:
		_show_banner("SLIPPED OFF CHAIR! HANG ON!", UIThemeBuilderScript.COL_RED, 1.45)
		if _stumble_toast_cooldown <= 0.0:
			_stumble_toast_cooldown = 8.0
			_trigger_corporate_toast("HR Dept", "Please remain seated while drifting!")
	else:
		_show_banner("NEAR WIPEOUT! -SPEED", UIThemeBuilderScript.COL_AMBER, 1.0)


func _on_grind_started() -> void:
	camera.add_shake(0.14)
	_show_banner("CHAIR BOARDSLIDE! (SPACE TO HOP)", UIThemeBuilderScript.COL_AMBER, 1.1)


func _on_grind_points_earned(pts: int) -> void:
	_bonus_score += pts


func _on_grind_ended() -> void:
	_show_banner("RAIL LAUNCH!", UIThemeBuilderScript.COL_ACCENT, 0.85)


func _set_bw_intensity(val: float) -> void:
	if bw_overlay != null and bw_overlay.material is ShaderMaterial:
		(bw_overlay.material as ShaderMaterial).set_shader_parameter("intensity", val)


func _on_racer_crashed(reason: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	speed_streaks.emitting = false
	drift_banner_label.visible = false
	toast_banner.visible = false
	dock_hud.visible = false
	menu_button.visible = false
	bgm_hud_btn.visible = false
	sfx_hud_btn.visible = false
	deadline_pill.visible = false
	if _top_menu_popup != null:
		_top_menu_popup.visible = false
	if _minimap_panel != null:
		_minimap_panel.visible = false
	bw_overlay.visible = true
	_bw_intensity = 0.25
	_set_bw_intensity(_bw_intensity)
	camera.add_shake(0.45)

	var dist_m: int = int(racer.distance_traveled)
	var total_score: int = dist_m + _espresso_count * 25 + _bonus_score
	var best_score: int = SaveDataScript.save_best_score(total_score, _stage_id)

	title_label.text = "PERFORMANCE FAILED"
	title_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_RED)
	reason_label.text = reason
	reason_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)
	play_again_button.text = "RETRY (R)"
	main_menu_button.text = "MENU"
	dist_val_label.text = "%s m" % UIThemeBuilderScript.format_int_commas(dist_m)
	speed_val_label.text = "%d KM/H" % _top_speed_kmh
	coffee_val_label.text = str(_espresso_count)
	best_val_label.text = "%s PTS" % UIThemeBuilderScript.format_int_commas(best_score)
	if _standings_label != null:
		_standings_label.text = _format_standings_text()
	game_over_panel.modulate.a = 1.0
	game_over_panel.visible = true


func _spawn_ai_opponents() -> void:
	for ai: AIChairRacerScript in _ai_racers:
		if is_instance_valid(ai):
			remove_child(ai)
			ai.queue_free()
	_ai_racers.clear()
	_race_elapsed = 0.0
	_player_finished = false
	_player_finish_time = 0.0
	_player_spine_progress = track_manager.get_progress_along_spine(racer.global_position, 0.0)

	var player_char: String = CustomizationManager.selected_character_id
	var ai_chars: Array[String] = []
	for cid: String in CustomizationManager.CHARACTER_ORDER:
		if cid != player_char:
			ai_chars.append(cid)
	var chair_pool: Array[String] = CustomizationManager.CHAIR_ORDER.duplicate()
	var lanes: Array[float] = [-3.2, -1.15, 1.15, 3.2]
	var speeds: Array[float] = [19.4, 18.7, 17.9, 17.1]
	var start_offsets: Array[float] = [5.5, 4.0, 3.0, 2.0]
	var sinfo: Dictionary = StageConfigScript.get_stage_info(_stage_id)
	var smult: float = float(sinfo.get("speed_mult", 1.0))

	for i: int in range(mini(4, ai_chars.size())):
		var cid: String = ai_chars[i]
		var chid: String = chair_pool[(i + 1) % chair_pool.size()]
		var cdata: Dictionary = CustomizationManager.get_character_data(cid)
		var ai_name: String = String(cdata.get("name", "Rival %d" % (i + 1)))
		var ai := AIChairRacerScript.new()
		ai.name = "AIRacer_%d" % (i + 1)
		add_child(ai)
		ai.configure(ai_name, cid, chid, speeds[i] * smult, lanes[i], start_offsets[i], track_manager, racer)
		ai.finished_race.connect(func(_r: AIChairRacerScript, t: float) -> void:
			_on_ai_finished(_r, t)
		)
		_ai_racers.append(ai)
		if _game_state == GameState.PLAYING:
			ai.start_race()
	if _minimap != null:
		_minimap.setup(track_manager, racer, _ai_racers)


func _handle_ai_bumps(delta: float) -> void:
	_ai_bump_cooldown = maxf(_ai_bump_cooldown - delta, 0.0)
	for ai: AIChairRacerScript in _ai_racers:
		if not is_instance_valid(ai):
			continue
		var diff: Vector3 = racer.global_position - ai.global_position
		if absf(diff.y) < 1.3 and diff.length_squared() < 1.8:
			var push_xz := Vector3(diff.x, 0.0, diff.z)
			if push_xz.length_squared() < 0.001:
				push_xz = Vector3.RIGHT
			else:
				push_xz = push_xz.normalized()
			if not racer.is_immune:
				racer.move_vel += push_xz * 3.4 * delta * 8.0
			ai._lane_offset = clampf(ai._lane_offset - signf(push_xz.x) * 1.2 * delta * 5.0, -3.6, 3.6)
			if _ai_bump_cooldown <= 0.0 and not racer.is_immune:
				_ai_bump_cooldown = 0.45
				camera.add_shake(0.12)
				AudioManager.play_stumble(false)


func _on_ai_finished(ai: AIChairRacerScript, _t: float) -> void:
	if _game_state == GameState.PLAYING and not _player_finished:
		_trigger_corporate_toast(ai.racer_name, "Crossed the finish line!")


func _on_outdoor_finish_entered() -> void:
	office_room.set_atrium_mode(true)
	if world_env.environment != null:
		world_env.environment.fog_light_color = Color(0.04, 0.06, 0.11, 1.0)
		world_env.environment.ambient_light_energy = 0.18
		world_env.environment.tonemap_exposure = 0.98
		world_env.environment.fog_depth_begin = 42.0
		world_env.environment.fog_depth_end = 150.0
		world_env.environment.volumetric_fog_density = 0.005
	if dir_light != null:
		dir_light.light_color = Color(0.55, 0.68, 0.92, 1.0)
		dir_light.light_energy = 0.42


func _on_finish_line_crossed(body: Node3D) -> void:
	if body != racer or _player_finished or is_game_over:
		return
	_player_finished = true
	_player_finish_time = _race_elapsed
	_player_rank = _compute_player_rank()
	is_game_over = true
	_on_outdoor_finish_entered()

	var fin_seg: Node3D = track_manager.get_finish_segment()
	var stop_pos := Vector3.INF
	var stop_yaw: float = racer.heading_yaw
	var banner_pos: Vector3 = racer.global_position + racer.get_heading_direction() * 4.0 + Vector3(0.0, 4.2, 0.0)
	if is_instance_valid(fin_seg):
		if fin_seg.has_method("trigger_fireworks"):
			fin_seg.call("trigger_fireworks")
		if fin_seg.has_method("get_stop_world_transform"):
			var stop_xf: Transform3D = fin_seg.call("get_stop_world_transform")
			stop_pos = stop_xf.origin
			var sfwd: Vector3 = -stop_xf.basis.z
			stop_yaw = atan2(-sfwd.x, -sfwd.z)
		if fin_seg.has_method("get_banner_world_position"):
			banner_pos = fin_seg.call("get_banner_world_position")

	racer.finish_race(stop_pos, stop_yaw)
	camera.start_victory_shot(banner_pos, stop_yaw)
	AudioManager.play_victory()
	AudioManager.play_door_break()
	speed_streaks.emitting = false
	bw_overlay.visible = false
	_set_bw_intensity(0.0)
	drift_banner_label.visible = false
	toast_banner.visible = false
	dock_hud.visible = false
	menu_button.visible = false
	bgm_hud_btn.visible = false
	sfx_hud_btn.visible = false
	deadline_pill.visible = false
	if _top_menu_popup != null:
		_top_menu_popup.visible = false
	if _minimap_panel != null:
		_minimap_panel.visible = false
	camera.add_shake(0.28)
	_show_banner("FINALLY FREE! SHIFT COMPLETE!", UIThemeBuilderScript.COL_GREEN, 2.0)

	var dist_m: int = int(maxf(racer.distance_traveled, track_manager.total_track_length))
	var rank_bonus: int = maxi(6 - _player_rank, 1) * 250
	var time_bonus: int = int(maxf(120.0 - _player_finish_time, 0.0) * 15.0)
	var total_score: int = dist_m + _espresso_count * 25 + _bonus_score + rank_bonus + time_bonus
	var best_score: int = SaveDataScript.save_best_score(total_score, _stage_id)

	var mins: int = int(_player_finish_time / 60.0)
	var secs: float = _player_finish_time - float(mins) * 60.0
	title_label.text = "SHIFT COMPLETE — OFFICIALLY FREE"
	title_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_GREEN)
	reason_label.text = "%s PLACE  |  TIME %d:%04.1f  (UNDER 2:00!)" % [_ordinal(_player_rank), mins, secs]
	reason_label.add_theme_color_override("font_color", UIThemeBuilderScript.COL_AMBER)
	play_again_button.text = "PLAY AGAIN"
	main_menu_button.text = "BACK TO TEAMS"
	dist_val_label.text = "%s m" % UIThemeBuilderScript.format_int_commas(dist_m)
	speed_val_label.text = "%d KM/H" % _top_speed_kmh
	coffee_val_label.text = str(_espresso_count)
	best_val_label.text = "%s PTS" % UIThemeBuilderScript.format_int_commas(best_score)
	if _standings_label != null:
		_standings_label.text = _format_standings_text()

	game_over_panel.visible = false
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if _player_finished and is_game_over and is_instance_valid(game_over_panel):
			drift_banner_label.visible = false
			game_over_panel.modulate.a = 0.0
			game_over_panel.visible = true
			var tw: Tween = create_tween()
			tw.tween_property(game_over_panel, "modulate:a", 1.0, 0.45)
	)


func _get_sorted_standings() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var p_data: Dictionary = CustomizationManager.get_character_data()
	entries.append({
		"name": "%s (YOU)" % String(p_data.get("name", "Player")),
		"finished": _player_finished,
		"time": _player_finish_time,
		"progress": _player_spine_progress,
		"is_player": true,
	})
	for ai: AIChairRacerScript in _ai_racers:
		if not is_instance_valid(ai):
			continue
		entries.append({
			"name": ai.racer_name,
			"finished": ai.is_finished,
			"time": ai.finish_time,
			"progress": ai.track_progress,
			"is_player": false,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var af: bool = bool(a["finished"])
		var bf: bool = bool(b["finished"])
		if af and bf:
			return float(a["time"]) < float(b["time"])
		if af != bf:
			return af
		return float(a["progress"]) > float(b["progress"])
	)
	return entries


func _compute_player_rank() -> int:
	var entries: Array[Dictionary] = _get_sorted_standings()
	for i: int in range(entries.size()):
		if bool(entries[i]["is_player"]):
			return i + 1
	return 1


func _format_standings_text() -> String:
	var entries: Array[Dictionary] = _get_sorted_standings()
	var lines: PackedStringArray = PackedStringArray()
	var total_len: float = maxf(track_manager.total_track_length, 1.0)
	for i: int in range(entries.size()):
		var e: Dictionary = entries[i]
		var status_str: String
		if bool(e["finished"]):
			var t: float = float(e["time"])
			var m: int = int(t / 60.0)
			var s: float = t - float(m) * 60.0
			status_str = "%d:%04.1f" % [m, s]
		else:
			var pct: int = clampi(int(round((float(e["progress"]) / total_len) * 100.0)), 0, 99)
			status_str = "%d%%" % pct
		lines.append("%d. %-20s %s" % [i + 1, String(e["name"]).substr(0, 20), status_str])
	return "\n".join(lines)


func _ordinal(n: int) -> String:
	match n:
		1:
			return "1ST"
		2:
			return "2ND"
		3:
			return "3RD"
		_:
			return "%dTH" % n


func _on_top_menu_icon_pressed() -> void:
	_set_game_paused(not get_tree().paused)


func _set_game_paused(paused: bool) -> void:
	if _game_state != GameState.PLAYING or is_game_over:
		paused = false
	get_tree().paused = paused
	if _top_menu_popup != null:
		_top_menu_popup.visible = paused
	if paused:
		AudioManager.update_speed_audio(0.0, false)
		AudioManager.update_turn_audio(0.0, false)


func _on_top_sound_toggled() -> void:
	var any_on: bool = AudioManager.bgm_enabled or AudioManager.sfx_enabled
	var target: bool = not any_on
	AudioManager.set_bgm_enabled(target)
	AudioManager.set_sfx_enabled(target)
	_sync_hud_audio_buttons()


func _on_hud_bgm_toggled() -> void:
	AudioManager.set_bgm_enabled(not AudioManager.bgm_enabled)
	_sync_hud_audio_buttons()


func _on_hud_sfx_toggled() -> void:
	AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
	_sync_hud_audio_buttons()


func _sync_hud_audio_buttons() -> void:
	if _top_sound_btn != null:
		var sound_on: bool = AudioManager.bgm_enabled or AudioManager.sfx_enabled
		_top_sound_btn.text = "SOUND: ON" if sound_on else "SOUND: OFF"
		_top_sound_btn.add_theme_color_override("font_color", UIThemeBuilderScript.COL_GREEN if sound_on else UIThemeBuilderScript.COL_RED)
	if bgm_hud_btn != null:
		bgm_hud_btn.text = "BGM: ON" if AudioManager.bgm_enabled else "BGM: OFF"
		bgm_hud_btn.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT if AudioManager.bgm_enabled else UIThemeBuilderScript.COL_RED)
	if sfx_hud_btn != null:
		sfx_hud_btn.text = "SFX: ON" if AudioManager.sfx_enabled else "SFX: OFF"
		sfx_hud_btn.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT if AudioManager.sfx_enabled else UIThemeBuilderScript.COL_RED)
	if _menu_bgm_btn != null:
		_menu_bgm_btn.text = "BGM: ON" if AudioManager.bgm_enabled else "BGM: OFF"
		_menu_bgm_btn.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT if AudioManager.bgm_enabled else UIThemeBuilderScript.COL_RED)
	if _menu_sfx_btn != null:
		_menu_sfx_btn.text = "SFX: ON" if AudioManager.sfx_enabled else "SFX: OFF"
		_menu_sfx_btn.add_theme_color_override("font_color", UIThemeBuilderScript.COL_TEXT if AudioManager.sfx_enabled else UIThemeBuilderScript.COL_RED)


func _on_play_again_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	StageConfigScript.skip_menu_on_load = true
	get_tree().reload_current_scene()


func _on_next_stage_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	StageConfigScript.selected_stage = (_stage_id + 1) % StageConfigScript.get_stage_count()
	StageConfigScript.skip_menu_on_load = true
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	StageConfigScript.skip_menu_on_load = false
	get_tree().reload_current_scene()
