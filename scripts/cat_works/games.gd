extends RefCounted
## In the park: chess, a kite, a pram, clapping and dancing.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"chess": return Chess.new()
		"kite": return Kite.new()
		"pram": return Pram.new()
		"cheer": return Cheer.new()
		"dance": return Dance.new()
	return null


## Plays chess: thinks for a long time, moves one piece, and is pleased. Alone it turns the board round and
## plays the other side too, just as earnestly. Two of them: BusyCat.group([a, b], {"as": "chess"}).
class Chess extends Work:
	enum { TABLE, BOARD, PIECE }
	const CELL := 0.034
	const TOP := 0.205

	## The middle of the table's top, seen from the cat.
	var middle := Vector3.ZERO
	## The other player's work, and whether this one only has its paws (the board is the other's).
	var mate: Work
	var guest := false
	var my_turn := true
	var cells := [Vector2i(1, 4), Vector2i(4, 5), Vector2i(2, 5), Vector2i(3, 3), Vector2i(1, 1), Vector2i(4, 2), Vector2i(3, 0), Vector2i(2, 1)]
	var turned := 0.0
	var _turning := 0.0
	var _piece := 0
	var _to := Vector2i.ZERO
	var _near_side := 0          # whose pieces are nearest: 0 the white ones, 1 the red ones
	var lift := {}               # which piece is off the board, and where (seen from the owner of the board)

	func _init() -> void:
		seats = ["chair"]
		lengths = {"think": 6.4, "move": 3.6, "spin": 2.6, "pleased": 2.8, "wait": 3.4}
		main = ["think"]
		still = "wait"
		waver = LEFT
		home = Vector3(0.0, 0.05, -0.20)

	func begin() -> void:
		guest = cat.tool_kind == "guest"
		if not guest:
			take_tool("cat_chess")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, TOP * _grown(), -0.185 - 0.095 * _grown())

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.8), 0.65, 1.08)

	## Whose board it is, or null while the other one is doing something else.
	func _host() -> Chess:
		if not guest:
			return self
		return mate as Chess if mate != null and mate.tool != null else null

	func next() -> String:
		var together := mate != null
		match act:
			"think":
				return "move" if _host() != null and (my_turn or not together) else "wait"
			"move":
				return "pleased"
			"pleased":
				if together:
					my_turn = false
					(mate as Chess).my_turn = true
				if together or guest:
					return "wait"
				return "spin"
			"wait":
				return "think" if my_turn or not together else "wait"
		return "think"

	func began() -> void:
		if act == "move":
			_choose()

	## Which piece goes where: one or two squares, to a free one.
	func _choose() -> void:
		var host := _host()
		if host == null:
			return
		var side := (1 if guest else 0) if mate != null else _near_side
		for again in 30:
			_piece = side * 4 + dice.randi() % 4
			var from: Vector2i = host.cells[_piece]
			_to = from + Vector2i(dice.randi_range(-2, 2), dice.randi_range(-2, 2))
			if _to != from and _to.x >= 0 and _to.x < 6 and _to.y >= 0 and _to.y < 6 and not host.cells.has(_to):
				# (on its own half, where its paw reaches)
				var near_ := _from_me(_to)
				if near_.z - middle.z > -0.045:
					return
		_to = host.cells[_piece]

	## A square, seen from this cat; `host`: seen from the owner of the board.
	func _square(cell: Vector2i) -> Vector3:
		return middle + ry(turned) * Vector3((cell.x - 2.5) * CELL, 0.013, (cell.y - 2.5) * CELL) * _grown()

	func _from_me(cell: Vector2i) -> Vector3:
		var host := _host()
		var at := host._square(cell)
		return at if host == self else cat.global_transform.affine_inverse() * (host.cat.global_transform * at)

	func _way() -> Vector3:
		# Where the piece is on its way, seen from this cat.
		var host := _host()
		if host == null:
			return middle
		var from := _from_me(host.cells[_piece])
		var to := _from_me(_to)
		var up := keys([1.35, 0.0, 1.70, 1.0, 2.40, 1.0, 2.70, 0.0], t)
		# Here? No, there.
		return from.lerp(to, keys([1.55, 0.0, 1.95, 0.75, 2.15, 0.75, 2.45, 1.0], t)) + Vector3(0.0, 0.040 * up, 0.0)

	func move(p: PackedFloat32Array) -> void:
		p[K.HIP_PITCH] -= 0.06
		match act:
			"think":
				# The chin on a paw; the eyes go from piece to piece; the tip of the tail thinks too.
				var rest := keys([0.2, 0.0, 1.0, 1.0, 5.9, 1.0, 6.4, 0.6], t)
				p[K.CHEST] -= 0.14 * rest
				p[K.HIP_PITCH] -= 0.08 * rest
				p[K.LEAN] -= 0.10 * rest
				look_to(p, middle + Vector3(0.05 * sin(t * 1.9), 0.0, 0.04 * cos(t * 1.3)), 0.85)
				p[K.FACE_TIP] -= 0.16 * rest
				p[K.LID] = minf(p[K.LID], lerpf(1.0, 0.45, rest * hump(1.5, 5.0, t)))
				p[K.TAIL_HOOK] = 0.6 * maxf(0.0, sin(t * 3.1))
				var idea := hump(5.0, 6.0, t)
				p[K.LID] = lerpf(p[K.LID], 1.0, idea)
				p[K.HEAD] += 0.16 * idea
			"move":
				var out := keys([0.2, 0.0, 0.9, 1.0, 2.8, 1.0, 3.4, 0.0], t)
				p[K.HIP_PITCH] -= 0.10 * out
				p[K.CHEST] -= 0.12 * out
				look_to(p, _way(), 0.9)
				p[K.LID] = minf(p[K.LID], 0.8)
				p[K.MOUTH] = 0.10 * hump(1.3, 2.8, t)
			"spin":
				look_to(p, middle, 0.7)
				p[K.TWIST] += 0.18 * hump(0.4, 1.4, t)
				var other := rise(1.6, 2.0, t)
				p[K.LID] = lerpf(p[K.LID], 0.5, other)
				p[K.FACE_TIP] += 0.20 * other
			"pleased":
				var good := keys([0.1, 0.0, 0.5, 1.0, 2.2, 1.0, 2.7, 0.0], t)
				p[K.HIP_PITCH] += 0.14 * good
				p[K.CHEST] += 0.08 * good
				p[K.HEAD] += 0.20 * good
				p[K.FACE_TIP] += 0.10 * sin(t * 3.0) * good
				bliss(p, good)
			"wait":
				p[K.FACE_X] = 0.25 * sin(t * 1.2) * (1.0 - hailing)
				p[K.HEAD] += 0.05 + 0.10 * hump(0.5, 2.6, t)
				p[K.LID] = lerpf(1.0, 0.7, hump(1.0, 3.0, t))
				p[K.TAIL_HOOK] = 0.4 * maxf(0.0, sin(t * 2.2))

	func hands() -> void:
		var size := _grown()
		var edge := middle + Vector3(0.0, 0.0, 0.150) * size
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			paw(k, near(k, edge + Vector3(0.050 * side, 0.024, 0.0)), Vector3(-0.25 * side, 0.0, -1.0), Vector3(0.0, -1.0, 0.0), f.basis * Vector3(1.0 * side, -0.4, 0.3))
		var rest_l: Transform3D = cat._goal[LEFT]
		var rest_r: Transform3D = cat._goal[RIGHT]
		match act:
			"think":
				# Its cheek lies in its paw.
				var up := keys([0.2, 0.0, 1.0, 1.0, 5.2, 1.0, 5.6, 0.0], t)
				paw(LEFT, near(LEFT, h * (Vector3(-0.062, -0.074, -0.060) * big)), h.basis * Vector3(0.1, 0.75, -0.5), h.basis * Vector3(0.55, 0.75, 0.2), f.basis * Vector3(-0.9, -0.9, 0.0))
				cat._goal[LEFT] = _between(rest_l, cat._goal[LEFT], up)
				# The other one taps.
				cat._goal[RIGHT].origin.y += 0.012 * maxf(0.0, sin(t * 7.0)) * hump(1.2, 4.6, t)
			"move":
				var at := _way() + Vector3(0.0, 0.034 + 0.022 * (1.0 - rise(1.15, 1.35, t)) + 0.05 * rise(2.75, 3.1, t), 0.020)
				# It hangs over the board, and hangs, and takes it.
				at.x += 0.022 * sin(t * 5.0) * hump(0.6, 1.3, t)
				paw(RIGHT, near(RIGHT, at), Vector3(-0.15, -0.55, -0.8), Vector3(-0.1, -0.8, 0.55), f.basis * Vector3(1.0, 0.1, 0.4))
				cat._goal[RIGHT] = _between(rest_r, cat._goal[RIGHT], rise(0.1, 0.8, t) * (1.0 - rise(3.0, 3.5, t)))
			"spin":
				var on := rise(0.0, 0.45, t) * (1.0 - rise(1.3, 1.7, t))
				var a := keys([0.45, 0.35, 1.25, -0.65], t)
				var rim := middle + Vector3(sin(a + 0.5) * 0.120, 0.022, cos(a + 0.5) * 0.120) * size
				paw(RIGHT, near(RIGHT, rim), Vector3(-0.4, -0.1, -0.9), Vector3(-0.4, -0.9, 0.0), f.basis * Vector3(1.0, -0.1, 0.3))
				cat._goal[RIGHT] = _between(rest_r, cat._goal[RIGHT], on)
		if guest:
			return
		put(TABLE, Vector3(middle.x, middle.y - TOP * size, middle.z), ry(0.3), 0.001 if cat.tool_place != Vector3.ZERO else size)
		put(BOARD, middle, ry(turned + _turning), size)
		for i in 8:
			var at := _square(cells[i])
			if _turning != 0.0:
				at = middle + ry(_turning) * (at - middle)
			if lift.has(i):
				at = lift[i]
			put(PIECE + i, at, ry(turned + _turning + (PI if i > 3 else 0.0)), size * 1.10)

	func happen() -> void:
		var host := _host()
		_turning = PI * keys([0.40, 0.0, 1.45, 1.0], t) if act == "spin" and t < 1.5 else 0.0
		if act == "spin" and at(1.5):
			turned = fposmod(turned + PI, TAU)
			_near_side = 1 - _near_side
			_turning = 0.0
		if act == "spin" and at(0.5):
			sound("cat_rustle", -8.0, 0.8)
		if act == "move" and host != null:
			if t > 1.34 and t < 2.72:
				var at_ := _way()
				host.lift[_piece] = at_ if host == self else host.cat.global_transform.affine_inverse() * (cat.global_transform * at_)
			if at(2.72):
				host.lift.erase(_piece)
				host.cells[_piece] = _to
				sound("cat_knock", -2.0, 1.5)
		elif host != null and lift.has(_piece) and host == self and act != "move":
			lift.erase(_piece)


