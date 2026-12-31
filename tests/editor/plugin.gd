@tool
extends EditorPlugin
# BREAKDOWN=scene BREAKDOWN_OUT=picture godot --path . --editor
func _enter_tree() -> void:
	if OS.get_environment("BREAKDOWN"): _go.call_deferred()
func _go() -> void:
	var fs := EditorInterface.get_resource_filesystem()
	await get_tree().create_timer(1).timeout
	while fs.is_scanning(): await get_tree().process_frame
	EditorInterface.open_scene_from_path(OS.get_environment("BREAKDOWN")); EditorInterface.set_main_screen_editor("3D")
	await get_tree().create_timer(2).timeout
	var root := EditorInterface.get_edited_scene_root(); var view := EditorInterface.get_editor_viewport_3d(0).get_camera_3d()
	var panel = get_tree().root.find_children("Draw Calls", "VBoxContainer", true, false)[0]
	var before := []; for n in root.find_children("*", "Node3D", true, false): before.append([n.visible, n.transform])
	var undo := get_undo_redo().get_history_undo_redo(get_undo_redo().get_object_history_id(root)).get_version()
	panel.custom_minimum_size.y = int(OS.get_environment("BREAKDOWN_TALL")) if OS.get_environment("BREAKDOWN_TALL") else 260
	make_bottom_panel_item_visible(panel)
	await get_tree().create_timer(.5).timeout
	var t := Time.get_ticks_msec(); await panel.look(); t = Time.get_ticks_msec() - t
	var after := []; for n in root.find_children("*", "Node3D", true, false): after.append([n.visible, n.transform])
	print("BREAKDOWN ", panel.total.text, " | ", t, " ms | nodes ", before.size())
	var head = panel.tree.get_root().get_first_child() if panel.tree.get_root() else null
	while head:
		print("  ", head.get_text(0)); var it = head.get_first_child(); var i := 0
		while it and i < 6: print("    ", it.get_text(1), "\t", it.get_text(0).left(60), "\t", it.get_text(3).left(120)); it = it.get_next(); i += 1
		head = head.get_next()
	var at := (OS.get_environment("BREAKDOWN_ROW") if OS.get_environment("BREAKDOWN_ROW") else "0,0").split(",") # part, row
	var row = panel.tree.get_root().get_child(int(at[0])).get_child(int(at[1])); row.select(0); panel.tree.scroll_to_item(row)
	await get_tree().create_timer(.5).timeout
	print("BREAKDOWN same nodes: ", before == after, " | undo untouched: ", undo == get_undo_redo().get_history_undo_redo(get_undo_redo().get_object_history_id(root)).get_version(), " | row selects: ", EditorInterface.get_selection().get_selected_nodes().size())
	if OS.get_environment("BREAKDOWN_OUT"): get_tree().root.get_texture().get_image().save_png(OS.get_environment("BREAKDOWN_OUT"))
	get_tree().quit()
