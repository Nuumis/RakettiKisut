extends Node3D
## A machine full of big balls of gum. She turns its handle, it rattles, and out comes a ball that bounces over the
## floor, swells into a bubble and pops. One in seven is golden. It costs nothing and gives nothing: it is a toy.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")
const Sweets := preload("res://scripts/sweets.gd")
const Puffs := preload("res://scripts/puffs.gd")

## Half the outline of the glass.
const GLASS := [Vector2(0.17, 0.79), Vector2(0.24, 0.86), Vector2(0.275, 0.98), Vector2(0.265, 1.1), Vector2(0.2, 1.21), Vector2(0.14, 1.25)]
const BALL := 0.075
const MOST := 6  # balls out at a time
const TURN := 0.55  # seconds the handle goes round

var world  # may be missing (in the studio)
## How far below the foot of the machine the ground is where the balls roll (they go toward -Z).
var out_way := Vector3(0.0, 0.0, -1.0)

var _shaking := Node3D.new()
var _knob: MeshInstance3D
var _time := -1.0
var _turns := 0
var _balls: Array = []  # [node, where, speed, age, golden]
var _given := 0


func _ready() -> void:
	add_to_group("interactable")
	add_child(_shaking)
	var paint := Painted.new()
	paint.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.23, 0.05), Vector2(0.12, 0.1), Vector2(0.07, 0.16), Vector2(0.065, 0.36), Vector2(0.12, 0.42), Vector2(0.2, 0.46), Vector2(0.21, 0.5), Vector2(0.17, 0.74), Vector2(0.2, 0.78), Vector2(0.2, 0.8)], 14), Vector3.ZERO, Pal.RED)
	# The glass, and the balls that lie against it from within, up to a third from the top.
	paint.put(Painted.lathe(GLASS, 16), Vector3.ZERO, [Color("e4f2e4"), Color("b5d3c8")])
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for row in 4:
		var y: float = [0.845, 0.945, 1.045, 1.135][row]
		var many: int = [9, 11, 12, 11][row]
		for i in many:
			if row == 3 and dice.randf() < 0.45:
				continue  # the heap is not even
			var up := y + dice.randf_range(-0.014, 0.014)
			var r := _glass(up)
			var a := (i + 0.5 * (row % 2)) * TAU / many
			var n := Vector3(sin(a), (_glass(up - 0.03) - _glass(up + 0.03)) / 0.06, -cos(a)).normalized()
			var at := Transform3D(Basis(Quaternion(Vector3.UP, n)), Vector3(sin(a) * r, up, -cos(a) * r) - n * 0.038)
			paint.add(Painted.cap(0.074, 8, 2, 68.0), at, Sweets.CANDY[dice.randi() % 5])
	paint.put(Painted.lathe([Vector2(0.17, 1.22), Vector2(0.19, 1.25), Vector2(0.17, 1.3), Vector2(0.09, 1.36), Vector2(0.03, 1.38), Vector2(0.045, 1.42), Vector2(0.0, 1.46)], 14), Vector3.ZERO, Pal.RED)
	# The plate with the handle, and the mouth where the balls come out.
	paint.put(Painted.relief(Painted.round_edge(0.095, 14), 0.02, 0.008), Vector3(0.0, 0.655, -0.17), Parts.GILT)
	paint.put(Painted.block(Vector3(0.15, 0.03, 0.1), 0.012), Vector3(0.0, 0.485, -0.24), Parts.GILT)
	paint.put(Painted.relief([Vector2(-0.055, 0.0), Vector2(-0.055, 0.05), Vector2(-0.03, 0.075), Vector2(0.03, 0.075), Vector2(0.055, 0.05), Vector2(0.055, 0.0)], 0.006, 0.002), Vector3(0.0, 0.49, -0.2), [Color("3a2320"), Color("2a1917")])
	# The light on the glass.
	paint.add(Painted.relief([Vector2(-0.018, -0.07), Vector2(0.018, -0.07), Vector2(0.014, 0.08), Vector2(-0.014, 0.08)], 0.006, 0.003), Transform3D(Basis.from_euler(Vector3(0.62, 0.55, 0.0)), Vector3(-0.13, 1.165, -0.205)), Pal.WHITE)
	_shaking.add_child(paint.shown(true))
	var knob := Painted.new()
	knob.put(Painted.bar([Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0)], 0.035, 0.03, Vector3.FORWARD, 0.01), Vector3(0, 0, -0.025), Parts.IRON)
	knob.put(Painted.ball(0.022, 7, 4), Vector3(0.065, 0, -0.05), Pal.RED)
	_knob = knob.shown(false)
	_knob.position = Vector3(0.0, 0.655, -0.19)
	_shaking.add_child(_knob)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = 0.24
	post.height = 1.4
	shape.shape = post
	shape.position.y = 0.7
	body.add_child(shape)
	body.collision_layer = 4  # she bumps into it, the camera does not
	add_child(body)


