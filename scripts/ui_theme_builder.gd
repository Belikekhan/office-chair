class_name UIThemeBuilder
extends RefCounted

const THEME_PATH: String = "res://assets/ui/corporate_theme.tres"

const COL_BG := Color(0.059, 0.090, 0.165, 0.88) # #0F172A @ 88%
const COL_BG_DARK := Color(0.039, 0.063, 0.122, 0.94)
const COL_BORDER := Color(0.200, 0.255, 0.333, 1.0) # #334155
const COL_ACCENT := Color(0.220, 0.741, 0.973, 1.0) # #38BDF8
const COL_AMBER := Color(0.961, 0.620, 0.043, 1.0) # #F59E0B
const COL_RED := Color(0.937, 0.267, 0.267, 1.0) # #EF4444
const COL_GREEN := Color(0.133, 0.773, 0.369, 1.0) # #22C55E
const COL_TEXT := Color(0.945, 0.961, 0.980, 1.0)
const COL_MUTED := Color(0.580, 0.639, 0.722, 1.0)

# Microsoft Teams Dark Mode Palette
const TEAMS_RAIL_BG := Color("#141414")
const TEAMS_HEADER_BG := Color("#1F1F1F")
const TEAMS_CANVAS_BG := Color("#242424")
const TEAMS_BUBBLE_BG := Color("#2E2E2E")
const TEAMS_HIGHLIGHT_BG := Color("#3B3D6B")
const TEAMS_BORDER := Color("#333333")
const TEAMS_PURPLE := Color("#5B5FC7")
const TEAMS_PURPLE_HOVER := Color("#6D71D6")
const TEAMS_TEXT_MUTED := Color("#A6A6A6")


static func get_corporate_theme() -> Theme:
	if ResourceLoader.exists(THEME_PATH):
		var loaded: Theme = ResourceLoader.load(THEME_PATH) as Theme
		if loaded != null:
			return loaded
	return build_theme()


static func build_theme() -> Theme:
	var theme := Theme.new()

	var ui_font := SystemFont.new()
	ui_font.font_names = PackedStringArray(["Segoe UI", "Inter", "Liberation Sans", "Arial"])
	theme.default_font = ui_font
	theme.default_font_size = 16

	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_color("font_color", "Button", COL_TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", COL_ACCENT)

	var panel_sb := make_panel_style(COL_BG, COL_BORDER, 2, 8)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	theme.set_stylebox("normal", "Button", make_button_style(Color(0.09, 0.14, 0.24, 0.95), COL_BORDER, 2))
	theme.set_stylebox("hover", "Button", make_button_style(Color(0.13, 0.20, 0.33, 0.98), COL_ACCENT, 2))
	theme.set_stylebox("pressed", "Button", make_button_style(Color(0.07, 0.12, 0.21, 1.0), COL_ACCENT, 2))
	theme.set_stylebox("focus", "Button", make_button_style(Color(0.11, 0.17, 0.28, 0.98), COL_ACCENT, 2))

	var bar_bg := make_panel_style(Color(0.07, 0.11, 0.19, 1.0), COL_BORDER, 1, 6)
	var bar_fill := make_panel_style(COL_ACCENT, COL_ACCENT, 0, 6)
	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)

	return theme


static func make_panel_style(
	bg_color: Color,
	border_color: Color = COL_BORDER,
	border_w: int = 2,
	radius: int = 8,
	pad_h: float = 16.0,
	pad_v: float = 12.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	return sb


static func make_button_style(bg_color: Color, border_color: Color, border_w: int = 2) -> StyleBoxFlat:
	return make_panel_style(bg_color, border_color, border_w, 8, 14.0, 9.0)


static func apply_button_style_set(btn: Button, normal_bg: Color, border_col: Color, hover_bg: Color, hover_border: Color) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(normal_bg, border_col, 2))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_bg, hover_border, 2))
	btn.add_theme_stylebox_override("pressed", make_button_style(normal_bg.darkened(0.25), hover_border, 2))
	btn.add_theme_stylebox_override("focus", make_button_style(hover_bg, hover_border, 2))


static func make_mono_font() -> SystemFont:
	var mf := SystemFont.new()
	mf.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "Courier New"])
	return mf


static func make_italic_font() -> SystemFont:
	var itf := SystemFont.new()
	itf.font_names = PackedStringArray(["Segoe UI", "Inter", "Liberation Sans", "Arial"])
	itf.font_italic = true
	return itf


static func format_int_commas(val: int) -> String:
	var s: String = str(absi(val))
	var out: String = ""
	var count: int = 0
	for i: int in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if val < 0 else out


static func attach_button_juice(root: Node) -> void:
	for child: Node in root.get_children():
		if child is Button:
			var btn: Button = child as Button
			btn.pivot_offset = btn.size * 0.5
			btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
			btn.mouse_entered.connect(func() -> void: _tween_btn_scale(btn, Vector2(1.03, 1.03)))
			btn.mouse_exited.connect(func() -> void: _tween_btn_scale(btn, Vector2.ONE))
			btn.button_down.connect(func() -> void: _tween_btn_scale(btn, Vector2(0.97, 0.97)))
			btn.button_up.connect(func() -> void: _tween_btn_scale(btn, Vector2(1.03, 1.03)))
		attach_button_juice(child)


static func _tween_btn_scale(btn: Button, target: Vector2) -> void:
	if not is_instance_valid(btn) or not btn.is_inside_tree():
		return
	btn.pivot_offset = btn.size * 0.5
	var tw: Tween = btn.create_tween()
	tw.tween_property(btn, "scale", target, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
