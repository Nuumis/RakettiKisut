extends RefCounted
## Work out of doors: watering flowers, feeding hens, hanging up the washing.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"water": return Water.new()
		"feed": return Feed.new()
		"laundry": return Laundry.new()
	return null


## Waters three flowers from left to right with a green can. They lift their heads; it smells at one.
class Water extends Work:
	enum { CAN, DROP, STALK = 8, BLOOM = 9 }   # (stalk and bloom by turns)
	const DROPS := 7
	const HIGH := [0.150, 0.175, 0.140]

	## The middle flower, seen from the cat (on the ground).
	var middle := Vector3.ZERO
	var _wet := [0.4, 0.8, 0.2]     # how much each of them has drunk
	var _dip := 0.0                 # how much the can pours
	var _drops: Array = []
	var _which := 0

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"pour": 5.2, "smell": 4.0, "look": 2.4, "shake": 2.6}
		main = ["pour", "look"]
		rounds = Vector2i(2, 4)
		breaks = ["smell", "smell", "shake"]
		still = "look"
		waver = LEFT
		home = Vector3(0.10, 0.20, 0.06)

	func begin() -> void:
		take_tool("cat_can")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, 0.0, -0.40)
		for i in DROPS:
			_drops.append([Vector3.ZERO, Vector3.ZERO, 9.0])

	func began() -> void:
		if act == "smell":
			_which = dice.randi() % 3

	func _spot(i: int) -> Vector3:
		return middle + Vector3((i - 1) * 0.165, 0.0, 0.03 * absf(i - 1.0))

	## Over which flower the can is: -1 to 1.
	func _aim() -> float:
		if act == "pour":
			return keys([0.0, -1.0, 1.35, -1.0, 1.95, 0.0, 2.75, 0.0, 3.35, 1.0, 4.6, 1.0, 5.2, 0.4], t)
		return -0.2

	func _pours() -> float:
		if act == "pour":
			return keys([0.35, 0.0, 0.75, 1.0, 1.35, 1.0, 1.6, 0.7, 1.95, 1.0, 2.75, 1.0, 3.05, 0.7, 3.35, 1.0, 4.25, 1.0, 4.65, 0.0], t)
		if act == "shake":
			# Is there nothing left?
			return keys([0.1, 0.0, 0.5, 1.35, 1.9, 1.35, 2.3, 0.0], t)
		return 0.0

	func move(p: PackedFloat32Array) -> void:
		var x := _aim()
		var pours := _pours()
		match act:
			"pour", "shake":
				p[K.TWIST] += 0.34 * x
				p[K.HIP_TURN] = 0.14 * x
				p[K.HIP_X] = 0.012 * x
				p[K.LEAN] -= 0.07 * x + 0.05 * pours
				p[K.HIP_PITCH] -= 0.07 * pours
				p[K.HIP_Y] += 0.012 * pours
				look_to(p, _spot(roundi(x) + 1) + Vector3(0.0, 0.10, 0.0), 0.9)
				p[K.FACE_TIP] += 0.12 * sin(t * 1.7)
				p[K.TAIL_YAW] += 0.35 * sin(t * 2.6)
				if act == "shake":
					p[K.HIP_Y] += 0.008 * sin(t * 26.0) * hump(0.6, 1.5, t)
					var hm := hump(1.4, 2.5, t)
					p[K.EARS] = 0.5 * hm
			"smell":
				var down := keys([0.2, 0.0, 1.0, 1.0, 2.6, 1.0, 3.3, 0.0], t)
				var to := _spot(_which)
				p[K.HIP_PITCH] -= 0.46 * down
				p[K.CHEST] -= 0.22 * down
				p[K.HIP_Y] -= 0.030 * down
				p[K.HIP_Z] += 0.014 * down
				p[K.TWIST] += 1.3 * to.x * down
				p[K.HEAD] += 0.14 * down + 0.05 * sin(t * 13.0) * hump(1.0, 1.9, t)
				look_to(p, to + Vector3(0.0, 0.17, 0.0), 0.6 * (1.0 - rise(1.0, 1.3, t)))
				bliss(p, rise(1.2, 1.5, t) * (1.0 - rise(3.4, 3.8, t)))
				p[K.TAIL_HOOK] = 0.4 * down
				p[K.TAIL_YAW] += 0.5 * sin(t * 3.0) * down
			"look":
				p[K.FACE_X] = 0.35 * sin(t * 1.7) * (1.0 - hailing)
				p[K.FACE_TIP] += 0.16 * hump(0.4, 2.0, t)
				bliss(p, hump(0.7, 2.0, t))

	func hands() -> void:
		var size := fit()
		var x := _aim()
		_dip = _pours()
		var at := f * Vector3(0.036 + 0.02 * x, 0.002 + 0.046 * _dip, -fur - 0.075 - 0.022 * _dip)
		if act == "smell":
			at = f * Vector3(0.085, -0.050 * arm, -fur - 0.030)
		elif act == "look":
			at = f * Vector3(0.050, -0.030 * arm, -fur - 0.050)
		var aim := ry(-(0.42 * x))
		var tilt := aim * rx(-0.60 * _dip - 0.03 * sin(time * 2.1) + 0.08 * sin(t * 26.0) * hump(0.6, 1.5, t) * float(act == "shake"))
		put(CAN, at, tilt, size)
		var can: Transform3D = parts[CAN]
		grip(RIGHT, at, tilt * Vector3(0.0, -1.0, 0.0), tilt * Vector3(-0.9, 0.0, -0.45), f.basis * Vector3(1.0, 0.0, 0.5), 0.006)
		if act == "look" or act == "smell":
			hang(LEFT)
		else:
			# The other paw holds it from below.
			grip(LEFT, near(LEFT, can * Vector3(-0.050, -0.140, -0.004)), tilt * Vector3(0.75, 0.65, 0.0), tilt * Vector3(0.5, 0.0, -0.85), f.basis * Vector3(-1.0, -0.5, 0.1), 0.0)
		var own := 0.001 if cat.tool_place != Vector3.ZERO else 1.0
		for i in 3:
			var foot := _spot(i)
			var wet: float = _wet[i]
			var bow := (1.0 - wet) * 0.62 + 0.05 * sin(time * 1.6 + i)
			var side := -1.0 if i == 1 else 1.0
			put(STALK + i * 2, foot, ry(i * 1.3) * rz(bow * 0.42 * side), own * (0.94 + 0.08 * wet))
			var top: Vector3 = parts[STALK + i * 2] * Vector3(0.0, HIGH[i], 0.0)
			# (its face looks to the cat's left, where one sees it, and nods while it is wet)
			put(BLOOM + i * 2, top, ry(-0.8 + 0.5 * i) * rx(-bow * 1.7), own * (0.80 + 0.28 * wet))
		for i in DROPS:
			var drop: Array = _drops[i]
			put(DROP + i, drop[0], Basis.IDENTITY, 1.45 if drop[2] < 0.6 and drop[0].y > 0.004 else 0.001)

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta <= 0.0 or delta > 0.2 or parts.is_empty():
			return
		for i in 3:
			_wet[i] = maxf(_wet[i] - delta * 0.035, 0.0)
		for drop: Array in _drops:
			drop[2] += delta
			drop[1] += Vector3(0.0, -5.4 * delta, 0.0)
			drop[0] += drop[1] * delta
		var can: Transform3D = parts[CAN]
		if act == "pour" and _dip > 0.55:
			var i := clampi(roundi(_aim()) + 1, 0, 2)
			_wet[i] = move_toward(_wet[i], 1.0, delta * 0.9)
			if fmod(t, 0.075) < delta:
				var drop: Array = _drops[int(t / 0.075) % DROPS]
				var way := (can.basis.orthonormalized() * Vector3(dice.randf_range(-0.25, 0.25), 0.55, -1.0)).normalized()
				drop[0] = can * Vector3(0.0, -0.040, -0.160)
				drop[1] = way * 0.62
				drop[2] = 0.0
			if fmod(t, 0.62) < delta:
				sound("cat_water", -5.0, 1.0)
		elif act == "shake" and (at(1.15) or at(1.42)):
			var drop: Array = _drops[0 if t < 1.3 else 1]
			drop[0] = can * Vector3(0.0, -0.040, -0.160)
			drop[1] = Vector3(0.0, 0.0, -0.10)
			drop[2] = 0.0
			sound("cat_plop", -6.0, 1.2)
		elif act == "smell" and at(1.2):
			sound("cat_sip", -9.0, 1.5)


