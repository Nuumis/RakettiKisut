extends RefCounted
## Work with flour: kneading dough, baking buns, carrying a sack of flour.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"knead": return Knead.new()
		"bake": return Bake.new()
		"sack": return Sack.new()
	return null


## Cats were born to knead: one paw, the other paw. Now and then it throws the dough up into the air,
## and not always is it a paw that catches it.
class Knead extends Work:
	enum { TABLE, DOUGH, HUMP, HUMP2, PUFF, PUFF2, PUFF3 }

	const UP := 0.86       # when the dough leaves the paws, in seconds
	const DOWN := 1.72     # and when it is back

	## Where the dough lies: the middle of its under side, seen from the cat.
	var middle := Vector3.ZERO
	var _puff := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var _puff_age := [9.0, 9.0, 9.0]

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"knead": 3.3, "dream": 4.4, "toss": 3.3, "splat": 5.4, "flour": 3.6, "look": 2.6}
		main = ["knead"]
		rounds = Vector2i(1, 3)
		breaks = ["dream", "toss", "flour", "splat"]
		still = "look"
		waver = LEFT
		home = Vector3(0.0, 0.10, 0.02)

	func begin() -> void:
		take_tool("cat_dough")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, 0.262 * _grown(), -0.128 - 0.078 * _grown())

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.75), 0.6, 1.1)

	## Where it is in its kneading: a whole round is a push with the left paw and one with the right.
	func _w() -> float:
		return t * TAU / (1.10 if act == "knead" else 1.46)

	func _push(k: int) -> float:
		var s := sin(_w()) * (1.0 if k == LEFT else -1.0)
		return smoothstep(-0.25, 0.85, s) * _on()

	func _on() -> float:
		return 1.0 if act in ["knead", "dream"] else 0.0

	func move(p: PackedFloat32Array) -> void:
		p[K.HIP_PITCH] -= 0.13
		p[K.CHEST] -= 0.06
		var s := sin(_w() - 0.25) * _on()
		match act:
			"knead", "dream":
				# The weight goes from paw to paw, and with it the rump and the tail.
				p[K.HIP_X] = 0.017 * s
				p[K.HIP_TURN] = 0.10 * s
				p[K.TWIST] -= 0.15 * s
				p[K.LEAN] -= 0.10 * s
				p[K.HIP_PITCH] -= 0.055 * absf(s)
				p[K.TAIL_YAW] += 0.55 * sin(_w() - 1.0) * cat._handed
				if act == "knead":
					look_to(p, middle + Vector3(0.0, 0.02, 0.0), 0.75)
					p[K.FACE_TIP] += 0.06 * s
				else:
					var away := keys([0.2, 0.0, 0.9, 1.0, 3.7, 1.0, 4.2, 0.0], t)
					p[K.NECK] += 0.10 * away
					p[K.HEAD] += 0.16 * away
					p[K.FACE_TIP] += (0.16 + 0.07 * s) * away
					bliss(p, away)
					p[K.TAIL_HOOK] = 0.4 * away
			"toss", "splat":
				var low := keys([0.1, 0.0, 0.55, 1.0, 0.80, 0.0], t)
				var high := keys([0.62, 0.0, 0.92, 1.0, 1.25, 0.6, DOWN - 0.05, 0.6, DOWN + 0.15, 0.0], t)
				p[K.HIP_Y] += -0.022 * low + 0.016 * high
				p[K.HIP_PITCH] += -0.10 * low + 0.20 * high
				p[K.CHEST] += 0.10 * high
				look_to(p, parts[DOUGH].origin, rise(0.4, 0.8, t) * (1.0 - rise(DOWN - 0.12, DOWN, t)))
				if act == "toss":
					p[K.HIP_Y] -= 0.016 * hump(DOWN - 0.05, DOWN + 0.35, t)
					look_to(p, middle, rise(DOWN, DOWN + 0.2, t) * (1.0 - rise(2.3, 2.6, t)))
					var proud := keys([2.3, 0.0, 2.6, 1.0, 3.1, 1.0, 3.3, 0.0], t)
					p[K.HEAD] += 0.18 * proud
					bliss(p, proud)
				else:
					# Down it comes on its head. It thinks about that for a while.
					var hit := hump(DOWN - 0.04, DOWN + 0.34, t)
					var under := rise(DOWN - 0.03, DOWN + 0.08, t) * (1.0 - rise(4.1, 4.5, t))
					p[K.HIP_Y] -= 0.030 * hit
					p[K.SQUASH] += 0.10 * hit
					p[K.NECK] -= 0.16 * hit
					p[K.EARS] = 1.0 * under
					p[K.LID] = minf(p[K.LID], lerpf(1.0, keys([DOWN, -0.3, 2.3, 0.40, 3.0, 0.40, 3.1, -0.3, 3.2, 0.55], t), under))
					p[K.EYE_X] = keys([2.35, 0.0, 2.5, -0.7, 2.75, -0.7, 2.9, 0.7, 3.2, 0.0], t)
					p[K.HEAD] += 0.05 * under
					p[K.TAIL_YAW] += 0.7 * sin(t * 9.0) * hump(2.2, 3.6, t)
			"flour":
				var up := keys([0.2, 0.0, 0.7, 1.0, 1.35, 1.0, 1.8, 0.0], t)
				p[K.LEAN] += 0.09 * up
				p[K.CHEST] += 0.09 * up
				look_to(p, middle + Vector3(0.0, 0.05, 0.0), 0.7 * (1.0 - rise(1.7, 2.0, t)))
				# It tickles, and tickles ...
				var tick := keys([1.75, 0.0, 2.45, 1.0, 2.55, 1.0, 2.63, 0.0], t)
				var tsh := keys([2.55, 0.0, 2.66, 1.0, 2.9, 0.75, 3.35, 0.0], t)
				p[K.HEAD] += 0.34 * tick - 0.42 * tsh
				p[K.NECK] += 0.16 * tick - 0.30 * tsh
				p[K.CHEST] += 0.10 * tick - 0.16 * tsh
				p[K.EARS] = 0.9 * tsh + 0.3 * tick
				p[K.MOUTH] = 0.55 * tick + 0.7 * hump(2.55, 2.85, t)
				p[K.LID] = lerpf(p[K.LID], -0.25, maxf(tick * 0.8, tsh))
				p[K.LID_LOW] = lerpf(p[K.LID_LOW], -0.3, maxf(tick * 0.8, tsh))
				p[K.HIP_Y] -= 0.012 * tsh
			"look":
				p[K.HIP_PITCH] += 0.10
				p[K.FACE_X] = 0.3 * sin(t * 1.6) * (1.0 - hailing)

	func hands() -> void:
		var size := _grown()
		var own := Vector3(middle.x, middle.y - 0.262 * size, middle.z)
		put(TABLE, own, Basis.IDENTITY, 0.001 if cat.tool_place != Vector3.ZERO else size)
		var press: Array[float] = [_push(LEFT), _push(RIGHT)]
		var flat := maxf(press[0], press[1])
		var top := middle + Vector3(0.0, 0.040 * size, 0.0)
		var dough := Transform3D(Basis.from_scale(Vector3(1.0 + 0.10 * flat, 1.0 - 0.34 * flat, 1.0 + 0.06 * flat) * size), middle)
		var round_ := Transform3D(Basis.from_scale(Vector3(1.0, 1.1, 1.0) * size), middle)
		if act in ["toss", "splat"]:
			var fly := clampf((t - UP) / (DOWN - UP), 0.0, 1.0)
			var held := middle + Vector3(0.0, 0.0, 0.0)
			var lift := f * Vector3(0.0, 0.075 * arm, -fur - 0.055)
			var from := held.lerp(lift, rise(0.62, UP, t) if t < UP else 1.0)
			var thin := rise(UP - 0.05, UP + 0.22, t)
			var plate := Vector3(1.0 + 0.42 * thin, 1.0 - 0.60 * thin, 1.0 + 0.42 * thin) * size
			var spin := ry(-9.0 * fly) * rz(0.22 * sin(fly * 14.0) * hump(0.0, 1.0, fly))
			var to := lift if act == "toss" else h * (Vector3(0.0, 0.084, -0.012) * big)
			var at := from.lerp(to, fly) + Vector3(0.0, 1.30 * fly * (1.0 - fly), 0.0) * size
			if act == "toss":
				var back := rise(DOWN, DOWN + 0.30, t)
				at = at.lerp(held, back)
				plate = plate.lerp(Vector3(1.12, 0.8, 1.12) * size, back)
				dough = Transform3D(spin * Basis.from_scale(plate), at)
			else:
				# Over its head like a cap, whose rim sinks lower and lower.
				var lies := rise(DOWN - 0.02, DOWN + 0.10, t)
				var cap := Vector3(1.28, 0.95 + 0.25 * hump(DOWN, DOWN + 0.4, t), 1.18) * lerpf(size, big, 0.8)
				var off := keys([3.75, 0.0, 4.55, 1.0], t)
				dough = Transform3D(spin.slerp(h.basis.orthonormalized(), lies) * Basis.from_scale(plate.lerp(cap, lies)), at)
				if t > DOWN:
					dough = Transform3D(h.basis.orthonormalized() * rx(-0.12) * Basis.from_scale(cap), h * (Vector3(0.0, 0.070, -0.010) * big))
				if off > 0.0:
					var there := Transform3D(Basis.from_scale(Vector3(1.0, 1.05, 1.0) * size), middle)
					dough = _between(dough, there, off)
					dough.origin += Vector3(0.0, 0.0, -0.075) * sin(off * PI)
		else:
			dough = _between(dough, round_, 0.0)
		put_at(DOUGH, dough)
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			# What one paw pushes down comes up under the other.
			var swell := press[1 - k]
			put(HUMP + k, middle + Vector3(0.036 * side, 0.018 + 0.016 * swell, -0.010 - 0.012 * swell) * size, Basis.IDENTITY, size * (0.55 + 0.55 * swell) * _on())
			if act in ["toss", "splat"]:
				_carry_dough(k, side, dough, size)
				continue
			var w := _w() + (0.0 if k == LEFT else PI)
			var at := top + Vector3(0.036 * side, 0.014 - 0.032 * press[k] + 0.030 * _on() * maxf(0.0, cos(w)) * (1.0 - press[k]), 0.008 - 0.026 * press[k] + 0.014 * cos(w) * _on()) * size
			paw(k, at, Vector3(-0.12 * side, -0.35 * (1.0 - press[k]) - 0.05, -1.0), Vector3(0.0, -1.0, 0.10), Vector3(0.75 * side, 0.15, 0.8), 1.0)
		if act == "flour":
			var up := keys([0.2, 0.0, 0.7, 1.0, 1.35, 1.0, 1.8, 0.0], t)
			var rest: Transform3D = cat._goal[RIGHT]
			var rub := sin(t * 22.0) * hump(0.75, 1.5, t)
			paw(RIGHT, near(RIGHT, middle + Vector3(0.055 + 0.006 * rub, 0.185 * size, 0.045)), Vector3(-0.30, -0.55, -0.8), Vector3(0.0, -0.9, 0.45), Vector3(1.0, 0.3, 0.2))
			cat._goal[RIGHT] = _between(rest, cat._goal[RIGHT], up)
		for i in 3:
			var age: float = _puff_age[i]
			put(PUFF + i, _puff[i] + Vector3(0.05 * (i - 1), 0.05, 0.03) * (1.0 - exp(-age * 2.5)), ry(i * 2.0 + age), size * 0.75 * hump(-0.10, 0.95, age))

	func _carry_dough(k: int, side: float, dough: Transform3D, size: float) -> void:
		var free := Transform3D.IDENTITY
		hang(k)
		free = cat._goal[k]
		var under := dough.origin + Vector3(0.062 * side, 0.004, 0.010) * size
		var palm := Vector3(-0.55 * side, 0.85, 0.0)
		var hold_ := 1.0 - rise(UP, UP + 0.16, t) if t < DOWN - 0.25 else rise(DOWN - 0.25, DOWN - 0.02, t)
		if act == "splat" and t > UP + 0.2:
			# (nothing in its paws; then they come up for it)
			hold_ = rise(3.25, 3.72, t)
			under = dough.origin + (h.basis * Vector3(0.080 * side * big, -0.008, 0.006)).lerp(Vector3(0.066 * side, 0.012, 0.0) * size, rise(3.9, 4.4, t))
			palm = Vector3(-0.95 * side, 0.25, 0.0)
			hold_ *= 1.0 - rise(4.75, 5.2, t)
		if act == "toss":
			hold_ *= 1.0 - rise(2.15, 2.55, t)
		paw(k, near(k, under - palm.normalized() * 0.012), Vector3(-0.15 * side, 0.15, -1.0), palm, Vector3(0.9 * side, -0.5, 0.3))
		var up: Transform3D = cat._goal[k]
		if t > UP and t < DOWN and act == "toss":
			# They wait for it, open and high.
			var wait: Transform3D = cat.paw_now(k)
			paw(k, f * Vector3(0.062 * side, 0.070 * arm, -fur - 0.060), Vector3(0.1 * side, 0.45, -0.9), Vector3(-0.35 * side, 0.9, -0.1), Vector3(0.9 * side, -0.5, 0.3))
			wait = cat._goal[k]
			cat._goal[k] = _between(wait, up, hold_)
		else:
			cat._goal[k] = _between(free, up, hold_ if t > 0.25 or act == "splat" and t > UP else rise(0.0, 0.25, t))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		for i in 3:
			_puff_age[i] += maxf(delta, 0.0)
		match act:
			"knead", "dream":
				var long_ := 1.10 if act == "knead" else 1.46
				for i in 6:
					if at((i * 0.5 + 0.28) * long_):
						sound("cat_dough", -3.0, 0.9 + 0.1 * (i % 2))
						if act == "dream" and i == 1:
							sound("cat_purr", -4.0)
			"toss", "splat":
				if at(UP):
					sound("cat_toss", -2.0)
				if at(DOWN):
					sound("cat_dough", 3.0, 0.8 if act == "toss" else 0.65)
				if act == "splat" and at(4.5):
					sound("cat_dough", 0.0, 0.9)
			"flour":
				if at(0.95):
					for i in 3:
						_puff[i] = middle + Vector3(0.04 - 0.02 * i, 0.12 - 0.02 * i, 0.02)
						_puff_age[i] = -0.08 * i
				if at(2.6):
					sound("cat_sneeze", 0.0, 1.1)
					for i in 3:
						_puff[i] = mouth(0.05 + 0.03 * i) + Vector3(0.0, -0.03, 0.0)
						_puff_age[i] = 0.05 * i


