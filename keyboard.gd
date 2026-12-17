extends PanelContainer

signal search(text: String)
signal type_in(text: String)

var text := ""
var label: Label

func _ready() -> void:
	var column := VBoxContainer.new()
	add_child(column)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 44)
	label.clip_text = true
	column.add_child(label)
	for row in ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"]:
		var line := HBoxContainer.new()
		column.add_child(line)
		for letter in row:
			_key(line, letter, _type.bind(letter))
	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	_key(bottom, "Spasi", _type.bind(" "))
	_key(bottom, "Hapus", func(): _set_text(text.left(-1)))
	_key(bottom, "Cari", _submit)
	_key(bottom, "Ketik", func(): type_in.emit(text))
	_key(bottom, "Tutup", hide)
	_set_text("")

func _key(line: HBoxContainer, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(0, 90)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 38)
	button.pressed.connect(action)
	line.add_child(button)

func _type(letter: String) -> void:
	_set_text(text + letter)

func _set_text(value: String) -> void:
	text = value
	label.text = "Cari: " + text

func _submit() -> void:
	if text.strip_edges() != "":
		search.emit(text)
		_set_text("")
		hide()
