extends RefCounted

static func _style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(22)
	s.set_border_width_all(2)
	s.border_color = Color(1, 1, 1, 0.15)
	s.set_content_margin_all(8)
	return s

static func make() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", _style(Color(0.10, 0.12, 0.22, 0.92)))
	t.set_stylebox("hover", "Button", _style(Color(0.10, 0.12, 0.22, 0.92)))
	t.set_stylebox("pressed", "Button", _style(Color(0.90, 0.52, 0.16)))
	t.set_stylebox("disabled", "Button", _style(Color(0.10, 0.12, 0.22, 0.45)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", _style(Color(0.03, 0.04, 0.09, 0.85)))
	t.set_constant("separation", "HBoxContainer", 10)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("h_separation", "GridContainer", 10)
	t.set_constant("v_separation", "GridContainer", 10)
	return t
