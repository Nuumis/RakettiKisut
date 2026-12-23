extends Node3D
## (Tupa.) What she remembers of her picnics: over the sofa hang the photographs, one frame for each of the twelve
## places, and before the sofa stands a low table with the album ("Retkikirja") and a vase for her flowers.
## A place where she has not been yet is there as a pale drawing, waiting. Where she has met everybody a golden paw is on it.
##
## The pictures: Picnic.photo(place). They are all drawn onto one big sheet, once, when something is new, so that
## the twelve frames and the album are one draw. The vase: Game.extra["vase"] = [seed, ...], one for each bunch in it.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")
const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Picnic := preload("res://scripts/picnic.gd")
const Guests := preload("res://scripts/picnic/guests.gd")
const PHOTO := preload("res://shaders/home_photo.gdshader")

const WOOD := [Color("9a643f"), Color("6b432f")]
const PALE := [Color("c9955f"), Color("966642")]
## The frames over the sofa: [place, across and up from the middle of the bunch, width, how it hangs, which paint].
const FRAMES := [
	["meadow", Vector2(0.0, 0.0), 0.66, 0.0, 0], ["home", Vector2(-0.575, 0.150), 0.40, 0.012, 1], ["park", Vector2(-0.575, -0.165), 0.40, -0.014, 2],
	["lake", Vector2(0.575, 0.150), 0.40, -0.010, 3], ["farm", Vector2(0.575, -0.165), 0.40, 0.016, 4], ["village", Vector2(-0.470, 0.470), 0.41, -0.016, 4],
	["spruces", Vector2(0.0, 0.415), 0.42, 0.010, 5], ["birches", Vector2(0.470, 0.470), 0.41, 0.012, 1], ["playground", Vector2(-0.470, -0.485), 0.41, 0.014, 3],
	["mill", Vector2(0.0, -0.435), 0.42, -0.008, 5], ["magic", Vector2(0.470, -0.485), 0.41, -0.012, 2], ["night", Vector2(0.0, 0.735), 0.36, -0.014, 0],
]
const HIGH := 0.625        # of a picture, for each metre of its width
## The big sheet: the first picture is twice as wide as the others, which lie beside and under it.
const SHEET := Vector2i(1024, 640)
const CELL := Vector2(256.0, 160.0)
const MOST := 3            # bunches in the vase

var room
var _at := Transform3D.IDENTITY      # the middle of the frames on the wall
var _table := Transform3D.IDENTITY   # the middle of the top of the table, its front toward the front door
var _sheet: SubViewport
var _drawing: Drawing
var _look := ShaderMaterial.new()
var _album: MeshInstance3D
var _seen := -1
var _since := 0.0
var _flowers: MeshInstance3D
var _vase := Transform3D.IDENTITY
var _bunch: Node3D
var _springs := 9.0


## `wall`: which wall, `u`, `up`: the middle of the big frame on it; `table`: where the table stands.
func set_up(wall: int, u: float, up: float, table: Transform3D) -> void:
	_at = room.on_wall(wall, u, up, 0.016)
	_look.shader = PHOTO
	_paint_frames(room.paint)
	_make_sheet()
	var pictures := _quads(FRAMES.map(func(frame: Array) -> Array:
		return [frame[0], _place(frame) * Transform3D(Basis(), Vector3(0.0, 0.0, 0.012)), frame[2]]))
	add_child(pictures)
	room.note_loose(pictures, wall)
	_table = table
	room.paint.group = room.STAYS
	_paint_table(room.paint)
	_album = null
	_show_flowers()


func _place(frame: Array) -> Transform3D:
	return _at * Transform3D(Basis(Vector3.BACK, frame[3]), Vector3(frame[1].x, frame[1].y, 0.0))


## Where a picture is on the sheet, from 0 to 1.
static func _on_sheet(place: String) -> Rect2:
	var k := 0
	for frame: Array in FRAMES:
		if frame[0] == place:
			break
		k += 1
	var cell := Rect2(Vector2.ZERO, CELL * 2.0)
	if k > 0 and k < 5:
		cell = Rect2(Vector2(2 + (k - 1) % 2, (k - 1) / 2) * CELL, CELL)
	elif k >= 5:
		cell = Rect2(Vector2((k - 5) % 4, 2 + (k - 5) / 4) * CELL, CELL)
	return cell


