class_name MainMenu
extends Control

const SaveDataScript = preload("res://scripts/save_data.gd")
const StageConfigScript = preload("res://scripts/stage_config.gd")
const UIThemeBuilderScript = preload("res://scripts/ui_theme_builder.gd")

const CHAR_INITIALS: Dictionary = {
	"hardworking_employee": "HE",
	"boss": "TB",
	"manager": "MG",
	"hr": "HR",
	"chill_guy": "CG",
}

var _active_tab: String = "chat"

@onready var user_initials_label: Label = $RootVBox/TitleBar/HBox/UserStatusRow/UserAvatar/InitialsLabel

@onready var chat_indicator: ColorRect = $RootVBox/BodyHBox/SidebarRail/RailVBox/ChatRow/ChatIndicator
@onready var chat_rail_btn: Button = $RootVBox/BodyHBox/SidebarRail/RailVBox/ChatRow/ChatBtn
@onready var teams_rail_btn: Button = $RootVBox/BodyHBox/SidebarRail/RailVBox/TeamsRow/TeamsBtn
@onready var kpi_indicator: ColorRect = $RootVBox/BodyHBox/SidebarRail/RailVBox/KpiRow/KpiIndicator
@onready var kpi_rail_btn: Button = $RootVBox/BodyHBox/SidebarRail/RailVBox/KpiRow/KpiBtn
@onready var settings_indicator: ColorRect = $RootVBox/BodyHBox/SidebarRail/RailVBox/SettingsRow/SettingsIndicator
@onready var settings_rail_btn: Button = $RootVBox/BodyHBox/SidebarRail/RailVBox/SettingsRow/SettingsBtn
@onready var leave_rail_btn: Button = $RootVBox/BodyHBox/SidebarRail/RailVBox/LeaveBtn

@onready var stage1_btn: Button = $RootVBox/BodyHBox/ChannelsPanel/VBox/Stage1Button
@onready var stage2_btn: Button = $RootVBox/BodyHBox/ChannelsPanel/VBox/Stage2Button
@onready var stage3_btn: Button = $RootVBox/BodyHBox/ChannelsPanel/VBox/Stage3Button
@onready var stage_desc_label: Label = $RootVBox/BodyHBox/ChannelsPanel/VBox/StageDescLabel

@onready var floor_meta_label: Label = $RootVBox/BodyHBox/MainCanvas/ChannelHeader/HBox/TitleVBox/FloorMetaLabel
@onready var header_join_button: Button = $RootVBox/BodyHBox/MainCanvas/ChannelHeader/HBox/HeaderJoinButton

@onready var chat_feed_view: Control = $RootVBox/BodyHBox/MainCanvas/FeedMargin/ChatFeedView
@onready var best_score_label: Label = $RootVBox/BodyHBox/MainCanvas/FeedMargin/ChatFeedView/MeetingInviteCard/VBox/InfoGrid/KpiCol/BestScoreLabel
@onready var combo_label: Label = $RootVBox/BodyHBox/MainCanvas/FeedMargin/ChatFeedView/MeetingInviteCard/VBox/InfoGrid/LoadoutCol/ComboLabel
@onready var play_button: Button = $RootVBox/BodyHBox/MainCanvas/FeedMargin/ChatFeedView/MeetingInviteCard/VBox/ActionRow/PlayButton
@onready var garage_button: Button = $RootVBox/BodyHBox/MainCanvas/FeedMargin/ChatFeedView/MeetingInviteCard/VBox/ActionRow/GarageButton

@onready var kpi_summary_view: Control = $RootVBox/BodyHBox/MainCanvas/FeedMargin/KpiSummaryView
@onready var s1_val_label: Label = $RootVBox/BodyHBox/MainCanvas/FeedMargin/KpiSummaryView/VBox/StageScoresGrid/S1Val
@onready var s2_val_label: Label = $RootVBox/BodyHBox/MainCanvas/FeedMargin/KpiSummaryView/VBox/StageScoresGrid/S2Val
@onready var s3_val_label: Label = $RootVBox/BodyHBox/MainCanvas/FeedMargin/KpiSummaryView/VBox/StageScoresGrid/S3Val
@onready var kpi_loadout_label: Label = $RootVBox/BodyHBox/MainCanvas/FeedMargin/KpiSummaryView/VBox/KpiLoadoutLabel
@onready var back_to_chat_btn: Button = $RootVBox/BodyHBox/MainCanvas/FeedMargin/KpiSummaryView/VBox/BackToChatBtn

@onready var settings_view: Control = $RootVBox/BodyHBox/MainCanvas/FeedMargin/SettingsView
@onready var bgm_toggle_btn: Button = $RootVBox/BodyHBox/MainCanvas/FeedMargin/SettingsView/VBox/BgmRow/BgmToggleBtn
@onready var sfx_toggle_btn: Button = $RootVBox/BodyHBox/MainCanvas/FeedMargin/SettingsView/VBox/SfxRow/SfxToggleBtn
@onready var back_from_settings_btn: Button = $RootVBox/BodyHBox/MainCanvas/FeedMargin/SettingsView/VBox/BackFromSettingsBtn