## How wide the glass is at this height.
static func _glass(y: float) -> float:
	for i in GLASS.size() - 1:
		var p: Vector2 = GLASS[i]
		var q: Vector2 = GLASS[i + 1]
		if y <= q.y:
			return lerpf(p.x, q.x, (y - p.y) / (q.y - p.y))
	return 0.14


func reach_distance(from: Vector3) -> float:
	return from.distance_to(to_global(Vector3(0.0, 0.0, -0.45))) * 1.7


func prompt() -> String:
	return "[E]  Pyöritä"


func interact(_who: Node) -> void:
	if _time >= 0.0:
		_turns = mini(_turns + 1, 3)  # she turns faster than the machine: it will not forget
		return
	_begin()


func _begin() -> void:
	_time = 0.0
	Sfx.play("ratchet", -9.0, 0.8)


func _process(delta: float) -> void:
	if _time >= 0.0:
		_time += delta
		var k := clampf(_time / TURN, 0.0, 1.0)
		# First a little back, then round and a little too far.
		_knob.rotation.z = -TAU * (k * k * (3.0 - 2.0 * k)) + 0.5 * sin(k * PI * 2.0) * (1.0 - k)
		_shaking.rotation.z = 0.05 * sin(_time * 38.0) * (1.0 - k)
		_shaking.scale = Vector3.ONE + Vector3(0.03, -0.05, 0.03) * sin(k * PI * 3.0) * (1.0 - k * 0.6)
		if k >= 1.0:
			_time = -1.0
			_knob.rotation.z = 0.0
			_shaking.rotation.z = 0.0
			_shaking.scale = Vector3.ONE
			_drop()
			if _turns > 0:
				_turns -= 1
				_begin()
	for i in range(_balls.size() - 1, -1, -1):
		if _roll(_balls[i], delta):
			(_balls[i][0] as Node3D).queue_free()
			_balls.remove_at(i)


func _drop() -> void:
	if _balls.size() >= MOST:
		return
	_given += 1
	var golden := _given % 7 == 0
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BALL
	sphere.height = BALL * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	ball.mesh = sphere
	ball.material_override = Mat.pair(Parts.GILT if golden else Sweets.CANDY[randi() % 5])
	add_child(ball)
	var aside := randf_range(-0.55, 0.55)
	_balls.append([ball, Vector3(0.0, 0.54, -0.28), Vector3(aside, 0.7, 0.0) + out_way.normalized() * randf_range(0.8, 1.3), 0.0, golden])
	Sfx.play("plop", -4.0, 1.4)


## One ball a step further. True when it is gone.
func _roll(it: Array, delta: float) -> bool:
	var ball: Node3D = it[0]
	it[3] += delta
	var age: float = it[3]
	var at: Vector3 = it[1]
	var speed: Vector3 = it[2]
	speed.y -= 7.0 * delta
	at += speed * delta
	if at.y < BALL and speed.y < 0.0:
		at.y = BALL
		if speed.y < -0.7:
			Sfx.play("blip", -16.0, 1.9 + randf() * 0.3)
			speed.y *= -0.62
		else:
			speed.y = 0.0
		speed.x *= 0.82
		speed.z *= 0.82
	it[1] = at
	it[2] = speed
	# It swells into a bubble, trembles, and pops.
	var grown := clampf((age - 2.4) / 1.3, 0.0, 1.0)
	var size := 1.0 + 2.6 * grown * grown * (3.0 - 2.0 * grown)
	if grown > 0.75:
		size *= 1.0 + 0.04 * sin(age * 50.0)
	ball.scale = Vector3.ONE * size
	ball.position = at + Vector3(0.0, BALL * (size - 1.0), 0.0)
	if grown < 1.0:
		return false
	var up := global_basis.y.normalized()
	Sfx.play("pop", -5.0, randf_range(0.9, 1.2))
	if it[4]:
		Sfx.play("chime", -8.0)
		Puffs.stars(self, ball.global_position, up)
	Puffs.ring(self, ball.global_position, up, 8, 0.45)
	return true
