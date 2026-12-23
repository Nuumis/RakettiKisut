extends MeshInstance3D
## The picnic blanket: 2.6 by 2.1 metres, sewn to the bumps of the ground it will lie on. All its movement is in
## shaders/picnic_cloth.gdshader; this only says how far it is:
##
##   unfold   0: a bundle in her hands ... 1: it lies there
##   gather   1: all of it is back in the basket
##
## Its frame: x to her right, -z away from her, y up, zero in the middle on the ground.

const Pal := preload("res://scripts/pal.gd")
const SHADER := preload("res://shaders/picnic_cloth.gdshader")

const HALF := Vector2(1.3, 1.05)
const ACROSS := 26
const DEEP := 20
const LIFT := 0.028   # over the ground, so that no blade of grass comes through
const FRINGE := 0.055

## The blankets there are: the pattern in the shader and its three paints. The first is hers from the start;
## the others are kept in the album (see PRIZES in picnic.gd).
const CLOTHS := {
	"checks": {"name": "Ruutuviltti", "pattern": 0, "paints": [Pal.WHITE, Pal.RED, Pal.RED]},
	"stripes": {"name": "Raitaviltti", "pattern": 1, "paints": [Pal.CREAM, Pal.GRASS, Pal.GINGER]},
	"stars": {"name": "Tähtiviltti", "pattern": 2, "paints": [[Color("4b5b96"), Color("33406f")], Pal.YELLOW, Pal.WHITE]},
	"daisies": {"name": "Kukkaviltti", "pattern": 3, "paints": [Pal.LEAF, Pal.WHITE, Pal.YELLOW]},
	"clouds": {"name": "Pilviviltti", "pattern": 5, "paints": [[Color("a9d3dc"), Color("7fb2c4")], Pal.WHITE, Pal.YELLOW]},
	"paws": {"name": "Tassuviltti", "pattern": 4, "paints": [[Color("f4b7b4"), Color("cf8790")], Pal.WHITE, Pal.WHITE]},
}

var unfold := 1.0:
	set(to):
		unfold = to
		_paint.set_shader_parameter(&"unfold", to)
var gather := 0.0:
	set(to):
		gather = to
		_paint.set_shader_parameter(&"gather", to)
var which := ""

var _paint := ShaderMaterial.new()


func _init() -> void:
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"half_size", HALF)
	material_override = _paint
	# (It moves far out of the box of its mesh.)
	custom_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 3.0, 4.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func dress(what: String) -> void:
	which = what if CLOTHS.has(what) else "checks"
	var one: Dictionary = CLOTHS[which]
	_paint.set_shader_parameter(&"pattern", one["pattern"])
	for k in 3:
		_paint.set_shader_parameter(&"lit_" + "abc"[k], one["paints"][k][0])
		_paint.set_shader_parameter(&"shade_" + "abc"[k], one["paints"][k][1])


func set_hands(at: Vector3) -> void:
	_paint.set_shader_parameter(&"hands", at)


func set_basket(at: Vector3) -> void:
	_paint.set_shader_parameter(&"basket", at)


## `low`: how high the ground is at a place of this frame (x, z) -> metres.
func sew(low: Callable) -> void:
	# The ground is asked at a few places only: it has no small bumps.
	var rough := []
	for j in 6:
		var row := []
		for i in 7:
			row.append(low.call(lerpf(-HALF.x, HALF.x, i / 6.0), lerpf(HALF.y, -HALF.y, j / 5.0)))
		rough.append(row)
	var under := func(u: float, v: float) -> float:
		var x := clampf(u, 0.0, 1.0) * 6.0
		var y := clampf(v, 0.0, 1.0) * 5.0
		var i := mini(int(x), 5)
		var j := mini(int(y), 4)
		return lerpf(lerpf(rough[j][i], rough[j][i + 1], x - i), lerpf(rough[j + 1][i], rough[j + 1][i + 1], x - i), y - j)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tips := PackedVector2Array()
	var list := PackedInt32Array()
	for j in DEEP + 1:
		for i in ACROSS + 1:
			var u := float(i) / ACROSS
			var v := float(j) / DEEP
			var at := Vector2(lerpf(-HALF.x, HALF.x, u), lerpf(-HALF.y, HALF.y, v))
			# A few soft folds stay in it, and its edges lie on the grass.
			var fold := 0.010 * maxf(0.0, sin(at.x * 5.2 + at.y * 2.1)) + 0.012 * maxf(0.0, sin(at.y * 6.3 - at.x * 2.4 + 1.0)) * smoothstep(0.2, 0.9, absf(at.x))
			points.append(Vector3(at.x, float(under.call(u, v)) + LIFT + fold, -at.y))
			uvs.append(at)
			tips.append(Vector2.ZERO)
	for j in DEEP:
		for i in ACROSS:
			var a := j * (ACROSS + 1) + i
			var b := a + ACROSS + 1
			list.append_array([a, b, a + 1, a + 1, b, b + 1])
	# The fringe at both short sides: little tufts of the same wool.
	for side: float in [-1.0, 1.0]:
		var tufts := 30
		for k in tufts:
			var y := lerpf(-HALF.y, HALF.y, (k + 0.5) / tufts)
			var wide := HALF.y / tufts * 0.62
			var first := points.size()
			var lies := float(under.call(0.5 + 0.5 * side, 0.5 + 0.5 * y / HALF.y)) + LIFT
			for corner: Vector2 in [Vector2(0.0, -wide), Vector2(0.0, wide), Vector2(FRINGE * (0.85 + 0.3 * fposmod(k * 0.618, 1.0)), wide * 0.55 * sin(k * 2.4))]:
				var at := Vector2(side * (HALF.x + corner.x - 0.002), y + corner.y)
				points.append(Vector3(at.x, lies - (0.012 if corner.x > 0.0 else 0.0), -at.y))
				uvs.append(at)
				tips.append(Vector2(1.0 if corner.x > 0.0 else 0.0, 0.0))
			list.append_array([first, first + 1, first + 2] if side < 0.0 else [first, first + 2, first + 1])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for k in range(0, list.size(), 3):
		var n := (points[list[k + 2]] - points[list[k]]).cross(points[list[k + 1]] - points[list[k]])
		for m in 3:
			normals[list[k + m]] += n
	for k in normals.size():
		normals[k] = normals[k].normalized() if normals[k].length_squared() > 0.0 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = tips
	arrays[Mesh.ARRAY_INDEX] = list
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = skin