func _paint_frames(p: Paint) -> void:
	var colors := [Join.BRASS, Join.VELVET, WOOD, Pal.CLOTH["SKY"], PALE, Pal.LEAF]
	for frame: Array in FRAMES:
		var wide: float = frame[2]
		var tall := wide * HIGH
		var at := _place(frame)
		var out := 0.018 + wide * 0.030
		var paints: Array = colors[frame[4]]
		p.add(Paint.block(Vector3(wide + out, tall + out, 0.014), 0.003), at, Join.LINEN)
		var line := []
		for c: Vector2 in [Vector2(-0.5, 0.0), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5), Vector2(-0.5, 0.0)]:
			line.append(at * Vector3(c.x * (wide + out), c.y * (tall + out), 0.012))
		p.add(Paint.bar(line, out, 0.036, _at.basis.z, 0.010, 0), Transform3D.IDENTITY, paints, 0.5)
		# The string and the nail it hangs from.
		var top := Vector3(0.0, tall * 0.5 + out + 0.035, 0.004)
		for side: float in [-1.0, 1.0]:
			p.add(Paint.tube([at * Vector3(side * wide * 0.16, tall * 0.5 + out * 0.8, 0.004), at * top], 0.0028, 4, 1), Transform3D.IDENTITY, [Color("8a6a50"), Color("5e4638")])
		p.add(Paint.ball(0.0085, 7, 5), at * Transform3D(Basis(), top), Join.BRASS)


## Flat pictures from the sheet, in one mesh: [[place, where its middle is, how wide], ...].
func _quads(list: Array) -> MeshInstance3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var corners := PackedInt32Array()
	for one: Array in list:
		var on := _on_sheet(one[0])
		var at: Transform3D = one[1]
		var first := points.size()
		for c: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]:
			points.append(at * Vector3((c.x - 0.5) * one[2], (0.5 - c.y) * one[2] * HIGH, 0.0))
			normals.append(at.basis.z.normalized())
			uvs.append((on.position + on.size * c) / Vector2(SHEET))
		corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var it := MeshInstance3D.new()
	it.mesh = mesh
	it.material_override = _look
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.layers = 1 << room.layer_bit()
	return it


# ------------------------------------------------------------ the sheet

func _make_sheet() -> void:
	_sheet = SubViewport.new()
	_sheet.size = SHEET
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	_drawing = Drawing.new()
	_drawing.size = Vector2(SHEET)
	_drawing.where = _on_sheet
	_sheet.add_child(_drawing)
	_look.set_shader_parameter(&"pictures", _sheet.get_texture())


## Has she been on a picnic since? Then the pictures are new, and the album lies open at the latest ones.
func look_again() -> void:
	var count := int(Picnic.album()["count"]) * 100 + (Picnic.album()["full"] as Array).size()
	if count == _seen:
		return
	_seen = count
	_drawing.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _album != null:
		_album.queue_free()
		_album = null
	var latest := []
	for k in range((Picnic.album()["log"] as Array).size() - 1, -1, -1):
		var place := str(Picnic.album()["log"][k].get("at", ""))
		if Guests.PLACES.has(place) and place not in latest and latest.size() < 2:
			latest.push_front(place)
	if latest.is_empty():
		return
	var pages := []
	for k in latest.size():
		var side := -1.0 if k == 0 and latest.size() > 1 else (1.0 if latest.size() > 1 else -1.0)
		pages.append([latest[k], _page(side) * Transform3D(Basis(Vector3.BACK, 0.03 * side) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.0215, -0.030)), 0.176])
	_album = _quads(pages)
	add_child(_album)


func _process(delta: float) -> void:
	_since += delta
	if _since > 0.4:
		_since = 0.0
		look_again()
	if _springs < 2.0:
		# The new flowers sway and come to rest.
		_springs += delta
		var far := exp(-_springs * 3.0)
		_flowers.transform = _vase * Transform3D(Basis.from_euler(Vector3(0.16 * far * sin(_springs * 11.0), 0.0, 0.20 * far * cos(_springs * 9.0))) * Basis.from_scale(Vector3.ONE * (1.0 - 0.7 * exp(-_springs * 9.0) * cos(_springs * 16.0))), Vector3.ZERO)