## Throws grain to the hens out of a basket that hangs from its arm: a pawful, wind up, and a wide swing.
class Feed extends Work:
	enum { BASKET, GRAIN }
	const GRAINS := 9
	const GOES := 1.16

	var _grains: Array = []
	var _swing := 0.0

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"throw": 2.25, "call": 2.8, "taste": 3.6, "look": 2.5}
		main = ["throw", "throw", "look"]
		rounds = Vector2i(3, 6)
		breaks = ["call", "taste"]
		still = "look"
		waver = RIGHT
		home = Vector3(-0.10, 0.22, 0.06)

	func begin() -> void:
		take_tool("cat_feed")
		for i in GRAINS:
			_grains.append([Vector3(0.0, -1.0, 0.0), Vector3.ZERO, 9.0])

	func move(p: PackedFloat32Array) -> void:
		match act:
			"throw":
				var back := keys([0.55, 0.0, 0.95, 1.0, 1.12, -1.0, 1.40, -1.15, 2.1, 0.0], t)
				p[K.TWIST] += 0.56 * back
				p[K.HIP_TURN] = 0.16 * back
				p[K.HIP_X] = 0.018 * back
				p[K.HIP_PITCH] -= 0.10 * maxf(0.0, -back)
				look_to(p, parts[BASKET].origin, 0.8 * hump(0.0, 0.8, t))
				look_to(p, Vector3(-0.10, 0.0, -0.75), 0.9 * rise(0.75, 1.05, t) * (1.0 - rise(1.9, 2.2, t)))
				p[K.TAIL_YAW] -= 0.7 * keys([0.7, 0.0, 1.05, 1.0, 1.4, -1.0, 2.0, 0.0], t)
			"call":
				# Come, come, come!
				for k in 3:
					p[K.MOUTH] = maxf(p[K.MOUTH], 0.65 * hump(0.5 + k * 0.55, 0.95 + k * 0.55, t))
				p[K.NECK] += 0.10 * hump(0.3, 2.3, t)
				p[K.HEAD] += 0.10 * hump(0.3, 2.3, t)
				p[K.HIP_Y] += 0.012 * hump(0.2, 2.4, t)
				p[K.FACE_X] = 0.45 * sin((t - 0.4) * 1.9) * hump(0.2, 2.6, t)
			"taste":
				var up := keys([0.5, 0.0, 1.1, 1.0, 1.6, 1.0, 1.9, 0.0], t)
				p[K.HEAD] -= 0.12 * up
				p[K.MOUTH] = 0.35 * hump(1.0, 1.5, t) + 0.20 * maxf(0.0, sin(t * 11.0)) * hump(1.4, 2.4, t)
				# Hm. That is for hens.
				var no := keys([2.2, 0.0, 2.45, 1.0, 3.0, 1.0, 3.4, 0.0], t)
				p[K.EARS] = 0.8 * no
				p[K.LID] = lerpf(p[K.LID], 0.1, no)
				p[K.LID_LOW] = lerpf(p[K.LID_LOW], -0.1, no)
				p[K.FACE_X] = 0.42 * sin((t - 2.2) * 11.0) * no
				p[K.HEAD] -= 0.10 * no
			"look":
				look_to(p, Vector3(0.22 * sin(t * 1.5), 0.0, -0.6), 0.85 * (1.0 - hailing))
				p[K.FACE_TIP] += 0.18 * sin(t * 1.5)
				p[K.LEAN] += 0.05 * sin(t * 1.5)

	func hands() -> void:
		var size := fit()
		var side := f.basis * Vector3(-1.0, 0.0, 0.0)
		# The left forearm is held across, and the basket hangs from it.
		var wrist := f * Vector3(-0.058, -0.046 * arm, -fur - 0.040)
		paw(LEFT, wrist, f.basis * Vector3(0.55, 0.25, -0.85), f.basis * Vector3(0.7, -0.2, 0.6), f.basis * Vector3(-1.0, -0.55, 0.1))
		var swing := 0.10 * sin(time * 2.3) + 0.25 * keys([0.7, 0.0, 1.0, 0.6, 1.3, -1.0, 1.7, 0.5, 2.1, 0.0], t) * float(act == "throw")
		var hook := f * Vector3(-0.092, -0.050 * arm, -fur - 0.012)
		put(BASKET, hook + Vector3(0.0, 0.006, 0.0), ry(0.9) * rz(swing), size)
		var heap: Vector3 = parts[BASKET] * Vector3(0.0, -0.055, 0.0)
		hang(RIGHT)
		var rest: Transform3D = cat._goal[RIGHT]
		match act:
			"throw":
				var dig := near(RIGHT, heap + Vector3(0.012 * sin(t * 18.0) * hump(0.2, 0.6, t), 0.0, 0.0))
				paw(RIGHT, dig, Vector3(-0.35, -0.9, -0.2), Vector3(-0.5, 0.0, 0.8), f.basis * Vector3(1.0, 0.3, 0.0))
				var low: Transform3D = cat._goal[RIGHT]
				paw(RIGHT, f * (Vector3(0.150, -0.030, -0.030) * Vector3(arm, arm, 1.0)), f.basis * Vector3(0.75, -0.5, 0.2), f.basis * Vector3(0.0, 0.4, -1.0), f.basis * Vector3(0.6, -0.4, 1.0))
				var back: Transform3D = cat._goal[RIGHT]
				paw(RIGHT, f * Vector3(-0.030, 0.052 * arm, -fur - 0.120 * arm), f.basis * Vector3(-0.55, 0.35, -0.8), f.basis * Vector3(-0.3, 0.8, 0.2), f.basis * Vector3(1.0, -0.3, 0.2))
				var out: Transform3D = cat._goal[RIGHT]
				var goal := _between(rest, low, rise(0.0, 0.28, t))
				goal = _between(goal, back, rise(0.55, 0.95, t))
				goal = _between(goal, out, keys([0.98, 0.0, 1.30, 1.0], t))
				# (the swing goes round the belly, not through it)
				goal.origin += f.basis * Vector3(0.03, 0.0, -0.055) * hump(0.98, 1.30, t)
				cat._goal[RIGHT] = _between(goal, rest, rise(1.60, 2.15, t))
			"taste":
				paw(RIGHT, near(RIGHT, heap), Vector3(-0.35, -0.9, -0.2), Vector3(-0.5, 0.0, 0.8), f.basis * Vector3(1.0, 0.3, 0.0))
				var low: Transform3D = cat._goal[RIGHT]
				paw(RIGHT, near(RIGHT, mouth(0.020) + Vector3(0.012, -0.018, 0.0)), Vector3(-0.6, 0.65, 0.1), Vector3(-0.3, 0.3, 0.9), f.basis * Vector3(1.0, -0.6, 0.0))
				var up: Transform3D = cat._goal[RIGHT]
				var goal := _between(rest, low, rise(0.0, 0.40, t))
				goal = _between(goal, up, rise(0.55, 1.05, t))
				cat._goal[RIGHT] = _between(goal, rest, rise(1.6, 2.1, t))
			"call":
				paw(RIGHT, near(RIGHT, mouth(0.010) + h.basis * Vector3(0.078 * big, 0.010, 0.0)), h.basis * Vector3(0.1, 0.9, -0.35), h.basis * Vector3(-1.0, 0.0, -0.1), f.basis * Vector3(1.0, -0.6, 0.0))
				cat._goal[RIGHT] = _between(rest, cat._goal[RIGHT], keys([0.1, 0.0, 0.45, 1.0, 2.2, 1.0, 2.7, 0.0], t))
		for i in GRAINS:
			var grain: Array = _grains[i]
			put(GRAIN + i, grain[0], ry(i * 1.7) * rx(grain[2] * 9.0 if grain[0].y > 0.006 else 0.0), 1.6 * (1.0 - rise(2.6, 3.2, grain[2] + i * 0.05)))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta <= 0.0 or delta > 0.2:
			return
		for grain: Array in _grains:
			grain[2] += delta
			if grain[0].y > 0.005:
				grain[1] += Vector3(0.0, -6.0 * delta, 0.0)
				grain[0] += grain[1] * delta
				if grain[0].y <= 0.005:
					# It hops once.
					grain[0].y = 0.0051 if absf(grain[1].y) > 0.7 else 0.005
					grain[1] = Vector3(grain[1].x * 0.35, absf(grain[1].y) * 0.28, grain[1].z * 0.35) if absf(grain[1].y) > 0.7 else Vector3.ZERO
		if act == "throw":
			if at(0.25):
				sound("cat_grain", -6.0, 0.8)
			if at(GOES):
				sound("cat_toss", -4.0, 1.3)
				var from: Vector3 = cat.paw_now(RIGHT) * Vector3(0.0, -0.02, -0.02)
				for i in GRAINS:
					_grains[i] = [from, Vector3(dice.randf_range(-0.75, 0.30), dice.randf_range(0.7, 1.35), dice.randf_range(-1.25, -0.70)), 0.0]
			if at(1.62):
				sound("cat_grain", -3.0, 1.2)
		elif act == "call":
			for k in 3:
				if at(0.55 + k * 0.55):
					sound("cat_call", -4.0, 1.0 + 0.06 * k)
		elif act == "taste" and at(1.5):
			sound("cat_crunch", -8.0, 1.5)