## Flies a kite with a cat's face. Sometimes the kite flies the cat.
class Kite extends Work:
	enum { KITE, BOW, THREAD = 5, RIBBON, REEL }

	var _at := Vector3(0.3, 2.0, -1.5)
	var _lean := 0.0
	var _speed := Vector3.ZERO
	var _bows := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]

	func _init() -> void:
		pose = "standing"
		seats = []
		uses = [true, true, true, true]
		lengths = {"hold": 5.0, "tug": 2.6, "dive": 5.0, "up": 5.2}
		main = ["hold", "tug"]
		rounds = Vector2i(2, 3)
		breaks = ["dive", "up"]
		still = "hold"
		waver = LEFT
		home = Vector3(0.10, 0.24, 0.08)

	func begin() -> void:
		take_tool("cat_kite")
		tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-2.0, -0.2, -2.8), Vector3(4.0, 3.6, 3.4))
		_at = _wish()
		for i in 4:
			_bows[i] = _at + Vector3(0.0, -0.3 - 0.13 * i, 0.0)

	func _wish() -> Vector3:
		var w := time * 0.62
		var at := Vector3(0.35 + 0.42 * sin(w), 2.00 + 0.16 * sin(w * 2.0 + 0.6), -1.45 + 0.10 * cos(w * 1.3))
		if act == "dive":
			var d := keys([0.3, 0.0, 1.5, 1.0, 1.9, 0.9, 3.2, 0.0], t)
			at = at.lerp(Vector3(-0.35, 0.62, -1.25), d)
		elif act == "tug":
			at += Vector3(0.0, 0.16 * hump(0.5, 2.2, t), 0.10 * hump(0.4, 1.2, t))
		elif act == "up":
			at += Vector3(0.0, 0.35 * hump(0.6, 4.4, t), 0.2 * hump(0.6, 4.4, t))
		return at

	func _air() -> float:
		return keys([0.9, 0.0, 1.5, 0.75, 1.9, 0.62, 2.5, 1.0, 3.1, 0.8, 3.7, 0.0], t) if act == "up" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var air := _air()
		look_to(p, _at, 0.75)
		p[K.HIP_PITCH] += 0.14
		p[K.CHEST] += 0.05
		p[K.HIP_X] = 0.010 * sin(time * 0.62)
		p[K.LEAN] += 0.05 * sin(time * 0.62)
		p[K.TAIL_YAW] += 0.4 * sin(time * 1.4)
		match act:
			"hold":
				bliss(p, hump(1.6, 3.8, t) * 0.8)
			"tug":
				var pull := hump(0.3, 0.9, t) + hump(1.0, 1.6, t)
				p[K.HIP_PITCH] += 0.12 * pull
				p[K.HIP_Y] -= 0.016 * pull
			"dive":
				var oh := rise(0.5, 0.8, t) * (1.0 - rise(3.0, 3.4, t))
				p[K.EARS] = 0.8 * oh
				p[K.MOUTH] = 0.45 * oh
				p[K.LID] = maxf(p[K.LID], oh)
				p[K.HIP_PITCH] += 0.10 * oh + 0.16 * hump(1.5, 2.6, t)
				p[K.HIP_Y] -= 0.020 * hump(1.4, 2.6, t)
				bliss(p, rise(3.6, 3.9, t))
			"up":
				p[K.HIP_Y] += 0.135 * air
				p[K.HIP_PITCH] += 0.20 * air
				p[K.SQUASH] -= 0.12 * air
				p[K.FLOOR] = 1.0 - rise(0.0, 0.15, air)
				p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], -0.9 + 0.2 * sin(t * 9.0), rise(0.0, 0.3, air))
				p[K.EARS] = 0.6 * hump(0.9, 4.0, t)
				p[K.MOUTH] = 0.5 * hump(1.0, 3.6, t)
				p[K.LID] = lerpf(p[K.LID], 1.0, hump(0.8, 4.2, t))
				p[K.HIP_Y] -= 0.020 * hump(3.6, 4.2, t)
				look_to(p, Vector3(0.0, 0.0, -0.3), 0.7 * hump(1.4, 3.0, t))

	func hands() -> void:
		var air := _air()
		var wind_ := hump(0.3, 0.9, t) + hump(1.0, 1.6, t) if act == "tug" else (hump(1.4, 1.9, t) + hump(1.9, 2.4, t) + hump(2.4, 2.9, t) if act == "dive" else 0.0)
		var hold_ := f * Vector3(0.0, (0.045 - 0.055 * wind_ + 0.060 * hump(0.0, 1.0, air) + 0.085 * air) * arm, -fur - 0.072 + 0.018 * wind_)
		var way := (_at - hold_).normalized()
		put(REEL, hold_, frame(way, f.basis.y), fit())
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			grip(k, near(k, parts[REEL] * Vector3(0.042 * side, 0.0, 0.0)), f.basis * Vector3(-0.2 * side, 0.5, -0.85), f.basis * Vector3(-0.35 * side, 0.55, -0.75), f.basis * Vector3(1.0 * side, -0.6, 0.2), 0.004)
		var p: PackedFloat32Array = cat._now
		for k in 2:
			var i := K.FOOT_LX + k * 4
			var side := -1.0 if k == 0 else 1.0
			var kick := sin(t * 12.0 + k * PI) * rise(0.1, 0.4, air)
			var there := Vector3(p[i], p[i + 1] + 0.105 * air * arm + 0.012 * kick, p[i + 2] - 0.045 * kick)
			cat.put_foot(k, there, ry(-side * p[K.FEET_OUT]) * Vector3(0.0, -0.7 * air, -1.0), Vector3(0.0, -1.0, 0.6 * air), Vector3(side * 0.45, 0.1, -1.0), lerpf(p[i + 3], 0.4, air))
		var flat := (hold_ - _at).normalized()
		var spin := rz(_lean)
		var kite := Transform3D(Basis(Vector3.UP.cross(flat).normalized(), flat.cross(Vector3.UP.cross(flat)).normalized(), flat) * rx(-0.35) * spin, _at)
		put_at(KITE, kite)
		var from := kite * Vector3(0.0, 0.04, 0.02)
		var line := hold_ - from
		parts[THREAD] = Transform3D(frame(line, Vector3.UP) * Basis.from_scale(Vector3(1.0, line.length(), 1.0)), from)
		var foot := kite * Vector3(0.0, -0.24, 0.0)
		var last: Vector3 = _bows[3]
		for i in 4:
			var before: Vector3 = foot if i == 0 else _bows[i - 1]
			put(BOW + i, _bows[i], frame(before - (_bows[i] as Vector3), flat) * ry(0.6 * sin(time * 3.0 + i)), 1.15)
		var tail := last - foot
		parts[RIBBON] = Transform3D(frame(tail, Vector3.BACK) * Basis.from_scale(Vector3(1.0, maxf(tail.length(), 0.01), 1.0)), foot)

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta > 0.0 and delta < 0.2:
			var was := _at
			_at = _at.lerp(_wish(), 1.0 - exp(-4.5 * delta))
			var going := (_at - was) / delta
			_lean = lerpf(_lean, clampf(-going.x * 1.1, -1.0, 1.0) + 0.10 * sin(time * 2.7) + (PI if act == "dive" and t > 0.5 and t < 1.6 else 0.0) * 0.8, 1.0 - exp(-5.0 * delta))
			# The bows follow each other in a wave.
			var before := _at + Vector3(sin(_lean) * 0.24, -cos(_lean) * 0.24, 0.0)
			for i in 4:
				var want := before + Vector3(0.025 * sin(time * 4.0 - i * 1.1), -0.105, 0.03)
				_bows[i] = (_bows[i] as Vector3).lerp(want, 1.0 - exp(-9.0 * delta))
				_bows[i] = before + ((_bows[i] as Vector3) - before).limit_length(0.125)
				before = _bows[i]
		match act:
			"tug":
				if at(0.4):
					sound("cat_flap", -6.0, 1.1)
			"dive":
				if at(0.6):
					sound("cat_toss", -2.0, 0.7)
				if at(1.7):
					sound("cat_flap", -3.0, 1.2)
			"up":
				if at(1.0):
					sound("cat_flap", -1.0, 0.9)
				if at(3.7):
					sound("cat_thud", -5.0, 1.0)