## All twelve pictures, as they are now.
class Drawing extends Control:
	var where: Callable

	func _draw() -> void:
		var icon: GDScript = load("res://scripts/icon.gd")
		var paintings: GDScript = load("res://scripts/picnic/place_picture.gd")
		draw_rect(Rect2(Vector2.ZERO, size), Color("f7efd4"))
		var full: Array = Picnic.album()["full"]
		for frame: Array in FRAMES:
			var cell: Rect2 = where.call(frame[0])
			var picture := Picnic.photo(frame[0])
			if picture != null:
				draw_rect(cell, Color("fffdf2"))
				draw_texture_rect(picture, cell.grow(-cell.size.y * 0.045), false)
			else:
				# A drawing that waits to be painted: pale, as with the first wash of colour.
				paintings.paint(self, cell.grow(-cell.size.y * 0.085), frame[0])
				var been: bool = Picnic.album()["last"].has(frame[0])
				if not been:
					draw_rect(cell.grow(-2.0), Color(0.985, 0.945, 0.83, 0.66))
			if frame[0] in full:
				var big := cell.size.y * 0.27
				var at := cell.end - Vector2(big, big) * 1.22
				draw_circle(at + Vector2(big, big) * 0.5, big * 0.62, Color("c98a2a"), true, -1.0, true)
				draw_circle(at + Vector2(big, big) * 0.5, big * 0.54, Color("ffd760"), true, -1.0, true)
				icon.paint(self, "paw", Rect2(at + Vector2(big, big) * 0.08, Vector2(big, big) * 0.84))


# ------------------------------------------------------------ the table and the album

func _paint_table(p: Paint) -> void:
	var at := _table
	p.add(Paint.plate(Paint.round_rect(0.96, 0.48, 0.17, 6), 0.036, 0.012), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.018, 0.0)), PALE, 0.8)
	p.add(Paint.plate(Paint.round_rect(0.76, 0.32, 0.12, 5), 0.022, 0.007), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.205, 0.0)), WOOD, 0.8)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var lean := Basis(Vector3.BACK, x * 0.14) * Basis(Vector3.RIGHT, -z * 0.12)
			p.add(Paint.lathe([Vector2(0.0, -0.296), Vector2(0.016, -0.296), Vector2(0.021, -0.27), Vector2(0.017, -0.24), Vector2(0.026, -0.12), Vector2(0.022, -0.05), Vector2(0.032, -0.02), Vector2(0.0, -0.02)], 10), at * Transform3D(lean, Vector3(x * 0.335, 0.0, z * 0.135)), WOOD, 0.4)
	# Under it: a blanket for picnics, rolled up, with its strap.
	var roll := at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.13, -0.146, 0.0))
	p.add(Paint.drum(0.050, 0.050, 0.30, 14, 0.012), roll * Transform3D(Basis(), Vector3(0.0, -0.02, 0.0)), Join.VELVET)
	for k in 3:
		p.add(Paint.drum(0.0512, 0.0512, 0.030, 14, 0.001), roll * Transform3D(Basis(), Vector3(0.0, 0.03 + 0.085 * k, 0.0)), Join.LINEN)
	for k in 2:
		p.add(Paint.hoop(0.053, 0.0055, 16, 5), roll * Transform3D(Basis(), Vector3(0.0, 0.055 + 0.150 * k, 0.0)), WOOD)
	# The album lies open on a small slope of wood.
	var slope := _slope()
	p.add(Paint.block(Vector3(0.40, 0.014, 0.25), 0.005), slope * Transform3D(Basis(), Vector3(0.0, -0.016, 0.0)), WOOD, 0.7)
	p.add(Paint.block(Vector3(0.40, 0.030, 0.016), 0.006), slope * Transform3D(Basis(), Vector3(0.0, -0.004, 0.130)), WOOD, 0.7)
	for x: float in [-0.15, 0.15]:
		p.add(Paint.block(Vector3(0.024, 0.105, 0.018), 0.006), at * Transform3D(Basis(Vector3.RIGHT, 0.12), slope_at(x)), WOOD, 0.7)
	p.add(Paint.plate(Paint.round_rect(0.480, 0.285, 0.016, 3), 0.012, 0.004), slope * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.002, 0.0)), Pal.RED)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.cushion(Vector3(0.215, 0.030, 0.255), 0.010, 0.006, 4), _page(side) * Transform3D(Basis(), Vector3(0.0, 0.004, 0.0)), Pal.WHITE)
		# Below each picture its three guests, as stickers.
		for k in 3:
			p.add(Paint.plate(Paint.round_edge(0.0155, 14), 0.0016, 0.0005), _page(side) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3((k - 1) * 0.050, 0.0212, 0.080)), [[Color("f0a24a"), Color("c87a28")], [Color("8dbb6c"), Color("659453")], [Color("8fb7d6"), Color("5f8db3")]][(k + int(side)) % 3])
	p.add(Paint.bar([slope * Vector3(0.0, 0.014, -0.125), slope * Vector3(0.0, 0.016, 0.115), slope * Vector3(0.006, -0.002, 0.165), slope * Vector3(0.010, -0.050, 0.180)], 0.016, 0.004, slope.basis.y, 0.001), Transform3D.IDENTITY, Join.GOLD_CLOTH)