## Bakes buns in an oven: in with the raw ones on the peel, out with the brown ones; the first bun is
## for itself, and it is hot.
class Bake extends Work:
	enum { OVEN, PEEL, RAW, BUNS, ONE, STEAM, STEAM2, STEAM3 }

	## The middle of the floor in the oven, seen from the cat.
	var middle := Vector3.ZERO
	var _blade := Vector3.ZERO

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"in": 2.7, "wait": 4.2, "out": 2.7, "hot": 5.4}
		main = ["in", "wait", "out", "hot"]
		still = "wait"
		waver = LEFT
		home = Vector3(0.10, 0.20, 0.06)

	func begin() -> void:
		take_tool("cat_oven")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.075, 0.262, -0.44) * Vector3(1.0, _grown(), _grown())

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.6), 0.7, 1.05)

	## How far the peel is in: 0 before the ledge, 1 in the fire.
	func _deep() -> float:
		if act == "in":
			return keys([0.35, 0.0, 0.62, -0.18, 1.15, 1.0, 1.40, 1.0, 1.52, 1.12, 1.72, 0.0], t)
		return keys([0.30, 0.0, 0.95, 1.0, 1.25, 1.12, 1.40, 1.05, 2.05, 0.0], t)

	func move(p: PackedFloat32Array) -> void:
		match act:
			"in", "out":
				var d := _deep()
				p[K.TWIST] += 0.30 - 0.10 * d
				p[K.HIP_PITCH] += 0.06 - 0.22 * d
				p[K.HIP_Z] += 0.012 - 0.030 * d
				p[K.CHEST] -= 0.10 * d
				look_to(p, _blade, 0.85)
				if act == "out":
					var up := keys([1.9, 0.0, 2.2, 1.0, 2.7, 1.0], t)
					bliss(p, up)
					p[K.HEAD] += 0.14 * up + 0.03 * sin(t * 15.0) * up
			"wait":
				# It bends down and looks in, and its tail cannot wait.
				var peep := keys([0.5, 0.0, 1.1, 1.0, 2.5, 1.0, 3.0, 0.0], t)
				p[K.HIP_PITCH] -= 0.26 * peep
				p[K.CHEST] -= 0.16 * peep
				p[K.HIP_Y] -= 0.012 * peep
				p[K.LEAN] += 0.12 * peep
				look_to(p, middle, peep * 0.9)
				p[K.HEAD] += 0.035 * sin(t * 14.0) * hump(1.2, 2.4, t)
				p[K.TAIL_YAW] += 0.7 * sin(t * 5.0) * (0.25 + 0.75 * peep)
				var hum := keys([3.0, 0.0, 3.3, 1.0, 4.0, 1.0, 4.2, 0.6], t)
				p[K.LEAN] += 0.06 * sin(t * 4.4) * hum
				bliss(p, hum * (1.0 - hailing))
			"hot":
				var hop := rise(0.6, 0.8, t) * (1.0 - rise(2.6, 2.9, t))
				look_to(p, parts[ONE].origin, 0.9 * (1.0 - rise(3.6, 3.9, t)))
				p[K.HIP_X] = 0.014 * sin((t - 0.7) * TAU / 0.62) * hop
				p[K.HIP_Y] += 0.007 * absf(sin((t - 0.7) * TAU / 0.62)) * hop
				p[K.EARS] = 0.45 * hop
				p[K.LID] = maxf(p[K.LID], 0.9 * hop)
				var blow := hump(2.7, 3.6, t)
				p[K.MOUTH] = 0.26 * blow + 0.55 * hump(3.6, 3.95, t) + 0.18 * maxf(0.0, sin(t * 13.0)) * rise(4.0, 4.1, t)
				p[K.NECK] -= 0.08 * blow
				var good := rise(4.0, 4.2, t)
				bliss(p, good)
				p[K.FACE_TIP] += 0.12 * sin(t * 6.0) * good
				p[K.HEAD] += 0.05 * good

	func hands() -> void:
		var size := _grown()
		put(OVEN, Vector3(middle.x, middle.y - 0.262 * size, middle.z), Basis.IDENTITY, 0.001 if cat.tool_place != Vector3.ZERO else size)
		var ledge := middle + Vector3(0.0, 0.010, 0.215) * size
		var in_ := middle + Vector3(0.0, 0.012, 0.030) * size
		var flat := ry(0.0)
		if act in ["in", "out"]:
			var d := _deep()
			_blade = (ledge + Vector3(0.0, 0.016, 0.0)).lerp(in_, d)
			var end := Vector3(0.085 + 0.012 * fat, _blade.y + 0.030, 0.0)
			var along := (Vector3(end.x, end.y, _blade.z + 0.36 * size) - _blade).normalized()
			flat = frame(Vector3.UP, -along)
			put(PEEL, _blade, flat, size)
			var a := _blade + along * 0.165 * size
			var b := _blade + along * 0.305 * size
			grip(LEFT, near(LEFT, a), Vector3(0.45, -0.75, 0.2), Vector3(0.75, 0.1, -0.6), f.basis * Vector3(-0.9, -0.5, 0.2))
			grip(RIGHT, near(RIGHT, b), Vector3(-0.55, 0.7, 0.0), Vector3(-0.5, -0.1, -0.8), f.basis * Vector3(1.0, -0.2, 0.6))
		else:
			# The peel stands beside it.
			var stands := Vector3(0.125 + 0.02 * (fat - 1.0), 0.33 * size, -0.115)
			_blade = stands
			var tilt := rz(-0.06) * rx(-PI * 0.5 + 0.10) * Basis.IDENTITY
			put(PEEL, stands, rz(-0.05) * rx(PI * 0.5 - 0.06), size)
			var on := stands + (rz(-0.05) * rx(PI * 0.5 - 0.06)) * Vector3(0.0, 0.0, 0.085 * size)
			grip(RIGHT, near(RIGHT, on), Vector3(-0.85, 0.0, -0.4), Vector3(0.1, 0.1, -1.0), f.basis * Vector3(1.0, -0.6, 0.3))
			hang(LEFT)
		var baked := act in ["hot"] or act == "out"
		var on_blade := _blade + Vector3(0.0, 0.006, 0.0)
		# The raw ones go in and stay there; the brown ones come out and lie on the ledge.
		var raw_at := on_blade if act == "in" and t < 1.42 else in_
		put(RAW, raw_at, flat, size if act == "in" and t < 2.4 else 0.001)
		var out_at := in_
		if act == "out":
			out_at = on_blade if t > 1.0 else in_
		elif act == "hot":
			out_at = ledge + Vector3(0.0, 0.008, 0.0)
		put(BUNS, out_at, flat if act == "out" else Basis.IDENTITY, size if baked else 0.001)
		var one := out_at
		var there := 0.001
		if act == "hot":
			there = size * (1.0 - 0.45 * rise(3.85, 3.95, t)) * (1.0 - rise(4.9, 5.1, t))
			# From paw to paw: hot, hot, hot!
			var s := (t - 0.7) / 0.31
			var n := floorf(s)
			var q := s - n
			var left := f * Vector3(-0.050, 0.006 * arm, -fur - 0.062)
			var right := f * Vector3(0.050, 0.006 * arm, -fur - 0.062)
			var from := left if int(n) % 2 == 0 else right
			var to := right if int(n) % 2 == 0 else left
			var up := 0.0
			if t < 0.7:
				var g := rise(0.15, 0.7, t)
				one = (ledge + Vector3(0.0, 0.03, 0.0)).lerp(left, g) + Vector3(0.0, 0.05 * hump(0.15, 0.7, t), 0.0)
			elif t < 0.7 + 0.31 * 6.0:
				one = from.lerp(to, q)
				up = 4.0 * q * (1.0 - q)
				one += Vector3(0.0, 0.085 * up, 0.0)
			else:
				one = left.lerp((left + right) * 0.5 + f.basis * Vector3(0.0, 0.012, 0.0), rise(2.56, 2.8, t))
				one = one.lerp(mouth(0.030) + Vector3(0.0, -0.012, 0.0), keys([2.6, 0.0, 2.95, 0.55, 3.55, 0.55, 3.85, 1.0, 4.05, 0.7, 4.9, 0.75], t))
			var hop := rise(0.45, 0.7, t)
			var both := rise(2.56, 2.85, t)
			for k in 2:
				var side := -1.0 if k == LEFT else 1.0
				var mine := one + f.basis * Vector3(0.030 * side, -0.010, 0.0)
				var wait := f * Vector3(0.050 * side, -0.020 * arm, -fur - 0.060)
				var near_it := clampf(1.0 - (one - wait).length() / 0.075, 0.0, 1.0)
				var open := wait + Vector3(0.0, 0.026 * near_it, 0.0)
				var rest: Transform3D = cat._goal[k]
				paw(k, near(k, open.lerp(mine, both)), Vector3(-0.35 * side, 0.15, -0.9), Vector3(-0.5 * side * (0.3 + both), 0.9 * (1.0 - both * 0.7), 0.0), f.basis * Vector3(0.9 * side, -0.8, 0.2))
				cat._goal[k] = _between(rest, cat._goal[k], hop if k == RIGHT else rise(0.05, 0.3, t))
		put(ONE, one, rz(0.4 * sin(t * 9.0) * rise(0.7, 0.9, t) * (1.0 - rise(2.5, 2.8, t))), there)
		var warm := 1.0 if act in ["hot", "out"] and (act == "hot" or t > 1.6) else 0.0
		for i in 3:
			var place_ := out_at + Vector3((i - 1) * 0.030, 0.035, 0.0)
			if i == 1 and act == "hot":
				place_ = one + Vector3(0.0, 0.02, 0.0)
			steam(STEAM + i, i, place_, size * maxf(warm, 0.001))
			if warm == 0.0:
				put(STEAM + i, middle, Basis.IDENTITY, 0.001)

	func happen() -> void:
		match act:
			"in", "out":
				if at(0.55) or at(1.5):
					sound("cat_sweep", -8.0, 1.5)
				if act == "in" and at(1.42) or act == "out" and at(1.0):
					sound("cat_knock", -4.0, 0.7)
			"wait":
				if at(1.3) or at(1.7):
					sound("cat_sip", -10.0, 1.6)
			"hot":
				for i in 6:
					if at(0.7 + 0.31 * i):
						sound("cat_thud", -9.0, 1.7 + 0.2 * (i % 2))
				if at(2.85):
					sound("cat_sigh", -5.0, 1.5)
				if at(3.85):
					sound("cat_crunch", -3.0, 1.0)


