extends Control

const URL := "https://youtube.com"

func _ready() -> void:
	var button := Button.new()
	button.text = "Buka YouTube"
	button.add_theme_font_size_override("font_size", 48)
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	button.grow_vertical = Control.GROW_DIRECTION_BOTH
	button.pressed.connect(_open)

func _open() -> void:
	if Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").open(URL)
	else:
		OS.shell_open(URL)
