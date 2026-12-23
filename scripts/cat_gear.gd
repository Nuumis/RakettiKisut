extends RefCounted
## Hats, collars and other things that cats wear, so that each of those who have
## a name or a job has something of its own. The names are for the variable
## `gear` in walking_cat.gd; several can be put on at once: "collar_red,glasses".
##
## What sits on the head is measured from the middle of the head of an ordinary
## cat: the crown is at 0.094, the ears stand at 0.061 to either side.
##
## THE THINGS ("name", or "name_color" with a color of pal.gd: red, yellow, denim, leaf, rose, plum, white ...):
##
##   on the head   nightcap_ cap_ (engine driver) sailor pirate candyhat shroomhat flower_ leaf bow_ goggles_
##                 straw_ (its ribbon) chef captain beret_ miller visor_ (lifeguard, coach) headscarf_ towel
##                 felt (sauna) wreath crown (paper) phones_ bobble_ (woollen) rainhat flour
##   on the nose   glasses shades_
##   on the neck   collar_ scarf_ tape bowtie_ shawl_ whistle medal
##   on the body   apron_ belt (tools) backpack_ satchel ring_ (swimming)
##
## One hat, one thing on the nose, one on the neck and one on the body go together; all of it has at most
## four colours, so choose them alike. See them on all builds: kuvat/kissat/varusteet.png

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Shape := preload("res://scripts/cat_shape.gd")
const Clay := preload("res://scripts/clay.gd")

const Clothes := preload("res://scripts/cat_clothes.gd")

const BRASS := [Color("f0c75e"), Color("c4953a")]
const NAVY := [Color("4f6d94"), Color("344a6c")]


## What was sewn already, by build and gear.
static var _sewn := {}


## Everything a cat wears is one skin on the same bones as the cat (so it is drawn in one go). What
## is on its head goes with the head, and what is round its neck lies on the fur and gives way with it.
static func put_on(cat: Node3D, list: String) -> void:
	var key := "%s|%s" % [cat.build, list]
	if not _sewn.has(key):
		_sewn[key] = _sew(cat, list)
	var made: Array = _sewn[key]
	if made[0] == null:
		return
	var worn := MeshInstance3D.new()
	worn.name = "Worn"
	worn.mesh = made[0]
	worn.material_override = made[1]
	worn.skin = cat._skin.skin
	worn.custom_aabb = cat._skin.custom_aabb
	if made[2]:
		# What hangs down has a bone of its own, which swing() moves.
		cat._hang = cat._bones.add_bone("hang")
		cat._bones.set_bone_rest(cat._hang, Transform3D(Basis.IDENTITY, _round(cat)["throat"]))
		if not cat._made.has("skin_hang"):
			var skin: Skin = cat._skin.skin.duplicate()
			skin.add_bind(cat._hang, Transform3D(Basis.IDENTITY, -_round(cat)["throat"]))
			cat._made["skin_hang"] = skin
		worn.skin = cat._made["skin_hang"]
	cat._bones.add_child(worn)
	worn.skeleton = ^".."


## The ends of a scarf hang straight down from the throat, or lie on the breast, and swing a little.
static func swing(cat: Node3D, delta: float, walk: float, ruff: float) -> void:
	var fur: Dictionary = _round(cat)
	var rest: Vector3 = fur["throat"]
	var joints: Array = cat._made["joints"]
	var at := Vector3.ZERO
	var mover: Array = _mover(fur, Vector3(0.0, -0.010, -1.0))
	for k in 4:
		var bone: int = mover[0][k]
		var off: Vector3 = rest - joints[bone]
		if bone == Shape.Bone.NECK:
			off *= Vector3(ruff, 1.0, ruff)
		at += (cat._places[bone] + cat._turns[bone] * off) * float(mover[1][k])
	var chest: Basis = cat._turns[Shape.Bone.CHEST]
	var pitch := atan2(-chest.z.y, chest.z.z)
	# (90 degrees is straight ahead, and more is up)
	var breast := wrapf(float(fur["breast"]) + pitch, -PI, PI)
	var want := clampf(breast - 0.10, 0.0, 1.9) if breast > -2.2 else 1.9
	cat._hang_speed += ((want - cat._hang_at) * 90.0 - cat._hang_speed * 7.5 + sin(cat._stride * TAU * 2.0) * 16.0 * walk) * minf(delta, 0.04)
	cat._hang_at = maxf(cat._hang_at + cat._hang_speed * minf(delta, 0.04), want - 0.02)
	cat._bones.set_bone_pose_position(cat._hang, at)
	cat._bones.set_bone_pose_rotation(cat._hang, Quaternion(Vector3.RIGHT, cat._hang_at) * Quaternion(Vector3.BACK, 0.10 * sin(cat._stride * TAU) * walk))


