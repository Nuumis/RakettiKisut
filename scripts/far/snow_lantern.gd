extends Node3D
## A lantern built of snowballs, as children do in Finland: "[E]  Sytytä", and there is a warm light inside, that shines
## out between the balls. It burns until she has been gone from there for some time.

const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")
const Lit := preload("res://scripts/props/lit.gd")
const SNOW := [Color("fdfcf6"), Color("b9c6e2")]
const FORGETS := 240.0

signal lit

var world: Node3D
var burns := false

var _flame: Node3D
var _balls := {}          # false: how the balls look by themselves, true: with the light on them
var _away := 0.0


func _ready() -> void:
	add_to_group("interactable")
	for bright: bool in [false, true]:
		_balls[bright] = _snowballs(Mat.glow(Color("b8917c")) if bright else Mat.pair(SNOW))
	_balls[true].visible = false
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cone := CylinderShape3D.new()
	cone.radius = 0.33
	cone.height = 0.6
	shape.shape = cone
	shape.position.y = 0.3
	body.add_child(shape)
	add_child(body)
	_flame = Node3D.new()
	add_child(_flame)
	# The light between the balls: a warm cone inside, that one sees through the gaps.
	Build.lathe(_flame, [Vector3(0.0, 0.56, 0.0), Vector3(0.10, 0.47, 0.0), Vector3(0.215, 0.30, 0.0), Vector3(0.300, 0.12, 0.0), Vector3(0.335, 0.02, 0.0)], Mat.glow(Color("ffc765")))
	Build.no_shadows(_flame)
	_flame.visible = false


func _snowballs(snow: Material) -> Node3D:
	var balls := Node3D.new()
	add_child(balls)
	for row: Array in [[0.0, 0.30, 9], [0.145, 0.245, 7], [0.285, 0.170, 5], [0.41, 0.085, 3]]:
		for k in int(row[2]):
			var a := TAU * (k + 0.5 * float(int(row[0] * 10.0) % 2)) / float(row[2])
			Build.sphere(balls, 0.098, snow, Vector3(sin(a) * row[1], 0.075 + row[0], cos(a) * row[1]), Vector3.ONE, 8)
	Build.sphere(balls, 0.095, snow, Vector3(0.0, 0.60, 0.0), Vector3.ONE, 8)
	Build.melt(balls)
	return balls


func reach_distance(from: Vector3) -> float:
	var far := from.distance_to(global_position)
	return far if not burns and far < 1.4 else INF


func prompt() -> String:
	return "[E]  Sytytä"


func interact(_who: Node) -> void:
	if burns:
		return
	burns = true
	_away = 0.0
	Sfx.play("sparkle", -9.0, randf_range(0.75, 0.95))
	_show(true)
	_flame.scale = Vector3(0.6, 0.3, 0.6)
	create_tween().tween_property(_flame, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var glow := Lit.new()
	glow.name = "Glow"
	glow.when = "on"
	glow.paints = true  # (no real lights: they are dear in the browser)
	glow.lamps = [Vector3(0.0, 0.3, 0.0)] as Array[Vector3]
	glow.halos = [Vector3(0.0, 0.3, 0.0)] as Array[Vector3]
	glow.reach = 2.4
	glow.wide = 0.9
	add_child(glow)
	lit.emit()


func _process(delta: float) -> void:
	if not burns:
		return
	_away = 0.0 if world.player.global_position.distance_to(global_position) < 25.0 else _away + delta
	if _away > FORGETS:
		burns = false
		_show(false)
		get_node(^"Glow").queue_free()


func _show(bright: bool) -> void:
	_flame.visible = bright
	_balls[true].visible = bright
	_balls[false].visible = not bright
