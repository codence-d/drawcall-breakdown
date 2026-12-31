@tool
extends SubViewport
## Counts the draw calls of a 3D scene, then takes one thing after another out of the picture and counts again.
##
## Every number is a difference between two real frames of the renderer in use. Nothing is estimated.
## Things are hidden and shown again before the editor runs anything else, so a scene cannot be saved in between.

signal step(done: int, of: int)

## Shortcut: rarer kinds are measured together in one row. Raise it if someone needs a longer list.
const KINDS := 40
const BRANCHES := 30
## The editor draws its grid and handles on the layers above these 20.
const GAME_LAYERS := 0xFFFFF
const CAMERA_PROPERTIES: Array[String] = [
	"projection", "keep_aspect", "fov", "size", "near", "far", "frustum_offset", "h_offset", "v_offset",
]
const NOT_CONTENT: Array[String] = [
	"resource_name", "resource_path", "resource_local_to_scene", "resource_scene_unique_id",
]

var camera := Camera3D.new()
## Frames to draw before reading. Lamps draw their shadow again only in the first frames after a change,
## so with them it takes 3.
var settle := 1


func _init() -> void:
	size = Vector2i(640, 360)
	render_target_update_mode = UPDATE_ALWAYS
	positional_shadow_atlas_size = ProjectSettings.get_setting(
			"rendering/lights_and_shadows/positional_shadow/atlas_size", 4096)
	use_occlusion_culling = ProjectSettings.get_setting(
			"rendering/occlusion_culling/use_occlusion_culling", false)
	add_child(camera)


## Look at the scene as this camera does.
func aim(from: Camera3D, shape: Vector2) -> void:
	for property in CAMERA_PROPERTIES:
		camera.set(property, from.get(property))
	camera.cull_mask = from.cull_mask & GAME_LAYERS
	camera.global_transform = from.global_transform
	camera.force_update_transform() # otherwise the first count still looks from the old place
	if shape.y > 0:
		size = Vector2i(maxi(2, roundi(360 * shape.x / shape.y)), 360)


## x: all draw calls of a frame. y: those among them that draw shadows, which Compatibility does not tell apart.
func count(frames := settle) -> Vector2i:
	for i in frames:
		RenderingServer.force_draw(false)
	var visible_calls := _info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE)
	var shadow_calls := _info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW)
	return Vector2i(visible_calls + shadow_calls, shadow_calls)


## Everything at once: all, shadow, method, and the rows in lights, kinds and branches.
## An empty dictionary means that the scene changed while counting.
## [param ignore]: nodes that are not part of the game, like the editor's own sun.
func look(root: Node, ignore := []) -> Dictionary:
	var seen := _seen(root)
	var lights := seen.filter(func(n: Node) -> bool: return n is Light3D and n.shadow_enabled)
	var has_lamps := lights.any(func(l: Node) -> bool: return not l is DirectionalLight3D)
	settle = 3 if has_lamps else 1

	var r := {
		method = RenderingServer.get_current_rendering_method(),
		lights = lights.map(func(l: Node) -> Dictionary: return {name = str(l.name), nodes = [l], light = l}),
		kinds = _with_rest(kinds(seen)),
		branches = _branches(root, seen),
	}
	var twins := {}
	for kind: Dictionary in r.kinds:
		if kind.equal:
			twins[kind.equal] = twins.get(kind.equal, 0) + 1

	var rows: Array = r.lights + r.kinds + r.branches
	for i in rows.size():
		var row: Dictionary = rows[i]
		if not is_inside_tree() or row.nodes.any(_is_gone):
			return {}
		_show(ignore, false)
		var all := count()
		r.all = all.x
		r.shadow = all.y
		var saved := _without(row.nodes, all)
		row.calls = saved.x
		row.shadow = saved.y
		if row.has("light"):
			row.burst = maxi(0, count(1).x - all.x) # drawn again right after a change in its range
		if row.has("equal"):
			row.twins = twins.get(row.equal, 1)
		_show(ignore, true)
		step.emit(i + 1, rows.size())
		await get_tree().process_frame
	if rows.is_empty():
		var all := count()
		r.all = all.x
		r.shadow = all.y

	for part: String in ["lights", "kinds", "branches"]:
		# The Mobile renderer does not report the shadows of single lights: list them without a number.
		if part != "lights" or r.method != "mobile":
			r[part] = r[part].filter(func(x: Dictionary) -> bool: return x.calls > 0 or x.get("burst", 0) > 0)
		r[part].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.calls > b.calls)
	return r


