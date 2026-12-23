extends Node
## Makes the far shape of a planet from the real one, and keeps it in models/far/ (far_shape.gd shows it):
##
##     gd.sh album AREA list --fars            all of them   (it needs a window: the colours are worked out by the shaders)
##     ... --fars=RingPlanet,World             only these
##
## Do it again whenever the big things on a planet or its ground have changed. How it goes:
##   1. every shape that is still drawn from so far away is collected (space.gd hides the small ones);
##   2. the colours: each corner of each shape is drawn as one dot by the thing's own shader, once for its shade colour,
##      once for its lit colour and once in the dark (what does not change then shines by itself);
##   3. each shape is made of fewer triangles, never moving more than ROUGH metres;
##   4. what cannot be seen from any side is taken away;
##   5. the ground is a ball of squares, and its colours are a picture on the six sides of a cube.

const FarShape := preload("res://scripts/far_shape.gd")

## How far a corner may be from where it was, in metres; a dot on the screen is about 0.35 m from where planets are seen.
const ROUGH := 0.3
## Loose pieces smaller than this are left out.
const CRUMB := 0.45
## Shapes that are hidden nearer than this are never seen from another planet.
const SEEN_FROM := 255.0
## At most so many triangles for the things; if there are more, it is made rougher.
const MOST := 18000
const DOTS := 2048       # the picture the colours are worked out in, dots across
const VARIANTS := 10     # that many copies of a plant are looked at for their colours
const SQUARES := 20      # the ground: squares along one side of the cube
const FACE := 128        # the picture of the ground: dots along one side

var _shaders := {}
var _pictures: Array = []


func make(land: Node3D) -> String:
	var began := Time.get_ticks_msec()
	var jobs := _collect(land)
	var ground := _ground_job(land)
	await _colours(land, jobs, ground)
	var rough := ROUGH
	var soup := {}
	var crumb := CRUMB
	var last := 1 << 30
	var most := roundi(MOST * pow(land.planet.ground_radius / 40.0, 1.0))
	for attempt in 8:
		soup = _soup(jobs, rough, crumb)
		var before: int = soup.at.size() / 3
		if before == 0:
			break
		await _only_seen(soup, _ground_arrays(land))
		print("   %s: %d shapes, %d triangles, %d of them seen (to %.2f m)" % [land.name, jobs.size(), before, soup.at.size() / 3, rough])
		if soup.at.size() / 3 <= most or soup.at.size() / 3 > last * 0.985:
			break
		last = soup.at.size() / 3
		rough *= 1.15
		crumb *= 1.3
	jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.many > b.many)
	for job: Dictionary in jobs.slice(0, 6):
		print("      %6d from %4d of %s (%s, %s)" % [job.many, job.places.size(), land.get_path_to(job.node), job.material.shader.resource_path.get_file() if job.material is ShaderMaterial else "", job.shape.resource_path.get_file()])
	var mesh := _mesh(land, soup, ground)
	DirAccess.make_dir_recursive_absolute("res://models/far")
	var file: String = FarShape.file_of(land.name)
	var trouble := ResourceSaver.save(mesh, file, ResourceSaver.FLAG_COMPRESS)
	return "%s: %d triangles, %d kB, %.1f s%s" % [file, mesh.surface_get_array_index_len(0) / 3,
			FileAccess.get_file_as_bytes(file).size() / 1024, (Time.get_ticks_msec() - began) / 1000.0, "" if trouble == OK else ", NOT SAVED"]


# ------------------------------------------------------------ 1. what there is

## One job for each surface with a material of its own: {arrays, material, shape, surface, places: transforms on the planet, nodes}
func _collect(land: Node3D) -> Array:
	var jobs := {}
	var back := land.global_transform.affine_inverse()
	var skip := []
	skip.append_array(land.planet.ground_pieces)
	skip.append(land.planet.get_node_or_null("Water"))
	for it: Node in land.find_children("*", "GeometryInstance3D", true, false):
		if not (it is MeshInstance3D or it is MultiMeshInstance3D) or it in skip or not _is_shown(it, land):
			continue
		if it.visibility_range_end > 0.0 and it.visibility_range_end < SEEN_FROM or it.visibility_range_begin > 0.0 and it.visibility_range_begin > SEEN_FROM:
			continue
		if it.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var batch: MultiMesh = it.multimesh if it is MultiMeshInstance3D else null
		var shape: Mesh = batch.mesh if batch != null else it.mesh if it is MeshInstance3D else null
		if shape == null or batch == null and (it.global_basis * shape.get_aabb().size).length() < CRUMB:
			continue
		var here: Transform3D = back * it.global_transform
		var places: Array[Transform3D] = []
		if batch == null:
			places.append(here)
		else:
			for k in batch.instance_count if batch.visible_instance_count < 0 else batch.visible_instance_count:
				var one := here * batch.get_instance_transform(k)
				if (one.basis * shape.get_aabb().size).length() >= CRUMB:
					places.append(one)
		if places.is_empty():
			continue
		for k in shape.get_surface_count():
			var material: Material = it.material_override
			if material == null and batch == null:
				material = it.get_surface_override_material(k)
			if material == null:
				material = shape.surface_get_material(k)
			# (What is seen through, such as the glow round a lamp, is left out.)
			if material is ShaderMaterial and (material.shader.code.contains("ALPHA =") or material.shader.code.contains("blend_")):
				continue
			if material == null or shape is ArrayMesh and shape.surface_get_primitive_type(k) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var own: Variant = it.get_instance_id() if batch != null else null
			var key := [shape.get_rid(), k, material.get_rid(), own]
			if not jobs.has(key):
				jobs[key] = {"shape": shape, "surface": k, "material": material, "places": places.duplicate(), "batch": batch, "node": it}
			else:
				jobs[key].places.append_array(places)
	return jobs.values()


