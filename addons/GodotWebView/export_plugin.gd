@tool
extends EditorPlugin

var exporter := Exporter.new()

func _enter_tree() -> void:
	add_export_plugin(exporter)

func _exit_tree() -> void:
	remove_export_plugin(exporter)

class Exporter extends EditorExportPlugin:
	func _get_name() -> String:
		return "GodotWebView"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		return PackedStringArray(["GodotWebView/GodotWebView.aar"])
