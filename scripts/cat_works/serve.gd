extends RefCounted
## Work among guests: a waiter with a tray, a seller behind a stall.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"tray": return Tray.new()
		"sell": return Sell.new()
	return null


## Carries cocoa and cake on one paw, high beside its ear, a napkin over the other arm. Now and then all of
## it slides, and the whole cat has to come under it.
class Tray extends Work:
	enum { TRAY, CUP, CAKE, NAPKIN, STEAM, STEAM2, STEAM3 }

	var _tip := Vector2.ZERO

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"stand": 3.6, "oops": 4.2, "offer": 3.4, "lick": 5.0}
		main = ["stand"]
		rounds = Vector2i(1, 3)
		breaks = ["oops", "offer", "lick"]
		still = "stand"
		waver = LEFT
		home = Vector3(0.10, 0.30, 0.08)

	func begin() -> void:
		take_tool("cat_tray")

	func _slip() -> float:
		# Which way the tray tips, wider and wider, and then all is well.
		return keys([0.2, 0.0, 0.62, 0.75, 1.10, -0.95, 1.62, 1.15, 2.10, -0.65, 2.45, 0.30, 2.75, 0.0], t) if act == "oops" else 0.0

	func move(p: PackedFloat32Array) -> void:
		match act:
			"stand":
				p[K.LEAN] -= 0.09
				p[K.FACE_TIP] -= 0.07
				p[K.HIP_X] = 0.010 * sin(t * 1.8)
				p[K.HIP_PITCH] += 0.06
				p[K.HEAD] += 0.12
				p[K.FACE_X] = 0.45 * sin(t * 1.35 + 0.5) * (1.0 - hailing)
				p[K.LID] = 0.72
				p[K.TAIL_YAW] += 0.4 * sin(t * 1.9)
			"oops":
				var s := _slip()
				var late := keys([0.35, 0.0, 0.80, 0.75, 1.28, -0.95, 1.80, 1.15, 2.26, -0.65, 2.6, 0.30, 2.9, 0.0], t)
				p[K.LEAN] += 0.30 * late - 0.07
				p[K.HIP_X] = 0.050 * late
				p[K.HIP_Y] -= 0.022 * absf(late)
				p[K.TWIST] += 0.20 * s
				look_to(p, parts[TRAY].origin, rise(0.3, 0.5, t) * (1.0 - rise(2.9, 3.2, t)))
				var fear := rise(0.35, 0.55, t) * (1.0 - rise(2.7, 2.95, t))
				p[K.EARS] = 0.8 * fear
				p[K.LID] = lerpf(p[K.LID], 1.0, fear)
				p[K.MOUTH] = 0.3 * fear
				p[K.TAIL_YAW] -= 1.0 * late
				var phew := keys([2.9, 0.0, 3.2, 1.0, 3.9, 1.0, 4.2, 0.0], t)
				bliss(p, phew)
				p[K.CHEST] += 0.10 * hump(2.8, 3.4, t) - 0.10 * hump(3.3, 4.1, t)
				p[K.MOUTH] = maxf(p[K.MOUTH], 0.4 * hump(3.25, 3.9, t))
			"offer":
				var bow := keys([0.2, 0.0, 0.95, 1.0, 2.5, 1.0, 3.2, 0.0], t)
				p[K.HIP_PITCH] -= 0.34 * bow
				p[K.CHEST] -= 0.14 * bow
				p[K.HIP_Z] += 0.024 * bow
				p[K.HEAD] += 0.22 * bow
				bliss(p, hump(0.8, 1.9, t))
				p[K.TAIL_HOOK] = 0.4 * bow
				p[K.FACE_TIP] += 0.12 * hump(1.4, 2.6, t)
			"lick":
				# Left, right: nobody looks. And the cream was too good.
				var sly := rise(0.2, 0.5, t) * (1.0 - rise(4.6, 4.9, t))
				p[K.LID] = lerpf(1.0, 0.50, sly)
				p[K.EYE_X] = keys([0.3, 0.0, 0.5, -0.8, 1.0, -0.8, 1.15, 0.8, 1.6, 0.8, 1.75, 0.0], t)
				p[K.FACE_X] = keys([0.4, 0.0, 0.7, -0.35, 1.0, -0.35, 1.3, 0.30, 1.6, 0.30, 1.9, 0.0], t)
				var down := keys([1.7, 0.0, 2.2, 1.0, 3.1, 1.0, 3.5, 0.0], t)
				p[K.HEAD] -= 0.14 * down
				p[K.NECK] -= 0.20 * down
				p[K.HEAD] += 0.07 * sin(t * 14.0) * hump(2.2, 3.1, t)
				p[K.MOUTH] = 0.30 * hump(2.1, 3.2, t)
				bliss(p, rise(2.3, 2.5, t) * (1.0 - rise(4.1, 4.4, t)))
				# It has never been anywhere near that cake.
				var who_me := keys([3.7, 0.0, 4.0, 1.0, 4.7, 1.0, 5.0, 0.0], t)
				p[K.HEAD] += 0.22 * who_me
				p[K.FACE_X] -= 0.45 * who_me
				p[K.TAIL_YAW] += 0.8 * sin(t * 6.0) * hump(3.4, 4.8, t)

	func hands() -> void:
		var size := fit()
		var s := _slip()
		var high := f * Vector3(0.172 * arm + 0.012, 0.080 * arm, -0.050)
		high += Vector3(0.0, 0.004 * sin(time * 2.0), 0.0) + Vector3(0.030 * s, 0.0, 0.0)
		var ahead := f * Vector3(0.0, 0.020 * arm, -fur - 0.115)
		var low := 0.0
		if act == "offer":
			low = keys([0.1, 0.0, 0.85, 1.0, 2.6, 1.0, 3.3, 0.0], t)
		elif act == "lick":
			low = keys([1.5, 0.0, 2.1, 1.0, 3.2, 1.0, 3.8, 0.0], t)
			ahead = f * Vector3(0.0, 0.072 * arm, -fur - 0.105)
		var at := high.lerp(ahead, low) + f.basis * Vector3(0.0, 0.0, -0.05) * sin(low * PI)
		var flat := rz(-0.34 * s + 0.03 * sin(time * 1.7)) * rx(0.03 * sin(time * 1.3))
		put(TRAY, at, flat * ry(0.2), size)
		var slide := Vector3(0.030 * s, 0.0, 0.0)
		var hop := 0.030 * maxf(0.0, sin(t * 11.0)) * absf(s)
		put(CUP, at + flat * (Vector3(-0.034, 0.002, 0.014) + slide) * size + Vector3(0.0, hop * 0.5, 0.0), flat * ry(0.6) * rz(-0.22 * s), size)
		put(CAKE, at + flat * (Vector3(0.042, 0.002, -0.012) + slide * 0.7) * size, flat * ry(0.5), size)
		for i in 3:
			steam(STEAM + i, i, parts[CUP] * Vector3((i - 1) * 0.008, 0.036, 0.0), size * 0.8)
		# The paw lies flat under it, with the toes back.
		paw(RIGHT, at - flat * Vector3(0.0, 0.024, 0.0) * size, f.basis * Vector3(0.45, 0.10, 0.9).lerp(Vector3(-0.2, 0.0, -1.0), low), flat * Vector3(0.0, 1.0, 0.0), f.basis * Vector3(0.7, -1.0, 0.15))
		# The other arm is bent before the breast, with the napkin.
		var wrist := f * Vector3(-0.020, -0.020 * arm, -fur - 0.036)
		if act == "oops":
			wrist += f.basis * (Vector3(-0.115, 0.040 + 0.030 * sin(t * 12.0), -0.010) * absf(s))
		paw(LEFT, wrist, f.basis * Vector3(0.95, 0.0, -0.25), f.basis * Vector3(0.0, -0.2, 1.0), f.basis * Vector3(-1.0, -0.5, 0.1))
		if act == "offer" or act == "lick":
			var rest: Transform3D = cat._goal[LEFT]
			paw(LEFT, near(LEFT, at + flat * Vector3(-0.070, -0.022, 0.012) * size), Vector3(0.25, 0.0, -1.0), Vector3(0.3, 1.0, 0.0), f.basis * Vector3(-0.8, -1.0, 0.1))
			cat._goal[LEFT] = _between(rest, cat._goal[LEFT], low)
		var fore: Transform3D = cat._goal[LEFT]
		var along := (fore.basis * Vector3(0.0, 0.0, -1.0)).normalized()
		var side := Vector3(along.x, along.y * 0.4, along.z).normalized()
		var over := side.cross(Vector3.UP).normalized()
		put(NAPKIN, fore.origin - along * 0.036 * arm + Vector3(0.0, 0.004, 0.0), Basis(side, over.cross(side), over) * rx(0.10 * sin(time * 2.4) + 0.5 * s), size * (1.0 - 0.999 * hailing))

	func happen() -> void:
		match act:
			"oops":
				for k in 4:
					if at(0.6 + 0.48 * k):
						sound("cat_clink", -4.0, 0.95 + 0.07 * k)
				if at(3.3):
					sound("cat_sigh", -3.0, 1.0)
			"offer":
				if at(1.0):
					sound("cat_clink", -8.0, 1.2)
			"lick":
				if at(2.4) or at(2.8):
					sound("cat_sip", -8.0, 1.5)


