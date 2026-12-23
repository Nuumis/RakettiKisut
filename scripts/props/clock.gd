extends MeshInstance3D
## The hands of the clock on the square, on both its faces. They show the real time.

const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")

## The middle of the clock, how far its faces are from there, and how wide they are.
var face := [0.0, 1.945, 0.063, 0.215]
var _shown := -1


func _ready() -> void:
	material_override = Mat.pair(Pal.COFFEE_PAIR)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 40.0
	set_meta("keep", true)
	mesh = ArrayMesh.new()
	var ticking := Timer.new()
	ticking.wait_time = 4.0
	ticking.autostart = true
	ticking.timeout.connect(_look)
	add_child(ticking)
	_look()


func _look() -> void:
	var now := Time.get_time_dict_from_system()
	var minute := int(now["hour"]) % 12 * 60 + int(now["minute"])
	if minute == _shown:
		return
	_shown = minute
	show_time(minute)


## `minute`: how many since twelve.
func show_time(minute: int) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var r := float(face[3])
	for side: float in [-1.0, 1.0]:
		_hand(points, normals, minute / 720.0 * TAU, r * 0.50, 0.030, side, 0.002)
		_hand(points, normals, minute % 60 / 60.0 * TAU, r * 0.76, 0.020, side, 0.005)
		for k in 8:
			var a := k / 8.0 * TAU
			var b := (k + 1) / 8.0 * TAU
			var middle := Vector3(face[0], face[1], (float(face[2]) + 0.007) * side)
			var corner := [middle, middle + Vector3(cos(a), sin(a), 0.0) * 0.020, middle + Vector3(cos(b), sin(b), 0.0) * 0.020]
			if side > 0.0:
				corner.reverse()
			for p: Vector3 in corner:
				points.append(p)
				normals.append(Vector3(0.0, 0.0, side))
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	(mesh as ArrayMesh).clear_surfaces()
	(mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)


## One hand like a long drop, pointing `turn` radians from twelve, clockwise for the one who looks at it.
func _hand(points: PackedVector3Array, normals: PackedVector3Array, turn: float, long: float, wide: float, side: float, lift: float) -> void:
	# (Clockwise is the other way round on the other side.)
	var way := Vector3(sin(turn) * side, cos(turn), 0.0)
	var across := Vector3(way.y, -way.x, 0.0) * wide * 0.5
	var middle := Vector3(face[0], face[1], (float(face[2]) + lift) * side)
	var tail := middle - way * long * 0.20
	var wideest := middle + way * long * 0.66
	var tip := middle + way * long
	for corner: Array in [[tail, wideest - across, wideest + across], [wideest - across, tip, wideest + across]]:
		var n := ((corner[1] - corner[0]) as Vector3).cross(corner[2] - corner[0])
		if n.z * side > 0.0:
			corner.reverse()  # (Godot's fronts go round clockwise)
		for p: Vector3 in corner:
			points.append(p)
			normals.append(Vector3(0.0, 0.0, side))