## (The whole of space is hidden while this works.)
static func _is_shown(it: Node, land: Node) -> bool:
	while it != null and it != land:
		if it is Node3D and not it.visible:
			return false
		it = it.get_parent()
	return true


# ------------------------------------------------------------ 2. the colours

## The same shader, but every corner is one dot in the picture (`lit`: with its face to the light).
func _dots(shader: Shader) -> Shader:
	var key := shader.get_rid()
	if _shaders.has(key):
		return _shaders[key]
	var code := _whole(shader.code, {})
	var spot := "\n\t{ int far_i = far_first + INSTANCE_ID * far_many + VERTEX_ID; POSITION = vec4((vec2(float(far_i - far_i / DOTS * DOTS), float(far_i / DOTS)) + 0.5) / float(DOTS) * 2.0 - 1.0, 0.5, 1.0); POINT_SIZE = 1.0; }\n".replace("DOTS", str(DOTS))
	code = _add_to(code, "vertex", spot)
	code = _add_to(code, "fragment", "\n\tNORMAL = vec3(0.0, 0.0, 1.0);\n")
	var first := code.find("void vertex()")
	var plain := code.find("void ")
	code = code.insert(mini(first, plain), "uniform int far_first = 0;\nuniform int far_many = 0;\n")
	var made := Shader.new()
	made.code = code
	_shaders[key] = made
	return made


## The code with all that it includes written out in it.
static func _whole(code: String, had: Dictionary) -> String:
	var lines := PackedStringArray()
	for line in code.split("\n"):
		if line.strip_edges().begins_with("#include"):
			var file := line.get_slice("\"", 1)
			if not had.has(file):
				had[file] = true
				lines.append(_whole((load(file) as ShaderInclude).code, had))
		else:
			lines.append(line)
	return "\n".join(lines)


## Adds `what` at the end of the function `named`, or makes that function.
static func _add_to(code: String, named: String, what: String) -> String:
	var found := RegEx.create_from_string("void\\s+%s\\s*\\(\\s*\\)\\s*\\{" % named).search(code)
	if found == null:
		return code + "\nvoid %s() {%s}\n" % [named, what]
	var depth := 1
	var at := found.get_end()
	while depth > 0 and at < code.length():
		if code[at] == "/" and at + 1 < code.length() and code[at + 1] == "/":
			at = code.find("\n", at)
		depth += 1 if code[at] == "{" else -1 if code[at] == "}" else 0
		at += 1
	return code.insert(at - 1, what)


