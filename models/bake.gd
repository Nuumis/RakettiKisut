extends SceneTree
## Takes the skins that clay.py has made (models/raw/NAME.clay), thins them out to as
## many triangles as each should have, and saves them for the game as models/NAME.res.
## make_models.py starts this. The game itself does not use it.

## (luonto) The paint of a plant that wears the colour of the ground, see leafy.py.
const GROUND := 8

func _init() -> void:
	for word in OS.get_cmdline_user_args():
		_bake(word)
	quit()


func _bake(name: String) -> void:
	var file := FileAccess.open("res://models/raw/%s.clay" % name, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	# Area kalat: the fish come from fish_shapes.py and bring a picture of their own along.
	if head.has("picture"):
		load("res://models/bake_fish.gd").save(name, head, file)
		return
	var clay := _read(file, int(head["skin"][0]), int(head["skin"][1]))
	if head.has("plant"):
		_bake_plant(name, head, clay, file)
		return
	var extra := _read(file, int(head["extra"][0]), int(head["extra"][1]))
	# (area sankari) Clothes also know where each point was, and on what part, for their patterns: hero_rig.py.
	if head.get("places", false):
		for half in [clay, extra]:
			half["part"] = file.get_buffer(half["points"].size() * 4).to_float32_array()
	var rigged: bool = not (head["bones"] as Array).is_empty()
	var parts := []
	var lower := {}
	if int(head["skin"][1]) > 0:
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(clay, rigged))
		importer.generate_lods(60.0, 25.0, [])
		var want := int(head["tris"]) * 3
		var best: PackedInt32Array = clay["corners"]
		for k in importer.get_surface_lod_count(0):
			var less := importer.get_surface_lod_indices(0, k)
			if best.size() > want * 1.3 and absi(less.size() - want) < absi(best.size() - want):
				best = less
			elif less.size() < best.size():
				lower[importer.get_surface_lod_size(0, k)] = less
		clay["corners"] = best
	if head.get("lods", true) == false:
		lower.clear()  # (birds.py: small ones made mostly of little shapes need no coarser copies)
	# tavarat: a thing that is mostly exact shapes keeps one skin for near and far (each coarser one repeats all its exact shapes).
	if head.get("one_skin", false):
		lower.clear()
	var whole := _join(clay, extra, lower)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(whole, rigged), [], whole["lower"], (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	mesh.set_meta("paints", head["paints"])
	mesh.set_meta("bones", head["bones"])
	mesh.set_meta("marks", head["marks"])
	ResourceSaver.save(mesh, "res://models/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("%-22s %5d points %5d triangles%s" % [name, whole["points"].size(), whole["corners"].size() / 3,
			", %d bones" % head["bones"].size() if rigged else ""])


func _read(file: FileAccess, count: int, triangles: int) -> Dictionary:
	return {
		"points": file.get_buffer(count * 12).to_vector3_array(), "normals": file.get_buffer(count * 12).to_vector3_array(),
		"corners": file.get_buffer(triangles * 12).to_int32_array(), "paint": file.get_buffer(count * 8),
		"bones": file.get_buffer(count * 16).to_int32_array(), "weights": file.get_buffer(count * 16).to_float32_array(),
	}


## The clay (only the points that are still used) and the little shapes as one skin.
## Far away the clay gets coarser (`lower`), and the little shapes stay.
func _join(clay: Dictionary, extra: Dictionary, lower: Dictionary) -> Dictionary:
	var out := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "corners": PackedInt32Array(), "paint": PackedByteArray(),
			"bones": PackedInt32Array(), "weights": PackedFloat32Array(), "lower": {}}
	if clay.has("part"):
		out["part"] = PackedFloat32Array()
	var place := {}
	for i: int in clay["corners"]:
		if not place.has(i):
			place[i] = out["points"].size()
			_copy(out, clay, i)
		out["corners"].append(place[i])
	var first: int = out["points"].size()
	for i in extra["points"].size():
		_copy(out, extra, i)
	var tail := PackedInt32Array()
	for i: int in extra["corners"]:
		tail.append(first + i)
	out["corners"].append_array(tail)
	for size: float in lower:
		var list := PackedInt32Array()
		var whole := true
		for i: int in lower[size]:
			whole = whole and place.has(i)
			list.append(place.get(i, 0))
		if whole:
			list.append_array(tail)
			out["lower"][size] = list
	return out