static func _sew(cat: Node3D, list: String) -> Array:
	var neck: Dictionary = cat._made["neck"]
	var head := Node3D.new()
	var ring := Node3D.new()
	var hang := Node3D.new()
	var body := Node3D.new()
	for what in list.split(",", false):
		var parts := what.split("_", true, 1)
		var color: Array = Pal.pair_named(parts[1].to_upper()) if parts.size() > 1 else Pal.RED
		match parts[0]:
			"collar": _collar(cat, ring, color)
			"scarf": _scarf(cat, ring, hang, color)
			"tape": _tape(cat, ring, hang)
			"bowtie": _bowtie(cat, ring, color)
			"bow": _bow(head, color)
			"glasses": _glasses(head)
			"goggles": _goggles(head, color)
			"candyhat": _candy_hat(head)
			"nightcap": _nightcap(head, color)
			"shroomhat": _shroom_hat(head)
			"flower": _flower(head, color)
			"leaf": _leaf(head)
			"cap": _cap(head, color)
			"sailor": _sailor(head)
			"pirate": _pirate(head)  # (aarteet)
			"shawl": _shawl(cat, ring, hang, color)
			"whistle": _whistle(cat, ring, hang)
			"medal": _medal(cat, ring, hang)
			_:
				if not Clothes.wear(parts[0], cat, head, body, color, parts.size() > 1):
					push_warning("cat_gear.gd: nothing is called '%s'" % what)
	var cloth := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(), "bones": PackedInt32Array(),
			"weights": PackedFloat32Array(), "corners": PackedInt32Array(), "lit": PackedColorArray(), "shade": PackedColorArray()}
	_take(cloth, head, Transform3D(Basis.from_scale(Vector3.ONE * float(cat._made["numbers"]["head"])), cat._made["head_at"]), [[Shape.Bone.HEAD, 0, 0, 0], [1.0, 0.0, 0.0, 0.0]], {})
	if ring.get_child_count() > 0:
		var fur := _round(cat)
		_take(cloth, ring, Transform3D(neck["frame"], neck["at"]), [], fur)
	var hangs := hang.get_child_count() > 0
	if hangs:
		_take(cloth, hang, Transform3D(Basis.IDENTITY, _round(cat)["throat"]), [[cat._bones.get_bone_count(), 0, 0, 0], [1.0, 0.0, 0.0, 0.0]], {})
	_take(cloth, body, Transform3D.IDENTITY, [[Shape.Bone.WAIST, 0, 0, 0], [1.0, 0.0, 0.0, 0.0]], {})
	body.free()
	head.free()
	ring.free()
	hang.free()
	if (cloth["points"] as PackedVector3Array).is_empty():
		return [null, null, false]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = cloth["points"]
	arrays[Mesh.ARRAY_NORMAL] = cloth["normals"]
	arrays[Mesh.ARRAY_COLOR] = cloth["colors"]
	arrays[Mesh.ARRAY_BONES] = cloth["bones"]
	arrays[Mesh.ARRAY_WEIGHTS] = cloth["weights"]
	arrays[Mesh.ARRAY_INDEX] = cloth["corners"]
	var more := PackedFloat32Array()
	more.resize((cloth["points"] as PackedVector3Array).size() * 4)
	arrays[Mesh.ARRAY_CUSTOM0] = more
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], Shape.thinner(cloth["points"], cloth["normals"], cloth["colors"], cloth["corners"]), Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var paint := ShaderMaterial.new()
	paint.shader = Clay.SHADER
	(cloth["lit"] as PackedColorArray).resize(8)
	(cloth["shade"] as PackedColorArray).resize(8)
	paint.set_shader_parameter(&"lit_colors", cloth["lit"])
	paint.set_shader_parameter(&"shade_colors", cloth["shade"])
	return [mesh, paint, hangs]