func _colours(land: Node3D, jobs: Array, ground: Array) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(DOTS, DOTS)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.positional_shadow_atlas_size = 0
	add_child(view)
	var eye := Camera3D.new()
	view.add_child(eye)
	eye.current = true
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.0
	sun.shadow_enabled = false
	view.add_child(sun)
	var stage := Node3D.new()
	view.add_child(stage)
	for look: StringName in [&"look_edge", &"look_paint"]:
		RenderingServer.global_shader_parameter_set(look, Vector4(0, 1, 0, 0) if look == &"look_paint" else Vector4.ZERO)
	var left: Array = ground.duplicate()
	left.append_array(jobs)
	var first_round := true
	var upside_down := false
	while not left.is_empty():
		var used := 0
		var now := []
		while not left.is_empty():
			var job: Dictionary = left[0]
			var arrays: Array = job.arrays if job.has("arrays") else job.shape.surface_get_arrays(job.surface)
			job["arrays"] = arrays
			var many: int = arrays[Mesh.ARRAY_VERTEX].size()
			var batch: MultiMesh = job.get("batch")
			var variants := mini(batch.instance_count, VARIANTS) if batch != null else 1
			if used + many * variants > DOTS * DOTS and used > 0:
				break
			job["first"] = used
			job["variants"] = variants
			used += many * variants
			now.append(job)
			left.pop_front()
			if not (job.material is ShaderMaterial):
				continue
			var points := ArrayMesh.new()
			var own := arrays.duplicate()
			own[Mesh.ARRAY_INDEX] = null
			own[Mesh.ARRAY_BONES] = null
			own[Mesh.ARRAY_WEIGHTS] = null
			var flags := 0
			if job.has("shape") and job.shape is ArrayMesh:
				var form: int = job.shape.surface_get_format(job.surface)
				for c in 4:
					var shift := Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
					flags |= form & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << shift)
			points.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, own, [], {}, flags)
			points.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
			var material := ShaderMaterial.new()
			material.shader = _dots(job.material.shader)
			for one in job.material.shader.get_shader_uniform_list():
				material.set_shader_parameter(one.name, job.material.get_shader_parameter(one.name))
			material.set_shader_parameter("far_first", job.first)
			material.set_shader_parameter("far_many", many)
			var node: GeometryInstance3D
			if batch != null:
				var few := MultiMesh.new()
				few.transform_format = MultiMesh.TRANSFORM_3D
				few.use_colors = batch.use_colors
				few.use_custom_data = batch.use_custom_data
				few.mesh = points
				few.instance_count = variants
				for k in variants:
					var from := k * batch.instance_count / variants
					few.set_instance_transform(k, batch.get_instance_transform(from))
					if few.use_colors:
						few.set_instance_color(k, batch.get_instance_color(from))
					if few.use_custom_data:
						few.set_instance_custom_data(k, batch.get_instance_custom_data(from))
				few.custom_aabb = points.custom_aabb
				node = MultiMeshInstance3D.new()
				node.multimesh = few
			else:
				node = MeshInstance3D.new()
				node.mesh = points
			node.material_override = material
			stage.add_child(node)
			if job.has("node"):
				node.global_transform = land.global_transform.affine_inverse() * job.node.global_transform
		var shots := []
		for turn in 3:
			sun.visible = turn == 1
			RenderingServer.global_shader_parameter_set(&"world_tint", Vector3.ONE * (0.4 if turn == 2 else 1.0))
			for wait in 3:
				await RenderingServer.frame_post_draw
			var image := view.get_texture().get_image()
			image.convert(Image.FORMAT_RGBA8)
			if turn == 0 and first_round:
				upside_down = image.get_pixel(0, 0).a < 0.5  # (which way up the picture is, is the driver's own business)
				first_round = false
			if upside_down:
				image.flip_y()
			shots.append(image.get_data())
			if turn == 1 and "--farshots" in OS.get_cmdline_user_args():
				image.save_png("user://far_dots.png")
		for job: Dictionary in now:
			_read_colours(job, shots)
		for node in stage.get_children():
			node.free()
	view.queue_free()


## Each corner's colours as one number: which row of the table (made in _row()).
func _read_colours(job: Dictionary, shots: Array) -> void:
	var many: int = job.arrays[Mesh.ARRAY_VERTEX].size()
	var rows := PackedInt32Array()
	rows.resize(many * job.variants)
	if job.material is BaseMaterial3D:
		var plain: BaseMaterial3D = job.material
		var row := -1 if plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else _row(plain.albedo_color, plain.albedo_color, false)
		rows.fill(row)
		job["rows"] = rows
		return
	var shade: PackedByteArray = shots[0]
	var lit: PackedByteArray = shots[1]
	var dark: PackedByteArray = shots[2]
	if job.has("raw"):
		job["lit"] = lit.slice(job.first * 4, (job.first + many) * 4)
		job["shade"] = shade.slice(job.first * 4, (job.first + many) * 4)
		return
	for k in rows.size():
		var i: int = (job.first + k) * 4
		if shade[i + 3] < 200:
			rows[k] = -1
			continue
		var tinted := shade[i] + shade[i + 1] + shade[i + 2] - dark[i] - dark[i + 1] - dark[i + 2] > 0.12 * (shade[i] + shade[i + 1] + shade[i + 2])
		rows[k] = _row(Color8(lit[i], lit[i + 1], lit[i + 2]), Color8(shade[i], shade[i + 1], shade[i + 2]), tinted)
	job["rows"] = rows


var _table := {}
var _table_rows: Array = []


func _row(lit: Color, shade: Color, tinted: bool) -> int:
	# (Colours that are nearly the same share a row.)
	var key := [roundi(lit.r * 42), roundi(lit.g * 42), roundi(lit.b * 42), roundi(shade.r * 42), roundi(shade.g * 42), roundi(shade.b * 42), tinted]
	if not _table.has(key):
		_table[key] = _table_rows.size()
		_table_rows.append([lit, shade, tinted])
	return _table[key]


# ------------------------------------------------------------ 3. fewer triangles