## Pushes a pram back and forth. Out flies the rattle; back it goes; out it flies.
class Pram extends Work:
	enum { PRAM, WHEELS, WHEELS2, KITTEN, BLANKET, RATTLE }

	var _x := 0.0          # how far the pram is pushed ahead
	var _lies := Vector3(-0.17, 0.0, -0.20)

	func _init() -> void:
		pose = "standing"
		seats = []
		uses = [true, true, true, true]
		lengths = {"rock": 4.8, "look": 4.2, "rattle": 7.4}
		main = ["rock", "rock"]
		rounds = Vector2i(1, 3)
		breaks = ["look", "rattle"]
		still = "rock"
		waver = LEFT
		home = Vector3(0.0, 0.10, -0.30)

	func begin() -> void:
		take_tool("cat_pram")

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.8), 0.65, 1.08)

	func move(p: PackedFloat32Array) -> void:
		var s := _x / 0.055
		p[K.HIP_PITCH] -= 0.10 + 0.05 * s
		p[K.HIP_Z] -= 0.016 * s
		p[K.TAIL_YAW] += 0.35 * sin(time * 1.5)
		var inside := Vector3(0.0, 0.30, -0.45) * _grown()
		match act:
			"rock":
				look_to(p, inside, 0.6 * hump(0.4, 4.4, t))
				p[K.FACE_TIP] += 0.09 * sin(time * 1.31)
				bliss(p, hump(1.8, 4.0, t) * 0.9)
			"look":
				var over := keys([0.2, 0.0, 0.9, 1.0, 3.3, 1.0, 4.0, 0.0], t)
				p[K.HIP_PITCH] -= 0.20 * over
				p[K.CHEST] -= 0.14 * over
				p[K.HIP_Y] += 0.012 * over
				look_to(p, inside, 0.9 * over)
				p[K.HEAD] += 0.10 * over
				p[K.FACE_TIP] += 0.26 * sin(t * 2.6) * over
				p[K.MOUTH] = 0.30 * hump(1.2, 1.7, t) + 0.30 * hump(2.0, 2.5, t)
				bliss(p, hump(2.4, 3.8, t))
			"rattle":
				var sees := rise(0.6, 0.8, t) * (1.0 - rise(2.5, 2.8, t))
				look_to(p, parts[RATTLE].origin, 0.9 * sees)
				p[K.EARS] = 0.6 * hump(0.7, 2.4, t)
				# Oh well.
				p[K.LID] = lerpf(p[K.LID], 0.40, hump(1.4, 2.6, t))
				p[K.HEAD] -= 0.10 * hump(1.4, 2.3, t)
				var down := keys([2.3, 0.0, 3.1, 1.0, 3.5, 1.0, 4.3, 0.0], t)
				p[K.HIP_PITCH] -= 0.56 * down
				p[K.CHEST] -= 0.26 * down
				p[K.HIP_Y] -= 0.040 * down
				p[K.HIP_Z] += 0.030 * down
				p[K.TWIST] -= 0.34 * down
				p[K.LEAN] -= 0.16 * down
				look_to(p, inside, 0.9 * rise(4.2, 4.6, t))
				p[K.FACE_TIP] += 0.14 * sin(t * 5.0) * hump(4.6, 5.8, t)
				bliss(p, hump(5.6, 7.3, t))

	func hands() -> void:
		var size := _grown()
		var at := Vector3(0.0, 0.0, -0.172 - 0.262 * size - _x)
		var dip := rx(0.03 * sin(time * 2.6))
		put(PRAM, at, dip, size)
		var pram: Transform3D = parts[PRAM]
		for i in 2:
			put(WHEELS + i, at + Vector3(0.0, 0.075, -0.105 + 0.210 * i) * size, rx(-_x / (0.075 * size)), size)
		var bed := pram * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.265, 0.0))
		var up := 0.0
		var nod := 0.0
		if act == "look":
			up = keys([1.0, 0.0, 1.5, 1.0, 3.0, 1.0, 3.6, 0.0], t)
			nod = sin(t * 5.0) * up
		elif act == "rattle":
			up = keys([0.1, 0.0, 0.45, 1.0, 1.0, 0.8, 1.6, 0.4, 5.0, 0.4, 5.4, 1.0, 6.2, 0.0], t)
			nod = sin(t * 9.0) * hump(4.9, 6.4, t)
		put_at(KITTEN, bed * Transform3D(ry(PI + 0.30 * nod) * rx(0.62 - 0.42 * up) * rz(0.14 * sin(time * 0.8) + 0.10 * nod), Vector3(0.0, 0.044 + 0.052 * up, 0.002 + 0.030 * up)))
		put_at(BLANKET, bed * Transform3D(Basis.from_scale(Vector3(1.0, 1.0 + 0.14 * sin(time * 1.9) + 0.5 * up, 1.0)), Vector3(0.0, 0.016, 0.090)))
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			var bar := pram * Vector3(0.050 * side, 0.408, 0.262)
			grip(k, near(k, bar), Vector3(-0.1 * side, -0.25, -1.0), Vector3(0.0, -0.9, -0.35), f.basis * Vector3(1.0 * side, -0.4, 0.3))
		# The rattle: in the pram, out to the left, in the paw, and in again.
		var in_bed: Vector3 = bed * Vector3(0.052, 0.045, 0.030)
		var toy := in_bed
		var turn := rz(-0.5) * rx(0.4)
		if act == "rattle":
			var held := near(LEFT, _lies + Vector3(0.0, 0.03, 0.0))
			if t < 1.15:
				var s := clampf((t - 0.45) / 0.70, 0.0, 1.0)
				toy = in_bed.lerp(_lies + Vector3(0.0, 0.022, 0.0), s) + Vector3(0.0, 0.62 * s * (1.0 - s), 0.0)
				turn = turn * rz(9.0 * s)
			else:
				turn = turn * rz(9.0) * rx(0.8)
				toy = _lies + Vector3(0.0, 0.022, 0.0)
			var rest: Transform3D = cat._goal[LEFT]
			paw(LEFT, held, Vector3(0.1, -0.85, -0.45), Vector3(0.0, -0.4, 0.9), f.basis * Vector3(-1.0, 0.1, 0.3))
			var low: Transform3D = cat._goal[LEFT]
			var shake := 0.012 * sin(t * 26.0) * hump(4.7, 5.6, t)
			paw(LEFT, near(LEFT, bed * Vector3(-0.010 + shake, 0.110, 0.075)), Vector3(0.1, -0.35, -0.9), Vector3(0.6, -0.6, 0.0), f.basis * Vector3(-1.0, -0.3, 0.3))
			var over: Transform3D = cat._goal[LEFT]
			var goal := _between(rest, low, rise(2.3, 3.1, t))
			goal = _between(goal, over, rise(3.5, 4.5, t))
			cat._goal[LEFT] = _between(goal, rest, rise(6.2, 6.9, t))
			var with := rise(3.15, 3.30, t) * (1.0 - rise(5.7, 6.1, t))
			var in_paw: Transform3D = cat._goal[LEFT] * Transform3D(rx(-1.2) * rz(0.4), Vector3(0.0, -0.022, -0.020))
			toy = toy.lerp(in_paw.origin, with) if t < 5.0 else in_bed.lerp(in_paw.origin, with)
			turn = Basis(turn.get_rotation_quaternion().slerp(in_paw.basis.orthonormalized().get_rotation_quaternion(), with)) if t < 5.0 else in_paw.basis.orthonormalized().slerp(rz(-0.5) * rx(0.4), 1.0 - with)
		put(RATTLE, toy, turn, size)
		# Small steps, forward and back.
		var p: PackedFloat32Array = cat._now
		var steps := 1.0 if act == "rock" else 0.0
		for k in 2:
			var i := K.FOOT_LX + k * 4
			var side := -1.0 if k == 0 else 1.0
			var w := t * TAU / 2.4 + (0.0 if k == 0 else 0.9)
			var lift := maxf(0.0, cos(w)) * steps * rise(0.0, 0.5, t) * (1.0 - rise(4.3, 4.8, t))
			cat.put_foot(k, Vector3(p[i], p[i + 1] + 0.016 * pow(lift, 3.0), p[i + 2] - 0.6 * _x), ry(-side * p[K.FEET_OUT]) * Vector3.FORWARD, Vector3.DOWN, Vector3(side * 0.45, 0.1, -1.0), p[i + 3])

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		var want := 0.055 * sin(t * TAU / 2.4) if act == "rock" else 0.0
		if delta > 0.0 and delta < 0.2:
			_x = lerpf(_x, want, 1.0 - exp(-6.0 * delta))
		match act:
			"rock":
				if at(0.6) or at(3.0):
					sound("cat_squeak", -12.0, 1.0)
			"rattle":
				if at(0.45):
					sound("cat_toss", -4.0, 1.4)
				if at(1.15):
					sound("cat_rattle", -3.0, 0.9)
				for i in 4:
					if at(4.75 + 0.22 * i):
						sound("cat_rattle", -4.0, 1.1)


