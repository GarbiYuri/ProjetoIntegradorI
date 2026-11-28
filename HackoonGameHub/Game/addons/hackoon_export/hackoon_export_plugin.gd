@tool
extends EditorPlugin

var _export_plugin: EditorExportPlugin

func _get_name() -> String:
	return "Hackoon DB Export"

func _enter_tree() -> void:
	_export_plugin = preload("res://addons/hackoon_export/hackoon_export.gd").new()
	add_export_plugin(_export_plugin)
	print("[Hackoon DB] Plugin de exportação registrado.")

func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null