func _slope() -> Transform3D:
	return _table * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(-0.16, 0.098, 0.005))


static func slope_at(x: float) -> Vector3:
	return Vector3(-0.16 + x, 0.060, -0.095)


## The middle of the left (-1) or the right page, lying on its back.
func _page(side: float) -> Transform3D:
	return _slope() * Transform3D(Basis(Vector3.BACK, side * 0.07), Vector3(side * 0.112, 0.012, 0.0))


# ------------------------------------------------------------ the vase

## The bunches in it, the newest last.
static func bunches() -> Array:
	var all: Variant = Game.extra.get("vase")
	return (all as Array).filter(func(one: Variant) -> bool: return one is float or one is int) if all is Array else []


func set_vase(at: Transform3D) -> void:
	_vase = at * Transform3D(Basis(), Vector3(0.0, 0.150, 0.0))
	var p: Paint = room.paint
	var china := [Color("f4efe2"), Color("cbc3b8")]
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.044, 0.0), Vector2(0.066, 0.028), Vector2(0.074, 0.062), Vector2(0.062, 0.104), Vector2(0.040, 0.130), Vector2(0.050, 0.152), Vector2(0.043, 0.152), Vector2(0.032, 0.128), Vector2(0.0, 0.120)], 20), at, china)
	p.add(Paint.hoop(0.0735, 0.0035, 22, 5), at * Transform3D(Basis(), Vector3(0.0, 0.040, 0.0)), Pal.CLOTH["SKY"])
	p.add(Paint.hoop(0.0415, 0.0055, 18, 5), at * Transform3D(Basis(), Vector3(0.0, 0.127, 0.0)), Pal.CLOTH["SKY"])
	# It has the face of a cat, and its ears.
	for side: float in [-1.0, 1.0]:
		p.add(Paint.lathe([Vector2(0.0, -0.006), Vector2(0.019, 0.0), Vector2(0.0, 0.038)], 8), at * Transform3D(Basis(Vector3.BACK, -side * 0.62), Vector3(side * 0.056, 0.106, 0.012)), china)
		p.add(Paint.ball(0.0062, 7, 5), at * Transform3D(Basis(), Vector3(side * 0.026, 0.078, 0.064)), Pal.DARK)
		for k in 2:
			p.add(Paint.tube([at * Vector3(side * 0.043, 0.063 - k * 0.009, 0.058), at * Vector3(side * 0.071, 0.066 - k * 0.013, 0.040)], 0.0014, 4, 1), Transform3D.IDENTITY, Pal.DARK)
	p.add(Paint.ball(0.0052, 7, 5), at * Transform3D(Basis.from_scale(Vector3(1.3, 0.8, 0.8)), Vector3(0.0, 0.066, 0.0725)), Pal.ROSE)
	_show_flowers()


