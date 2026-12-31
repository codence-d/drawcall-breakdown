extends Node3D
## A scene whose draw calls can be counted by hand, in the renderer in use.
const Counter := preload("res://addons/drawcall_breakdown/counter.gd")
const Advice := preload("res://addons/drawcall_breakdown/advice.gd")
var bad := 0
func check(what: String, ok: bool, got = "") -> void:
	if not ok: bad += 1
	print("ok    " if ok else "FAIL  ", what, "" if ok else " | got %s" % [got])
func box(at: Vector3, mesh: Mesh, m: Material, to: Node) -> MeshInstance3D:
	var b := MeshInstance3D.new(); b.mesh = mesh; b.material_override = m; b.position = at; to.add_child(b); return b
func paint(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; return m
func find(rows: Array, text: String) -> Dictionary:
	for r in rows: if r.name.begins_with(text): return r
	return {calls = -1, shadow = -1, nodes = [], burst = -1, twins = 0}
func _ready() -> void:
	var fp := RenderingServer.get_current_rendering_method() == "forward_plus"
	var town := Node3D.new(); town.name = "Town"; add_child(town)
	var crates := Node3D.new(); crates.name = "Crates"; town.add_child(crates)
	var houses := Node3D.new(); houses.name = "Houses"; town.add_child(houses)
	var crate := BoxMesh.new(); crate.resource_name = "crate"; var wood := paint(Color.BROWN); wood.resource_name = "wood"
	for i in 12: box(Vector3(i - 6, 0, 0), crate, wood, crates)
	var house := BoxMesh.new(); house.resource_name = "house"
	for i in 5: box(Vector3(i * 2 - 5, 0, 3), house, paint(Color.from_hsv(i / 5., 1, 1)), houses)
	var sign_ := BoxMesh.new(); sign_.resource_name = "sign"
	for i in 3: box(Vector3(i * 2 - 2, 0, 5), sign_, paint(Color.WHITE), houses) # three copies of one material
	var grid := GridMap.new(); grid.name = "Floor"; var lib := MeshLibrary.new(); lib.create_item(0); var tile := BoxMesh.new(); tile.material = wood; lib.set_item_mesh(0, tile)
	grid.mesh_library = lib; grid.cell_size = Vector3.ONE; for x in 4: grid.set_cell_item(Vector3i(x, -2, 0), 0)
	town.add_child(grid)
	var hidden := box(Vector3(0, 2, 0), crate, wood, crates); hidden.visible = false
	var from := Camera3D.new(); add_child(from); from.position = Vector3(0, 7, 16); from.look_at(Vector3.ZERO)
	await get_tree().process_frame # the grid map builds itself at the end of a frame
	var ray := Counter.new(); ray.world_3d = get_world_3d(); add_child(ray); ray.aim(from, Vector2(16, 9))
	var first := ray.count() # without a frame in between, as in the editor
	var r: Dictionary = await ray.look(town)
	check("the first count already looks from the right place", first.x == r.all, [first.x, r.all])
	var same := 1 if fp else 12
	check("total by hand", r.all == same + 5 + 3 + 1, r.all)
	check("12 equal crates", find(r.kinds, "crate").calls == same, find(r.kinds, "crate"))
	check("the hidden crate is not counted", find(r.kinds, "crate").nodes.size() == 12)
	check("a house costs one", find(r.kinds, "house").calls == 1, find(r.kinds, "house"))
	check("a grid map is measured", find(r.kinds, "Floor").calls == 1, find(r.kinds, "Floor"))
	check("copies of a material are found", find(r.kinds, "sign").twins == 3 and find(r.kinds, "house").twins == 1, find(r.kinds, "sign"))
	check("branch of the houses", find(r.branches, "Houses").calls == 8, find(r.branches, "Houses"))
	check("the sum is the total", r.kinds.reduce(func(a, k): return a + k.calls, 0) == r.all, r.kinds.map(func(k): return k.calls))
	check("advice: many equal ones", ("Forward+ draws" if fp else "MultiMeshInstance3D") in Advice.kind(find(r.kinds, "crate"), r.method))
	check("nothing stays hidden", ray.count().x == r.all, ray.count())
	check("nodes keep their state", grid.visible and not hidden.visible and crates.get_child(0).visible)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.rotation_degrees = Vector3(-50, 30, 0); sun.shadow_enabled = true; town.add_child(sun)
	var lamp := OmniLight3D.new(); lamp.name = "Lamp"; lamp.position = Vector3(0, 3, 0); lamp.omni_range = 9; lamp.shadow_enabled = true; town.add_child(lamp)
	var s: Dictionary = await ray.look(town)
	print("      with lights: all %d, shadows %d | Sun %d | Lamp %d and %d when something moves" % [s.all, s.shadow, find(s.lights, "Sun").calls, find(s.lights, "Lamp").calls, find(s.lights, "Lamp").burst])
	check("no row is larger than the whole", (s.lights + s.kinds + s.branches).all(func(x): return x.calls <= s.all))
	check("the sun costs what its shadow draws", find(s.lights, "Sun").calls > 0 and s.all > r.all)
	var mobile: bool = r.method == "mobile"
	check("a lamp costs when something moves or always", mobile or find(s.lights, "Lamp").burst > 0 or find(s.lights, "Lamp").calls > 0, find(s.lights, "Lamp"))
	check("advice: a lamp", ("Mobile" if mobile else "range") in Advice.light(find(s.lights, "Lamp"), r.method))
	var parts := ArrayMesh.new(); parts.resource_name = "parts"
	for i in 3: parts.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays()); parts.surface_set_material(i, paint(Color.from_hsv(i / 3., 1, .5)))
	sun.hide(); lamp.hide(); var p := MeshInstance3D.new(); p.mesh = parts; p.position = Vector3(0, 0, 7); town.add_child(p)
	var t: Dictionary = await ray.look(town)
	check("three surfaces: 3 calls, and 1 in Mobile, as the advice says", find(t.kinds, "parts").calls == (1 if mobile else 3), find(t.kinds, "parts"))
	p.free(); sun.show(); lamp.show()
	# Each piece of advice, followed: does the number fall as it says?
	sun.hide(); lamp.hide(); await get_tree().process_frame
	var cost := func(nodes: Array) -> int:
		ray.settle = 1; var with := ray.count().x; Counter._show(nodes, false); var without := ray.count().x; Counter._show(nodes, true); return with - without
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = crate; mm.instance_count = 12
	for i in 12: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(i - 6, 1.5, 0)))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = wood; town.add_child(mmi)
	check("advice holds: a MultiMesh draws 12 crates at once", cost.call([mmi]) == 1, cost.call([mmi])); mmi.free()
	var signs := houses.get_children().slice(5); var apart: int = cost.call(signs)
	for x in signs: x.material_override = signs[0].material_override
	print("      signs with copies of a material %d, with one material %d" % [apart, cost.call(signs)])
	check("advice holds: one shared material lets Forward+ draw them together", apart == 3 and cost.call(signs) == (1 if fp else 3), cost.call(signs))
	var glass := paint(Color(1, 1, 1, .5)); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var panes := []
	for i in 5: panes.append(box(Vector3(i - 2, 2, 2), sign_, glass, town))
	print("      5 equal transparent objects: %d" % cost.call(panes)); for x in panes: x.free()
	for x in 4: grid.set_cell_item(Vector3i(x - 8, -2, 0), 0)
	await get_tree().process_frame; await get_tree().process_frame
	var small: int = cost.call([grid]); grid.cell_octant_size = 32; grid.cell_center_x = true
	for x in 4: grid.set_cell_item(Vector3i(x - 8, -2, 0), -1); grid.set_cell_item(Vector3i(x + 8, -2, 0), 0)
	await get_tree().process_frame; await get_tree().process_frame
	check("advice holds: larger octants, fewer calls", small == 2 and cost.call([grid]) == 1, [small, cost.call([grid])])
	sun.show(); await get_tree().process_frame; var four: int = cost.call([sun])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; await get_tree().process_frame; var one: int = cost.call([sun])
	print("      sun with 4 splits %d, with one %d" % [four, one]); check("advice holds: fewer splits, fewer calls", mobile or one < four, [four, one])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; lamp.show(); s = await ray.look(town)
	var own := DirectionalLight3D.new(); own.shadow_enabled = true; add_child(own)
	var o: Dictionary = await ray.look(town, [own])
	check("the editor's sun is left out", o.all == s.all, [o.all, s.all])
	for x in 60: box(Vector3(x % 10 - 5, 1, x / 10), crate, paint(Color.from_hsv(x / 60., .5, 1)), crates)
	var many: Dictionary = await ray.look(town)
	check("rare kinds end up together", many.kinds.any(func(k): return "rarer kinds" in k.name and "merged" in Advice.kind(k, many.method)) and many.kinds.size() <= Counter.KINDS + 1, many.kinds.size())
	crates.free(); var nothing := Node3D.new(); add_child(nothing); var e: Dictionary = await ray.look(nothing)
	check("an empty scene does not fail", e.kinds.is_empty() and e.has("all"))
	print("KNOWN | %s" % ["OK" if bad == 0 else "%d BAD" % bad]); get_tree().quit(bad)