## Claps, and up go both paws. For those who watch: a stage, a game, a race.
class Cheer extends Work:
	func _init() -> void:
		pose = "standing"
		seats = ["chair"]
		lengths = {"clap": 2.6, "hurrah": 2.8, "watch": 3.4}
		main = ["clap", "hurrah", "watch"]
		rounds = Vector2i(9, 12)
		still = "watch"

	func _hop() -> float:
		return maxf(0.0, sin((t - 0.45) * TAU / 0.62)) * rise(0.4, 0.5, t) * (1.0 - rise(1.95, 2.0, t)) if act == "hurrah" and cat.seat == "" else 0.0

	func move(p: PackedFloat32Array) -> void:
		match act:
			"clap":
				var c := absf(sin(t * TAU / 0.58))
				p[K.HIP_Y] += 0.005 * c
				p[K.HEAD] += 0.06
				p[K.LEAN] += 0.05 * sin(t * 2.4)
				bliss(p, hump(0.3, 2.4, t) * 0.9)
			"hurrah":
				var up := keys([0.0, 0.0, 0.22, -0.4, 0.55, 1.0, 2.1, 1.0, 2.7, 0.0], t)
				p[K.HIP_PITCH] += 0.10 * up
				p[K.CHEST] += 0.10 * up
				p[K.HEAD] += 0.16 * maxf(up, 0.0)
				p[K.HIP_Y] += 0.050 * _hop() - 0.020 * hump(0.05, 0.45, t)
				p[K.SQUASH] -= 0.06 * _hop()
				p[K.MOUTH] = 0.75 * hump(0.35, 2.2, t)
				bliss(p, hump(0.5, 2.6, t))
			"watch":
				p[K.HEAD] += 0.06
				p[K.FACE_X] = 0.30 * sin(t * 1.8) * (1.0 - hailing)
				p[K.HIP_Y] += 0.010 * hump(0.8, 1.6, t)

	func hands() -> void:
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			hang(k)
			var rest: Transform3D = cat._goal[k]
			if act == "clap":
				var open := absf(sin(t * TAU / 1.16))
				paw(k, f * Vector3((0.024 + 0.062 * open) * side, 0.030 * arm, -fur - 0.060), f.basis * Vector3(0.1 * side, 0.55, -0.85), f.basis * Vector3(-1.0 * side, 0.0, 0.0), f.basis * Vector3(1.0 * side, -0.6, 0.2))
				cat._goal[k] = _between(rest, cat._goal[k], rise(0.0, 0.25, t) * (1.0 - rise(2.35, 2.6, t)))
			elif act == "hurrah":
				var way := (f.basis * Vector3(0.95 * side, 1.0, -0.30)).normalized()
				paw(k, f * Vector3(0.060 * side, 0.010, -0.040) + way * (0.196 + 0.008 * sin(t * 15.0 + k)) * arm, way, f.basis * Vector3(-0.2 * side, 0.2, -1.0), f.basis * Vector3(1.0 * side, 0.1, 0.0))
				cat._goal[k] = _between(rest, cat._goal[k], rise(0.22, 0.52, t) * (1.0 - rise(2.0, 2.6, t)))
		if cat.seat == "":
			uses = [true, true, true, true]
			var p: PackedFloat32Array = cat._now
			for k in 2:
				var i := K.FOOT_LX + k * 4
				var side := -1.0 if k == 0 else 1.0
				var hop := _hop()
				cat.put_foot(k, Vector3(p[i], p[i + 1] + 0.036 * hop, p[i + 2]), ry(-side * p[K.FEET_OUT]) * Vector3(0.0, -0.5 * hop, -1.0), Vector3(0.0, -1.0, 0.4 * hop), Vector3(side * 0.45, 0.1, -1.0), lerpf(p[i + 3], 0.5, hop))

	func happen() -> void:
		if act == "clap":
			for i in 4:
				if at(0.58 * (i + 1)):
					sound("cat_thud", -8.0, 2.2)
		elif act == "hurrah" and at(0.5):
			sound("cat_call", -5.0, 1.15)