func _show_flowers() -> void:
	if _flowers != null:
		_flowers.queue_free()
		_flowers = null
	var all := bunches()
	if all.is_empty() or _vase == Transform3D.IDENTITY:
		return
	_flowers = room.part(_paint_flowers.bind(all), _vase, self)


## Every bunch has flowers of its own; the first stands in the middle, the others lean out round it.
func _paint_flowers(p: Paint, all: Array) -> void:
	p.group = room.STAYS
	var kinds := [["poppy", "daisy"], ["cornflower", "daisy"], ["tulip", "cornflower"], ["daisy", "tulip"], ["poppy", "cornflower"], ["tulip", "poppy"]]
	var rng := RandomNumberGenerator.new()
	var many := 0
	for k in all.size():
		rng.seed = int(all[k]) + 11
		var kind: Array = kinds[int(all[k]) % kinds.size()]
		for j in 6:
			var a := many * 2.39996
			var out := 0.030 + 0.036 * sqrt(float(many)) + rng.randf() * 0.015
			var tall := 0.285 - out * 0.10 + rng.randf() * 0.050
			_flower(p, kind[0] if j % 3 != 2 else kind[1], a, out, tall, rng)
			many += 1
	for j in 9:
		# Leaves round the mouth of the vase.
		var a := j * TAU / 9.0 + 0.3
		var way := Vector3(cos(a), 0.0, sin(a))
		var lift := 0.050 + 0.030 * (j % 3)
		p.add(Paint.bar([way * 0.020 - Vector3.UP * 0.02, way * 0.050 + Vector3.UP * lift, way * 0.110 + Vector3.UP * lift * 0.9, way * 0.150 + Vector3.UP * lift * 0.35], [0.010, 0.036, 0.030, 0.004], 0.003, Vector3.UP, 0.001), Transform3D.IDENTITY, Paint.tone(Pal.LEAF, 0.10 * (j % 3 - 1)))


func _flower(p: Paint, kind: String, a: float, out: float, tall: float, rng: RandomNumberGenerator) -> void:
	var way := Vector3(cos(a), 0.0, sin(a))
	var head := way * out + Vector3.UP * tall
	p.add(Paint.tube([Vector3(0.0, -0.06, 0.0) + way * 0.008, way * (out * 0.32) + Vector3.UP * tall * 0.45, head], [0.0040, 0.0036, 0.0032], 5, 3), Transform3D.IDENTITY, [Color("7da65a"), Color("55834c")])
	var up := (Vector3.UP * 0.75 + way * (0.25 + out * 3.2)).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var at := Transform3D(Basis(side, up, side.cross(up)).rotated(up, rng.randf() * TAU).scaled(Vector3.ONE * 1.35), head)
	match kind:
		"daisy":
			for j in 9:
				var b := j * TAU / 9.0
				p.add(Paint.ball(1.0, 7, 5), at * Transform3D(Basis(Vector3.UP, b) * Basis(Vector3.BACK, 0.18) * Basis.from_scale(Vector3(0.022, 0.0045, 0.0088)), Vector3(cos(b) * 0.026, 0.004, -sin(b) * 0.026)), Pal.WHITE)
			p.add(Paint.ball(0.0135, 10, 6), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.75, 1.0)), Vector3(0.0, 0.006, 0.0)), Pal.YELLOW)
		"poppy":
			for j in 5:
				var b := j * TAU / 5.0
				p.add(Paint.ball(1.0, 9, 6), at * Transform3D(Basis(Vector3.UP, b) * Basis(Vector3.BACK, 0.62) * Basis.from_scale(Vector3(0.026, 0.0065, 0.024)), Vector3(cos(b) * 0.023, 0.012, -sin(b) * 0.023)), Paint.tone(Pal.RED, 0.08 if j % 2 == 0 else -0.04))
			p.add(Paint.ball(0.0105, 9, 6), at * Transform3D(Basis(), Vector3(0.0, 0.010, 0.0)), Pal.DARK)
		"cornflower":
			for ring in 2:
				for j in 8 - ring * 3:
					var b := j * TAU / (8.0 - ring * 3.0) + ring * 0.4
					p.add(Paint.ball(1.0, 7, 5), at * Transform3D(Basis(Vector3.UP, b) * Basis(Vector3.BACK, 0.45 + ring * 0.5) * Basis.from_scale(Vector3(0.0165, 0.0050, 0.0080)), Vector3(cos(b) * (0.021 - ring * 0.010), 0.008 + ring * 0.007, -sin(b) * (0.021 - ring * 0.010))), Paint.tone([Color("6f8fe0"), Color("4a62b4")], 0.14 * ring))
			p.add(Paint.ball(0.010, 8, 6), at * Transform3D(Basis(), Vector3(0.0, -0.002, 0.0)), Pal.LEAF)
		"tulip":
			for j in 6:
				var b := j * TAU / 6.0
				p.add(Paint.ball(1.0, 8, 6), at * Transform3D(Basis(Vector3.UP, b) * Basis(Vector3.BACK, 1.36) * Basis.from_scale(Vector3(0.031, 0.0065, 0.0165)), Vector3(cos(b) * 0.0155, 0.024, -sin(b) * 0.0155)), Paint.tone([Color("f6a9b8"), Color("d9788f")], 0.07 if j % 2 == 0 else -0.05))


