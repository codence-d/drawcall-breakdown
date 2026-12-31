extends SceneTree
## What each fix saves, on 400 small boxes: godot --path . --rendering-method gl_compatibility -s docs/savings.gd
## 20 x 20 boxes, all in view, one sun. Prints the draw calls of one frame, shadows included.

const N := 20
var root3d: Node3D
var sun: DirectionalLight3D


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await process_frame
	print("%s, %s" % [Engine.get_version_info().string, RenderingServer.get_current_rendering_method()])
	await _case("400 boxes, each with its own copy of the material", func(): _boxes(false))
	await _case("... one material file for all", func(): _boxes(true))
	await _case("... sun: 2 shadow splits instead of 4", func(): _boxes(false); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	await _case("... sun: orthogonal shadow, 1 pass", func(): _boxes(false); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL)
	await _case("... sun: Max Distance 20 m instead of 100", func(): _boxes(false); sun.directional_shadow_max_distance = 20)
	await _case("... Cast Shadow off on the boxes", func():
		for b in _boxes(false): b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	await _case("... sun without shadow", func(): _boxes(false); sun.shadow_enabled = false)
	await _case("... half of them hidden by Visibility Range", func():
		var all := _boxes(false)
		for i in range(0, all.size(), 2): all[i].visibility_range_end = 1.0)
	await _case("... one MultiMeshInstance3D", _multi)
	await _case("400 boxes with 3 surfaces each", func(): _boxes(false, 3))
	quit()


func _mesh(surfaces: int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in surfaces:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	return mesh


func _at(i: int) -> Vector3:
	return Vector3((i % N - N / 2.0) * 2.0, 0, -(i / N) * 2.0)


func _boxes(shared: bool, surfaces := 1) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var mesh := _mesh(surfaces)
	var one := StandardMaterial3D.new()
	for i in N * N:
		var b := MeshInstance3D.new()
		b.mesh = mesh
		for s in surfaces:
			b.set_surface_override_material(s, one if shared else one.duplicate())
		b.position = _at(i)
		root3d.add_child(b)
		out.append(b)
	return out


func _multi() -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = _mesh(1)
	m.instance_count = N * N
	for i in N * N:
		m.set_instance_transform(i, Transform3D(Basis(), _at(i)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	node.material_override = StandardMaterial3D.new()
	root3d.add_child(node)


func _case(name: String, build: Callable) -> void:
	if root3d:
		root3d.free()
	root3d = Node3D.new()
	root.add_child(root3d)
	var cam := Camera3D.new()
	root3d.add_child(cam)
	cam.look_at_from_position(Vector3(0, 22, 22), Vector3(0, 0, -16))
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	root3d.add_child(sun)
	build.call()
	for i in 6:
		await process_frame
	print("%5d  %s" % [_calls(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE) + _calls(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW), name])


func _calls(type: RenderingServer.ViewportRenderInfoType) -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), type, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
