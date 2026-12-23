extends Node3D
## A signpost with one to four arms. Each has a name on both its sides and points to its place:
## see Props.signpost(). It is one skin, made when it is added to the world, because only then
## does it know where the places are from here.

const Clay := preload("res://scripts/clay.gd")
const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Melt := preload("res://scripts/props/melt.gd")
const LETTERS := preload("res://fonts/names.tres")

## The highest arm, and how far below it each of the next ones is.
const TOP := 1.555
const DOWN := 0.198
## The most that fits on an arm, in metres.
const ROOM := Vector2(0.545, 0.098)

## [["Maatila", dir], ...], from the top down.
var places: Array = []
var _board := [Pal.CREAM, Pal.WHITE]


func _ready() -> void:
	var rows := {}
	var skin := Melt.Hide.new()
	_put(skin, rows, "prop_signpost", {}, Transform3D.IDENTITY)
	for i in places.size():
		var at := Transform3D(Basis(Vector3.UP, _toward(places[i][1])), Vector3(0.0, TOP - DOWN * i, 0.0))
		var colors := {"wood": _board[i % 2]}
		_put(skin, rows, "prop_signpost_arm", colors, at)
		_write(skin, rows, colors, String(places[i][0]), at)
	var shape := MeshInstance3D.new()
	shape.name = "Signs"
	shape.mesh = skin.done()
	shape.material_override = Melt.picture(rows)
	add_child(shape)


func _put(skin: Melt.Hide, rows: Dictionary, model: String, colors: Dictionary, at: Transform3D) -> int:
	var paint := Paint.of(model, colors)
	if not rows.has(paint):
		rows[paint] = rows.size()
	skin.add(Paint.shape(model), at, rows[paint])
	return rows[paint]


## How far to turn from -Z so that one looks toward `dir`: a direction from the middle of the planet.
func _toward(dir: Vector3) -> float:
	var parent := get_parent() as Node3D
	var middle := parent.global_position if parent != null else Vector3.ZERO
	var here := global_position - middle
	var way := dir
	if here.length() > 1.0:
		var up := here.normalized()
		way = dir.normalized() - up * dir.normalized().dot(up)
		if parent != null:
			way = parent.global_basis * way if parent.global_basis != Basis.IDENTITY else way
	way = global_basis.inverse() * way
	return atan2(-way.x, -way.z)


## Writes a name on both sides of an arm, with the dark paint that its nails have.
func _write(skin: Melt.Hide, rows: Dictionary, colors: Dictionary, text: String, at: Transform3D) -> void:
	var letters := TextMesh.new()
	letters.font = LETTERS
	letters.text = text
	letters.font_size = 48
	letters.pixel_size = 0.0021
	letters.depth = 0.0
	letters.curve_step = 1.0
	letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var box := letters.get_aabb()
	var size := minf(ROOM.x / maxf(box.size.x, 0.001), ROOM.y / maxf(box.size.y, 0.001))
	size = minf(size, 1.0)
	var flat := letters.surface_get_arrays(0)
	var many: int = (flat[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = flat[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_NORMAL] = flat[Mesh.ARRAY_NORMAL]
	var ink := PackedColorArray()
	ink.resize(many)
	ink.fill(Color(0.0, 0.0, 1.0, 0.0))  # (the third paint of the arm: "iron")
	arrays[Mesh.ARRAY_COLOR] = ink
	var none := PackedFloat32Array()
	none.resize(many * 4)
	arrays[Mesh.ARRAY_CUSTOM0] = none
	var corners: PackedInt32Array = flat[Mesh.ARRAY_INDEX] if flat[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if corners.is_empty():
		corners.resize(many)
		for i in many:
			corners[i] = i
	arrays[Mesh.ARRAY_INDEX] = corners
	var middle := box.get_center()
	for side: float in [-1.0, 1.0]:
		# (From the right it reads from the post outward, and from the left from the point in.)
		var turn := Basis(Vector3.UP, PI * 0.5 * side).scaled_local(Vector3.ONE * size)
		var place := Transform3D(turn, Vector3(0.0168 * side, 0.0, -0.325) - turn * middle)
		skin.add(arrays, at * place, rows[Paint.of("prop_signpost_arm", colors)])