## She puts the flowers she has with her into the water.
func give_flowers(who: Node3D) -> void:
	if who.riding or is_instance_valid(_bunch) or Game.count("bouquet") <= 0:
		return
	var girl: Node3D = who.girl
	who.face_toward((room.home._room.global_transform * _vase).origin)
	Game.add("bouquet", -1)
	var all := bunches()
	all.append(int(all[-1]) + 1 + randi() % 5 if not all.is_empty() else randi() % 60)
	while all.size() > MOST:
		all.pop_front()
	Game.extra["vase"] = all
	Game.save_game()
	_bunch = Props.make("bouquet", {}, {"solid": false, "rests": false})
	_bunch.top_level = true
	add_child(_bunch)
	girl.hold_thing(Node3D.new())
	Sfx.play("cloth", -16.0, 1.5)
	var from := {"t": 0.0}
	var there := _vase
	girl.pose_as(func(t: float, _g: Node3D) -> Dictionary:
		if t > 1.75:
			girl.pose_as()
			girl.hold_thing(null)
			return {}
		# She looks at them, lifts them, and lets them down into the vase.
		var lift := smoothstep(0.25, 0.62, t) * (1.0 - smoothstep(1.15, 1.6, t))
		if is_instance_valid(_bunch):
			from["t"] = t
			var up: Vector3 = room.home.up()
			var ahead := -girl.global_basis.z.normalized()
			var hers := girl.global_position + up * (0.36 + 0.20 * lift) + ahead * (0.26 + 0.10 * lift)
			var end: Vector3 = room.home._room.global_transform * (there.origin + Vector3.UP * lerpf(0.16, -0.04, smoothstep(0.80, 0.98, t)))
			var at := hers.lerp(end, smoothstep(0.48, 0.82, t))
			_bunch.global_transform = Transform3D(Basis.looking_at(ahead, up).scaled(Vector3.ONE * maxf(1.4 * smoothstep(0.0, 0.16, t), 0.01)), at)
			if t > 0.98:
				_in_water()
		return {"pose": [0.0, 0.0, 0.0, 0.0, 0.85 + 0.55 * lift, 0.85 + 0.55 * lift, -0.14, -0.14, 0.75 - 0.35 * lift, 0.75 - 0.35 * lift, 0.04, -0.22 * lift], "up": 0.0, "turn": Vector3.ZERO,
				"head": Vector3(-0.22 * lift, 0.0, 0.10 * lift), "laugh": t > 1.0, "tail": 0.9}, 0.16)
	# (If anything takes her away in the middle of it, the flowers are in the vase all the same.)
	get_tree().create_timer(2.2, false).timeout.connect(_in_water)


func _in_water() -> void:
	if not is_instance_valid(_bunch) or _bunch.is_queued_for_deletion():
		return
	_bunch.queue_free()
	_bunch = null
	_show_flowers()
	_springs = 0.0
	_process(0.0)
	Sfx.play("plop", -12.0, 1.5)
	var up: Vector3 = room.home.up()
	Puffs.stars(self, (room.home._room.global_transform * _vase).origin + up * 0.22, up)
