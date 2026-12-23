extends Node3D
## The old owl Huhu on its stump, with spectacles on its beak. It has a riddle for everybody who asks: three pictures, and one of them
## is right. For every fifth one she has answered a glowing feather stands beside its stump. Its front is toward -Z.

const Nature := preload("res://scripts/nature.gd")
const Painted := preload("res://scripts/painted.gd")
const Mat := preload("res://scripts/mat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Voices := preload("res://scripts/voices.gd")
const Props := preload("res://scripts/props.gd")
const Gesture := preload("res://scripts/woods/gesture.gd")
const Riddles := preload("res://scripts/woods/riddles.gd")

const SEAT := 0.62
const FEATHERS := 5

var world
var _owl: Node3D
var _head: Node3D
var _lids: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _time := 0.0
var _blink := 2.0
var _shut := 0.0
var _tilt := 0.0
var _laugh := 0.0
var _hop := 0.0
var _last := -1
var _right := 0
var _shown: Array[Node3D] = []
var _rest := 0.0


func _ready() -> void:
	add_to_group("interactable")
	var stump := Nature.shape("stump")
	stump.scale = Vector3(1.05, SEAT / 0.62, 1.05)
	add_child(stump)
	Gesture.solid(self, 0.42, 1.2)
	_owl = Node3D.new()
	_owl.position.y = SEAT
	_owl.scale = Vector3.ONE * 1.12
	add_child(_owl)
	_owl.add_child(Nature.shape("woods_huhu"))
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.56, -0.02)
	_owl.add_child(_head)
	_head.add_child(Nature.shape("woods_huhu_head"))
	for side: String in ["left", "right"]:
		var eye := Node3D.new()
		eye.position = Nature.mark("woods_huhu_head", side) + Vector3(0.0, 0.0, 0.004)
		_head.add_child(eye)
		var paint := Painted.new()
		var face := Vector3(90.0, 0.0, 0.0)
		paint.put(Painted.drum(0.066, 0.064, 0.012, 18), Vector3.ZERO, [Color("ffc84a"), Color("d9912f")], face)
		eye.add_child(paint.shown())
		var pupil := Node3D.new()
		var dark := Painted.new()
		dark.put(Painted.drum(0.041, 0.040, 0.012, 16), Vector3(0.0, 0.0, -0.007), [Color("33242a"), Color("2a1d24")], face)
		dark.put(Painted.ball(0.011, 7, 5), Vector3(-0.014, 0.018, -0.016), [Color("fffaf0")])
		pupil.add_child(dark.shown())
		eye.add_child(pupil)
		_pupils.append(pupil)
		var lid := Node3D.new()
		var skin := Painted.new()
		skin.put(Painted.drum(0.069, 0.067, 0.030, 18), Vector3(0.0, -0.069, -0.009), [Color("d6ae80"), Color("a17d5c")], face)
		lid.position.y = 0.069
		lid.add_child(skin.shown())
		eye.add_child(lid)
		_lids.append(lid)
	var saved: Variant = Game.extra.get("huhu", 0)
	_right = int(saved) if saved is int or saved is float else 0
	for k in mini(_right / 5, FEATHERS):
		_feather(k)
	var lamp := Props.make("lantern")
	lamp.position = Vector3(0.62, 0.0, -0.30)
	add_child(lamp)
	for k in 3:  # its books
		var book := Painted.new()
		book.put(Painted.block(Vector3(0.30 - 0.03 * k, 0.06, 0.21), 0.01), Vector3(-0.66, 0.04 + 0.062 * k, -0.22), [[Color("8a62a8"), Color("5f4180")], [Color("4f78b8"), Color("35528c")], [Color("da2c38"), Color("a31f33")]][k], Vector3(0.0, 20.0 + 35.0 * k, 0.0), 0.2)
		add_child(book.shown())


## A feather of light that stands in the moss in a bow behind the stump.
func _feather(k: int) -> void:
	var a := deg_to_rad(90.0 + (k - 2) * 34.0)
	var node := Node3D.new()
	node.position = Vector3(cos(a) * 0.98, 0.0, sin(a) * 0.98)
	node.rotation = Vector3(0.0, -a + PI * 0.5, 0.0)
	var paint := Painted.new()
	var line: Array[Vector2] = []
	for t: Vector2 in [Vector2(0.0, 0.10), Vector2(0.055, 0.20), Vector2(0.092, 0.36), Vector2(0.084, 0.52), Vector2(0.045, 0.64), Vector2(0.0, 0.72), Vector2(-0.040, 0.63), Vector2(-0.075, 0.50), Vector2(-0.080, 0.34), Vector2(-0.048, 0.19)]:
		line.append(t)
	paint.put(Painted.plate(line, 0.012), Vector3.ZERO, [[Color("ffe28a")], [Color("a6f0d8")], [Color("ffb6d9")], [Color("b9c8ff")], [Color("ffd0a0")]][k])
	paint.put(Painted.tube([Vector3(0.0, -0.05, 0.0), Vector3(0.006, 0.4, -0.01), Vector3(0.0, 0.70, 0.0)], [0.012, 0.010, 0.004], 5, 2), Vector3.ZERO, [Color("fffbe8")])
	node.add_child(paint.shown())
	node.rotation.x = 0.0
	add_child(node)
	_shown.append(node)


