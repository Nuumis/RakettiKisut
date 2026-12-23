extends RefCounted
## What everything costs, and the far shapes of the planets (area kevennys). See stage() for the words.


func run(dev: Node, space: Node) -> void:
	var tree := dev.get_tree()
	for i in 20:
		await tree.process_frame
	var there := true
	var alike := true
	var hidden := true
	for k in space.lands.size():
		var land: Node3D = space.lands[k]
		var far: MeshInstance3D = space.fars[k]
		there = there and far != null and far.mesh.get_surface_count() == 1
		if far == null:
			continue
		alike = alike and far.global_position.is_equal_approx(land.global_position) and far.basis.is_equal_approx(land.basis)
		hidden = hidden and (land.visible != far.visible) and land.visible == (land == space.home)
	dev._check(there, "every planet has a far shape, one draw each (--fars makes them)")
	dev._check(alike, "they stand where the real ones stand")
	dev._check(hidden, "from the village square one sees only the far shapes of the others")
	# A camera that flies to one of them and away again.
	var camera := Camera3D.new()
	space.add_child(camera)
	camera.current = true
	var land: Node3D = space.lands[2]
	var far: MeshInstance3D = space.fars[2]
	var seen_all := true
	var changed := []
	for step in 260:
		var away: float = 330.0 - step if step < 130 else 200.0 + (step - 130)
		camera.position = land.position + Vector3(0, 0, away)
		await tree.process_frame
		seen_all = seen_all and (land.visible or far.visible) and (land.visible or far.here == 1.0)
		if changed.is_empty() or changed[-1][1] != far.real:
			changed.append([away, far.real])
	dev._check(seen_all, "there is never nothing to see where a planet is")
	dev._check(changed.size() == 3 and absf(changed[1][0] - space.REAL_WITHIN) < 3.0 and absf(changed[2][0] - space.FAR_BEYOND) < 3.0,
			"it becomes the real planet when she is near and the far shape again when she leaves %s" % [changed])
	for i in 80:
		await tree.process_frame
	dev._check(far.visible and not land.visible, "and then the real one is not drawn")
	camera.free()
	# She moves to another planet: everything is moved, and the far shapes with it.
	space._change_planet(land)
	for i in 80:
		await tree.process_frame
	alike = true
	for k in space.lands.size():
		alike = alike and space.fars[k].global_position.is_equal_approx(space.lands[k].global_position)
	dev._check(alike and land.visible and not far.visible, "on another planet they still stand in their places")
	space._change_planet(space.home)
	for i in 80:
		await tree.process_frame
	dev._check(space.home.visible and not space.fars[0].visible, "and home is home again")


## For pictures: --stage=kevennys:WORD
##   eye-N-D        a camera of its own D metres from the middle of planet N, on the side of the planet she is on
##   frames-S       watch for S seconds and print every picture that took over 25 ms; with a picture of the flight each second
##   casters        what casts the most triangles of shadow within 45 m
##   sun-0, sun-1, sun-near-M    no shadows; the usual ones; shadows only to M metres
##   kinds-N        what planet N shows from far away: triangles for each shader
##   draws          what the view is made of: draws and triangles of each part of the planet before the camera
func stage(dev: Node, space: Node, word: String) -> void:
	var parts := word.split("-")
	match parts[0]:
		"eye":
			var land: Node3D = space.lands[int(parts[1]) - 1]
			var camera: Camera3D = space.rig.camera
			var from: Vector3 = (space.here.position - land.position).normalized()
			if land == space.here:
				from = Vector3(0.62, -0.55, 0.56).normalized()
			space.rig.process_mode = Node.PROCESS_MODE_DISABLED
			camera.top_level = true
			var at: Vector3 = land.position + from * float(parts[2])
			camera.global_transform = Transform3D(Basis(), at).looking_at(land.position, Vector3.UP if absf(from.y) < 0.95 else Vector3.RIGHT)
			if parts.size() > 3:
				camera.fov = float(parts[3])
			await dev.get_tree().create_timer(0.6).timeout
		"casters":
			var heavy := {}
			for it in space.find_children("*", "GeometryInstance3D", true, false):
				var shape := _mesh_of(it)
				if shape == null or it.cast_shadow == 0 or not it.is_visible_in_tree():
					continue
				var box: AABB = it.global_transform * it.get_aabb()
				var far: float = (box.get_center() - space.rig.camera.global_position).length() - box.size.length() * 0.5
				if far < 45.0 and not (it.visibility_range_end > 0.0 and far > it.visibility_range_end):
					var path := String(space.get_path_to(it)).split("/")
					var part := "/".join(path.slice(0, 3)) + " " + shape.resource_path.get_file()
					heavy[part] = heavy.get(part, 0) + _size(shape) * _copies(it)
			var order := heavy.keys()
			order.sort_custom(func(a: String, b: String) -> bool: return heavy[a] > heavy[b])
			for part: String in order.slice(0, 22):
				print("shot: casts %4d k  %s" % [heavy[part] / 1000, part])
		"sun":
			space._sun.shadow_enabled = parts[1] != "0"
			space._sun.directional_shadow_max_distance = float(parts[2]) if parts.size() > 2 else 42.0 if Controls.light else 70.0
			await dev.get_tree().create_timer(0.3).timeout
		"frames":
			var began := Time.get_ticks_msec()
			var last := Time.get_ticks_usec()
			var all: Array[float] = []
			var pictures := 0
			while Time.get_ticks_msec() - began < float(parts[1]) * 1000.0:
				await dev.get_tree().process_frame
				var now := Time.get_ticks_usec()
				all.append((now - last) / 1000.0)
				if now - last > 25000:
					print("shot: %5.1f s: a picture took %3d ms  (%s, %.0f m up)" % [(Time.get_ticks_msec() - began) / 1000.0, (now - last) / 1000,
							space.here.name, space.here.planet.high(space.rig.camera.global_position)])
				if parts.size() > 2 and Time.get_ticks_msec() - began > pictures * int(parts[2]):
					dev.get_viewport().get_texture().get_image().save_png("E:/RakettiKisut/build/kehitys/kuvat/kevennys/f_%02d.png" % pictures)
					pictures += 1
				last = Time.get_ticks_usec()
			all.sort()
			print("shot: %d pictures, the middle one %.1f ms, one in a hundred over %.1f ms, built: %s" % [all.size(), all[all.size() / 2], all[all.size() * 99 / 100],
					space.lands.filter(func(one: Node) -> bool: return one.built).map(func(one: Node) -> String: return one.name)])
		"kinds":
			_kinds(space.lands[int(parts[1]) - 1])
		"draws":
			_draws(space)


