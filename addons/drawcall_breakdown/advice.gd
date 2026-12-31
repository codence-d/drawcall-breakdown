@tool
extends RefCounted
## Says what makes a row expensive and what to change. Only what follows from its numbers.

## The Mobile renderer reports its objects as draw calls, and of the shadows only the last pass
## (render_forward_mobile.cpp, Godot 4.5 to 4.8).
const MOBILE := (
		"In the Mobile renderer Godot counts objects, not draw calls: a mesh with 3 surfaces counts as 1, "
		+ "and of the shadows only the last pass counts. For real draw calls, count in Forward+ or Compatibility.")


static func light(row: Dictionary, method: String) -> String:
	var l: Light3D = row.light
	if method == "mobile":
		return "The Mobile renderer does not report what each shadow costs. Count in Forward+ or Compatibility."
	if l is DirectionalLight3D:
		var splits: int = [1, 2, 4][l.directional_shadow_mode]
		return ("Draws what is near once more for its shadow, in %s. Fewer splits, a shorter Max Distance (now %d m) "
				+ "or Cast Shadow off on small objects lower it.") % [
				"one pass" if splits == 1 else "%d splits" % splits, l.directional_shadow_max_distance]
	if row.calls == 0:
		return ("Costs nothing while all is still, and %d more in every frame in which something moves in its range. "
				+ "A smaller range or no shadow lowers it.") % row.burst
	return "Its light and shadow draw what is in its range again. A smaller range or no shadow lowers it."


static func kind(row: Dictionary, method: String) -> String:
	var n: int = row.nodes.size()
	var out := PackedStringArray()
	if row.has("rest"):
		out.append(("%d objects with few equal ones each, so MultiMesh does not help. Static ones can be merged "
				+ "into one mesh with one texture atlas, in your 3D program or with an add-on that merges meshes.") % n)
	if row.twins > 1:
		out.append(("%d rows here are the same mesh with an equal copy of the material: "
				+ "with one material file for all, Forward+ or a MultiMesh can draw them together.") % row.twins)
	if row.surfaces > 1:
		out.append("%d surfaces, and each is a draw call: join its materials in your 3D program." % row.surfaces)
	if row.alike and n > 1:
		if method == "forward_plus" and row.calls - row.shadow < n * row.surfaces:
			out.append(("%d equal objects. Forward+ draws equal objects together; "
					+ "Mobile and Compatibility do not.") % n)
		elif n >= 10:
			out.append("%d equal objects drawn one by one: one MultiMeshInstance3D draws them all at once." % n)
	if row.shadow * 2 > row.calls:
		out.append("%d of these draw its shadow: turn Cast Shadow off if nobody would miss it." % row.shadow)
	if row.nodes[0] is GridMap:
		out.append("A GridMap draws each kind of tile on its own in every octant: a larger Octant Size makes fewer.")
	if out.is_empty() and row.alike:
		out.append("Has its own mesh and material, so it is drawn on its own. "
				+ "Static ones can share one mesh and one texture atlas.")
	return " ".join(out)