func reach_distance(from: Vector3) -> float:
	var away := from.distance_to(to_global(Vector3(0.0, 0.0, -0.8)))
	return away if away < 1.7 and _rest <= 0.0 else INF


func prompt() -> String:
	return "[E]  Kysy arvoitus"


func interact(_who: Node) -> void:
	world.player.face_toward(global_position.normalized())
	var which := randi() % Riddles.ALL.size()
	while which == _last:
		which = randi() % Riddles.ALL.size()
	_last = which
	var riddle: Array = Riddles.ALL[which]
	var order := [1, 2, 3]
	order.shuffle()
	Sfx.paws("metsat_owl", -12.0, 1.15)
	_tilt = 1.0 if randf() < 0.5 else -1.0
	Game.page_requested.emit("res://scripts/woods/choose.gd", {"sign": "Huhun arvoitus", "ask": riddle[0], "does": "Tämä!",
			"list": order.map(func(k: int) -> Array: return riddle[k]), "done": func(k: int) -> bool: return _answer(order[k] == 1)})
	var words: AudioStream = Voices.find("Huhu", riddle[0])
	if words != null:
		Sfx.speak(words, Voices.pitch("Huhu"))


func _answer(right: bool) -> bool:
	if not right:
		_laugh = 0.9
		Sfx.paws("metsat_owl", -9.0, 1.7)
		return false
	get_tree().root.find_child("Hud", true, false).close_window()
	Sfx.hush()
	_right += 1
	Game.extra["huhu"] = _right
	_hop = 1.0
	_rest = 1.6
	Sfx.play("sparkle", -6.0)
	world.player.girl.celebrate()
	Puffs.stars(self, to_global(Vector3(0.0, 1.75, -0.2)), global_basis.y)
	if _right % 5 == 0:
		Game.save_game()
		if _shown.size() < FEATHERS:
			_feather(_shown.size())
			var one: Node3D = _shown.back()
			one.scale = Vector3.ONE * 0.05
			create_tween().tween_property(one, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			Puffs.stars(self, one.global_position + global_basis.y * 0.5, global_basis.y)
			Sfx.play("chime", -4.0)
		else:
			Game.coins += 10
			Game.changed.emit()
			Sfx.play("coin", -4.0)
	return true


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	var her: Vector3 = world.player.global_position
	if her.distance_to(global_position) > 30.0:
		return
	_time += delta
	_laugh = maxf(_laugh - delta, 0.0)
	_hop = maxf(_hop - delta * 1.4, 0.0)
	# It breathes, and hops when it is pleased.
	var breath := sin(_time * 1.7)
	var bounce := absf(sin(_laugh * 24.0)) * 0.025 * float(_laugh > 0.0)
	_owl.position.y = SEAT + bounce + 0.16 * sin(_hop * PI)
	_owl.scale = Vector3(1.0 + 0.010 * breath, 1.0 - 0.008 * breath, 1.0 + 0.010 * breath) * 1.12
	# The head turns after her, as far as an owl's can, and tips to one side when it thinks.
	var at := _owl.to_local(her + global_basis.y * 0.8)
	var near := at.length() < 7.0
	var turn := clampf(atan2(-at.x, -at.z), -1.9, 1.9) if near else 0.7 * sin(_time * 0.31)
	_tilt = move_toward(_tilt, 0.0, delta * 0.12)
	var goal := Vector3(clampf(atan2(at.y - 0.7, Vector2(at.x, at.z).length()), -0.5, 0.4) if near else 0.0, turn, 0.42 * _tilt + 0.08 * sin(_time * 0.9))
	var k := 1.0 - exp(-delta * 5.0)
	_head.rotation = Vector3(lerpf(_head.rotation.x, goal.x, k), lerpf(_head.rotation.y, goal.y, k), lerpf(_head.rotation.z, goal.z, k))
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.6, 4.5)
		_shut = 1.0
	_shut = move_toward(_shut, 0.0, delta * 4.5)
	var lid := maxf(sin(clampf(_shut, 0.0, 1.0) * PI), 0.62 if _laugh > 0.0 else (0.18 if near else 0.55))
	for i in 2:
		_lids[i].scale.y = maxf(lid, 0.02)
		_lids[i].visible = lid > 0.03
		_pupils[i].position.x = 0.012 * sin(_time * 0.8)
	for i in _shown.size():
		_shown[i].rotation.z = 0.10 * sin(_time * 1.3 + i * 1.7)