func _soup(jobs: Array, rough: float, crumb: float) -> Dictionary:
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var rows := PackedInt32Array()
	for job: Dictionary in jobs:
		var arrays: Array = job.arrays
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var biggest := 0.0
		for place: Transform3D in job.places:
			biggest = maxf(biggest, place.basis.get_scale().abs()[place.basis.get_scale().abs().max_axis_index()])
		# (What shines by itself is seen best: the bands of light on a mushroom, and the dots.)
		var shines: bool = job.material is BaseMaterial3D or job.material.shader.code.contains("unshaded")
		var few := _fewer(arrays, rough * (0.25 if shines else 1.0) / maxf(biggest, 0.001), (CRUMB * 0.6 if shines else crumb) / maxf(biggest, 0.001))
		var index: PackedInt32Array = few[0]
		var twins: Array = few[1]
		# Leaves, stones, posts and planks of their own are not worth more than the plainest of shapes.
		var plain := _plainest(corners, normals, few, maxf(biggest, 0.001), arrays, job.rows)
		index = plain[0]
		job["many"] = (index.size() / 3 + plain[1].size()) * job.places.size()
		for p in job.places.size():
			var place: Transform3D = job.places[p]
			var turn := place.basis.inverse().transposed()
			var base: int = (p % int(job.variants)) * corners.size()
			for own: Array in plain[1]:
				var row: int = _covered(job, few, own[0], own[1], own[2], biggest, base, job.rows[base + own[6]])
				if row >= 0:
					for q in 3:
						at.append(place * (own[q] as Vector3))
						out.append((turn * (own[q + 3] as Vector3)).normalized())
						rows.append(row)
			for t in range(0, index.size(), 3):
				var a := place * corners[index[t]]
				var b := place * corners[index[t + 1]]
				var c := place * corners[index[t + 2]]
				var face := (c - a).cross(b - a)
				if face.length() < 0.004:
					continue
				face = face.normalized()
				var row := _common(job.rows, base, twins[index[t]], twins[index[t + 1]], twins[index[t + 2]])
				row = _covered(job, few, corners[index[t]], corners[index[t + 1]], corners[index[t + 2]], biggest, base, row)
				if row < 0:
					continue
				for q in 3:
					at.append([a, b, c][q])
					# The corner's own normal if it fits this side, and otherwise the side's.
					var best := face
					var fits := 0.45
					if not normals.is_empty():
						for twin: int in twins[index[t + q]]:
							var own := (turn * normals[twin]).normalized()
							if own.dot(face) > fits:
								fits = own.dot(face)
								best = own
					out.append(best)
					rows.append(row)
	return {"at": at, "out": out, "rows": rows}


## A roof has lost its slates because they are so small: what lay on a big side gives it its colour.
static func _covered(job: Dictionary, few: Array, a: Vector3, b: Vector3, c: Vector3, scale_by: float, base: int, row: int) -> int:
	var face := (c - a).cross(b - a)
	var area := face.length()
	if few.size() < 4 or few[3].is_empty() or area * scale_by * scale_by < 1.6:
		return row
	face /= area
	var corners: PackedVector3Array = job.arrays[Mesh.ARRAY_VERTEX]
	var lost: PackedInt32Array = few[3]
	var sums := {}
	for t in range(0, lost.size(), 3):
		var p := corners[lost[t]]
		var high := (p - a).dot(face) * scale_by
		if high < -0.25 or high > 0.5:
			continue
		var q := corners[lost[t + 1]]
		var r := corners[lost[t + 2]]
		var own := (r - p).cross(q - p)
		var size := own.length()
		if own.dot(face) < size * 0.8 or (b - a).cross(p - a).dot(face) > 0.0 or (c - b).cross(p - b).dot(face) > 0.0 or (a - c).cross(p - c).dot(face) > 0.0:
			continue
		var of: int = job.rows[base + lost[t]]
		sums[of] = float(sums.get(of, 0.0)) + size
	var all := 0.0
	var best := row
	for of: int in sums:
		all += sums[of]
		if not sums.has(best) or sums[of] > sums[best]:
			best = of
	return best if all > area * 0.45 else row


## Takes the loose pieces of one colour out of `few` (what _fewer() gave) that are round, long, flat or square, when a
## ball, a post, a leaf or a box has fewer triangles. Gives back what is left of the index, and the triangles of those
## plain shapes as [a, b, c, their three normals, a corner that has the colour].
func _plainest(corners: PackedVector3Array, _normals: PackedVector3Array, few: Array, scale_by: float, arrays: Array, rows: PackedInt32Array) -> Array:
	if few.size() < 3:
		return [few[0], []]
	var index: PackedInt32Array = few[0]
	var root: PackedInt32Array = few[2]
	var pieces := {}
	for t in range(0, index.size(), 3):
		var of := root[index[t]]
		if not pieces.has(of):
			pieces[of] = PackedInt32Array()
		pieces[of].append_array([index[t], index[t + 1], index[t + 2]])
	var points := {}
	for k in corners.size():
		if few[1][k] != null and pieces.has(root[k]):
			if not points.has(root[k]):
				points[root[k]] = PackedInt32Array()
			points[root[k]].append(k)
	var left := PackedInt32Array()
	var made := []
	var heart := Vector3.ZERO
	for k in corners:
		heart += k / corners.size()
	for of: int in pieces:
		var own: PackedInt32Array = pieces[of]
		var list: PackedInt32Array = points[of]
		var colors := {}
		for k in list:
			colors[rows[few[1][k][0]]] = int(colors.get(rows[few[1][k][0]], 0)) + 1
		var most := 0
		var like := list[0]
		for k in list:
			if colors[rows[few[1][k][0]]] > most:
				most = colors[rows[few[1][k][0]]]
				like = few[1][k][0]
		if own.size() <= 6 or most < list.size() * 0.88:
			left.append_array(own)
			continue
		var area := 0.0
		for t in range(0, own.size(), 3):
			area += (corners[own[t + 1]] - corners[own[t]]).cross(corners[own[t + 2]] - corners[own[t]]).length()
		var plain := _plain_shape(corners, list, like, scale_by, area, heart)
		var new_area := 0.0
		for one: Array in plain:
			new_area += (one[1] - one[0]).cross(one[2] - one[0]).length()
		if plain.size() == 2 and new_area < area * 0.75:
			new_area *= 2.0  # (a leaf with a thickness has two sides)
		# (A piece with branches has less skin than the ball round it, a rolled one has more.)
		if plain.is_empty() or plain.size() * 3 >= own.size() or new_area > area * 1.45 or new_area < area * 0.6:
			left.append_array(own)
		else:
			made.append_array(plain)
	return [left, made]


