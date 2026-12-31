@tool
extends VBoxContainer
## The "Draw Calls" panel at the bottom of the editor.

const Counter := preload("counter.gd")
const Advice := preload("advice.gd")
const RENDERERS := {forward_plus = "Forward+", mobile = "Mobile", gl_compatibility = "Compatibility"}
const COLUMNS: Array[String] = ["What", "Draw calls", "Share", "How to lower it"]
## A scene can have thousands of equal objects, and the editor gets slow with all of them selected.
const MAX_SELECTED := 500

var button := Button.new()
var bar := ProgressBar.new()
var total := Label.new()
var tree := Tree.new()
var hint := Label.new()


func _init() -> void:
	name = "Draw Calls"
	custom_minimum_size.y = 260
	var top := HBoxContainer.new()
	add_child(top)

	button.text = "Count from this view"
	button.tooltip_text = ("Counts the draw calls of the open 3D scene as the 3D view shows it now. "
			+ "Your scene is not changed.")
	button.pressed.connect(look)
	top.add_child(button)

	total.text = "Open a 3D scene, look at it from where the player would, and count."
	total.size_flags_horizontal = SIZE_EXPAND_FILL
	total.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(total)

	bar.custom_minimum_size.x = 180
	bar.hide()
	top.add_child(bar)

	tree.columns = COLUMNS.size()
	tree.column_titles_visible = true
	tree.hide_root = true
	tree.select_mode = Tree.SELECT_ROW
	tree.size_flags_vertical = SIZE_EXPAND_FILL
	for i in COLUMNS.size():
		tree.set_column_title(i, COLUMNS[i])
		tree.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
		tree.set_column_expand(i, i in [0, 3])
	tree.set_column_expand_ratio(3, 2)
	tree.set_column_custom_minimum_width(1, 90)
	tree.set_column_custom_minimum_width(2, 90)
	tree.item_selected.connect(_on_row_selected)
	add_child(tree)

	hint.text = "Select a row to select its objects and read here how to lower it."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.y = 46
	add_child(hint)


func look() -> void:
	var root := EditorInterface.get_edited_scene_root()
	var view := EditorInterface.get_editor_viewport_3d(0)
	if root == null or not root is Node3D and root.find_children("*", "Node3D", true, false).is_empty():
		total.text = "The open scene has nothing in 3D."
		return
	button.disabled = true
	bar.show()
	tree.clear()

	var ray := Counter.new()
	ray.world_3d = view.find_world_3d()
	add_child(ray)
	ray.aim(view.get_camera_3d(), view.size)
	ray.step.connect(func(done: int, of: int) -> void:
		bar.max_value = of
		bar.value = done)
	var r := await ray.look(root, _editor_suns(root))
	ray.queue_free()

	button.disabled = false
	bar.hide()
	if r.is_empty():
		total.text = "The scene changed while counting. Count again."
	else:
		fill(r)


func fill(r: Dictionary) -> void:
	var shadows := ", %d of them for shadows" % r.shadow if r.shadow else ""
	total.text = "%d draw calls in %s%s. Each number below: how many fewer without that row." % [
			r.all, RENDERERS.get(r.method, r.method), shadows]
	if r.method == "mobile":
		total.text = "%d objects. %s" % [r.all, Advice.MOBILE]
	total.tooltip_text = total.text

	tree.clear()
	var top := tree.create_item()
	_add_part(top, "Lights with shadows", r.lights, r)
	_add_part(top, "What is drawn", r.kinds, r)
	_add_part(top, "Where it is in the scene", r.branches, r)


func _add_part(top: TreeItem, title: String, rows: Array, r: Dictionary) -> void:
	if rows.is_empty():
		return
	var head := tree.create_item(top)
	head.set_text(0, title)
	for i in COLUMNS.size():
		head.set_selectable(i, false)
	for row: Dictionary in rows:
		var item := tree.create_item(head)
		var is_kind := row.has("twins")
		var many: bool = is_kind and row.nodes.size() > 1 and not row.has("rest")
		item.set_text(0, "%d × %s" % [row.nodes.size(), row.name] if many else row.name)
		item.set_text(1, str(row.calls))
		item.set_text(2, "%d %%" % roundi(100.0 * row.calls / maxi(1, r.all)))
		if row.has("light"):
			item.set_text(3, Advice.light(row, r.method))
		elif is_kind:
			item.set_text(3, Advice.kind(row, r.method))
		item.set_tooltip_text(0, item.get_text(0))
		item.set_tooltip_text(3, item.get_text(3))
		item.set_metadata(0, row.get("pick", row.nodes))


## The preview sun of the editor lights the scene here, but does not exist in the game.
func _editor_suns(root: Node) -> Array:
	var suns := get_tree().root.find_children("*", "DirectionalLight3D", true, false)
	return suns.filter(func(l: Node3D) -> bool:
		return l != root and not root.is_ancestor_of(l) and l.is_visible_in_tree())


func _on_row_selected() -> void:
	var item := tree.get_selected()
	hint.text = item.get_text(3)
	var selection := EditorInterface.get_selection()
	selection.clear()
	for n: Variant in item.get_metadata(0).slice(0, MAX_SELECTED):
		if is_instance_valid(n) and n.is_inside_tree():
			selection.add_node(n)