## Nodes that look the same: same mesh and same materials. Other nodes by their class.
static func kinds(nodes: Array) -> Array:
	var by_key := {}
	for n: Node in nodes:
		if n is Light3D or not (n is GeometryInstance3D or n is GridMap):
			continue
		if n is MeshInstance3D and n.mesh == null:
			continue
		var key: Variant = n.get_class()
		if n is MeshInstance3D:
			key = [n.mesh.get_instance_id(), n.material_overlay] + _materials(n)
		elif n is GridMap or n is MultiMeshInstance3D:
			key = n.get_instance_id()
		if not by_key.has(key):
			by_key[key] = _new_kind(n)
		by_key[key].nodes.append(n)
	var list := by_key.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.nodes.size() * a.surfaces > b.nodes.size() * b.surfaces)
	return list


static func _new_kind(n: Node) -> Dictionary:
	var kind := {name = n.get_class(), nodes = [], surfaces = 1, equal = 0, alike = false}
	if n is GridMap or n is MultiMeshInstance3D:
		kind.name = "%s (%s)" % [n.name, n.get_class()]
	if n is MeshInstance3D:
		var materials := _materials(n)
		var names := materials.map(func(m: Material) -> String: return _short(m, "no material"))
		kind.name = "%s, %s" % [_short(n.mesh, "mesh"), ", ".join(names)]
		kind.surfaces = materials.size()
		kind.equal = hash([n.mesh.get_instance_id()] + materials.map(_content))
		kind.alike = true
	return kind


static func _with_rest(list: Array) -> Array:
	if list.size() <= KINDS + 1:
		return list
	var rest := {
		name = "%d rarer kinds" % (list.size() - KINDS),
		rest = true, nodes = [], surfaces = 1, equal = 0, alike = false,
	}
	for kind: Dictionary in list.slice(KINDS):
		rest.nodes.append_array(kind.nodes)
	return list.slice(0, KINDS) + [rest]


static func _branches(root: Node, seen: Array) -> Array:
	while root.get_child_count() == 1 and not root is VisualInstance3D:
		root = root.get_child(0)
	var out := []
	for child in root.get_children():
		var inside := seen.filter(func(n: Node) -> bool:
			return not n is Light3D and (n == child or child.is_ancestor_of(n)))
		if inside:
			out.append({name = str(child.name), nodes = inside, pick = [child]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.nodes.size() > b.nodes.size())
	return out.slice(0, BRANCHES)


static func _seen(root: Node) -> Array:
	var out := root.find_children("*", "VisualInstance3D", true, false)
	out += root.find_children("*", "GridMap", true, false)
	if root is VisualInstance3D or root is GridMap:
		out.append(root)
	return out.filter(func(n: Node3D) -> bool: return n.is_visible_in_tree())


static func _is_gone(n: Variant) -> bool:
	return not is_instance_valid(n) or not n.is_inside_tree()


static func _show(nodes: Array, on: bool) -> void:
	for n: Node3D in nodes:
		if n is VisualInstance3D:
			RenderingServer.instance_set_visible(n.get_instance(), on)
		else:
			n.visible = on # a GridMap keeps its instances to itself


## What the frame saves without these nodes.
func _without(nodes: Array, all: Vector2i) -> Vector2i:
	_show(nodes, false)
	var left := count()
	_show(nodes, true)
	return all - left


func _info(type: RenderingServer.ViewportRenderInfoType) -> int:
	return RenderingServer.viewport_get_render_info(
			get_viewport_rid(), type, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)


static func _materials(n: MeshInstance3D) -> Array:
	var out := []
	for i in n.mesh.get_surface_count():
		out.append(n.get_active_material(i))
	return out


static func _short(r: Resource, fallback: String) -> String:
	if r == null:
		return fallback
	if r.resource_name:
		return r.resource_name
	if r.resource_path and not "::" in r.resource_path:
		return r.resource_path.get_file().get_basename()
	return r.get_class().trim_suffix("3D").capitalize()


## Equal for two materials that are separate copies of the same thing.
static func _content(m: Material) -> int:
	if m == null:
		return 0
	var values := [m.get_class()]
	for p in m.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and not p.name in NOT_CONTENT:
			values.append([p.name, m.get(p.name)])
	return hash(values)
