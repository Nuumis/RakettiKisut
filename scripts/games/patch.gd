extends Node3D
## A small piece of level ground with places in metres of its own, for a game that looks one
## way: x to the right, and y toward those who play (so minus y is ahead of them). The cats of
## the games walk on it (field_cat.gd), as they do on the football field.
##
##   var ground := Patch.new(); ground.lay(world, middle_dir, ahead_dir)
##   ground.mow(Vector2(2.0, 4.0))      a mown sheet, half its width and half its length

const Pal := preload("res://scripts/pal.gd")
const SHEET := preload("res://shaders/game_pitch.gdshader")

var world
var middle: Vector3
var _right: Vector3
var _back: Vector3


func lay(on_world, at: Vector3, ahead: Vector3) -> void:
	world = on_world
	middle = at.normalized()
	_back = -(ahead - middle * ahead.dot(middle)).normalized()
	_right = middle.cross(_back).normalized()


## A direction from the middle of the planet.
func dir(at: Vector2) -> Vector3:
	var far := at.length()
	if far < 0.0001:
		return middle
	var way := (_right * at.x + _back * at.y) / far
	var angle: float = far / world.planet.ground_radius
	return (middle * cos(angle) + way * sin(angle)).normalized()


func spot(at: Vector2, lift := 0.0) -> Vector3:
	var way := dir(at)
	return world.planet.ground_point(way) + way * lift


func stand_at(node: Node3D, at: Vector2, ahead: Vector2) -> void:
	node.transform = frame(at, ahead)
	add_child(node)


## Upright there, its front (-Z) toward `ahead`.
func frame(at: Vector2, ahead: Vector2, lift := 0.0) -> Transform3D:
	var way := dir(at)
	return Transform3D(world.planet.upright_basis(way, dir(ahead)), world.planet.ground_point(way) + way * lift)


func where(point: Vector3) -> Vector2:
	var out := point.normalized()
	var flat_way := out - middle * out.dot(middle)
	if flat_way.length() < 0.00001:
		return Vector2.ZERO
	flat_way = flat_way.normalized() * middle.angle_to(out) * world.planet.ground_radius
	return Vector2(flat_way.dot(_right), flat_way.dot(_back))


## The way along the ground at `point` for a way on this patch (length 1).
func way_at(point: Vector3, on_it: Vector2) -> Vector3:
	var out := point.normalized()
	var way := _right * on_it.x + _back * on_it.y
	return (way - out * way.dot(out)).normalized()


## A speed in the world as (right, up, back).
func flat(point: Vector3, speed: Vector3) -> Vector3:
	var out := point.normalized()
	return Vector3(speed.dot(way_at(point, Vector2(1.0, 0.0))), speed.dot(out), speed.dot(way_at(point, Vector2(0.0, 1.0))))


## Lays a thin sheet on the ground: mown grass, or with other colours raked sand.
func mow(half: Vector2, one: Array = Pal.LAWN, two: Array = Pal.LAWN_PATCH, at := Vector2.ZERO) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var whole := half + Vector2(0.9, 0.9)
	var cols := ceili(whole.x * 4.0)
	var rows := ceili(whole.y * 4.0)
	for j in rows + 1:
		for i in cols + 1:
			var here := Vector2(lerpf(-whole.x, whole.x, float(i) / cols), lerpf(-whole.y, whole.y, float(j) / rows))
			var way := dir(at + here)
			tool.set_normal(way)
			tool.set_uv(here)
			tool.add_vertex(world.planet.ground_point(way) + way * 0.014)
	for j in rows:
		for i in cols:
			var a := j * (cols + 1) + i
			for k: int in [a, a + 1, a + cols + 1, a + 1, a + cols + 2, a + cols + 1]:
				tool.add_index(k)
	var paint := ShaderMaterial.new()
	paint.shader = SHEET
	paint.set_shader_parameter(&"size", half)
	paint.set_shader_parameter(&"chalked", false)
	for part: Array in [["grass", one], ["strip", two], ["chalk", Pal.WHITE]]:
		paint.set_shader_parameter(StringName(part[0] + "_lit"), part[1][0])
		paint.set_shader_parameter(StringName(part[0] + "_shade"), part[1][1])
	var sheet := MeshInstance3D.new()
	sheet.mesh = tool.commit()
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	return sheet


## Nothing wild grows here, and no rocket lands.
func keep(at: Vector2, half: Vector2) -> void:
	var step := 1.5
	var x := -half.x
	while x <= half.x + 0.01:
		var y := -half.y
		while y <= half.y + 0.01:
			world.note_thing(dir(at + Vector2(x, y)), 0.9)
			y += step
		x += step
