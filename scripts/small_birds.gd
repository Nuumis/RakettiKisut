extends Node3D
## A few small birds on a sign or a ridge. They look about, hop a little to the side, and when she comes right under them
## they are off in a flutter to another place (`away`), and come back one by one when it is quiet again. Two draws, however many.
##
##     var birds := preload("res://scripts/small_birds.gd").new()
##     birds.perches = [Vector3(-1.0, 3.4, -2.8), ...]      # where they like to sit, in the metres of the parent
##     birds.away = [Vector3(...), ...]                     # where they flee to, as many
##     add_child(birds)
##     birds.live(delta, at)                                # every frame while she is near; `at`: where she is, in the same metres

const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")

const BLUE := [Color("5f9cc0"), Color("3f7197")]
const BELLY := [Color("f4d469"), Color("cda343")]
## How near she may come before they fly.
const SHY := 4.7

var perches: Array[Vector3] = []
var away: Array[Vector3] = []

var _bodies: MultiMesh
var _wings: MultiMesh
var _birds: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()
var _time := 0.0


func _ready() -> void:
	_dice.seed = 5 + perches.size()
	var body := Painted.new()
	body.put(Painted.ball(0.5, 9, 6), Vector3(0, 0.075, 0.005), BLUE, Vector3(-18, 0, 0), Vector3(0.13, 0.13, 0.17))
	body.put(Painted.ball(0.5, 9, 6), Vector3(0, 0.066, -0.014), BELLY, Vector3(-18, 0, 0), Vector3(0.118, 0.118, 0.16))
	body.put(Painted.ball(0.5, 9, 6), Vector3(0, 0.158, -0.05), Pal.WHITE, Vector3.ZERO, Vector3(0.108, 0.1, 0.108))
	body.put(Painted.cap(0.056, 9, 3, 92.0), Vector3(0, 0.163, -0.048), BLUE, Vector3(-8, 0, 0))
	body.put(Painted.lathe([Vector2(0.013, 0.0), Vector2(0.0, 0.036)], 5), Vector3(0, 0.155, -0.098), Pal.DARK, Vector3(-95, 0, 0))
	body.put(Painted.block(Vector3(0.036, 0.008, 0.11), 0.003), Vector3(0, 0.062, 0.12), Painted.tone(BLUE, -0.12), Vector3(14, 0, 0))
	for s: float in [-1.0, 1.0]:
		body.put(Painted.ball(0.0095, 6, 4), Vector3(s * 0.036, 0.166, -0.088), Pal.DARK)
		body.put(Painted.tube([Vector3(0, 0.03, 0), Vector3(0.0, 0.0, -0.01)], 0.005, 3, 1), Vector3(s * 0.025, 0, 0), Pal.DARK)
	var wing := Painted.new()
	wing.add(Painted.sheet([[Vector3(0, 0, -0.055), Vector3(0.07, 0.006, -0.045), Vector3(0.15, 0, 0.01)], [Vector3(0, 0, 0.055), Vector3(0.065, 0.006, 0.07), Vector3(0.15, 0, 0.03)]]), Transform3D.IDENTITY, Painted.tone(BLUE, -0.1))
	wing.add(Painted.sheet([[Vector3(0, 0, -0.055), Vector3(0.07, 0.006, -0.045), Vector3(0.15, 0, 0.01)], [Vector3(0, 0, 0.055), Vector3(0.065, 0.006, 0.07), Vector3(0.15, 0, 0.03)]], false, true), Transform3D.IDENTITY, Painted.tone(BLUE, -0.1))
	_bodies = _many(body, perches.size())
	_wings = _many(wing, perches.size() * 2)
	for i in perches.size():
		_birds.append({"at": perches[i], "from": perches[i], "to": perches[i], "fly": -1.0, "long": 1.0, "home": true, "turn": _dice.randf_range(-0.6, 0.6), "want": 0.0, "wait": _dice.randf_range(0.5, 3.0), "hop": 0.0, "quiet": 0.0})
		_birds[i]["want"] = _birds[i]["turn"]
	live(0.0, Vector3.INF)


