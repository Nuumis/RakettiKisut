extends Node3D
## A little toy rocket on its stand: "[E]  Laukaise", and it whooshes up, a parachute opens and it comes slowly down to
## where it stood. Zero is on the ground below it.

const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")
const Puffs := preload("res://scripts/puffs.gd")
const FOOT := 0.22
const HIGH := 8.0
## So far it leans away from her as it rises, so that she sees it go.
const AWAY := 9.0
const SHAKES := 0.7      # it shakes on its stand
const RISES := 2.1
const FALLS := 8.0

signal landed

var world: Node3D
## Seconds since it was launched; less than 0: it stands there.
var time := -1.0

var _body: Node3D
var _flame: Node3D
var _chute: Node3D
var _puff := 0.0
var _lean := Vector3.ZERO


func _ready() -> void:
	add_to_group("interactable")
	var stand := Node3D.new()
	add_child(stand)
	Build.cylinder(stand, 0.42, 0.48, 0.10, Mat.pair(Pal.GREY), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 14)
	Build.cylinder(stand, 0.26, 0.30, 0.10, Mat.pair(Pal.DENIM), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 14)
	Build.melt(stand)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tall := CylinderShape3D.new()
	tall.radius = 0.40
	tall.height = 1.2
	shape.shape = tall
	shape.position.y = 0.5
	solid.add_child(shape)
	add_child(solid)
	_body = Node3D.new()
	_body.position.y = FOOT
	add_child(_body)
	var skin := Node3D.new()
	_body.add_child(skin)
	Build.lathe(skin, [Vector3(0.055, 0.66, 0.0), Vector3(0.135, 0.48, 0.0), Vector3(0.155, 0.30, 0.0), Vector3(0.120, 0.08, 0.0), Vector3(0.0, 0.08, 0.0)], Mat.pair(Pal.CREAM))
	Build.lathe(skin, [Vector3(0.0, 0.84, 0.0), Vector3(0.040, 0.75, 0.0), Vector3(0.098, 0.59, 0.0), Vector3(0.0, 0.57, 0.0)], Mat.pair(Pal.RED))
	for k in 3:
		var fin := Build.pivot(skin, Vector3.ZERO, Vector3(0.0, 60.0 + 120.0 * k, 0.0))
		Build.plate(fin, [Vector2(0.10, 0.28), Vector2(0.10, 0.08), Vector2(0.27, -0.02), Vector2(0.25, 0.12)], 0.035, Mat.pair(Pal.RED), Vector3.ZERO, Vector3.ZERO, 0.01)
	Build.torus(skin, 0.045, 0.070, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.42, -0.146), Vector3(90.0, 0.0, 0.0))
	Build.sphere(skin, 0.05, Mat.pair(Pal.DENIM), Vector3(0.0, 0.42, -0.130), Vector3(1.0, 1.0, 0.5), 10)
	Build.melt(skin)
	_flame = Build.cylinder(_body, 0.07, 0.0, 0.32, Mat.glow(Color("ffc24d")), Vector3(0.0, -0.08, 0.0), Vector3.ZERO, 8)
	_flame.visible = false
	_chute = Node3D.new()
	_chute.position.y = 0.80
	_body.add_child(_chute)
	for k in 8:
		var a := TAU * k / 8.0
		Build.rope(_chute, [Vector3.ZERO, Vector3(sin(a) * 0.52, 0.62, cos(a) * 0.52)], [0.006, 0.006], Mat.pair(Pal.WHITE), 4, 1)
	Build.lathe(_chute, [Vector3(0.0, 0.98, 0.0), Vector3(0.22, 0.94, 0.02), Vector3(0.44, 0.80, 0.04), Vector3(0.56, 0.60, 0.05), Vector3(0.50, 0.62, 0.05), Vector3(0.38, 0.76, 0.03), Vector3(0.0, 0.90, 0.0)], Mat.pair(Pal.ROSE), Vector3.ZERO, Vector3.ZERO, 8)
	Build.melt(_chute)
	_chute.visible = false


func reach_distance(from: Vector3) -> float:
	var far := from.distance_to(global_position)
	return far * 0.8 if time < 0.0 and far < 1.9 else INF


func prompt() -> String:
	return "[E]  Laukaise"


func interact(_who: Node) -> void:
	if time >= 0.0:
		return
	time = 0.0
	var her: Vector3 = to_local(world.player.global_position)
	_lean = -Vector3(her.x, 0.0, her.z).normalized() * AWAY
	Sfx.play("ratchet", -6.0)


func _process(delta: float) -> void:
	if time < 0.0:
		return
	var before := time
	time += delta
	var up := global_basis.y.normalized()
	if time < SHAKES:
		_body.position = Vector3(0.012 * sin(time * 70.0), FOOT, 0.0)
		return
	if before < SHAKES:
		Sfx.play("foomp", -2.0, 0.8)
		Sfx.play("whoosh", -2.0, 0.8)
		Puffs.ring(self, to_global(Vector3(0.0, 0.1, 0.0)), up, 12, 1.1)
		_flame.visible = true
	var t := time - SHAKES
	if t < RISES:
		var k := t / RISES
		_body.position = Vector3(0.0, FOOT + HIGH * (1.0 - pow(1.0 - k, 2.2)) * smoothstep(0.0, 0.12, k), 0.0) + _lean * k * k
		_body.rotation = Vector3(_lean.z, 0.0, -_lean.x) / AWAY * 0.45 * smoothstep(0.1, 0.6, k)
		_flame.scale = Vector3(1.0, 1.0 + 0.4 * sin(t * 50.0), 1.0) * smoothstep(1.0, 0.7, k)
		_puff -= delta
		if _puff <= 0.0 and k < 0.7:
			_puff = 0.05
			Puffs.one(self, _body.global_position, -up * 0.6, 0.10)
		return
	if t - delta < RISES:
		_flame.visible = false
		_chute.visible = true
		Sfx.play("pop", -5.0, 0.9)
		_chute.scale = Vector3.ONE * 0.1
	var s := t - RISES
	_chute.scale = Vector3.ONE * minf(1.0, 0.1 + s * 3.0)
	var down := clampf(s / FALLS, 0.0, 1.0)
	var loose := smoothstep(0.0, 0.1, down) * smoothstep(1.0, 0.86, down)
	_body.position = Vector3(1.1 * sin(s * 0.9) * loose, FOOT + HIGH * (1.0 - down), 0.8 * sin(s * 0.7 + 0.4) * loose) + _lean * smoothstep(1.0, 0.0, down)
	_body.rotation = Vector3(0.12 * sin(s * 1.6) * loose, s * 0.4 * loose, 0.16 * sin(s * 1.3) * loose)
	if down >= 1.0:
		time = -1.0
		_body.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, FOOT, 0.0))
		_chute.visible = false
		Sfx.play("land", -4.0, 1.2)
		Puffs.ring(self, to_global(Vector3(0.0, 0.15, 0.0)), up, 7, 0.6)
		landed.emit()
