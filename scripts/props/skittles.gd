extends Node3D
## Skittles one can play with: Props.make("skittles", {}, {"rolls": true}). She runs into the wooden ball, it rolls, and the six cats
## tumble over each other; one that is only grazed wobbles and stays. When all lie down she cheers. A while later they hop up again
## one after another, and the ball comes back to its place. There is no button and nothing to read.

const Clay := preload("res://scripts/clay.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Rolling := preload("res://scripts/props/rolling.gd")
const Pal := preload("res://scripts/pal.gd")

const NEAR := 16.0
## So much bigger than those that only stand about: half as high as she is, so that she sees them past herself.
const BIG := 1.45
## Metres: how high one is, the half of its foot, the half of its belly.
const HIGH := 0.337 * BIG
const FOOT := 0.046 * BIG
const BELLY := 0.062 * BIG
## How fast one falls; and it stands up again from less than this (radians).
const PULL := 27.0
const TIPS := 0.30
## Seconds until they get up: when all lie, and when some do and nobody plays any more.
const SOON := 3.4
const LATER := 9.0

enum {STANDS, FALLS, LIES, RISES}

## All of them lie on the ground.
signal all_down

var ball: Node3D
var _pins: Array[Dictionary] = []
var _quiet := 0.0
var _wait := 0.0
var _near := false
var _won := false


## Puts them up: three rows, the ball in front (-Z).
func set_up(colors := {}) -> void:
	var tones := [Pal.RED, Pal.YELLOW, Pal.DENIM, Pal.LEAF, Pal.RED, Pal.YELLOW]
	var k := 0
	for row in 3:
		for i in row + 1:
			var skin := MeshInstance3D.new()
			skin.mesh = Clay.mesh("prop_skittle")
			skin.material_override = Paint.of("prop_skittle", {"stripe": colors.get(["red", "yellow", "blue", "green", "red", "yellow"][k], tones[k])})
			skin.visibility_range_end = 45.0
			skin.set_meta("keep", true)
			add_child(skin)
			_pins.append({"skin": skin, "home": Vector3((i - row * 0.5) * 0.36, 0.0, 0.10 + row * 0.31), "turn": float((k * 37) % 30 - 15) * 0.0174, "at": Vector3.ZERO,
					"way": Vector3.BACK, "lean": 0.0, "fall": 0.0, "slide": Vector3.ZERO, "spin": 0.0, "is": STANDS, "time": 0.0, "from": Transform3D.IDENTITY})
			k += 1
	ball = Rolling.new()
	ball.name = "Ball"
	ball.wide = float(Clay.mesh("prop_skittle_ball").get_meta("marks")["ball"][0]) * BIG
	var core := Node3D.new()
	core.position.y = ball.wide
	core.set_meta("keep", true)
	ball.add_child(core)
	ball.shape = core
	var skin := MeshInstance3D.new()
	skin.mesh = Clay.mesh("prop_skittle_ball")
	skin.material_override = Paint.of("prop_skittle_ball", {"ball": colors["ball"]} if colors.has("ball") else {})
	skin.scale = Vector3.ONE * BIG
	skin.position.y = -core.position.y
	skin.visibility_range_end = 45.0
	core.add_child(skin)
	ball.position = Vector3(0.06, 0.0, -1.05)
	add_child(ball)
	for pin in _pins:
		pin["at"] = pin["home"]
		_show(pin)


func _ready() -> void:
	# Each stands on the ground where it is, and the ball likes to roll to the middle of them.
	var up := global_basis.y.normalized()
	for pin in _pins:
		var there := to_global(pin["home"])
		if ball._planet != null:
			var floor_: Vector3 = ball._planet.ground_point(there.normalized())
			pin["home"].y = clampf((floor_ - global_position).dot(up), -0.12, 0.12)
		pin["at"] = pin["home"]
		_show(pin)
	ball.goal = to_global(_pins[4]["home"])


## How many lie on the ground.
func down() -> int:
	return _pins.filter(func(pin: Dictionary) -> bool: return pin["is"] == LIES).size()


func _physics_process(delta: float) -> void:
	_wait -= delta
	var girls := get_tree().get_nodes_in_group("girl_body")
	if _wait <= 0.0:
		_wait = 0.4
		_near = false
		for girl: Node3D in girls:
			_near = _near or girl.global_position.distance_squared_to(global_position) < NEAR * NEAR
	if not _near:
		return
	_quiet += delta
	for other: Node3D in get_tree().get_nodes_in_group("rolling_ball"):
		_meets(to_local(other.global_position), global_basis.inverse() * (other._speed as Vector3), float(other.wide), other)
	for girl: Node3D in girls:
		var fast: Vector3 = girl.get("velocity") if girl.get("velocity") is Vector3 else Vector3.ZERO
		_meets(to_local(girl.global_position), global_basis.inverse() * fast, 0.17, null)
	var moving := false
	for pin in _pins:
		if pin["is"] in [FALLS, RISES] or (pin["is"] == LIES and pin["slide"].length() > 0.02):
			_move(pin, delta)
			moving = true
	if moving:
		return
	var lying := down()
	if lying == _pins.size() and not _won:
		_won = true
		all_down.emit()
		_cheer(girls)
	if lying > 0 and _quiet > (SOON if _won else LATER):
		_get_up()


## What comes at them at `at` with this speed (both in this node's frame), so and so wide.
func _meets(at: Vector3, fast: Vector3, wide: float, rolls: Node3D) -> void:
	if absf(at.y) > 0.45:
		return
	for pin in _pins:
		if pin["is"] in [LIES, RISES]:
			continue
		var off: Vector3 = pin["at"] - at
		off.y = 0.0
		if off.length() > wide + BELLY or (pin["is"] == FALLS and pin["lean"] > 0.12):
			continue
		var way := off.normalized() if off.length() > 0.01 else Vector3.BACK
		var push := Vector3(fast.x, 0.0, fast.z).dot(way)
		if push < 0.12:
			continue
		_hit(pin, way, push)
		if rolls != null:
			rolls._speed -= global_basis * way * push * 0.42
			rolls._left = 0.0


func _hit(pin: Dictionary, way: Vector3, push: float) -> void:
	pin["is"] = FALLS
	pin["way"] = way
	pin["fall"] = maxf(pin["fall"], push * 3.1)
	pin["slide"] = way * push * 0.42
	pin["spin"] = randf_range(-2.0, 2.0) * push
	_quiet = 0.0
	Sfx.play("wood", -15.0 + minf(push * 2.0, 6.0), randf_range(1.0, 1.45))


func _move(pin: Dictionary, delta: float) -> void:
	if pin["is"] == RISES:
		pin["time"] += delta
		var part := clampf(pin["time"] / 0.42, 0.0, 1.0)
		if part <= 0.0:
			return
		var home := Transform3D(Basis(Vector3.UP, pin["turn"]) * Basis.from_scale(Vector3.ONE * BIG), pin["home"])
		var from: Transform3D = pin["from"]
		var now := from.interpolate_with(home, smoothstep(0.0, 0.85, part))
		now.origin.y += sin(part * PI) * 0.30
		pin["skin"].transform = now
		if part >= 1.0:
			pin.merge({"is": STANDS, "at": pin["home"], "lean": 0.0, "fall": 0.0, "spin": 0.0, "slide": Vector3.ZERO}, true)
			Sfx.play("wood", -20.0, 1.35)
			_show(pin)
		return
	pin["at"] += pin["slide"] * delta
	pin["slide"] *= exp(-delta * (4.6 if pin["is"] == LIES else 2.0))
	if pin["is"] == FALLS:
		var lean: float = pin["lean"]
		pin["fall"] += (sin(lean) * PULL if lean > TIPS else -PULL * 0.42) * delta
		pin["lean"] = lean + pin["fall"] * delta
		pin["turn"] += pin["spin"] * delta * 0.4
		if pin["lean"] < 0.0:
			# It wobbles over to the other side, a little less each time.
			pin["lean"] = 0.0
			pin["way"] = -pin["way"]
			pin["fall"] = -pin["fall"] * 0.55
			if pin["fall"] < 0.35:
				pin.merge({"is": STANDS, "fall": 0.0, "slide": Vector3.ZERO}, true)
		elif pin["lean"] > PI * 0.5:
			pin["lean"] = PI * 0.5
			if pin["fall"] > 2.2:
				Sfx.play("wood", -19.0, randf_range(0.8, 1.0))
				pin["fall"] *= -0.26
			else:
				pin["is"] = LIES
				pin["fall"] = 0.0
		elif pin["lean"] > 0.5 and pin["fall"] > 0.0:
			_topples_others(pin)
	else:
		# It rolls round a little on the ground.
		pin["way"] = pin["way"].rotated(Vector3.UP, pin["spin"] * pin["slide"].length() * delta)
	_show(pin)


## The next one gets it on its belly.
func _topples_others(pin: Dictionary) -> void:
	var head: Vector3 = pin["at"] + pin["way"] * (FOOT + HIGH * 0.85 * sin(pin["lean"]))
	for other in _pins:
		if other["is"] != STANDS:
			continue
		var near := Geometry3D.get_closest_point_to_segment(other["at"], pin["at"], head)
		var off: Vector3 = other["at"] - near
		off.y = 0.0
		if off.length() < BELLY * 1.9 and pin["way"].dot(other["at"] - pin["at"]) > 0.05:
			var way: Vector3 = (pin["way"] * 1.4 + off.normalized()).normalized()
			_hit(other, way, clampf(pin["fall"] * 0.20, 0.7, 2.6))


func _show(pin: Dictionary) -> void:
	var way: Vector3 = pin["way"]
	var lean: float = pin["lean"]
	var edge := way * FOOT
	var tipped := Basis(Vector3.UP.cross(way).normalized(), lean)
	pin["skin"].transform = Transform3D(tipped * Basis(Vector3.UP, pin["turn"]) * Basis.from_scale(Vector3.ONE * BIG), pin["at"] + edge - tipped * edge + Vector3.UP * (BELLY - FOOT) * sin(lean))


func _get_up() -> void:
	_quiet = 0.0
	_won = false
	var k := 0
	for pin in _pins:
		if pin["is"] == LIES:
			pin["is"] = RISES
			pin["time"] = -0.13 * k
			pin["from"] = pin["skin"].transform
			k += 1
	ball.go_home()


func _cheer(girls: Array) -> void:
	Sfx.play("sparkle", -12.0, 1.1)
	var best: Node3D = null
	for girl: Node3D in girls:
		if best == null or girl.global_position.distance_squared_to(global_position) < best.global_position.distance_squared_to(global_position):
			best = girl
	if best != null and best.get("girl") != null and best.global_position.distance_to(global_position) < 8.0 and best.girl.has_method("celebrate"):
		best.girl.celebrate()