## A ball, a post, a leaf or a box like these points, or nothing if it is too big for that.
static func _plain_shape(corners: PackedVector3Array, list: PackedInt32Array, like: int, scale_by: float, area: float, heart: Vector3) -> Array:
	var middle := Vector3.ZERO
	for k in list:
		middle += corners[k]
	middle /= list.size()
	# The way it is longest, and then the way it is widest across that.
	var long := Vector3.UP
	var far := 0.0
	for k in list:
		if corners[k].distance_to(middle) > far:
			far = corners[k].distance_to(middle)
			long = corners[k] - middle
	long = long.normalized()
	for turn in 6:
		var pull := Vector3.ZERO
		for k in list:
			var off := corners[k] - middle
			pull += off * off.dot(long)
		if pull.length() > 0.0:
			long = pull.normalized()
	if absf(long.y) > 0.9:
		long = Vector3.UP
	var wide := Vector3.ZERO
	far = 0.0
	for k in list:
		var off := corners[k] - middle
		off -= long * off.dot(long)
		if off.length() > far:
			far = off.length()
			wide = off
	if far <= 0.0:
		return []
	wide = wide.normalized()
	var thin := long.cross(wide)
	var low := Vector3.INF
	var high := -Vector3.INF
	for k in list:
		var off := corners[k] - middle
		var there := Vector3(off.dot(long), off.dot(wide), off.dot(thin))
		low = low.min(there)
		high = high.max(there)
	var size := (high - low) * scale_by
	var half := (high - low) * 0.5
	middle += long * (low.x + high.x) * 0.5 + wide * (low.y + high.y) * 0.5 + thin * (low.z + high.z) * 0.5
	# How full of points the corners of its box are tells a box from a ball.
	var square := 0
	for k in list:
		var off := corners[k] - middle
		square += int(absf(off.dot(wide)) > half.y * 0.75 and absf(off.dot(thin)) > half.z * 0.75)
	var boxy := square > list.size() * 0.55 and size.x < maxf(size.y * 6.0, 16.0)
	if size.x > (16.0 if boxy else 7.0) or size.y > (6.0 if boxy else 3.6):
		return []
	var shape := []
	var add := func(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
		var there := func(v: Vector3) -> Vector3: return middle + long * v.x + wide * v.y + thin * v.z
		var way := func(v: Vector3) -> Vector3: return (long * v.x + wide * v.y + thin * v.z).normalized()
		shape.append([there.call(a), there.call(b), there.call(c), way.call(na), way.call(nb), way.call(nc), like])
	if size.z < size.y * 0.22 or size.z < 0.12:
		# A leaf: pointed at both ends.
		var a := Vector3(-half.x, 0, 0)
		var b := Vector3(half.x, 0, 0)
		var c := Vector3(0, half.y * 0.9, 0)
		# (Its face is up or, on a wall, away from the middle of the thing; and it lies on what is under it.)
		var n := Vector3(0, 0, 1) if (thin.y if absf(thin.y) > 0.3 else thin.dot(middle - heart)) >= 0.0 else Vector3(0, 0, -1)
		middle += thin * n.z * (half.z + 0.1 / scale_by)
		if area > half.x * half.y * 8.0 * 0.66:
			# (A plank or a slate.)
			add.call(half * Vector3(1, 1, 0), half * Vector3(-1, 1, 0), half * Vector3(-1, -1, 0), n, n, n)
			add.call(half * Vector3(1, 1, 0), half * Vector3(-1, -1, 0), half * Vector3(1, -1, 0), n, n, n)
		else:
			add.call(a, b, c, n, n, n)
			add.call(a, b, -c, n, n, n)
	elif boxy:
		for side in 6:
			var n := Vector3.ZERO
			n[side / 2] = 1.0 if side % 2 == 0 else -1.0
			var u := Vector3.ZERO
			u[(side / 2 + 1) % 3] = 1.0
			var v := n.cross(u)
			add.call((n + u + v) * half, (n - u + v) * half, (n - u - v) * half, n, n, n)
			add.call((n + u + v) * half, (n - u - v) * half, (n + u - v) * half, n, n, n)
	elif size.x > size.y * 1.9:
		# A post: as thick at each end as it is there.
		var thick := [0.0, 0.0]
		for k in list:
			var off := corners[k] - middle
			var along := off.dot(long)
			if absf(along) > half.x * 0.55:
				var end := int(along > 0.0)
				thick[end] = maxf(thick[end], (off - long * along).length())
		for side in 4:
			var u := Vector3(0, cos(side * PI / 2.0), sin(side * PI / 2.0))
			var v := Vector3(0, cos((side + 1) * PI / 2.0), sin((side + 1) * PI / 2.0))
			var a: Vector3 = u * thick[0] * 1.1 - Vector3(half.x, 0, 0)
			var b: Vector3 = v * thick[0] * 1.1 - Vector3(half.x, 0, 0)
			var c: Vector3 = u * thick[1] * 1.1 + Vector3(half.x, 0, 0)
			var d: Vector3 = v * thick[1] * 1.1 + Vector3(half.x, 0, 0)
			add.call(a, b, d, u, v, v)
			add.call(a, d, c, u, v, u)
	else:
		# A ball: eight sides for a small one, twenty for a big one.
		var tips := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
		var grow := 1.12
		if size.x < 2.0:
			for x in 2:
				for y in 2:
					for z in 2:
						var a: Vector3 = tips[x]
						var b: Vector3 = tips[2 + y]
						var c: Vector3 = tips[4 + z]
						add.call(a * half * grow, b * half * grow, c * half * grow, a / half, b / half, c / half)
		else:
			grow = 1.06
			for side in 6:
				var u := Vector3(sin(side * PI / 3.0), 0.0, cos(side * PI / 3.0))
				var v := Vector3(sin((side + 1) * PI / 3.0), 0.0, cos((side + 1) * PI / 3.0))
				for end: float in [1.0, -1.0]:
					var a := (u + Vector3(0, end * 0.55, 0)).normalized()
					var b := (v + Vector3(0, end * 0.55, 0)).normalized()
					add.call(a * half * grow, b * half * grow, Vector3(0, end, 0) * half, a / half, b / half, Vector3(0, end, 0))
				var c := (u + Vector3(0, 0.55, 0)).normalized()
				var d := (v + Vector3(0, 0.55, 0)).normalized()
				var e := c * Vector3(1, -1, 1)
				var f := d * Vector3(1, -1, 1)
				add.call(c * half * grow, d * half * grow, f * half * grow, c / half, d / half, f / half)
				add.call(c * half * grow, f * half * grow, e * half * grow, c / half, f / half, e / half)
	return shape


## The colour that most of a triangle's corners have. (Corners in the same place may have different ones.)
static func _common(rows: PackedInt32Array, base: int, a: PackedInt32Array, b: PackedInt32Array, c: PackedInt32Array) -> int:
	var count := {}
	for list: PackedInt32Array in [a, b, c]:
		var seen := {}
		for k in list:
			seen[rows[base + k]] = true
		for row: int in seen:
			count[row] = int(count.get(row, 0)) + 1
	var best := -2
	for row: int in count:
		if best == -2 or count[row] > count[best]:
			best = row
	return best


## The triangles of a shape made coarser, as corners of the old one; and for each corner all those in the same place.
func _fewer(arrays: Array, rough: float, crumb: float) -> Array:
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var given: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(corners.size()))
	var first := {}
	var same := PackedInt32Array()
	same.resize(corners.size())
	var twins := []
	twins.resize(corners.size())
	var box := AABB(corners[0], Vector3.ZERO)
	for k in corners.size():
		var key := Vector3i((corners[k] * 800.0).round())
		if not first.has(key):
			first[key] = k
			twins[k] = PackedInt32Array()
		same[k] = first[key]
		twins[same[k]].append(k)
		box = box.expand(corners[k])
	# What belongs together, and how big it is.
	var root := same.duplicate()
	var index := PackedInt32Array()
	for t in range(0, given.size(), 3):
		var a := same[given[t]]
		var b := same[given[t + 1]]
		var c := same[given[t + 2]]
		if a == b or b == c or a == c:
			continue
		index.append_array([a, b, c])
		for other in [b, c]:
			var i := a
			while root[i] != i:
				root[i] = root[root[i]]
				i = root[i]
			var j: int = other
			while root[j] != j:
				root[j] = root[root[j]]
				j = root[j]
			root[j] = i
	var sizes := {}
	for k in corners.size():
		if same[k] != k:
			continue
		var i := k
		while root[i] != i:
			i = root[i]
		root[k] = i
		sizes[i] = (sizes[i] as AABB).expand(corners[k]) if sizes.has(i) else AABB(corners[k], Vector3.ZERO)
	var kept := PackedInt32Array()
	var lost := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if (sizes[root[index[t]]] as AABB).size.length() >= crumb:
			kept.append_array([index[t], index[t + 1], index[t + 2]])
		else:
			lost.append_array([index[t], index[t + 1], index[t + 2]])
	if kept.size() < 12:
		return [kept, twins, root, lost]
	var tool := SurfaceTool.new()
	var bare := []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = corners
	bare[Mesh.ARRAY_INDEX] = kept
	tool.create_from_arrays(bare, Mesh.PRIMITIVE_TRIANGLES)
	var wide := maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.001))
	var coarse := PackedInt32Array()
	for attempt in 12:
		coarse = tool.generate_lod(rough / wide, 3)
		if coarse.size() >= 12:
			break
		rough *= 0.6
	return [coarse if not coarse.is_empty() else kept, twins, root, lost]