## Adds all shapes under a node to the cloth. `by`: the bones that move them, and how much each. Without
## it (round the neck) a thing goes where the fur under it goes, and what is soft (the meta "soft") does
## so with every point of it. `here` is where the node is, seen from the ring round the neck.
static func _take(cloth: Dictionary, node: Node3D, at: Transform3D, by: Array, fur: Dictionary, here := Transform3D.IDENTITY) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var there: Transform3D = at * (child as Node3D).transform
		var on_ring: Transform3D = here * (child as Node3D).transform
		if child.has_meta("by"):
			by = child.get_meta("by")  # (each thing on the body says what moves it)
		_take(cloth, child, there, by, fur, on_ring)
		var shape := child as MeshInstance3D
		if shape == null or shape.mesh == null:
			continue
		var arrays: Array = (shape.mesh as PrimitiveMesh).get_mesh_arrays() if shape.mesh is PrimitiveMesh else shape.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var soft: bool = by.is_empty() and shape.has_meta("soft")
		var mine := by if not by.is_empty() else _mover(fur, on_ring * shape.mesh.get_aabb().get_center())
		var paint := _paint_of(cloth, shape.material_override)
		var each: Array = shape.get_meta("each", [])
		var color := Color(1.0 if paint == 0 else 0.0, 1.0 if paint == 1 else 0.0, 1.0 if paint == 2 else 0.0, 1.0 if paint == 3 else 0.0)
		var turned := there.basis.inverse().transposed()
		var first: int = cloth["points"].size()
		for i in points.size():
			cloth["points"].append(there * points[i])
			cloth["normals"].append((turned * normals[i]).normalized())
			cloth["colors"].append(color)
			if not each.is_empty():
				mine = each[i]
			elif soft:
				mine = _mover(fur, on_ring * points[i])
			for k in 4:
				cloth["bones"].append(mine[0][k])
				cloth["weights"].append(mine[1][k])
		if arrays[Mesh.ARRAY_INDEX] != null:
			for corner in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
				cloth["corners"].append(first + corner)
		else:
			for i in points.size():
				cloth["corners"].append(first + i)


## The bones that move the fur at this place (seen from the ring round the neck).
static func _mover(fur: Dictionary, at: Vector3) -> Array:
	var row := clampi(roundi((at.y / FUR_HIGH + 0.5) * (FUR_ROWS - 1)), 0, FUR_ROWS - 1)
	var mover: Array = fur["by"][row][posmod(roundi(atan2(at.x, -at.z) / TAU * FUR_ROUND), FUR_ROUND)]
	return mover


## Which of the (at most four) paints this material is. Nobody wears more colours than that at once,
## but if so, the nearest of those that are there will do.
static func _paint_of(cloth: Dictionary, material: Material) -> int:
	var lit := Color.WHITE
	var shade := Color.WHITE
	if material is ShaderMaterial:
		lit = material.get_shader_parameter("lit_color")
		shade = material.get_shader_parameter("shade_color")
	elif material is BaseMaterial3D:
		lit = material.emission if material.emission_enabled else material.albedo_color
		shade = lit
	var i: int = cloth["lit"].find(lit)
	if i < 0 and cloth["lit"].size() < 4:
		cloth["lit"].append(lit)
		cloth["shade"].append(shade)
		return cloth["lit"].size() - 1
	if i < 0:
		var best := INF
		for k in 4:
			var other: Color = cloth["lit"][k]
			var off := absf(other.r - lit.r) + absf(other.g - lit.g) + absf(other.b - lit.b)
			if off < best:
				best = off
				i = k
	return i


# ------------------------------------------------------------ round the neck

const FUR_ROWS := 7
const FUR_ROUND := 32
const FUR_HIGH := 0.072


