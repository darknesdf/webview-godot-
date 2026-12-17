extends RefCounted

const BG_NORMAL := Color(0.11, 0.14, 0.24, 0.92)
const BG_HOVER := Color(0.17, 0.21, 0.34, 0.96)
const BG_PRESSED := Color(0.92, 0.54, 0.18, 0.98)
const BG_DISABLED := Color(0.08, 0.10, 0.16, 0.42)
const BG_PANEL := Color(0.04, 0.06, 0.12, 0.88)

const ACCENT_DANGER := Color(0.76, 0.20, 0.22, 0.95)
const ACCENT_DANGER_PRESS := Color(0.94, 0.28, 0.28, 1.0)
const ACCENT_PRIMARY := Color(0.18, 0.48, 0.88, 0.96)
const ACCENT_PRIMARY_PRESS := Color(0.28, 0.62, 0.98, 1.0)
const ACCENT_SUCCESS := Color(0.16, 0.58, 0.38, 0.95)
const ACCENT_SUCCESS_PRESS := Color(0.22, 0.74, 0.48, 1.0)
const ACCENT_SUBTLE := Color(0.18, 0.22, 0.34, 0.92)

static func style(color: Color, radius := 18, border_alpha := 0.18, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = Color(1, 1, 1, border_alpha)
	s.set_content_margin_all(pad)
	return s

static func apply_button(button: Button, normal: Color, pressed: Color, radius := 18, text_color := Color(0.96, 0.97, 1.0)) -> void:
	button.add_theme_stylebox_override("normal", style(normal, radius, 0.20, 6))
	button.add_theme_stylebox_override("hover", style(normal.lightened(0.08), radius, 0.28, 6))
	button.add_theme_stylebox_override("pressed", style(pressed, radius, 0.35, 6))
	button.add_theme_stylebox_override("disabled", style(BG_DISABLED, radius, 0.08, 6))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.75, 0.78, 0.85, 0.45))

static func make() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", style(BG_NORMAL, 18, 0.18, 6))
	t.set_stylebox("hover", "Button", style(BG_HOVER, 18, 0.26, 6))
	t.set_stylebox("pressed", "Button", style(BG_PRESSED, 18, 0.34, 6))
	t.set_stylebox("disabled", "Button", style(BG_DISABLED, 18, 0.08, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.95, 0.96, 1.0))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.72, 0.76, 0.84, 0.45))
	t.set_stylebox("panel", "PanelContainer", style(BG_PANEL, 24, 0.22, 12))
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("h_separation", "GridContainer", 8)
	t.set_constant("v_separation", "GridContainer", 8)
	return t
