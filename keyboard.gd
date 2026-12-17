extends PanelContainer

signal search(text: String)
signal type_in(text: String)

const UI := preload("res://ui.gd")

var text := ""
var upper := false
var label: Label
var letter_buttons: Array[Button] = []
var shift_button: Button

func _ready() -> void:
	var column := VBoxContainer.new()
	add_child(column)

	# bar pratinjau teks + tombol hapus semua + tutup
	var top := HBoxContainer.new()
	column.add_child(top)
	label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	label.clip_text = true
	top.add_child(label)

	var clear_btn := _key(top, "Bersih", func(): _set_text(""), 68, 28)
	clear_btn.custom_minimum_size = Vector2(120, 68)
	clear_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	UI.apply_button(clear_btn, UI.ACCENT_SUBTLE, UI.BG_PRESSED, 14)

	var close_btn := _key(top, "✕", hide, 68, 32)
	close_btn.custom_minimum_size = Vector2(80, 68)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	UI.apply_button(close_btn, UI.ACCENT_DANGER, UI.ACCENT_DANGER_PRESS, 14)

	# baris angka & huruf
	var rows := ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"]
	for r in rows.size():
		var line := HBoxContainer.new()
		column.add_child(line)
		if r == 3:
			shift_button = _key(line, "⇧", _toggle_shift, 78, 32)
			shift_button.toggle_mode = true
		for ch in rows[r]:
			var btn := _key(line, ch, _type_char.bind(ch), 78, 34)
			if r > 0:
				letter_buttons.append(btn)
		if r == 3:
			var bk := _key(line, "⌫", func(): _set_text(text.left(-1)), 78, 32)
			UI.apply_button(bk, UI.ACCENT_SUBTLE, UI.BG_PRESSED, 16)

	# baris simbol & aksi utama
	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	for sym in [".", "/", "-", "?"]:
		var sb := _key(bottom, sym, _type.bind(sym), 80, 34)
		sb.size_flags_stretch_ratio = 0.55
		UI.apply_button(sb, UI.ACCENT_SUBTLE, UI.BG_PRESSED, 16)
	var sp := _key(bottom, "Spasi", _type.bind(" "), 80, 30)
	sp.size_flags_stretch_ratio = 1.6
	var type_btn := _key(bottom, "Ketik", _emit_type_in, 80, 30)
	type_btn.size_flags_stretch_ratio = 1.1
	UI.apply_button(type_btn, UI.ACCENT_SUCCESS, UI.ACCENT_SUCCESS_PRESS, 16)
	var search_btn := _key(bottom, "Cari", _submit, 80, 30)
	search_btn.size_flags_stretch_ratio = 1.2
	UI.apply_button(search_btn, UI.ACCENT_PRIMARY, UI.ACCENT_PRIMARY_PRESS, 16)

	_set_text("")

func _key(line: HBoxContainer, title: String, action: Callable, height := 78, font_size := 32) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(action)
	line.add_child(button)
	return button

func _toggle_shift() -> void:
	upper = not upper
	shift_button.button_pressed = upper
	for btn in letter_buttons:
		btn.text = btn.text.to_upper() if upper else btn.text.to_lower()

func _type_char(ch: String) -> void:
	_type(ch.to_upper() if upper else ch)

func _type(letter: String) -> void:
	_set_text(text + letter)

func _set_text(value: String) -> void:
	text = value
	label.text = "Ketik: " + text + "_"

func _emit_type_in() -> void:
	if text != "":
		type_in.emit(text)

func _submit() -> void:
	if text.strip_edges() != "":
		search.emit(text)
		_set_text("")
		hide()