## Where the fur is round the neck: rows from low on the neck to high, each beginning at the throat
## (-z) and going round by the right side, in the frame of the neck; and the bones that move it there.
static func _round(cat: Node3D) -> Dictionary:
	if cat._made.has("round"):
		return cat._made["round"]
	var neck: Dictionary = cat._made["neck"]
	var frame := Transform3D(neck["frame"], neck["at"])
	var arrays: Array = (cat._made["mesh"] as Mesh).surface_get_arrays(0)
	var skin: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / skin.size()
	var near := PackedInt32Array()
	for i in skin.size():
		if skin[i].distance_squared_to(frame.origin) < 0.13 * 0.13:
			near.append(i)
	var far: Array = []
	var by: Array = []
	for row in FUR_ROWS:
		var high := (float(row) / (FUR_ROWS - 1) - 0.5) * FUR_HIGH
		var line := PackedFloat32Array()
		var movers: Array = []
		for k in FUR_ROUND:
			var a := k * TAU / FUR_ROUND
			if k > FUR_ROUND / 2:
				# (both sides are the same)
				line.append(line[FUR_ROUND - k])
			var way := frame.basis * Vector3(sin(a), 0.0, -cos(a))
			var from := frame * Vector3(0.0, high, 0.0)
			if k <= FUR_ROUND / 2:
				line.append(minf(Shape._reach(cat._made["clay"], from, way, 0.06).distance_to(from), 0.135))
			var at := from + way * line[k]
			# What moves the skin round this place, near points more than those further off.
			var sum := {}
			for i in near:
				var off := skin[i].distance_squared_to(at)
				if off > 0.0020:
					continue
				var much := exp(-off / 0.00034)
				for w in each:
					var part := weights[i * each + w]
					if part > 0.0:
						var bone := bones[i * each + w]
						sum[bone] = float(sum.get(bone, 0.0)) + part * much
			if sum.is_empty():
				sum[Shape.Bone.NECK] = 1.0
			var order := sum.keys()
			order.sort_custom(func(x: int, y: int) -> bool: return sum[x] > sum[y])
			var whole := 0.0
			for w in mini(4, order.size()):
				whole += sum[order[w]]
			var ids := []
			var parts := []
			for w in 4:
				ids.append(order[w] if w < order.size() else 0)
				parts.append(float(sum[order[w]]) / whole if w < order.size() else 0.0)
			movers.append([ids, parts])
		far.append(line)
		by.append(movers)
	cat._made["round"] = {"far": far, "by": by}
	var throat := frame * (Vector3(0.0, -0.012, -_fur(cat, 0.0, -0.012) - 0.010))
	# How the breast goes on from there: 0 is straight down, and more is forward.
	var breast := -PI
	for long: float in [0.035, 0.055, 0.075]:
		var turn := 0.9
		while turn > -1.7 and Shape._feel(cat._made["clay"], throat + Vector3(0.0, -cos(turn), -sin(turn)) * long) > 0.004:
			turn -= 0.05
		breast = maxf(breast, turn)
	cat._made["round"].merge({"throat": throat, "breast": breast})
	return cat._made["round"]


## How far the fur is from the middle of the neck, at an angle (0 is the throat) and a height.
static func _fur(cat: Node3D, a: float, high: float) -> float:
	var far: Array = _round(cat)["far"]
	var y := clampf((high / FUR_HIGH + 0.5) * (FUR_ROWS - 1), 0.0, FUR_ROWS - 1.001)
	var x := fposmod(a / TAU * FUR_ROUND, FUR_ROUND)
	var i := int(x)
	var low := lerpf(far[int(y)][i], far[int(y)][(i + 1) % FUR_ROUND], x - i)
	var up := lerpf(far[int(y) + 1][i], far[int(y) + 1][(i + 1) % FUR_ROUND], x - i)
	return lerpf(low, up, y - int(y))


