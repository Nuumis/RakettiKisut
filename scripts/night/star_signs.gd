extends Node3D
## The star pictures of the observatory: what they are, and those she has joined, as they shine in the sky of the night side ever after.
##
## SIGNS: each has its Finnish name, its stars (x to the right, y up, about -1 to 1) and the way from star to star in which they
## are joined. `eyes` are little stars that come by themselves when it is ready. Game.extra["stars"] is the list of the ready ones.

const Mat := preload("res://scripts/mat.gd")

const SIGNS := {
	"cat": {"name": "Kissa", "stars": [Vector2(-0.62, 0.86), Vector2(-0.22, 0.44), Vector2(0.22, 0.44), Vector2(0.62, 0.86), Vector2(0.72, 0.02), Vector2(0.36, -0.56), Vector2(-0.36, -0.56), Vector2(-0.72, 0.02)], "way": [0, 1, 2, 3, 4, 5, 6, 7, 0], "eyes": [Vector2(-0.28, 0.04), Vector2(0.28, 0.04), Vector2(0.0, -0.18)]},
	"rocket": {"name": "Raketti", "stars": [Vector2(0.0, 0.98), Vector2(0.34, 0.42), Vector2(0.34, -0.34), Vector2(0.70, -0.80), Vector2(0.0, -0.56), Vector2(-0.70, -0.80), Vector2(-0.34, -0.34), Vector2(-0.34, 0.42)], "way": [0, 1, 2, 3, 4, 5, 6, 7, 0], "eyes": [Vector2(0.0, 0.32), Vector2(0.0, -0.80)]},
	"fish": {"name": "Kala", "stars": [Vector2(-0.92, 0.02), Vector2(-0.46, 0.42), Vector2(0.12, 0.40), Vector2(0.50, 0.04), Vector2(0.94, 0.48), Vector2(0.94, -0.42), Vector2(0.12, -0.36), Vector2(-0.46, -0.36)], "way": [0, 1, 2, 3, 4, 5, 3, 6, 7, 0], "eyes": [Vector2(-0.56, 0.10)]},
	"crown": {"name": "Kruunu", "stars": [Vector2(-0.70, -0.52), Vector2(-0.90, 0.46), Vector2(-0.40, 0.02), Vector2(0.0, 0.72), Vector2(0.40, 0.02), Vector2(0.90, 0.46), Vector2(0.70, -0.52)], "way": [0, 1, 2, 3, 4, 5, 6, 0], "eyes": [Vector2(-0.34, -0.28), Vector2(0.0, -0.28), Vector2(0.34, -0.28)]},
	"heart": {"name": "Sydän", "stars": [Vector2(0.0, 0.34), Vector2(0.38, 0.72), Vector2(0.84, 0.46), Vector2(0.72, -0.12), Vector2(0.0, -0.82), Vector2(-0.72, -0.12), Vector2(-0.84, 0.46), Vector2(-0.38, 0.72)], "way": [0, 1, 2, 3, 4, 5, 6, 7, 0], "eyes": []},
	"mushroom": {"name": "Sieni", "stars": [Vector2(-0.88, -0.02), Vector2(-0.62, 0.56), Vector2(0.0, 0.84), Vector2(0.62, 0.56), Vector2(0.88, -0.02), Vector2(0.24, -0.10), Vector2(0.32, -0.84), Vector2(-0.32, -0.84), Vector2(-0.24, -0.10)], "way": [0, 1, 2, 3, 4, 5, 6, 7, 8, 0], "eyes": [Vector2(-0.34, 0.36), Vector2(0.12, 0.54), Vector2(0.44, 0.24)]},
	"house": {"name": "Talo", "stars": [Vector2(-0.58, -0.76), Vector2(-0.58, 0.10), Vector2(-0.84, 0.06), Vector2(0.0, 0.88), Vector2(0.84, 0.06), Vector2(0.58, 0.10), Vector2(0.58, -0.76)], "way": [0, 1, 2, 3, 4, 5, 6, 0], "eyes": [Vector2(-0.24, -0.16), Vector2(0.24, -0.16), Vector2(0.24, 0.10), Vector2(-0.24, 0.10)]},
	"rabbit": {"name": "Pupu", "stars": [Vector2(-0.30, 0.16), Vector2(-0.44, 0.92), Vector2(-0.06, 0.34), Vector2(0.06, 0.34), Vector2(0.44, 0.92), Vector2(0.30, 0.16), Vector2(0.52, -0.30), Vector2(0.0, -0.82), Vector2(-0.52, -0.30)], "way": [0, 1, 2, 3, 4, 5, 6, 7, 8, 0], "eyes": [Vector2(-0.20, -0.12), Vector2(0.20, -0.12), Vector2(0.0, -0.36)]},
	"butterfly": {"name": "Perhonen", "stars": [Vector2(0.0, 0.18), Vector2(0.52, 0.80), Vector2(0.92, 0.36), Vector2(0.0, -0.08), Vector2(0.62, -0.62), Vector2(0.0, -0.40), Vector2(-0.62, -0.62), Vector2(-0.92, 0.36), Vector2(-0.52, 0.80)], "way": [0, 1, 2, 3, 4, 5, 6, 3, 7, 8, 0], "eyes": [Vector2(-0.10, 0.48), Vector2(0.10, 0.48)]},
	"boat": {"name": "Vene", "stars": [Vector2(-0.86, -0.30), Vector2(-0.44, -0.74), Vector2(0.44, -0.74), Vector2(0.86, -0.30), Vector2(0.0, -0.30), Vector2(0.0, 0.90), Vector2(0.66, -0.08)], "way": [0, 1, 2, 3, 4, 5, 6, 4, 0], "eyes": [Vector2(-0.30, -0.52), Vector2(0.0, -0.52), Vector2(0.30, -0.52)]},
	"train": {"name": "Juna", "stars": [Vector2(-0.90, -0.42), Vector2(-0.90, 0.16), Vector2(-0.62, 0.16), Vector2(-0.62, 0.58), Vector2(-0.36, 0.58), Vector2(-0.36, 0.16), Vector2(0.20, 0.16), Vector2(0.20, 0.72), Vector2(0.86, 0.72), Vector2(0.86, -0.42)], "way": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0], "eyes": [Vector2(-0.52, -0.64), Vector2(0.0, -0.64), Vector2(0.52, -0.64), Vector2(0.54, 0.40)]},
	"flower": {"name": "Kukka", "stars": [Vector2(0.0, -0.90), Vector2(0.0, -0.06), Vector2(-0.52, 0.04), Vector2(-0.46, 0.60), Vector2(0.0, 0.94), Vector2(0.46, 0.60), Vector2(0.52, 0.04), Vector2(0.44, -0.44)], "way": [0, 1, 2, 3, 4, 5, 6, 1, 7, 0], "eyes": [Vector2(0.0, 0.42)]},
}