func _many(paint: Painted, count: int) -> MultiMesh:
	var it := MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = paint.mesh()
	many.instance_count = count
	it.multimesh = many
	it.material_override = Painted.coat()
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.visibility_range_end = 26.0
	var all := AABB(perches[0], Vector3.ZERO)
	for p: Vector3 in perches + away:
		all = all.expand(p)
	it.custom_aabb = all.grow(1.5)
	add_child(it)
	return many


func live(delta: float, at: Vector3) -> void:
	_time += delta
	var flushed := false
	for i in _birds.size():
		var it := _birds[i]
		var here: Vector3 = it["at"]
		var scared := here.distance_to(at) < SHY
		if it["fly"] > -0.9:
			it["fly"] = float(it["fly"]) + delta / float(it["long"])
			var t := clampf(it["fly"], 0.0, 1.0)
			# Up with a start, then a long curve, and slower before it sits down.
			var s := 1.0 - pow(1.0 - t, 1.7)
			var a: Vector3 = it["from"]
			var c: Vector3 = it["to"]
			var before := here
			here = a.lerp(c, s) + Vector3(sin(t * PI) * 0.7 * (1.0 if i % 2 == 0 else -1.0), sin(sqrt(t) * PI) * 0.75, -sin(t * PI) * 0.8)
			it["at"] = here
			var way := here - before
			if Vector2(way.x, way.z).length() > 0.001:
				it["turn"] = lerp_angle(it["turn"], atan2(-way.x, -way.z), 1.0 - exp(-delta * 12.0))
			if t >= 1.0:
				it["fly"] = -1.0
				it["at"] = c
				it["wait"] = _dice.randf_range(0.3, 1.0)
				it["want"] = _dice.randf_range(-0.8, 0.8)
				it["quiet"] = 0.0
		else:
			it["quiet"] = float(it["quiet"]) + delta
			if it["home"] and scared:
				_off(it, away[i], _dice.randf_range(0.0, 0.16))
				flushed = true
			elif not it["home"] and it["quiet"] > 5.0 + i * 1.7 and perches[i].distance_to(at) > SHY + 1.2:
				_off(it, perches[i], 0.0)
			it["wait"] = float(it["wait"]) - delta
			if it["wait"] <= 0.0:
				it["wait"] = _dice.randf_range(0.5, 3.4)
				it["want"] = _dice.randf_range(-1.1, 1.1)
				it["hop"] = 1.0
			it["turn"] = lerp_angle(it["turn"], it["want"], 1.0 - exp(-delta * 16.0))
			it["hop"] = move_toward(it["hop"], 0.0, delta * 5.5)
		var flying: bool = it["fly"] > -0.9
		var up := sin(float(it["hop"]) * PI) * 0.045
		var nod := 0.0 if flying else 0.12 * sin(_time * 1.3 + i * 2.0) * maxf(0.0, sin(_time * 0.7 + i))
		var body := Transform3D((Basis(Vector3.UP, it["turn"]) * Basis(Vector3.RIGHT, -0.25 if flying else nod)).scaled(Vector3.ONE * 1.25), here + Vector3(0.0, up, 0.0))
		_bodies.set_instance_transform(i, body)
		for k in 2:
			var s := 1.0 - 2.0 * k
			var open := sin(_time * 46.0 + i) * 0.9 + 0.25 if flying else -1.32
			var wing := Transform3D(Basis(Vector3.BACK, open), Vector3(0.05, 0.1, 0.01))
			if not flying:
				wing = Transform3D(Basis(Vector3.BACK, -1.38) * Basis(Vector3.UP, -0.85), Vector3(0.056, 0.118, -0.01))
			_wings.set_instance_transform(i * 2 + k, body * Transform3D(Basis.from_scale(Vector3(s, 1.0, 1.0)), Vector3.ZERO) * wing)
	if flushed:
		Sfx.play("chirp", -19.0, _dice.randf_range(1.05, 1.25))


func _off(it: Dictionary, to: Vector3, late: float) -> void:
	it["from"] = it["at"]
	it["to"] = to
	it["home"] = perches.has(to)
	it["long"] = maxf(0.8, (it["from"] as Vector3).distance_to(to) / 2.6)
	it["fly"] = -late