## A band that lies on the fur round the neck: how thick it is and how high. `front` and `back` lift it
## there, `lumpy` is for things that are knitted or tied, `off` begins it further out.
static func _band(cat: Node3D, ring: Node3D, color: Array, thick: float, high: float, front := 0.0, back := 0.0, lumpy := 0.0, off := 0.0) -> void:
	const AROUND := 32
	const OVER := 6
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	for k in AROUND:
		var a := k * TAU / AROUND
		var way := Vector3(sin(a), 0.0, -cos(a))
		var level := lerpf(back, front, 0.5 + 0.5 * cos(a))
		var fat := 1.0 + lumpy * (0.6 * sin(a * 5.0 + 0.7) + 0.4 * sin(a * 8.0 + 2.0))
		for j in OVER + 1:
			var turn := lerpf(-1.9, 1.9, float(j) / OVER)
			var y := level + high * 0.5 * sin(turn) * fat / sin(1.57)
			var out := off + thick * (cos(turn) + 0.10) / 1.10 * fat
			points.append(way * (_fur(cat, a, y) + out) + Vector3(0.0, y, 0.0))
			normals.append((way * cos(turn) * high * 0.5 + Vector3(0.0, sin(turn) * thick, 0.0)).normalized())
	for k in AROUND:
		for j in OVER:
			var here := k * (OVER + 1) + j
			var next := ((k + 1) % AROUND) * (OVER + 1) + j
			corners.append_array([here, next, here + 1, next, next + 1, here + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var band := MeshInstance3D.new()
	band.mesh = mesh
	band.material_override = Mat.pair(color)
	band.set_meta("soft", true)
	ring.add_child(band)


## A place just outside the fur at the throat, `side` radians to its right.
static func _throat(cat: Node3D, high: float, side := 0.0, off := 0.0) -> Vector3:
	return Vector3(sin(side), 0.0, -cos(side)) * (_fur(cat, side, high) + off) + Vector3(0.0, high, 0.0)


static func _collar(cat: Node3D, ring: Node3D, color: Array) -> void:
	_band(cat, ring, color, 0.0075, 0.016, -0.004, 0.004)
	var front := _throat(cat, -0.016, 0.0, 0.012)
	var brass := Mat.pair(BRASS)
	Build.sphere(ring, 0.0185, brass, front, Vector3.ONE, 12)
	Build.box(ring, Vector3(0.022, 0.003, 0.004), Mat.pair(Pal.DARK), front + Vector3(0.0, -0.005, -0.0165))


## A knitted scarf, twice round the neck and tied at one side, with fringes.
static func _scarf(cat: Node3D, ring: Node3D, hang: Node3D, color: Array) -> void:
	_band(cat, ring, color, 0.0150, 0.032, -0.014, -0.002, 0.07)
	_band(cat, ring, color, 0.0150, 0.028, 0.006, 0.016, 0.07, 0.001)
	var red := Mat.pair(color)
	Build.sphere(hang, 0.0185, red, Vector3(0.012, 0.004, 0.0), Vector3(1.0, 1.10, 0.80), 10)
	var light := Mat.pair([(color[0] as Color).lerp(Pal.CREAM[0], 0.8), (color[1] as Color).lerp(Pal.CREAM[1], 0.8)])
	for one: Array in [[0.002, 0.090, 0.021, 0.0], [0.030, 0.066, 0.0195, 0.004]]:
		var x: float = one[0]
		var long: float = one[1]
		Build.rope(hang, [Vector3(0.012, 0.004, -0.002), Vector3(lerpf(0.012, x, 0.7), -0.028, -0.004 + one[3]), Vector3(x, -long, -0.001 + one[3])], [0.012, float(one[2]) * 0.90, one[2]], red, 8, 3, 0.36)
		for k in 4:
			Build.sphere(hang, 0.0055, light, Vector3(x + (k - 1.5) * 0.0098, -long - 0.008, -0.001 + one[3]), Vector3(0.75, 2.0, 0.75), 6)


## A tape measure round the neck of the one who sells clothes.
static func _tape(cat: Node3D, ring: Node3D, hang: Node3D) -> void:
	_band(cat, ring, Pal.YELLOW, 0.006, 0.020, -0.004, 0.006)
	var yellow := Mat.pair(Pal.YELLOW)
	var dark := Mat.pair(Pal.DARK)
	for side: float in [-1.0, 1.0]:
		var long := 0.095 if side > 0.0 else 0.072
		Build.box(hang, Vector3(0.019, long, 0.004), yellow, Vector3(0.020 * side, 0.006 - long * 0.5, 0.004), Vector3(0.0, -14.0 * side, 5.0 * side))
		for k in 4 if side > 0.0 else 3:
			Build.box(hang, Vector3(0.011, 0.003, 0.003), dark, Vector3(0.0215 * side + 0.002 * k * side, -0.016 - 0.019 * k, 0.0012), Vector3(0.0, -14.0 * side, 5.0 * side))


## A big warm shawl, crossed before the breast, with fringes.
static func _shawl(cat: Node3D, ring: Node3D, hang: Node3D, color: Array) -> void:
	_band(cat, ring, color, 0.0130, 0.040, -0.026, -0.018, 0.03, 0.001)
	_band(cat, ring, color, 0.0130, 0.034, -0.002, 0.012, 0.03)
	var cloth := Mat.pair(color)
	var light := Mat.pair(Pal.CREAM)
	for side: float in [-1.0, 1.0]:
		Build.rope(hang, [Vector3(-0.012 * side, 0.012, 0.0), Vector3(0.010 * side, -0.022, -0.003 - 0.003 * side), Vector3(0.026 * side, -0.066, -0.003 * side)], [0.018, 0.029, 0.030], cloth, 8, 3, 0.30)
		for k in 5:
			Build.sphere(hang, 0.0050, light, Vector3(0.026 * side + (k - 2) * 0.0110, -0.073, -0.003 * side), Vector3(0.8, 2.2, 0.8), 6)


## A whistle on a string, for the lifeguard and the judge.
static func _whistle(cat: Node3D, ring: Node3D, hang: Node3D) -> void:
	_band(cat, ring, Pal.YELLOW, 0.0045, 0.007, -0.008, 0.004)
	Build.rope(hang, [Vector3(0.0, 0.006, 0.0), Vector3(0.0, -0.022, 0.0)], [0.003, 0.003], Mat.pair(Pal.YELLOW), 5, 1)
	Build.cylinder(hang, 0.0125, 0.0125, 0.015, Mat.pair(Pal.RED), Vector3(0.0, -0.034, -0.002), Vector3(0.0, 0.0, 90.0), 12)
	Build.box(hang, Vector3(0.012, 0.009, 0.024), Mat.pair(Pal.RED), Vector3(0.0, -0.026, -0.016))


## The winner's medal.
static func _medal(cat: Node3D, ring: Node3D, hang: Node3D) -> void:
	_band(cat, ring, Pal.DENIM, 0.0045, 0.013, -0.008, 0.004)
	Build.box(hang, Vector3(0.015, 0.034, 0.003), Mat.pair(Pal.DENIM), Vector3(0.0, -0.010, 0.0))
	Build.cylinder(hang, 0.0205, 0.0205, 0.006, Mat.pair(BRASS), Vector3(0.0, -0.042, -0.001), Vector3(90.0, 0.0, 0.0), 18)
	Build.plate(hang, Build.star(5, 0.012, 0.0055), 0.003, Mat.pair(Pal.WHITE), Vector3(0.0, -0.042, -0.005), Vector3.ZERO, 0.0006)


static func _bowtie(cat: Node3D, ring: Node3D, color: Array) -> void:
	_band(cat, ring, color, 0.0060, 0.013, -0.003, 0.004)
	_knot(ring, color, _throat(cat, -0.010, 0.0, 0.015), 1.1)


## Two loops and a knot.
static func _knot(parent: Node3D, color: Array, at: Vector3, size: float) -> Node3D:
	var bow := Build.pivot(parent, at)
	for side: float in [-1.0, 1.0]:
		Build.sphere(bow, 0.026 * size, Mat.pair(color), Vector3(0.027 * side, 0.0, 0.0) * size, Vector3(1.0, 0.78, 0.42), 10)
	Build.sphere(bow, 0.012 * size, Mat.pair(color), Vector3(0.0, 0.0, -0.006) * size, Vector3.ONE, 8)
	return bow


static func _bow(head: Node3D, color: Array) -> void:
	var bow := _knot(head, color, Vector3(0.058, 0.094, -0.034), 1.25)
	bow.rotation_degrees = Vector3(0.0, -14.0, -24.0)


## Round glasses low on the nose.
static func _glasses(head: Node3D) -> void:
	var rim := Mat.pair(BRASS)
	for side: float in [-1.0, 1.0]:
		Build.torus(head, 0.0325, 0.0375, rim, Vector3(0.047 * side, -0.010, -0.106), Vector3(90.0, 0.0, 0.0)).rotation_degrees.y = -20.0 * side
		Build.box(head, Vector3(0.004, 0.004, 0.056), rim, Vector3(0.0915 * side, -0.004, -0.066), Vector3(0.0, 17.0 * side, 0.0))
	Build.box(head, Vector3(0.022, 0.004, 0.004), rim, Vector3(0.0, -0.002, -0.116))


## Goggles pushed up on the forehead.
static func _goggles(head: Node3D, color: Array) -> void:
	var top := Build.pivot(head, Vector3.ZERO, Vector3(34.0, 0.0, 0.0))
	var strap := Build.torus(top, 0.98, 1.05, Mat.pair(Pal.DARK), Vector3(0.0, 0.010, -0.002))
	strap.scale = Vector3(0.1085, 0.26, 0.096)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(0.030 * side, 0.012, -0.096)
		Build.cylinder(top, 0.027, 0.030, 0.020, Mat.pair(color), at, Vector3(-90.0, 0.0, 0.0), 14)
		Build.cylinder(top, 0.021, 0.021, 0.006, Mat.pair([Color("bfe9ee"), Color("8cc3cf")]), at + Vector3(0.0, 0.0, -0.010), Vector3(-90.0, 0.0, 0.0), 14)


## A folded paper hat with red stripes, for selling sweets.
static func _candy_hat(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.088, -0.026), Vector3(-10.0, 0.0, 0.0))
	hat.scale = Vector3.ONE * 1.25
	for k in 5:
		Build.box(hat, Vector3(0.0156, 0.046 - 0.004 * absf(k - 2.0), 0.056), Mat.pair(Pal.RED if k % 2 == 1 else Pal.WHITE), Vector3((k - 2) * 0.0156, 0.018, 0.0))
	Build.box(hat, Vector3(0.086, 0.014, 0.064), Mat.pair(Pal.WHITE), Vector3(0.0, 0.002, 0.0))


## A soft nightcap that hangs to one side, with a star at its end.
static func _nightcap(head: Node3D, color: Array) -> void:
	Build.lathe(head, [Vector3(0.0, 0.066, 0.0), Vector3(0.020, 0.060, 0.0), Vector3(0.040, 0.036, 0.0), Vector3(0.052, 0.006, 0.0)], Mat.pair(color), Vector3(0.0, 0.080, -0.004), Vector3(0.0, 0.0, 0.0), 16)
	Build.torus(head, 0.044, 0.060, Mat.pair(Pal.WHITE), Vector3(0.0, 0.084, -0.004))
	Build.rope(head, [Vector3(0.0, 0.130, -0.004), Vector3(0.040, 0.152, 0.004), Vector3(0.082, 0.138, 0.012), Vector3(0.112, 0.092, 0.014)], [0.026, 0.022, 0.016, 0.009], Mat.pair(color), 8, 3)
	Build.plate(head, Build.star(5, 0.021, 0.010), 0.012, Mat.glow(Pal.GOLD), Vector3(0.116, 0.072, 0.010), Vector3.ZERO, 0.004)


## A mushroom on its head.
static func _shroom_hat(head: Node3D) -> void:
	var cap := Mat.pair([Color("ef476f"), Color("b83a68")])
	var hat := Build.pivot(head, Vector3(0.0, 0.092, -0.004), Vector3(-6.0, 0.0, 0.0))
	Build.cylinder(hat, 0.026, 0.032, 0.030, Mat.pair(Pal.WHITE), Vector3(0.0, 0.002, 0.0), Vector3.ZERO, 12)
	Build.lathe(hat, [Vector3(0.0, 0.066, 0.0), Vector3(0.026, 0.061, 0.0), Vector3(0.050, 0.044, 0.0), Vector3(0.064, 0.020, 0.0), Vector3(0.060, 0.011, 0.0), Vector3(0.030, 0.014, 0.0)], cap, Vector3.ZERO, Vector3.ZERO, 18)
	for spot: Array in [[Vector3(0.0, 0.054, -0.034), 0.0125], [Vector3(0.040, 0.044, -0.018), 0.010], [Vector3(-0.040, 0.046, -0.014), 0.011], [Vector3(0.006, 0.062, 0.018), 0.011],
			[Vector3(-0.030, 0.048, 0.030), 0.009], [Vector3(0.038, 0.044, 0.026), 0.009]]:
		Build.sphere(hat, spot[1], Mat.pair(Pal.WHITE), spot[0], Vector3(1.0, 0.7, 1.0), 8)


## A big flower by one ear.
static func _flower(head: Node3D, color: Array) -> void:
	var flower := Build.pivot(head, Vector3(0.060, 0.076, -0.054), Vector3(-58.0, 0.0, -24.0))
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(flower, 0.018, Mat.pair(color), Vector3(sin(a) * 0.020, 0.004, cos(a) * 0.020), Vector3(1.0, 0.4, 1.0), 8)
	Build.sphere(flower, 0.0105, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.009, 0.0), Vector3.ONE, 8)
	for side: float in [-1.0, 1.0]:
		Build.sphere(flower, 0.018, Mat.pair(Pal.LEAF), Vector3(0.026 * side, -0.004, 0.026), Vector3(0.8, 0.25, 1.4), 8)