## How far from the middle of the planet they stand, and how wide one is, in metres.
const FAR := 165.0
const WIDE := 18.0

var world

var _shown: MeshInstance3D
var _made := []


static func ready_ones() -> Array:
	var list: Variant = Game.extra.get("stars", [])
	return list if list is Array else []


## (The window calls it when a picture is ready.)
static func remember(id: String) -> void:
	var list := ready_ones().duplicate()
	if not list.has(id):
		list.append(id)
		Game.extra["stars"] = list
		Game.save_game()


func _ready() -> void:
	var again := Timer.new()
	again.wait_time = 1.0
	again.autostart = true
	again.timeout.connect(_look)
	add_child(again)
	_look()


func _look() -> void:
	# From the rocket one would see that they hang in the air: only who is down here sees them.
	var player: Node3D = world.player
	visible = player == null or player.global_position.length() < FAR - 60.0
	var list := ready_ones()
	if list.size() == _made.size():
		return
	_made = list.duplicate()
	_build()


## All of them as one mesh of thin bands and small stars.
func _build() -> void:
	var points := PackedVector3Array()
	var ids := SIGNS.keys()
	var ground: float = world.planet.ground_radius
	var town: Vector3 = world.night(Vector2.ZERO)
	var frame: Basis = world.planet.upright_basis(town, world.night(Vector2(0.0, -10.0)))
	for id: String in _made:
		var k := ids.find(id)
		if k < 0:
			continue
		# Five of them high up, and seven in a wider ring.
		var ring := 0.46 if k < 5 else 0.74
		var turn := TAU * ((k / 5.0) if k < 5 else ((k - 5) / 7.0 + 0.07))
		var dir := town.rotated((frame.x * cos(turn) + frame.z * sin(turn)).normalized(), ring).normalized()
		var at := dir * FAR
		var look := (at - town * ground).normalized()
		var right := look.cross(town).normalized()
		var up := right.cross(look)
		var place := func(p: Vector2) -> Vector3: return at + (right * p.x + up * p.y) * WIDE
		var sign_: Dictionary = SIGNS[id]
		var way: Array = sign_["way"]
		for i in way.size() - 1:
			var a: Vector2 = sign_["stars"][way[i]]
			var b: Vector2 = sign_["stars"][way[i + 1]]
			var gap := (b - a).normalized() * 0.13
			_band(points, place.call(a + gap), place.call(b - gap), look, 0.50)
		for p: Vector2 in sign_["stars"]:
			_star(points, place.call(p), right, up, 2.3)
		for p: Vector2 in sign_["eyes"]:
			_star(points, place.call(p), right, up, 1.5)
	# (A new shape each time, and none while there is nothing in it: what is small when the planet is ready is
	# not drawn from far away afterwards, see space.gd and horizon.gd.)
	if _shown != null:
		_shown.queue_free()
		_shown = null
	if points.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(-town)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_shown = MeshInstance3D.new()
	_shown.mesh = mesh
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (Without the mist: at this distance it would hide them.)
	var paint: StandardMaterial3D = Mat.glow(Color("ffeeb4")).duplicate()
	paint.disable_fog = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shown.material_override = paint
	add_child(_shown)


static func _band(points: PackedVector3Array, a: Vector3, b: Vector3, look: Vector3, wide: float) -> void:
	var side := (b - a).cross(look).normalized() * wide * 0.5
	points.append_array([a - side, a + side, b + side, a - side, b + side, b - side, a - side, b + side, a + side, a - side, b - side, b + side])


static func _star(points: PackedVector3Array, at: Vector3, right: Vector3, up: Vector3, size: float) -> void:
	for i in 10:
		var a := PI * 0.5 + i * PI / 5.0
		var b := a + PI / 5.0
		var p := at + (right * cos(a) + up * sin(a)) * size * (1.0 if i % 2 == 0 else 0.42)
		var q := at + (right * cos(b) + up * sin(b)) * size * (0.42 if i % 2 == 0 else 1.0)
		points.append_array([at, p, q, at, q, p])