## Heaves a sack of flour up into its arms, walks on the spot under it, puts it down on the pile
## and leans on it. Where it is set down there is a white cloud.
class Sack extends Work:
	enum { SACK, PUFF, PUFF2, PUFF3 }

	var _puff := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var _puff_age := [9.0, 9.0, 9.0]
	var _tilt := Basis.IDENTITY

	func _init() -> void:
		pose = "standing"
		seats = []
		uses = [true, true, true, true]
		lengths = {"lift": 2.3, "carry": 3.4, "down": 1.9, "lean": 4.2, "tickle": 3.2}
		main = ["lift", "carry", "carry", "down", "lean"]
		rounds = Vector2i(5, 5)
		breaks = ["tickle"]
		still = "lean"
		waver = LEFT
		home = Vector3(0.0, 0.10, -0.10)

	func begin() -> void:
		take_tool("cat_sack")

	## How high it has the sack: 0 on the ground, 1 before its breast.
	func _high() -> float:
		match act:
			"lift": return keys([0.65, 0.0, 0.95, 0.16, 1.10, 0.10, 1.65, 1.08, 1.85, 1.0], t)
			"carry": return 1.0
			"down": return keys([0.15, 1.0, 0.85, 0.0], t)
		return 0.0

	func _step() -> float:
		return t * TAU / 1.13

	func move(p: PackedFloat32Array) -> void:
		var up := _high()
		match act:
			"lift", "down":
				var bend := keys([0.0, 0.0, 0.55, 1.0, 1.10, 1.0, 1.70, 0.0], t) if act == "lift" else keys([0.0, 0.0, 0.80, 1.0, 1.15, 0.9, 1.7, 0.0], t)
				p[K.HIP_Y] -= 0.040 * bend * arm
				p[K.HIP_Z] += 0.030 * bend
				p[K.HIP_PITCH] -= 0.62 * bend
				p[K.CHEST] -= 0.24 * bend
				p[K.SPINE] -= 0.10 * bend
				look_to(p, parts[SACK].origin, 0.6 * bend)
				var strain := hump(0.75, 1.7, t) if act == "lift" else 0.0
				p[K.LID] = lerpf(p[K.LID], -0.1, strain)
				p[K.LID_LOW] = lerpf(p[K.LID_LOW], 0.1, strain)
				p[K.EARS] = 0.8 * strain
				p[K.HIP_PITCH] += 0.16 * up * hump(1.4, 2.3, t) * float(act == "lift")
			"carry":
				var s := sin(_step())
				p[K.HIP_PITCH] += 0.12
				p[K.CHEST] += 0.08
				p[K.HIP_X] = 0.024 * s
				p[K.LEAN] += 0.13 * sin(_step() - 0.3)
				p[K.HIP_Y] += 0.006 * cos(_step() * 2.0)
				p[K.HEAD] += 0.12
				p[K.FACE_X] = 0.30 * sin(t * 1.4) * (1.0 - hailing)
				p[K.FACE_TIP] -= 0.12 * sin(_step() - 0.6)
				p[K.TAIL_YAW] += 0.5 * sin(_step() - 0.8)
				p[K.EARS] = 0.15
			"lean":
				var rest := keys([0.0, 0.0, 0.6, 1.0, 3.8, 1.0, 4.2, 0.6], t)
				p[K.HIP_PITCH] -= 0.34 * rest
				p[K.CHEST] -= 0.06 * rest
				p[K.HIP_Y] -= 0.014 * rest
				p[K.HEAD] += 0.16 * rest
				var phew := hump(0.7, 1.9, t)
				p[K.MOUTH] = 0.35 * phew
				bliss(p, phew * (1.0 - hailing))
				p[K.CHEST] += 0.05 * sin(t * 4.2) * rest
				p[K.FACE_X] = 0.40 * keys([2.0, 0.0, 2.4, 1.0, 3.2, 1.0, 3.7, 0.0], t) * (1.0 - hailing)
			"tickle":
				var tick := keys([0.4, 0.0, 1.5, 1.0, 1.6, 1.0, 1.68, 0.0], t)
				var tsh := keys([1.6, 0.0, 1.71, 1.0, 2.0, 0.7, 2.7, 0.0], t)
				p[K.HEAD] += 0.34 * tick - 0.42 * tsh
				p[K.NECK] += 0.16 * tick - 0.34 * tsh
				p[K.CHEST] += 0.10 * tick - 0.20 * tsh
				p[K.HIP_PITCH] -= 0.14 * tsh
				p[K.EARS] = 0.9 * tsh + 0.3 * tick
				p[K.MOUTH] = 0.55 * tick + 0.7 * hump(1.6, 1.9, t)
				p[K.LID] = lerpf(p[K.LID], -0.25, maxf(tick * 0.8, tsh))
				p[K.LID_LOW] = lerpf(p[K.LID_LOW], -0.3, maxf(tick * 0.8, tsh))

	func hands() -> void:
		var size := fit() * 1.18
		var up := _high()
		var ground := Vector3(0.0, 0.096 * size, -0.205 - 0.02 * fat)
		# (So big that it only just looks over it.)
		var held := f * Vector3(0.0, -0.066 * arm, -fur - 0.070 * size)
		var side_way := f.basis * (rz(0.10) * rx(-0.10))
		if act == "carry":
			side_way = f.basis * (rz(0.10 + 0.13 * sin(_step() - 0.5)) * rx(-0.10))
		var at := ground.lerp(held, up) + Vector3(0.0, 0.0, -0.055 * hump(0.0, 1.0, clampf(up, 0.0, 1.0)))
		var squash := 1.0 + 0.10 * hump(0.80, 1.15, t) * float(act == "down")
		var stand := rx(0.05) * ry(0.25)
		var turned := Basis(stand.get_rotation_quaternion().slerp(side_way.orthonormalized().get_rotation_quaternion(), clampf(up, 0.0, 1.0)))
		if act == "lean":
			turned = turned * rx(0.04 * sin(t * 2.0))
		parts[SACK] = Transform3D(turned * Basis.from_scale(Vector3(squash, 2.0 - squash, squash) * size), at - Vector3(0.0, 0.010 * (squash - 1.0) * 10.0 * size, 0.0))
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			if act == "lean":
				# Both forearms on top of it.
				var top := at + Vector3(0.026 * side, 0.112 * size, 0.020)
				paw(k, near(k, top), Vector3(-0.55 * side, -0.25, -0.8), Vector3(0.0, -1.0, 0.0), Vector3(1.0 * side, -0.1, 0.4), 0.6)
			elif act == "tickle":
				hang(k)
			else:
				var low := at + Vector3(0.070 * side, -0.030, 0.020) * size
				var tight := held + f.basis * Vector3(0.070 * side, -0.040, -0.020) * size
				var take := low.lerp(tight, clampf(up, 0.0, 1.0))
				var palm := Vector3(-1.0 * side, 0.2, 0.0).lerp(f.basis * Vector3(-0.9 * side, 0.35, 0.35), clampf(up, 0.0, 1.0))
				var rest := rise(0.0, 0.45, t) if act == "lift" else 1.0 - rise(1.05, 1.6, t) * float(act == "down")
				hang(k)
				var free: Transform3D = cat._goal[k]
				paw(k, near(k, take - palm.normalized() * 0.010), Vector3(-0.5 * side, -0.1, -0.85), palm, f.basis * Vector3(1.0 * side, -0.5, 0.3))
				cat._goal[k] = _between(free, cat._goal[k], rest)
		var p: PackedFloat32Array = cat._now
		for k in 2:
			var i := K.FOOT_LX + k * 4
			var side := -1.0 if k == 0 else 1.0
			var lift := maxf(0.0, sin(_step()) * -side) if act == "carry" else 0.0
			lift *= smoothstep(0.0, 0.3, t) if act == "carry" else 1.0
			var there := Vector3(p[i] * (1.0 + 0.12 * float(act == "carry")), p[i + 1] + 0.030 * lift * arm, p[i + 2] - 0.012 * lift)
			cat.put_foot(k, there, ry(-side * p[K.FEET_OUT]) * Vector3.FORWARD + Vector3(0.0, 0.35 * lift, 0.0), Vector3.DOWN, Vector3(side * 0.45, 0.1, -1.0), p[i + 3])
		for i in 3:
			var age: float = _puff_age[i]
			put(PUFF + i, _puff[i] + Vector3(0.10 * (i - 1), 0.07, -0.02 * i) * (1.0 - exp(-age * 2.5)), ry(i * 2.0 + age), size * 0.95 * hump(-0.10, 1.0, age))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		for i in 3:
			_puff_age[i] += maxf(delta, 0.0)
		match act:
			"lift":
				if at(0.95):
					sound("cat_rustle", -3.0, 0.7)
			"carry":
				for i in 6:
					if at(0.283 + 0.565 * i):
						sound("cat_thud", -8.0, 1.0)
			"down":
				if at(0.82):
					sound("cat_thud", 2.0, 0.75)
					for i in 3:
						_puff[i] = Vector3(0.07 * (i - 1), 0.03, -0.22)
						_puff_age[i] = -0.03 * i
			"tickle":
				if at(1.66):
					sound("cat_sneeze", 0.0, 0.95)