## Two fresh leaves on a stalk, for the gardener.
static func _leaf(head: Node3D) -> void:
	var stalk := Build.pivot(head, Vector3(0.0, 0.090, -0.016))
	Build.rope(stalk, [Vector3(0.0, -0.006, 0.0), Vector3(0.002, 0.022, -0.002), Vector3(0.0, 0.040, -0.004)], [0.005, 0.004, 0.003], Mat.pair(Pal.LEAF), 6, 2)
	for side: float in [-1.0, 1.0]:
		var leaf := Build.sphere(stalk, 0.024, Mat.pair(Pal.GRASS), Vector3(0.024 * side, 0.050, -0.004), Vector3(1.25, 0.28, 0.75), 10)
		leaf.rotation_degrees = Vector3(0.0, 0.0, 24.0 * side)


## The cap of an engine driver.
static func _cap(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.014), Vector3(-9.0, 0.0, 0.0))
	Build.cylinder(hat, 0.050, 0.052, 0.022, Mat.pair(color), Vector3(0.0, 0.006, 0.0), Vector3.ZERO, 18)
	Build.lathe(hat, [Vector3(0.0, 0.040, 0.0), Vector3(0.040, 0.037, 0.0), Vector3(0.060, 0.028, 0.0), Vector3(0.050, 0.016, 0.0)], Mat.pair(color), Vector3.ZERO, Vector3.ZERO, 18)
	var peak := Build.cylinder(hat, 0.044, 0.048, 0.006, Mat.pair(Pal.DARK), Vector3(0.0, -0.002, -0.030), Vector3(-14.0, 0.0, 0.0), 16)
	peak.scale = Vector3(1.0, 1.0, 0.85)
	Build.sphere(hat, 0.0095, Mat.pair(BRASS), Vector3(0.0, 0.016, -0.052), Vector3(1.0, 1.0, 0.5), 8)