func _ready() -> void:
	_apply_teams_styles()
	AudioManager.play_main_theme(-12.0)

	stage1_btn.pressed.connect(func() -> void: _select_stage(StageConfigScript.StageId.CORPORATE))
	stage2_btn.pressed.connect(func() -> void: _select_stage(StageConfigScript.StageId.RETRO_90S))
	stage3_btn.pressed.connect(func() -> void: _select_stage(StageConfigScript.StageId.BACKROOMS))

	header_join_button.pressed.connect(_on_play_pressed)
	play_button.pressed.connect(_on_play_pressed)
	garage_button.pressed.connect(_on_garage_pressed)
	teams_rail_btn.pressed.connect(_on_garage_pressed)
	chat_rail_btn.pressed.connect(func() -> void: _set_active_tab("chat"))
	kpi_rail_btn.pressed.connect(func() -> void: _set_active_tab("chat" if _active_tab == "kpi" else "kpi"))
	settings_rail_btn.pressed.connect(func() -> void: _set_active_tab("chat" if _active_tab == "settings" else "settings"))
	back_to_chat_btn.pressed.connect(func() -> void: _set_active_tab("chat"))
	back_from_settings_btn.pressed.connect(func() -> void: _set_active_tab("chat"))
	bgm_toggle_btn.pressed.connect(_on_bgm_toggled)
	sfx_toggle_btn.pressed.connect(_on_sfx_toggled)
	leave_rail_btn.pressed.connect(_on_quit_pressed)

	_refresh_loadout_and_kpis()
	_refresh_audio_toggles()
	_select_stage(StageConfigScript.selected_stage)
	_set_active_tab("chat")
	play_button.grab_focus()


func _refresh_loadout_and_kpis() -> void:
	var cid: String = CustomizationManager.selected_character_id
	var cdata: Dictionary = CustomizationManager.get_character_data()
	var chdata: Dictionary = CustomizationManager.get_chair_data()
	user_initials_label.text = String(CHAR_INITIALS.get(cid, "HE"))
	var loadout_str: String = "%s  //  %s" % [String(cdata["name"]), String(chdata["name"])]
	combo_label.text = loadout_str
	kpi_loadout_label.text = "Current Loadout: %s" % loadout_str

	s1_val_label.text = "%s PTS" % UIThemeBuilderScript.format_int_commas(SaveDataScript.load_best_score(0))
	s2_val_label.text = "%s PTS" % UIThemeBuilderScript.format_int_commas(SaveDataScript.load_best_score(1))
	s3_val_label.text = "%s PTS" % UIThemeBuilderScript.format_int_commas(SaveDataScript.load_best_score(2))


func _set_active_tab(tab: String) -> void:
	_active_tab = tab
	chat_feed_view.visible = (tab == "chat")
	kpi_summary_view.visible = (tab == "kpi")
	settings_view.visible = (tab == "settings")

	chat_indicator.color.a = 1.0 if tab == "chat" else 0.0
	kpi_indicator.color.a = 1.0 if tab == "kpi" else 0.0
	settings_indicator.color.a = 1.0 if tab == "settings" else 0.0

	var idle_bg := Color("#141414")
	var active_bg := Color("#22222C")
	var idle_border := Color(0.2, 0.2, 0.2, 0.0)
	for entry: Array in [
		[chat_rail_btn, tab == "chat"],
		[kpi_rail_btn, tab == "kpi"],
		[settings_rail_btn, tab == "settings"],
	]:
		var btn: Button = entry[0]
		var is_active: bool = entry[1]
		UIThemeBuilderScript.apply_button_style_set(
			btn,
			active_bg if is_active else idle_bg,
			idle_border,
			Color("#242424"),
			UIThemeBuilderScript.TEAMS_BORDER
		)


func _on_bgm_toggled() -> void:
	AudioManager.set_bgm_enabled(not AudioManager.bgm_enabled)
	_refresh_audio_toggles()


func _on_sfx_toggled() -> void:
	AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
	_refresh_audio_toggles()


func _refresh_audio_toggles() -> void:
	var bgm_on: bool = AudioManager.bgm_enabled
	bgm_toggle_btn.text = "MUSIC: ON" if bgm_on else "MUSIC: OFF"
	if bgm_on:
		_apply_teams_pill_button(
			bgm_toggle_btn,
			UIThemeBuilderScript.TEAMS_PURPLE,
			UIThemeBuilderScript.TEAMS_PURPLE,
			UIThemeBuilderScript.TEAMS_PURPLE_HOVER,
			Color(0.62, 0.64, 0.96, 1.0)
		)
	else:
		_apply_teams_pill_button(
			bgm_toggle_btn,
			Color(0.20, 0.12, 0.13, 0.95),
			UIThemeBuilderScript.COL_RED,
			Color(0.28, 0.15, 0.16, 1.0),
			UIThemeBuilderScript.COL_RED
		)

	var sfx_on: bool = AudioManager.sfx_enabled
	sfx_toggle_btn.text = "SFX: ON" if sfx_on else "SFX: OFF"
	if sfx_on:
		_apply_teams_pill_button(
			sfx_toggle_btn,
			UIThemeBuilderScript.TEAMS_PURPLE,
			UIThemeBuilderScript.TEAMS_PURPLE,
			UIThemeBuilderScript.TEAMS_PURPLE_HOVER,
			Color(0.62, 0.64, 0.96, 1.0)
		)
	else:
		_apply_teams_pill_button(
			sfx_toggle_btn,
			Color(0.20, 0.12, 0.13, 0.95),
			UIThemeBuilderScript.COL_RED,
			Color(0.28, 0.15, 0.16, 1.0),
			UIThemeBuilderScript.COL_RED
		)