# ------------------------------------------------------------ 4. only what can be seen

const LOOK := "shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
void fragment() {
	ALBEDO = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}"


func _only_seen(soup: Dictionary, ground: Array) -> void:
	var many: int = soup.at.size() / 3
	var paints := PackedColorArray()
	paints.resize(many * 3)
	for t in many:
		var id := t + 1
		var paint := Color8((id & 127) * 2 + 1, (id >> 7 & 127) * 2 + 1, (id >> 14 & 127) * 2 + 1)
		for q in 3:
			paints[t * 3 + q] = paint
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = soup.at
	arrays[Mesh.ARRAY_COLOR] = paints
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var floor_paint := PackedColorArray()
	floor_paint.resize(ground[Mesh.ARRAY_VERTEX].size())
	floor_paint.fill(Color8(1, 1, 1))
	var under: Array = ground.duplicate()
	under[Mesh.ARRAY_COLOR] = floor_paint
	under[Mesh.ARRAY_TEX_UV] = null
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, under)
	var shader := Shader.new()
	shader.code = LOOK
	var material := ShaderMaterial.new()
	material.shader = shader
	var view := SubViewport.new()
	view.size = Vector2i(1200, 1200)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = material
	view.add_child(shape)
	var eye := Camera3D.new()
	view.add_child(eye)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	var wide := mesh.get_aabb().size.length() * 0.6
	eye.size = wide * 2.0
	eye.near = 1.0
	eye.far = wide * 6.0
	eye.current = true
	var seen := PackedByteArray()
	seen.resize(many + 1)
	for k in 32:
		var y := 1.0 - (k + 0.5) / 16.0
		var way := Vector3(cos(k * 2.39996) * sqrt(1.0 - y * y), y, sin(k * 2.39996) * sqrt(1.0 - y * y))
		eye.transform = Transform3D(Basis(), way * wide * 2.0).looking_at(Vector3.ZERO, Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT)
		for wait in 2:
			await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var last := 0
		for dot in image.get_data().to_int32_array():
			if dot != last:
				last = dot
				var id := (dot >> 1 & 127) | (dot >> 9 & 127) << 7 | (dot >> 17 & 127) << 14
				if id > 0 and id <= many:
					seen[id] = 1
	view.queue_free()
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var rows := PackedInt32Array()
	for t in many:
		if seen[t + 1] == 1:
			for q in 3:
				at.append(soup.at[t * 3 + q])
				out.append(soup.out[t * 3 + q])
				rows.append(soup.rows[t * 3 + q])
	soup.at = at
	soup.out = out
	soup.rows = rows