func _copy(out: Dictionary, from: Dictionary, i: int) -> void:
	out["points"].append(from["points"][i])
	out["normals"].append(from["normals"][i])
	for k in 8:
		out["paint"].append(from["paint"][i * 8 + k])
	for k in 4:
		out["bones"].append(from["bones"][i * 4 + k])
		out["weights"].append(from["weights"][i * 4 + k])
	if out.has("part"):
		out["part"].append(from["part"][i])


func _arrays(from: Dictionary, rigged: bool) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = from["points"]
	arrays[Mesh.ARRAY_NORMAL] = from["normals"]
	arrays[Mesh.ARRAY_INDEX] = from["corners"]
	var colors := PackedColorArray()
	var more := PackedFloat32Array()  # (not bytes: of those the browser's renderer reads only the first of the four)
	var paint: PackedByteArray = from["paint"]
	for i in from["points"].size():
		colors.append(Color8(paint[i * 8], paint[i * 8 + 1], paint[i * 8 + 2], paint[i * 8 + 3]))
		for k in 4:
			more.append(paint[i * 8 + 4 + k] / 255.0)
	arrays[Mesh.ARRAY_COLOR] = colors
	if from.has("lower"):
		arrays[Mesh.ARRAY_CUSTOM0] = more
	if rigged:
		arrays[Mesh.ARRAY_BONES] = from["bones"]
		arrays[Mesh.ARRAY_WEIGHTS] = from["weights"]
	if rigged and not from.has("part"):
		# (elaimet1) Where each point was while the animal stood still, in the two sets of picture
		# coordinates: what beast.gdshader paints by it (eyes, mouth, the edges of the coat) stays put on the skin.
		var flat := PackedVector2Array()
		var deep := PackedVector2Array()
		for at: Vector3 in from["points"]:
			flat.append(Vector2(at.x, at.y))
			deep.append(Vector2(at.z, 0.0))
		arrays[Mesh.ARRAY_TEX_UV] = flat
		arrays[Mesh.ARRAY_TEX_UV2] = deep
	if from.has("part") and from.has("lower"):
		var flat := PackedVector2Array()
		var deep := PackedVector2Array()
		for i in from["points"].size():
			flat.append(Vector2(from["points"][i].x, from["points"][i].y))
			deep.append(Vector2(from["points"][i].z, from["part"][i]))
		arrays[Mesh.ARRAY_TEX_UV] = flat
		arrays[Mesh.ARRAY_TEX_UV2] = deep
	return arrays


# ---- luonto: the plants of the nature kit (models/leafy.py, scripts/nature.gd)