static func _size(shape: Mesh) -> int:
	var many := 0
	for k in shape.get_surface_count():
		var indices: int = shape.surface_get_array_index_len(k) if shape is ArrayMesh else 0
		if shape is ArrayMesh:
			many += (indices if indices > 0 else shape.surface_get_array_len(k)) / 3
		else:
			var arrays := shape.surface_get_arrays(k)
			many += (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return many


static func _mesh_of(it: GeometryInstance3D) -> Mesh:
	if it is MultiMeshInstance3D:
		return it.multimesh.mesh if it.multimesh != null else null
	return it.mesh if it is MeshInstance3D else null


static func _copies(it: GeometryInstance3D) -> int:
	if it is MultiMeshInstance3D:
		return it.multimesh.visible_instance_count if it.multimesh.visible_instance_count >= 0 else it.multimesh.instance_count
	return 1


func _kinds(land: Node3D) -> void:
	var sums := {}
	for it in land.find_children("*", "GeometryInstance3D", true, false):
		if not it.is_visible_in_tree() or it.visibility_range_end > 0.0 and it.visibility_range_end < 260.0:
			continue
		var shape := _mesh_of(it)
		if shape == null:
			_add(sums, it.get_class(), 0, "")
			continue
		var tris := _size(shape) * _copies(it) / maxi(shape.get_surface_count(), 1)
		for k in shape.get_surface_count():
			var mat: Material = it.material_override
			if mat == null and it is MeshInstance3D:
				mat = it.get_surface_override_material(k)
			if mat == null:
				mat = shape.surface_get_material(k)
			var kind := "none"
			if mat is ShaderMaterial:
				kind = mat.shader.resource_path.get_file() if mat.shader.resource_path != "" else "code"
			elif mat != null:
				kind = mat.get_class()
			_add(sums, kind, tris, it.name)
	for key in sums:
		print("shot: ", land.name, "  ", key, "  ", sums[key])


static func _add(sums: Dictionary, key: String, many: int, what: String) -> void:
	var was: Array = sums.get(key, [0, 0, ""])
	sums[key] = [was[0] + 1, was[1] + many, was[2] if was[2] != "" else what]


func _draws(space: Node) -> void:
	var eye: Camera3D = space.rig.camera
	var planes := eye.get_frustum()
	var heavy := {}
	for it in space.find_children("*", "GeometryInstance3D", true, false):
		var shape := _mesh_of(it)
		if shape == null or not it.is_visible_in_tree():
			continue
		var box: AABB = it.global_transform * it.get_aabb()
		var far: float = box.get_center().distance_to(eye.global_position)
		if it.visibility_range_end > 0.0 and far > it.visibility_range_end:
			continue
		if planes.any(func(p: Plane) -> bool: return p.distance_to(box.get_support(-p.normal)) > 0.0):
			continue
		var path := String(space.get_path_to(it)).split("/")
		var part := "/".join(path.slice(0, 3 if path[0] == "World" else 1))
		var sum: Array = heavy.get(part, [0, 0, 0, 0.0])
		heavy[part] = [sum[0] + shape.get_surface_count(), sum[1] + _size(shape) * _copies(it), sum[2] + int(it.cast_shadow != 0), maxf(sum[3], far)]
	var order := heavy.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return heavy[a][0] > heavy[b][0])
	for part: String in order.slice(0, 45):
		print("shot: %4d draws %6d k  %3d shadow  to %3d m  %s" % [heavy[part][0], heavy[part][1] / 1000, heavy[part][2], heavy[part][3], part])