## The round white hat of a sailor, with a ribbon.
static func _sailor(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.008), Vector3(-6.0, 0.0, 8.0))
	Build.cylinder(hat, 0.050, 0.048, 0.020, Mat.pair(NAVY), Vector3(0.0, 0.006, 0.0), Vector3.ZERO, 18)
	Build.lathe(hat, [Vector3(0.0, 0.046, 0.0), Vector3(0.038, 0.043, 0.0), Vector3(0.063, 0.032, 0.0), Vector3(0.060, 0.022, 0.0), Vector3(0.048, 0.016, 0.0)], Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3.ZERO, 18)
	Build.sphere(hat, 0.012, Mat.pair(Pal.RED), Vector3(0.0, 0.050, 0.0), Vector3(1.0, 0.8, 1.0), 10)
	for side: float in [-1.0, 1.0]:
		Build.rope(hat, [Vector3(0.008 * side, 0.004, 0.048), Vector3(0.014 * side, -0.016, 0.066), Vector3(0.020 * side, -0.044, 0.074)], [0.006, 0.009, 0.010], Mat.pair(NAVY), 6, 3, 0.35)


## (aarteet) The hat of a sea captain: its brim is turned up before and behind, with a fish bone on it and a feather.
static func _pirate(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.088, -0.006), Vector3(-7.0, 0.0, 5.0))
	var felt := Mat.pair([Color("5f4668"), Color("3f2d49")])
	var gold := Mat.pair(BRASS)
	Build.lathe(hat, [Vector3(0.0, 0.066, 0.0), Vector3(0.026, 0.062, 0.0), Vector3(0.046, 0.044, 0.0), Vector3(0.054, 0.010, 0.0), Vector3(0.050, -0.004, 0.0)], felt, Vector3.ZERO, Vector3.ZERO, 18)
	for side: float in [-1.0, 1.0]:
		# (Broad at the sides and highest in the middle; the edge is a golden cord.)
		var edge := []
		for k in 13:
			var t := k / 6.0 - 1.0
			edge.append(Vector2(0.104 * t, 0.018 + 0.062 * pow(cos(t * PI * 0.5), 0.8) - 0.004 * absf(t)))
		var outline := edge.duplicate()
		for k in 9:
			var t := 1.0 - k / 4.0
			outline.append(Vector2(0.094 * t, -0.008 + 0.010 * t * t))
		var tilt := -14.0 * side
		var at := Vector3(0.0, 0.0, 0.043 * side)
		Build.plate(hat, outline, 0.010, felt, at, Vector3(-tilt, 0.0, 0.0), 0.003)
		var cord := []
		for point: Vector2 in edge:
			cord.append(at + Basis(Vector3.RIGHT, deg_to_rad(-tilt)) * Vector3(point.x, point.y, 0.0))
		var thick := []
		for k in cord.size():
			thick.append(0.0042)
		Build.rope(hat, cord, thick, gold, 6, 2)
	var front := Build.pivot(hat, Vector3(0.0, 0.034, -0.0585), Vector3(-14.0, 0.0, 0.0))
	var bone := Mat.pair(Pal.WHITE)
	Build.sphere(front, 0.0125, bone, Vector3(0.026, 0.002, 0.0), Vector3(1.15, 1.0, 0.40), 10)
	Build.rope(front, [Vector3(0.018, 0.002, 0.0), Vector3(-0.028, 0.000, 0.0)], [0.0034, 0.0030], bone, 6, 1)
	for k in 3:
		var x := 0.006 - k * 0.0115
		var high := 0.0125 - k * 0.0022
		Build.rope(front, [Vector3(x - 0.003, high, 0.0), Vector3(x, 0.0, -0.001), Vector3(x - 0.003, -high, 0.0)], [0.0026, 0.0032, 0.0026], bone, 6, 1)
	for side: float in [-1.0, 1.0]:
		Build.rope(front, [Vector3(-0.026, 0.0, 0.0), Vector3(-0.038, 0.011 * side, 0.0)], [0.0030, 0.0042], bone, 6, 1)
	Build.sphere(front, 0.0026, felt, Vector3(0.030, 0.004, -0.0045), Vector3.ONE, 6)
	Build.rope(hat, [Vector3(-0.050, 0.020, 0.026), Vector3(-0.074, 0.070, 0.034), Vector3(-0.112, 0.088, 0.048), Vector3(-0.146, 0.066, 0.056)], [0.006, 0.016, 0.017, 0.004], Mat.pair(Pal.RED), 8, 4, 0.45)