func _apply_teams_styles() -> void:
	var mono: SystemFont = UIThemeBuilderScript.make_mono_font()
	best_score_label.add_theme_font_override("font", mono)
	s1_val_label.add_theme_font_override("font", mono)
	s2_val_label.add_theme_font_override("font", mono)
	s3_val_label.add_theme_font_override("font", mono)

	for pbtn: Button in [header_join_button, play_button]:
		_apply_teams_pill_button(
			pbtn,
			UIThemeBuilderScript.TEAMS_PURPLE,
			UIThemeBuilderScript.TEAMS_PURPLE,
			UIThemeBuilderScript.TEAMS_PURPLE_HOVER,
			Color(0.62, 0.64, 0.96, 1.0)
		)

	_apply_teams_pill_button(
		garage_button,
		UIThemeBuilderScript.TEAMS_BUBBLE_BG,
		UIThemeBuilderScript.TEAMS_PURPLE,
		Color("#3A3A48"),
		UIThemeBuilderScript.TEAMS_PURPLE_HOVER
	)
	_apply_teams_pill_button(
		back_to_chat_btn,
		UIThemeBuilderScript.TEAMS_BUBBLE_BG,
		UIThemeBuilderScript.TEAMS_BORDER,
		Color("#383838"),
		UIThemeBuilderScript.TEAMS_PURPLE
	)
	_apply_teams_pill_button(
		back_from_settings_btn,
		UIThemeBuilderScript.TEAMS_BUBBLE_BG,
		UIThemeBuilderScript.TEAMS_BORDER,
		Color("#383838"),
		UIThemeBuilderScript.TEAMS_PURPLE
	)

	UIThemeBuilderScript.apply_button_style_set(
		teams_rail_btn,
		UIThemeBuilderScript.TEAMS_RAIL_BG,
		Color(0.2, 0.2, 0.2, 0.0),
		UIThemeBuilderScript.TEAMS_CANVAS_BG,
		UIThemeBuilderScript.TEAMS_BORDER
	)
	UIThemeBuilderScript.apply_button_style_set(
		leave_rail_btn,
		Color(0.20, 0.08, 0.09, 0.92),
		Color(0.55, 0.18, 0.20, 0.8),
		Color(0.32, 0.11, 0.12, 1.0),
		UIThemeBuilderScript.COL_RED
	)
	UIThemeBuilderScript.attach_button_juice(self)


func _apply_teams_pill_button(btn: Button, bg: Color, border: Color, hover_bg: Color, hover_border: Color) -> void:
	btn.add_theme_stylebox_override("normal", UIThemeBuilderScript.make_panel_style(bg, border, 1, 6, 14.0, 8.0))
	btn.add_theme_stylebox_override("hover", UIThemeBuilderScript.make_panel_style(hover_bg, hover_border, 1, 6, 14.0, 8.0))
	btn.add_theme_stylebox_override("pressed", UIThemeBuilderScript.make_panel_style(bg.darkened(0.2), hover_border, 1, 6, 14.0, 8.0))
	btn.add_theme_stylebox_override("focus", UIThemeBuilderScript.make_panel_style(hover_bg, hover_border, 1, 6, 14.0, 8.0))


func _select_stage(stage_id: int) -> void:
	StageConfigScript.selected_stage = stage_id
	var info: Dictionary = StageConfigScript.get_stage_info(stage_id)
	stage_desc_label.text = String(info["subtitle"])
	floor_meta_label.text = String(info["title"])

	var best: int = SaveDataScript.load_best_score(stage_id)
	var fmt: String = UIThemeBuilderScript.format_int_commas(best)
	best_score_label.text = "%s m  //  %s PTS" % [fmt, fmt]

	var btns: Array[Button] = [stage1_btn, stage2_btn, stage3_btn]
	for i: int in range(btns.size()):
		if i == stage_id:
			_apply_teams_pill_button(
				btns[i],
				Color("#2B2D48"),
				UIThemeBuilderScript.TEAMS_PURPLE,
				Color("#33365A"),
				UIThemeBuilderScript.TEAMS_PURPLE_HOVER
			)
		else:
			_apply_teams_pill_button(
				btns[i],
				UIThemeBuilderScript.TEAMS_HEADER_BG,
				UIThemeBuilderScript.TEAMS_BORDER,
				UIThemeBuilderScript.TEAMS_BUBBLE_BG,
				UIThemeBuilderScript.TEAMS_PURPLE
			)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _on_garage_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/GarageMenu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