# ------------------------------------------------------------ 5. the ground, and all of it together

## Which way the point (s, t) of a side of a cube picture is (both from -1 to 1).
static func _side(face: int, s: float, t: float) -> Vector3:
	match face:
		0: return Vector3(1.0, -t, -s)
		1: return Vector3(-1.0, -t, s)
		2: return Vector3(s, 1.0, t)
		3: return Vector3(s, -1.0, -t)
		4: return Vector3(s, -t, 1.0)
	return Vector3(-s, -t, -1.0)


func _over_water(planet: Node3D, dir: Vector3) -> float:
	return planet.height(dir) - planet.water_level


## The dots of the picture of the ground: first by the ground's own shader, then by the water's.
func _ground_job(land: Node3D) -> Array:
	var planet: Node3D = land.planet
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var at := PackedVector3Array()
	var wet := PackedVector3Array()
	var out := PackedVector3Array()
	for face in 6:
		for j in FACE:
			for i in FACE:
				var dir := _side(face, (i + 0.5) / FACE * 2.0 - 1.0, (j + 0.5) / FACE * 2.0 - 1.0).normalized()
				at.append(planet.ground_point(dir) if planet.cube_edge > 0.0 else dir * planet.height(dir))
				wet.append(dir * planet.water_level)
				out.append(dir)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = out
	var jobs := [{"arrays": arrays, "material": planet.ground_material, "raw": true}]
	if planet.get_node_or_null("Water") != null and planet.get_node("Water").visible:
		var water := arrays.duplicate()
		water[Mesh.ARRAY_VERTEX] = wet
		jobs.append({"arrays": water, "material": planet.water_material, "raw": true})
	return jobs


