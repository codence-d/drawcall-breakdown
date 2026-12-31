@tool
extends EditorPlugin

var _panel := preload("panel.gd").new()


func _enter_tree() -> void:
	add_control_to_bottom_panel(_panel, "Draw Calls")


func _exit_tree() -> void:
	remove_control_from_bottom_panel(_panel)
	_panel.queue_free()