## A plant is saved as bare lists of its points, one for each of its layers ("near", "far" and "shade"),
## and nature.gd makes the shapes that are drawn from them: often many plants in one. Each point carries
## its own colours. Each triangle of the clay has one paint only: those on the border of two are cut
## along it, so that it stays crisp.
func _bake_plant(name: String, head: Dictionary, clay: Dictionary, file: FileAccess) -> void:
	var thinner := [clay["corners"]]
	if clay["points"].size() > 0:
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(clay, false))
		importer.generate_lods(60.0, 25.0, [])
		for k in importer.get_surface_lod_count(0):
			thinner.append(importer.get_surface_lod_indices(0, k))
	var mesh := ArrayMesh.new()
	var said := ""
	for layer: Array in head["layers"]:
		var extra := _read(file, int(layer[2]), int(layer[3]))
		extra["grain"] = file.get_buffer(int(layer[2]) * 8).to_float32_array()
		var corners: PackedInt32Array = thinner[0]
		for less: PackedInt32Array in thinner:
			if absi(less.size() - int(layer[1]) * 3) < absi(corners.size() - int(layer[1]) * 3):
				corners = less
		if layer[0] == "shade":  # (a little inside the others, or it would cast ragged shadows on them)
			for i in clay["points"].size():
				clay["points"][i] -= clay["normals"][i] * float(head["cell"]) * 0.8
		var out := _paint_plant(head, clay, corners, extra)
		mesh.set_meta(layer[0], out)
		said += "  %s %d" % [layer[0], out["corners"].size() / 3]
	for word: String in ["paints", "bones", "marks"]:
		mesh.set_meta(word, head[word])
	var codes: Array = head["plant"]
	for k in codes.size():
		if int(codes[k]) == GROUND and not mesh.has_meta("wears"):
			mesh.set_meta("wears", head["paints"][k][0])  # this paint takes the colour of the ground
	ResourceSaver.save(mesh, "res://models/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("%-16s triangles:%s   %d kB" % [name, said, FileAccess.get_file_as_bytes("res://models/%s.res" % name).size() / 1024])


func _paint_plant(head: Dictionary, clay: Dictionary, list: PackedInt32Array, extra: Dictionary) -> Dictionary:
	var out := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(), "shades": PackedVector2Array(),
			"paint": PackedByteArray(), "grain": PackedVector2Array(), "corners": PackedInt32Array()}
	var paints: Array = head["paints"]
	var codes: Array = head["plant"]
	var known := {}
	var put := func(at: Vector3, normal: Vector3, which: int, sway: int, key: Variant) -> int:
		if key != null and known.has(key):
			return known[key]
		var lit := Color(String(paints[which][1]))
		var shade := Color(String(paints[which][2]))
		if int(codes[which]) == GROUND:  # (how much of the lit colour is left in the shade)
			shade = Color(shade.r / lit.r, shade.g / lit.g, shade.b / lit.b)
		out["points"].append((at * 2048.0).round() / 2048.0)
		out["normals"].append((normal.normalized() * 256.0).round() / 256.0)
		out["colors"].append(Color(lit.r, lit.g, lit.b, sway / 255.0))
		out["shades"].append(Vector2(shade.r8 + shade.g8 * 256 + shade.b8 * 65536, int(codes[which])))
		out["paint"].append(which)
		out["grain"].append(Vector2(-1000.0, 0.0))
		if key != null:
			known[key] = out["points"].size() - 1
		return out["points"].size() - 1
	var best := PackedByteArray()
	for i in clay["points"].size():
		var most := 0
		for k in range(1, paints.size()):
			if clay["paint"][i * 8 + k] > clay["paint"][i * 8 + most]:
				most = k
		best.append(most)
	for t in range(0, list.size(), 3):
		var three := [list[t], list[t + 1], list[t + 2]]
		var used := []
		for i: int in three:
			if not used.has(best[i]):
				used.append(best[i])
		if used.size() == 1:
			for i: int in three:
				out["corners"].append(put.call(clay["points"][i], clay["normals"][i], best[i], clay["paint"][i * 8 + 7], [i, best[i]]))
			continue
		for which: int in used:
			var piece := []
			for i: int in three:
				var much := []
				for k in 8:
					much.append(float(clay["paint"][i * 8 + k]))
				piece.append([clay["points"][i], clay["normals"][i], much])
			for other: int in used:
				if other != which:
					piece = _keep_side(piece, which, other)
			var numbers := []
			for corner: Array in piece:
				numbers.append(put.call(corner[0], corner[1], which, roundi(corner[2][7]), null))
			for k in range(1, numbers.size() - 1):
				out["corners"].append_array(PackedInt32Array([numbers[0], numbers[k], numbers[k + 1]]))
	var first: int = out["points"].size()
	for i in extra["points"].size():
		var which := 0
		for k in paints.size():
			if extra["paint"][i * 8 + k] > 127:
				which = k
		var at: int = put.call(extra["points"][i], extra["normals"][i], which, extra["paint"][i * 8 + 7], null)
		out["grain"][at] = Vector2(extra["grain"][i * 2], extra["grain"][i * 2 + 1])
	for i: int in extra["corners"]:
		out["corners"].append(first + i)
	return out


## What is left of a flat piece where the paint `which` is stronger than `other`.
func _keep_side(piece: Array, which: int, other: int) -> Array:
	var left := []
	for i in piece.size():
		var a: Array = piece[i]
		var b: Array = piece[(i + 1) % piece.size()]
		var da: float = a[2][which] - a[2][other]
		var db: float = b[2][which] - b[2][other]
		if da >= 0.0:
			left.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var t := da / (da - db)
			var much := []
			for k in 8:
				much.append(lerpf(a[2][k], b[2][k], t))
			left.append([(a[0] as Vector3).lerp(b[0], t), (a[1] as Vector3).lerp(b[1], t), much])
	return left