func _ground_arrays(land: Node3D) -> Array:
	var planet: Node3D = land.planet
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var index := PackedInt32Array()
	var watery: bool = planet.get_node_or_null("Water") != null and planet.get_node("Water").visible
	if planet.cube_edge > 0.0:
		for piece: MeshInstance3D in planet.ground_pieces:
			for k in piece.mesh.get_surface_count():
				var arrays := piece.mesh.surface_get_arrays(k)
				var few := _fewer(arrays, 0.12, 0.0)
				var names := {}
				for i: int in few[0]:
					if not names.has(i):
						names[i] = at.size()
						at.append(arrays[Mesh.ARRAY_VERTEX][i])
						out.append(arrays[Mesh.ARRAY_NORMAL][i])
					index.append(names[i])
	else:
		var many := roundi(SQUARES * planet.ground_radius / 40.0)
		var reach := func(dir: Vector3) -> Vector3:
			return dir * (maxf(planet.height(dir), planet.water_level) if watery else planet.height(dir))
		for face in 6:
			var base := at.size()
			for j in many + 1:
				for i in many + 1:
					# (Squares of the same size all over, and not smaller ones at the corners of the cube.)
					var s := tan((float(i) / many * 2.0 - 1.0) * PI / 4.0)
					var t := tan((float(j) / many * 2.0 - 1.0) * PI / 4.0)
					var dir := _side(face, s, t).normalized()
					var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized() * 0.012
					var other := dir.cross(side)
					at.append(reach.call(dir))
					var n: Vector3 = (reach.call((dir + side).normalized()) - reach.call((dir - side).normalized())).cross(
							reach.call((dir + other).normalized()) - reach.call((dir - other).normalized())).normalized()
					out.append(n if n.dot(dir) > 0.0 else -n)
			for j in many:
				for i in many:
					var a := base + j * (many + 1) + i
					index.append_array([a, a + 1, a + many + 2, a, a + many + 2, a + many + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = out
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays


func _cube(land: Node3D, ground: Array, which: String) -> Cubemap:
	var dry: PackedByteArray = ground[0][which]
	var wet: PackedByteArray = ground[1][which] if ground.size() > 1 else PackedByteArray()
	var planet: Node3D = land.planet
	var images: Array[Image] = []
	for face in 6:
		var image := Image.create(FACE, FACE, false, Image.FORMAT_RGB8)
		for j in FACE:
			for i in FACE:
				var k := (face * FACE + j) * FACE + i
				var from := dry
				if not wet.is_empty() and _over_water(planet, _side(face, (i + 0.5) / FACE * 2.0 - 1.0, (j + 0.5) / FACE * 2.0 - 1.0).normalized()) < 0.0:
					from = wet
				image.set_pixel(i, j, Color8(from[k * 4], from[k * 4 + 1], from[k * 4 + 2]))
		image.generate_mipmaps()
		images.append(image)
	var cube := Cubemap.new()
	cube.create_from_images(images)
	return cube


func _mesh(land: Node3D, soup: Dictionary, ground: Array) -> ArrayMesh:
	var arrays := _ground_arrays(land)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var spots := PackedVector2Array()
	spots.resize(at.size())
	spots.fill(Vector2(-1.0, 0.0))
	var used := {}
	for row: int in soup.get("rows", PackedInt32Array()):
		if not used.has(row):
			used[row] = used.size()
	var wide := 32
	var high := maxi(ceili(used.size() / float(wide)), 1)
	var table := Image.create(wide, high * 2, false, Image.FORMAT_RGBA8)
	for row: int in used:
		var spot := Vector2i(used[row] % wide, used[row] / wide)
		var lit: Color = _table_rows[row][0]
		var shade: Color = _table_rows[row][1]
		table.set_pixel(spot.x, spot.y, Color(lit, 1.0))
		table.set_pixel(spot.x, spot.y + high, Color(shade, 1.0 if _table_rows[row][2] else 0.0))
	var names := {}
	for k in soup.get("at", PackedVector3Array()).size():
		var row: int = used[soup.rows[k]]
		var key := [Vector3i((soup.at[k] * 200.0).round()), Vector3i((soup.out[k] * 5.0).round()), row]
		if not names.has(key):
			names[key] = at.size()
			at.append(soup.at[k])
			out.append(soup.out[k])
			spots.append(Vector2((row % wide + 0.5) / wide, (row / wide + 0.5) / (high * 2.0)))
		index.append(names[key])
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = out
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/far.gdshader")
	material.set_shader_parameter("ground_lit", _cube(land, ground, "lit"))
	material.set_shader_parameter("ground_shade", _cube(land, ground, "shade"))
	material.set_shader_parameter("table", ImageTexture.create_from_image(table))
	mesh.surface_set_material(0, material)
	return mesh