## Stands behind a stall: calls out, holds up what it sells ("thing": "apple", "fish", "loaf", "cheese"), rubs
## it on its breast until it shines, weighs it, and leans on the counter when nobody comes.
class Sell extends Work:
	enum { APPLE, FISH, LOAF, CHEESE, BEAM, PAN, PAN2, STAR, LAMP, CONE }
	const WARES := [APPLE, FISH, LOAF, CHEESE, STAR, LAMP, CONE]

	var ware := APPLE
	## The front of the counter's top, seen from the cat; y is its height. ZERO: there is none.
	var counter := Vector3.ZERO
	var _tip := 0.0

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"call": 3.2, "show": 3.0, "polish": 3.4, "weigh": 4.6, "wait": 4.0, "toss": 2.9}
		main = ["show", "wait", "call", "polish"]
		rounds = Vector2i(2, 4)
		breaks = ["weigh", "toss"]
		still = "wait"
		waver = LEFT
		home = Vector3(0.06, 0.24, -0.06)

	func begin() -> void:
		take_tool("cat_wares")
		ware = {"fish": FISH, "loaf": LOAF, "cheese": CHEESE, "star": STAR, "lantern": LAMP, "ice": CONE}.get(cat.tool_kind, APPLE)
		counter = cat.tool_place
		_turn = dice.randi() % 4

	func move(p: PackedFloat32Array) -> void:
		match act:
			"call":
				var up := keys([0.1, 0.0, 0.5, 1.0, 2.6, 1.0, 3.1, 0.0], t)
				p[K.HIP_Y] += 0.020 * up
				p[K.CHEST] += 0.10 * up
				p[K.HEAD] += 0.16 * up
				p[K.FACE_X] = 0.55 * keys([0.5, -1.0, 1.4, -0.8, 1.8, 0.9, 2.7, 1.0], t) * up
				for k in 3:
					var o := hump(0.55 + 0.72 * k, 1.15 + 0.72 * k, t)
					p[K.MOUTH] = maxf(p[K.MOUTH], 0.85 * o)
					p[K.HEAD] += 0.07 * o
				bliss(p, 0.8 * hump(0.5, 1.3, t))
			"show":
				var out := keys([0.2, 0.0, 0.8, 1.0, 2.3, 1.0, 2.8, 0.0], t)
				p[K.HIP_PITCH] -= 0.16 * out
				p[K.CHEST] -= 0.06 * out
				p[K.HEAD] += 0.14 * out
				p[K.FACE_TIP] += 0.18 * sin((t - 0.7) * 3.4) * out
				p[K.LID] = lerpf(1.0, 0.95, out)
				bliss(p, hump(1.5, 2.6, t))
			"polish":
				var rub := sin(t * 13.0) * rise(0.3, 0.5, t) * (1.0 - rise(1.9, 2.1, t))
				p[K.LEAN] += 0.030 * rub
				p[K.TWIST] += 0.05 * rub
				look_to(p, parts[ware].origin, 0.9)
				var fine := rise(2.3, 2.5, t) * (1.0 - rise(3.1, 3.35, t))
				p[K.FACE_TIP] += 0.18 * fine
				p[K.LID] = maxf(p[K.LID], 0.95 * fine)
			"weigh":
				look_to(p, parts[BEAM].origin + Vector3(0.0, -0.05, 0.0), 0.9)
				p[K.FACE_TIP] += keys([1.4, 0.0, 1.8, 0.30, 2.6, 0.30, 2.9, -0.26, 3.5, -0.26, 3.9, 0.0], t)
				p[K.LID] = lerpf(p[K.LID], 0.35, hump(1.4, 3.6, t))
				p[K.HIP_PITCH] -= 0.08
				p[K.HEAD] -= 0.12 * hump(3.7, 4.1, t)
			"wait":
				var down := keys([0.1, 0.0, 0.7, 1.0, 3.5, 1.0, 4.0, 0.3], t) if counter != Vector3.ZERO else 0.0
				p[K.HIP_PITCH] -= 0.20 * down
				p[K.CHEST] -= 0.10 * down
				p[K.HEAD] += 0.18 * down
				p[K.FACE_X] = 0.5 * sin(t * 1.25) * (1.0 - hailing)
				p[K.LID] = lerpf(1.0, 0.62, hump(1.2, 3.4, t))
				p[K.TAIL_YAW] += 0.6 * sin(t * 2.0)
				p[K.HIP_X] = 0.014 * sin(t * 1.1)
			"toss":
				look_to(p, parts[ware].origin, 0.9 * (1.0 - rise(2.3, 2.5, t)))
				p[K.HIP_Y] += 0.012 * (hump(0.4, 0.75, t) + hump(1.1, 1.45, t)) - 0.014 * (hump(1.0, 1.25, t) + hump(1.75, 2.0, t))
				bliss(p, rise(2.4, 2.6, t))

	func hands() -> void:
		var size := fit()
		var turned := f.basis.orthonormalized() * ry(0.4)
		var low := f * Vector3(0.0, -0.030 * arm, -fur - 0.060)
		var thing := low
		var there := size
		var scales := 0.001
		var beam := f * Vector3(-0.030, 0.095 * arm, -fur - 0.105)
		hang(LEFT)
		hang(RIGHT)
		var free_l: Transform3D = cat._goal[LEFT]
		match act:
			"call":
				var up := keys([0.1, 0.0, 0.5, 1.0, 2.6, 1.0, 3.1, 0.0], t)
				thing = low.lerp(f * Vector3(0.105 * arm, 0.112 * arm, -0.085), up)
				thing += Vector3(0.010 * sin(t * 6.0), 0.010 * sin(t * 12.0), 0.0) * up
				paw(RIGHT, thing - Vector3(0.0, 0.040, 0.0) * size, f.basis * Vector3(-0.2, 0.9, -0.35), Vector3(0.0, 0.75, -0.6), f.basis * Vector3(1.0, -0.6, 0.2))
				paw(LEFT, near(LEFT, mouth(0.010) + h.basis * Vector3(-0.078 * big, 0.010, 0.0)), h.basis * Vector3(-0.1, 0.9, -0.35), h.basis * Vector3(1.0, 0.0, -0.1), f.basis * Vector3(-1.0, -0.6, 0.0))
				cat._goal[LEFT] = _between(free_l, cat._goal[LEFT], up)
			"show", "wait":
				var out := keys([0.2, 0.0, 0.8, 1.0, 2.3, 1.0, 2.8, 0.0], t) if act == "show" else 0.0
				thing = low.lerp(f * Vector3(0.0, 0.040 * arm, -fur - 0.120 * arm), out)
				turned = turned * ry(0.9 * sin((t - 0.7) * 2.2) * out)
				if act == "wait" and counter != Vector3.ZERO:
					thing = Vector3(counter.x + 0.11, counter.y + 0.030 * size, counter.z - 0.05)
					for k in 2:
						var side := -1.0 if k == LEFT else 1.0
						var on := Vector3(counter.x + 0.030 * side, counter.y + 0.022, counter.z - 0.040)
						paw(k, near(k, on), Vector3(-0.65 * side, 0.0, -0.75), Vector3(0.0, -1.0, 0.0), Vector3(1.0 * side, 0.15, 0.6))
				else:
					_both(thing, size)
			"polish":
				var rub := sin(t * 13.0) * rise(0.3, 0.5, t) * (1.0 - rise(1.9, 2.1, t))
				var look := rise(2.0, 2.4, t) * (1.0 - rise(3.0, 3.4, t))
				thing = f * Vector3(0.018 + 0.030 * rub, 0.004 - 0.010 * absf(rub), -fur - 0.036)
				thing = thing.lerp(f * Vector3(0.020, 0.085 * arm, -fur - 0.105), look)
				turned = turned * ry(0.5 * rub + 0.6 * look * sin(t * 3.0))
				grip(RIGHT, near(RIGHT, thing + f.basis * Vector3(0.012, 0.0, -0.034) * size), f.basis * Vector3(-0.2, 0.0, 1.0), f.basis * Vector3(-0.9, 0.2, 0.2), f.basis * Vector3(1.0, -0.4, 0.1), 0.0)
				paw(LEFT, thing + f.basis * Vector3(-0.034, -0.026, 0.0) * size, f.basis * Vector3(0.4, 0.2, -0.9), f.basis * Vector3(0.7, 0.7, 0.0), f.basis * Vector3(-1.0, -0.6, 0.1))
			"weigh":
				var up := keys([0.1, 0.0, 0.6, 1.0, 4.0, 1.0, 4.5, 0.0], t)
				scales = size * up
				beam = low.lerp(beam, up)
				grip(LEFT, near(LEFT, beam + Vector3(0.0, 0.010, 0.0)), Vector3(0.6, 0.0, -0.8), Vector3(0.8, 0.2, -0.55), f.basis * Vector3(-1.0, -0.2, 0.2), 0.002)
				var tip := _tip
				var arm_l := rz(tip)
				put(BEAM, beam, arm_l, maxf(scales, 0.001))
				var swing := 0.10 * sin(t * 5.0) * hump(0.6, 4.4, t)
				put(PAN, beam + arm_l * Vector3(-0.090, -0.040, 0.0) * size, rz(swing), maxf(scales, 0.001))
				put(PAN2, beam + arm_l * Vector3(0.090, -0.040, 0.0) * size, rz(-swing * 0.8), maxf(scales, 0.001))
				var in_pan: Vector3 = parts[PAN] * Vector3(0.0, -0.062, 0.0)
				var lay := rise(0.7, 1.3, t) * (1.0 - rise(3.4, 4.0, t))
				thing = low.lerp(in_pan, lay) + f.basis * Vector3(0.0, 0.03, -0.05) * sin(lay * PI)
				grip(RIGHT, near(RIGHT, thing + Vector3(0.034, 0.010, 0.0) * size), Vector3(-0.9, -0.1, 0.0), Vector3(-0.4, 0.0, -0.9), f.basis * Vector3(1.0, -0.4, 0.2), 0.0)
				var there_r: Transform3D = cat._goal[RIGHT]
				hang(RIGHT)
				cat._goal[RIGHT] = _between(there_r, cat._goal[RIGHT], rise(1.35, 1.7, t) * (1.0 - rise(3.0, 3.35, t)))
			"toss":
				var y := 0.0
				for k in 2:
					var s := clampf((t - 0.62 - k * 0.74) / 0.62, 0.0, 1.0)
					y += (0.20 + 0.10 * k) * 4.0 * s * (1.0 - s)
				thing = low + Vector3(0.0, y + 0.02 * hump(0.2, 0.6, t), 0.0)
				turned = turned * rx(-8.0 * clampf(t - 0.62, 0.0, 1.4))
				_both(low + Vector3(0.0, minf(y, 0.030) - 0.012 * (hump(1.2, 1.45, t) + hump(1.95, 2.2, t)), 0.0), size, 0.6)
		for i: int in WARES:
			put(i, thing, turned, there if i == ware else 0.001)
		if act != "weigh":
			for i in [BEAM, PAN, PAN2]:
				put(i, beam, Basis.IDENTITY, 0.001)

	## A paw on either side of it, from below.
	func _both(at: Vector3, size: float, open := 0.0) -> void:
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			var wide := 0.046 if ware in [FISH, LOAF, STAR] else 0.036
			paw(k, at + f.basis * Vector3(wide * side, -0.022, 0.004) * size, f.basis * Vector3(-0.35 * side, 0.15, -0.9), f.basis * Vector3(-0.8 * side, 0.6 + open, 0.0), f.basis * Vector3(1.0 * side, -0.7, 0.1))

	func happen() -> void:
		var delta := maxf(t - maxf(_t_before, 0.0), 0.0)
		var want := 0.0
		if act == "weigh":
			want = 0.30 * (rise(1.2, 1.3, t) - rise(3.4, 3.5, t)) - 0.20
			want += 0.10 * sin((t - 1.3) * 7.0) * exp(-maxf(t - 1.3, 0.0) * 1.3) * float(t > 1.3)
		_tip = lerpf(_tip, want, 1.0 - exp(-9.0 * delta))
		match act:
			"call":
				for k in 3:
					if at(0.62 + 0.72 * k):
						sound("cat_call", -4.0, 0.9 + 0.07 * k)
			"polish":
				for k in 3:
					if at(0.45 + 0.5 * k):
						sound("cat_pet", -8.0, 1.6)
				if at(2.35):
					sound("cat_bell", -10.0, 1.5)
			"weigh":
				if at(1.3):
					sound("cat_clink", -5.0, 0.8)
			"toss":
				if at(0.62) or at(1.36):
					sound("cat_toss", -6.0, 1.3)
				if at(1.24) or at(1.98):
					sound("cat_thud", -7.0, 1.6)