## Hangs up the washing: socks, a tea towel, a shirt. Then comes the wind.
class Laundry extends Work:
	enum { LINE, BASKET, ITEM }
	const SLOTS := [-0.215, 0.0, 0.215]
	const FLIES := 1.05
	const TOP := 0.576

	## The line above the cat's nose, seen from the cat.
	var middle := Vector3.ZERO
	var _hung := [false, false, false]
	var _one := 0
	var _wind := 0.0

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"take": 1.9, "shake": 1.5, "hang": 2.4, "proud": 3.0, "gust": 5.0, "gather": 3.3}
		main = ["take"]
		still = "proud"
		waver = LEFT
		home = Vector3(0.10, 0.12, 0.02)

	func begin() -> void:
		take_tool("cat_laundry")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, TOP * _grown(), -0.205)
		if cat._doing == null or time > 0.0:
			_one = dice.randi() % 3
			for i in _one:
				_hung[i] = true

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.8), 0.62, 1.1)

	func next() -> String:
		match act:
			"take": return "shake"
			"shake": return "hang"
			"hang":
				var free := _hung.find(false)
				if free < 0:
					return "proud"
				_one = free
				return "take"
			"proud":
				var free := _hung.find(false)
				if free >= 0:
					_one = free
					return "take"
				return "gust" if dice.randf() < 0.5 else "gather"
			"gust":
				return "hang"
			"gather":
				_one = 0
		return "take"

	func began() -> void:
		if act == "gust":
			_one = 1

	func _slot(i: int) -> Vector3:
		return middle + Vector3(SLOTS[i] * _grown(), 0.004 * absf(i - 1.0) * 2.0, 0.0)

	func _corner() -> Vector3:
		return Vector3(0.195, 0.10, -0.10)

	func _held() -> Vector3:
		return f * Vector3(0.0, 0.020 * arm, -fur - 0.075)

	func move(p: PackedFloat32Array) -> void:
		var x: float = SLOTS[_one]
		p[K.TAIL_YAW] += 0.3 * sin(time * 1.9)
		match act:
			"take":
				var down := keys([0.0, 0.0, 0.70, 1.0, 1.05, 1.0, 1.7, 0.0], t)
				p[K.HIP_PITCH] -= 0.40 * down
				p[K.CHEST] -= 0.18 * down
				p[K.HIP_Y] -= 0.030 * down
				p[K.TWIST] += 0.72 * down
				p[K.HIP_TURN] = 0.30 * down
				p[K.LEAN] += 0.16 * down
				look_to(p, _corner(), down)
			"shake":
				var jerk := sin((t - 0.25) * TAU / 0.42) * hump(0.15, 1.35, t)
				p[K.HIP_Y] += 0.010 * jerk
				p[K.CHEST] += 0.06 + 0.07 * jerk
				p[K.HEAD] += 0.10 - 0.05 * jerk
				p[K.LID] = lerpf(p[K.LID], 0.25, hump(0.2, 1.4, t))
			"hang":
				var up := keys([0.1, 0.0, 0.70, 1.0, 1.9, 1.0, 2.4, 0.0], t)
				p[K.HIP_Y] += 0.026 * up * arm
				p[K.HIP_PITCH] += 0.07 * up
				p[K.CHEST] += 0.12 * up
				p[K.HIP_X] = x * 0.42 * up
				p[K.LEAN] += x * 0.55 * up
				p[K.HEAD] += 0.18 * up
				look_to(p, _slot(_one), 0.8 * up)
				# Pressing the pegs down: one, two.
				p[K.HIP_Y] -= 0.007 * (hump(0.9, 1.2, t) + hump(1.35, 1.65, t))
				p[K.LID] = minf(p[K.LID], lerpf(1.0, 0.45, up * hump(0.8, 1.8, t)))
			"proud":
				p[K.HIP_PITCH] += 0.10
				p[K.HEAD] += 0.08
				p[K.FACE_X] = 0.40 * sin(t * 1.7) * (1.0 - hailing)
				p[K.FACE_TIP] += 0.16 * hump(0.4, 1.6, t)
				bliss(p, hump(1.3, 2.9, t))
			"gust":
				var on := rise(FLIES + 0.12, FLIES + 0.30, t) * (1.0 - rise(3.55, 3.85, t))
				look_to(p, _slot(1), 0.8 * rise(0.2, 0.6, t) * (1.0 - on))
				p[K.EARS] = 0.8 * _wind * (1.0 - on) + 0.4 * on
				p[K.HIP_PITCH] += 0.07 * _wind + 0.08 * hump(FLIES, FLIES + 0.6, t)
				p[K.HIP_Y] -= 0.020 * hump(FLIES + 0.05, FLIES + 0.5, t)
				# Who has put out the light?
				p[K.FACE_X] = on * keys([1.7, 0.0, 2.0, -0.55, 2.4, -0.55, 2.75, 0.55, 3.1, 0.55, 3.4, 0.0], t)
				p[K.LEAN] += 0.10 * on * sin(t * 3.4)
				p[K.TAIL_YAW] += 0.6 * sin(t * 7.0) * on
				var see := rise(3.8, 4.1, t)
				look_to(p, _held() + Vector3(0.0, -0.05, 0.0), 0.8 * see)
				p[K.EARS] += 0.4 * see
			"gather":
				var k := clampf(t / 1.0, 0.0, 2.99)
				var i := 2 - int(k)
				var q := k - floorf(k)
				var way: float = lerpf(SLOTS[mini(i + 1, 2)], SLOTS[i], rise(0.0, 0.4, q)) * (1.0 - rise(3.0, 3.3, t))
				var up := 1.0 - 0.7 * hump(0.55, 1.0, q) if t < 3.0 else 1.0 - rise(3.0, 3.3, t)
				p[K.HIP_Y] += 0.020 * up * arm
				p[K.CHEST] += 0.09 * up
				p[K.HIP_X] = way * 0.42
				p[K.LEAN] += way * 0.55
				p[K.HEAD] += 0.12 * up
				look_to(p, _slot(mini(i + 1, 2)).lerp(_slot(i), rise(0.0, 0.4, q)), 0.6)

	func hands() -> void:
		var size := _grown()
		var own := 0.001 if cat.tool_place != Vector3.ZERO else size
		put(LINE, Vector3(middle.x, middle.y - TOP * size, middle.z), Basis.IDENTITY, own)
		put(BASKET, Vector3(0.235, 0.0, -0.085), ry(0.5), size * (1.0 + 0.04 * hump(0.7, 1.1, t) * float(act == "take")))
		var held := _held()
		var over := f.basis.orthonormalized()
		# How far the wind lifts what hangs there, toward the cat.
		var lift := 0.06 * sin(time * 1.7) + _wind * (0.95 + 0.22 * sin(time * 15.0))
		for i in 3:
			var hangs: Vector3 = _slot(i)
			var turn := rx(-lift * (0.85 + 0.15 * i) - 0.05 * sin(time * 2.3 + i * 2.0)) * rz(0.05 * sin(time * 1.4 + i))
			var there := size if _hung[i] else 0.001
			var at := hangs
			if i == _one:
				match act:
					"take":
						there = size * rise(0.75, 0.95, t)
						at = _corner().lerp(held, rise(0.95, 1.7, t))
						turn = over * rx(0.12)
					"shake":
						there = size
						at = held + f.basis * Vector3(0.0, 0.030 + 0.018 * sin((t - 0.25) * TAU / 0.42) * hump(0.15, 1.35, t), -0.012)
						turn = over * rx(0.55 * sin((t - 0.40) * TAU / 0.42) * hump(0.2, 1.4, t) + 0.12)
					"hang":
						there = size
						var up := rise(0.1, 0.75, t)
						at = held.lerp(hangs, up) + Vector3(0.0, 0.012 * hump(0.4, 0.9, t), 0.0)
						turn = Basis(over.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), up))
					"gust":
						there = size
						var fly := rise(FLIES, FLIES + 0.24, t)
						var face := Transform3D(h.basis.orthonormalized() * rx(0.34), h * (Vector3(0.0, 0.088, -0.086) * big))
						var on_line := Transform3D(turn, hangs)
						var mine := _between(on_line, face, fly)
						var off := rise(3.35, 4.0, t)
						mine = _between(mine, Transform3D(over * rx(0.12), held), off)
						at = mine.origin + Vector3(0.0, 0.05, -0.05) * hump(3.35, 4.0, t)
						turn = mine.basis.orthonormalized()
						there = size * lerpf(1.0, 1.15, fly * (1.0 - off))
			if act == "gather" and _hung[i]:
				var s := t - (2 - i) * 1.0
				var fall := rise(0.45, 0.92, s)
				at = hangs.lerp(_corner(), fall) + Vector3(0.05, 0.05, 0.0) * hump(0.45, 0.92, s)
				there = size * (1.0 - rise(0.82, 0.96, s))
			put(ITEM + i, at, turn, there)
		var thing: Transform3D = parts[ITEM + _one]
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			hang(k)
			var rest: Transform3D = cat._goal[k]
			var corner := thing * Vector3(0.050 * side, -0.004, 0.0)
			var palm := thing.basis.orthonormalized() * Vector3(-0.55 * side, 0.0, -0.8)
			match act:
				"take":
					paw(k, near(k, _corner() + Vector3(0.04 * side, 0.0, 0.0)), Vector3(0.3, -0.9, -0.3), Vector3(-0.6 * side, -0.2, -0.5), f.basis * Vector3(0.8 * side, 0.0, 0.5))
					var low: Transform3D = cat._goal[k]
					grip(k, near(k, corner), palm, Vector3(-0.2 * side, 0.75, -0.6), f.basis * Vector3(1.0 * side, -0.6, 0.2), 0.002)
					cat._goal[k] = _between(_between(rest, low, rise(0.1, 0.7, t)), cat._goal[k], rise(0.95, 1.4, t))
				"shake", "hang", "gust":
					grip(k, near(k, corner), palm, Vector3(-0.2 * side, 0.85, -0.5), f.basis * Vector3(1.0 * side, -0.6, 0.2), 0.002)
					var with := 1.0
					if act == "hang":
						with = 1.0 - rise(1.95, 2.35, t)
						# First the one peg, then the other.
						var push := hump(0.85, 1.25, t) if k == LEFT else hump(1.30, 1.70, t)
						cat._goal[k].origin += Vector3(0.0, 0.016 - 0.030 * push, 0.0) * rise(0.7, 0.85, t)
					elif act == "gust":
						with = rise(3.05, 3.42, t)
						# It feels its way in the dark.
						var feel := rise(1.75, 2.05, t) * (1.0 - rise(2.9, 3.1, t))
						var there := f * Vector3((0.075 + 0.030 * sin(t * 5.0 + k * 2.0)) * side, 0.020 * sin(t * 6.2 + k), -fur - 0.105)
						var grab: Transform3D = cat._goal[k]
						paw(k, there, Vector3(0.2 * side, 0.45, -0.9), Vector3(0.0, -0.4, -1.0), f.basis * Vector3(1.0 * side, -0.7, 0.2))
						rest = _between(rest, cat._goal[k], feel)
						cat._goal[k] = grab
					cat._goal[k] = _between(rest, cat._goal[k], with)
				"gather":
					var i := clampi(2 - int(t), 0, 2)
					var s := t - floorf(t) if t < 3.0 else 1.0
					var on: Transform3D = parts[ITEM + i]
					grip(k, near(k, _slot(mini(i + 1, 2)).lerp(_slot(i), rise(0.0, 0.4, s)) + Vector3(0.045 * side, 0.0, 0.0) + (on.origin - _slot(i)).limit_length(0.10) * (1.0 - rise(0.72, 1.0, s))), Vector3(-0.5 * side, 0.0, -0.8), Vector3(-0.2 * side, 0.85, -0.5), f.basis * Vector3(1.0 * side, -0.6, 0.2), 0.002)
					cat._goal[k] = _between(rest, cat._goal[k], rise(0.0, 0.25, t) * (1.0 - rise(3.0, 3.3, t)))
				_:
					if act == "proud":
						# Both paws on its hips, as nearly as a cat can.
						paw(k, f * Vector3(0.082 * side * lerpf(1.0, fat, 0.7), -0.105 * arm, -fur * 0.55), f.basis * Vector3(-0.6 * side, -0.7, -0.4), f.basis * Vector3(-0.8 * side, 0.2, 0.5), f.basis * Vector3(1.0 * side, 0.1, 0.25))

	func happen() -> void:
		var delta := maxf(t - maxf(_t_before, 0.0), 0.0)
		var blows := hump(0.15, 2.2, t) if act == "gust" else 0.0
		_wind = lerpf(_wind, sqrt(blows), 1.0 - exp(-7.0 * delta))
		match act:
			"take":
				if at(0.9):
					sound("cat_rustle", -5.0, 0.8)
			"shake":
				for i in 3:
					if at(0.35 + 0.42 * i):
						sound("cat_flap", 0.0, 1.1)
			"hang":
				if at(1.05) or at(1.5):
					sound("cat_knock", -6.0, 1.5)
				if at(1.7):
					_hung[_one] = true
			"gust":
				if at(0.3):
					sound("cat_sweep", 2.0, 0.6)
				if at(FLIES + 0.2):
					sound("cat_flap", 2.0, 0.8)
				if at(FLIES):
					_hung[1] = false
			"gather":
				for i in 3:
					if at(0.5 + i):
						sound("cat_flap", -5.0, 1.2)
					if at(0.98 + i) or t >= 3.0:
						_hung[2 - i] = false