## Dances on its hind legs: from side to side, a shake, a turn. In a band's time if `beat` is given.
class Dance extends Work:
	func _init() -> void:
		pose = "standing"
		seats = []
		uses = [true, true, true, true]
		lengths = {"sway": 4.4, "kick": 4.4, "round": 4.4, "shake": 4.4}
		main = ["sway", "kick", "sway", "round", "shake"]
		rounds = Vector2i(50, 60)
		still = "sway"

	func _w() -> float:
		return time * PI / (cat.beat if cat.beat > 0.0 else 0.55)

	func move(p: PackedFloat32Array) -> void:
		var w := _w()
		var s := sin(w)
		p[K.HIP_X] = 0.034 * s
		p[K.HIP_TURN] = 0.20 * s
		p[K.LEAN] -= 0.16 * sin(w - 0.35)
		p[K.TWIST] -= 0.16 * s
		p[K.HIP_Y] += 0.012 * absf(cos(w))
		p[K.FACE_TIP] += 0.14 * sin(w - 0.7)
		p[K.TAIL_YAW] += 0.8 * sin(w - 1.0)
		p[K.HEAD] += 0.10
		bliss(p, 0.5 + 0.5 * sin(time * 0.7))
		match act:
			"round":
				p[K.TURN] += TAU * keys([0.5, 0.0, 3.4, 1.0], t)
			"shake":
				p[K.HIP_TURN] += 0.16 * sin(w * 4.0) * hump(0.3, 4.1, t)
				p[K.HIP_Y] -= 0.026 * hump(0.4, 4.0, t)

	func hands() -> void:
		var w := _w()
		var p: PackedFloat32Array = cat._now
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			var up := 0.5 + 0.5 * sin(w + (0.0 if k == RIGHT else PI))
			var at := f * Vector3((0.095 + 0.055 * up) * side * lerpf(1.0, arm, 0.6), (-0.020 + 0.125 * up) * arm, -fur - 0.012 - 0.020 * up)
			if act == "round":
				at = f * Vector3(0.115 * side * arm, 0.070 * arm, -0.060)
			elif act == "shake":
				at = f * Vector3((0.040 + 0.03 * sin(w * 2.0)) * side, (0.010 + 0.030 * sin(w * 2.0 + k * PI)) * arm, -fur - 0.060)
			paw(k, at, f.basis * Vector3(0.45 * side, 0.85, -0.45), f.basis * Vector3(-0.3 * side, 0.1, -1.0), f.basis * Vector3(1.0 * side, -0.6, 0.2))
			# The foot that carries nothing is lifted, and in "kick" thrown out to the side.
			var i := K.FOOT_LX + k * 4
			var free := smoothstep(0.15, 0.9, -sin(w) * side)
			var out := free * (1.0 if act == "kick" else 0.25)
			var there := Vector3(p[i] + 0.050 * side * out, p[i + 1] + (0.020 + 0.030 * float(act == "kick")) * free, p[i + 2] - 0.030 * out)
			cat.put_foot(k, there, ry(-side * p[K.FEET_OUT]) * Vector3(0.0, 0.5 * out, -1.0), Vector3(0.0, -1.0, -0.4 * out), Vector3(side * 0.6, 0.1, -1.0), p[i + 3])

	func happen() -> void:
		if int(_w() / PI) != int((_w() - 0.03 * PI) / PI) and cat.beat <= 0.0:
			sound("cat_thud", -14.0, 1.3)
