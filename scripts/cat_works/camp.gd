extends RefCounted
## At the lake: fishing from a jetty, a sausage over the fire, sweating in the sauna.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"fish": return Fish.new()
		"roast": return Roast.new()
		"sauna": return Sauna.new()
	return null


## Sits and stares at its float. It nods off, and just then ... And what it pulls out is very small, or a boot.
class Fish extends Work:
	enum { ROD, TIP, THREAD, FLOAT, FISH, BOOT, RING, RING2, DROP }
	const PULLS := 1.45

	## Where the float lies on the water, seen from the cat.
	var water := Vector3(0.0, 0.0, -0.95)
	var _what := FISH
	var _bend := 0.0        # how the tip bends
	var _speed := 0.0
	var _drops: Array = []

	func _init() -> void:
		seats = ["chair"]
		lengths = {"wait": 5.4, "nod": 6.2, "bite": 7.2, "wag": 3.4}
		main = ["wait", "wag"]
		rounds = Vector2i(2, 4)
		breaks = ["bite", "nod", "bite"]
		still = "wait"
		waver = LEFT
		home = Vector3(0.12, 0.30, 0.08)

	func begin() -> void:
		take_tool("cat_rod")
		tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-0.9, -0.9, -1.8), Vector3(1.8, 2.2, 2.4))
		if cat.tool_place != Vector3.ZERO:
			water = cat.tool_place
		for i in 4:
			_drops.append([Vector3.ZERO, Vector3.ZERO, 9.0])

	func began() -> void:
		if act == "bite":
			_what = BOOT if dice.randf() < 0.4 else FISH

	func next() -> String:
		return "bite" if act == "nod" else super()

	func _nods() -> float:
		return keys([0.6, 0.0, 1.7, 0.55, 1.9, 0.35, 3.6, 1.0, 5.6, 1.0, 5.85, 0.0], t) if act == "nod" else 0.0

	## How far the rod is pulled up: 0 over the water, 1 up in the air.
	func _pull() -> float:
		return keys([PULLS - 0.15, 0.0, PULLS, -0.18, PULLS + 0.42, 1.08, PULLS + 0.75, 1.0, 5.7, 1.0, 6.5, 0.0], t) if act == "bite" else 0.0

	func move(p: PackedFloat32Array) -> void:
		look_to(p, water, 0.55)
		p[K.TAIL_HOOK] = 0.5 * maxf(0.0, sin(time * 2.7)) * maxf(0.0, sin(time * 0.6))
		match act:
			"wait":
				p[K.FACE_TIP] += 0.07 * sin(time * 0.7)
				p[K.LID] = minf(p[K.LID], lerpf(1.0, 0.55, 0.5 + 0.5 * sin(time * 0.5)))
			"wag":
				p[K.LEAN] += 0.05 * sin(t * 3.0)
				p[K.FACE_X] = 0.4 * hump(0.6, 2.8, t) * (1.0 - hailing)
				p[K.HEAD] += 0.18 * hump(0.6, 2.8, t)
			"nod":
				var nod := _nods()
				doze(p, smoothstep(0.1, 0.8, nod))
				p[K.NECK] -= 0.22 * nod
				p[K.HEAD] -= 0.26 * nod
				p[K.CHEST] -= 0.10 * nod
				p[K.LEAN] += 0.12 * nod
				p[K.MOUTH] = 0.18 * maxf(0.0, sin(t * 2.6)) * nod
				var up := hump(5.55, 6.3, t)
				p[K.EARS] = -0.1 * up
				p[K.HIP_Y] += 0.012 * up
			"bite":
				var stare := rise(0.2, 0.4, t) * (1.0 - rise(PULLS, PULLS + 0.1, t))
				p[K.NECK] -= 0.12 * stare
				p[K.HIP_PITCH] -= 0.14 * stare
				p[K.LID] = lerpf(p[K.LID], 1.0, stare)
				p[K.TAIL_YAW] += 0.7 * sin(t * 12.0) * stare
				var pull := _pull()
				p[K.HIP_PITCH] += 0.20 * hump(PULLS, PULLS + 1.0, t)
				p[K.CHEST] += 0.12 * hump(PULLS, PULLS + 1.0, t)
				p[K.EARS] = 0.7 * hump(PULLS - 0.1, PULLS + 0.9, t)
				# Nose to nose with what it has caught.
				var see := rise(PULLS + 0.5, PULLS + 0.8, t) * (1.0 - rise(5.7, 6.0, t))
				look_to(p, _catch(), 0.95 * see)
				p[K.LID] = maxf(p[K.LID], 0.95 * see)
				p[K.FACE_TIP] += see * keys([2.7, 0.0, 3.1, 0.26, 3.9, 0.26, 4.2, -0.2, 4.9, -0.2, 5.3, 0.0], t)
				if _what == BOOT:
					var hm := keys([4.0, 0.0, 4.3, 1.0, 5.5, 1.0, 5.9, 0.0], t)
					p[K.LID] = lerpf(p[K.LID], 0.30, hm)
					p[K.EARS] += 0.7 * hm
				else:
					bliss(p, keys([4.4, 0.0, 4.7, 1.0, 5.4, 1.0, 5.7, 0.0], t))
				p[K.HEAD] += 0.04 * pull

	func _joint() -> Transform3D:
		return parts[ROD] * Transform3D(rx(-_bend), Vector3(0.0, 0.350, 0.0))

	func _top() -> Vector3:
		return parts[TIP] * Vector3(0.0, 0.298, 0.0)

	func _catch() -> Vector3:
		if parts.is_empty():
			return water
		return _top() + Vector3(0.03 * sin(t * 4.0), -0.285, 0.05 * sin((t - PULLS) * 5.2) * exp(-maxf(0.0, t - PULLS) * 0.6))

	func hands() -> void:
		var size := lerpf(1.0, arm, 0.5)
		var pull := _pull()
		var butt := f * Vector3(0.020, -0.050 * arm, -fur - 0.030)
		var steep := 0.86 - 0.60 * pull + 0.18 * _nods() + 0.03 * sin(time * 1.3)
		if act == "wag":
			steep -= 0.20 * hump(0.3, 0.9, t) + 0.14 * hump(1.0, 1.6, t)
		put(ROD, butt, rz(0.04) * rx(-steep), size)
		parts[TIP] = _joint()
		var on_rod := parts[ROD].basis.orthonormalized()
		grip(RIGHT, parts[ROD] * Vector3(0.0, 0.012, 0.0), on_rod * Vector3(-0.75, 0.0, 0.5), on_rod * Vector3(-0.35, 0.2, -0.9), f.basis * Vector3(1.0, -0.6, 0.2))
		grip(LEFT, parts[ROD] * Vector3(0.0, 0.078, 0.0), on_rod * Vector3(0.75, 0.0, 0.5), on_rod * Vector3(0.35, 0.2, -0.9), f.basis * Vector3(-1.0, -0.6, 0.2))
		var top := _top()
		var bob := 0.004 * sin(time * 2.2)
		var dips := 0.0
		if act == "bite":
			dips = hump(0.15, 0.45, t) + 1.3 * hump(0.60, 0.95, t) + 2.0 * rise(1.10, 1.35, t)
		elif act == "nod":
			dips = 1.4 * hump(5.2, 5.6, t)
		var lies := water + Vector3(0.012 * sin(time * 0.5), bob - 0.030 * dips, 0.0)
		var up := keys([PULLS + 0.02, 0.0, PULLS + 0.55, 1.0, 5.75, 1.0, 6.25, 0.0], t) if act == "bite" else 0.0
		var hangs := _catch()
		var at := lies.lerp(hangs, up) + Vector3(0.0, 0.30, 0.0) * sin(up * PI)
		put(FLOAT, at + Vector3(0.0, 0.030 * up, 0.0), rx(0.12 * sin(time * 1.9)) * rz(0.10 * sin(time * 1.4)), 1.25)
		var end: Vector3 = parts[FLOAT] * Vector3(0.0, 0.036, 0.0)
		var line := end - top
		parts[THREAD] = Transform3D(frame(line, Vector3.RIGHT) * Basis.from_scale(Vector3(1.0, line.length(), 1.0)), top)
		var out := up if t < 5.0 else 1.0 - rise(6.0, 6.25, t)
		var wriggle := rz(0.55 * sin(t * 19.0) * (0.35 + 0.65 * maxf(0.0, sin(t * 2.3)))) if _what == FISH else rz(0.20 * sin(t * 4.0))
		for i in [FISH, BOOT]:
			put(i, at + Vector3(0.0, 0.004, 0.0), wriggle * ry(PI * 0.5 + 0.35 * sin(t * 1.3)), 1.45 * rise(0.05, 0.35, out) if i == _what and act == "bite" else 0.001)
		for i in 2:
			var s := fposmod(time * 0.45 + i * 0.5, 1.0)
			var wild := 1.0 + dips * 0.6
			var there := (1.0 - up) * (1.0 - s)
			parts[RING + i] = Transform3D(Basis.from_scale(Vector3(0.4 + 1.3 * s, 1.0, 0.4 + 1.3 * s) * wild * maxf(there, 0.001)), water + Vector3(0.0, 0.004, 0.0))
		for i in 4:
			var drop: Array = _drops[i]
			put(DROP + i, drop[0], Basis.IDENTITY, 1.3 if drop[2] < 0.55 else 0.001)

	func _splash() -> void:
		sound("splash", -13.0, 1.5)
		for i in 4:
			_drops[i] = [water, Vector3(dice.randf_range(-0.45, 0.45), dice.randf_range(0.9, 1.6), dice.randf_range(-0.3, 0.4)), 0.0]

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta <= 0.0 or delta > 0.2:
			return
		for drop: Array in _drops:
			drop[2] += delta
			drop[1] += Vector3(0.0, -6.0 * delta, 0.0)
			drop[0] += drop[1] * delta
		# The tip is a spring.
		var want := 0.0
		if act == "bite":
			want = 0.22 * hump(0.15, 0.45, t) + 0.30 * hump(0.60, 0.95, t) + 0.45 * rise(1.1, 1.3, t) * (1.0 - rise(PULLS + 0.25, PULLS + 0.35, t))
			want += 0.75 * hump(PULLS - 0.05, PULLS + 0.40, t) + 0.22 * rise(PULLS + 0.3, PULLS + 0.5, t) * (1.0 - rise(6.0, 6.2, t))
		_speed += ((want - _bend) * 260.0 - _speed * 13.0) * minf(delta, 0.03)
		_bend += _speed * minf(delta, 0.03)
		match act:
			"wait", "wag":
				if at(1.5) and dice.randf() < 0.4:
					sound("cat_plop", -10.0, 0.7)
			"nod":
				if at(2.0) or at(3.9):
					sound("cat_snore", -6.0, 1.0)
				if at(5.3):
					sound("cat_plop", -3.0, 0.8)
			"bite":
				if at(0.25) or at(0.72) or at(1.15):
					sound("cat_plop", -4.0, 0.8 + 0.1 * float(t > 0.6))
				if at(PULLS + 0.05) or at(6.2):
					_splash()
				if at(PULLS + 0.1):
					sound("cat_toss", -2.0, 0.9)


## Holds a sausage over the fire on a stick. It smells good; it is eaten in two bites; and if one only
## looks at the flames it catches fire.
class Roast extends Work:
	enum { STICK, INNER, OUTER, BURNT, BLAZE, FIRE, FLAME, FLAME2, FLAME3, STEAM, STEAM2, STEAM3 }

	## The middle of the fire on the ground, seen from the cat.
	var fire := Vector3(0.0, 0.0, -0.46)
	var _halves := 2          # how many halves there still are
	var _black := false

	func _init() -> void:
		seats = ["chair"]
		lengths = {"hold": 4.6, "smell": 3.0, "eat": 5.6, "fresh": 1.6, "flames": 6.0}
		main = ["hold", "hold", "smell", "hold", "eat", "fresh"]
		rounds = Vector2i(6, 6)
		breaks = ["flames"]
		still = "hold"
		waver = LEFT
		home = Vector3(0.12, 0.26, 0.08)

	func begin() -> void:
		take_tool("cat_sausage")
		if cat.tool_place != Vector3.ZERO:
			fire = cat.tool_place

	func next() -> String:
		if act == "flames":
			_turn = 4
			return "eat"
		return super()

	func began() -> void:
		if act == "fresh" or act == "hold" and _halves < 2:
			_black = false
			_halves = 2
		if act == "flames":
			_halves = 2

	## 1: the sausage is before the mouth. 2: right in it.
	func _near() -> float:
		match act:
			"eat": return keys([0.1, 0.0, 0.9, 1.0, 1.7, 1.0, 2.0, 2.0, 2.3, 1.0, 3.6, 1.0, 3.9, 2.0, 4.2, 1.2, 5.0, 0.6, 5.6, 0.0], t)
			"smell": return 0.8 * keys([0.1, 0.0, 0.8, 1.0, 2.2, 1.0, 2.9, 0.0], t)
			"flames": return 0.9 * keys([2.0, 0.0, 2.5, 1.0, 5.4, 1.0, 6.0, 0.8], t)
		return 0.0

	func move(p: PackedFloat32Array) -> void:
		var middle: Vector3 = parts[OUTER].origin
		match act:
			"hold", "fresh":
				look_to(p, middle, 0.75)
				p[K.FACE_TIP] += 0.09 * sin(time * 0.9)
				p[K.LEAN] += 0.03 * sin(time * 1.2)
				p[K.LID] = minf(p[K.LID], 0.85)
				# (its tongue is all it can think of)
				p[K.MOUTH] = 0.14 * maxf(0.0, sin(time * 5.0)) * maxf(0.0, sin(time * 0.7))
			"smell":
				var in_ := hump(0.7, 2.3, t)
				p[K.HEAD] += 0.16 * in_ + 0.03 * sin(t * 16.0) * in_
				p[K.CHEST] += 0.09 * in_
				bliss(p, in_)
				p[K.TAIL_HOOK] = 0.5 * in_
			"eat":
				look_to(p, middle, 0.6 * (1.0 - rise(1.7, 1.9, t)))
				var blow := hump(0.95, 1.75, t)
				p[K.MOUTH] = 0.26 * blow
				for bite: float in [1.95, 3.85]:
					p[K.MOUTH] = maxf(p[K.MOUTH], 0.9 * hump(bite - 0.22, bite + 0.16, t))
					p[K.HEAD] += 0.12 * hump(bite - 0.2, bite + 0.1, t) - 0.10 * hump(bite, bite + 0.35, t)
				var chew := rise(2.15, 2.3, t) * (1.0 - rise(3.5, 3.65, t)) + rise(4.1, 4.25, t) * (1.0 - rise(5.2, 5.4, t))
				p[K.MOUTH] = maxf(p[K.MOUTH], 0.20 * maxf(0.0, sin(t * 14.0)) * chew)
				p[K.FACE_TIP] += 0.10 * sin(t * 7.0) * chew
				p[K.LEAN] += 0.05 * sin(t * 3.5) * chew
				bliss(p, chew)
			"flames":
				# It is looking at a bird. Then it is not.
				p[K.FACE_X] = -0.55 * keys([0.1, 0.0, 0.5, 1.0, 1.5, 1.0, 1.7, 0.0], t)
				p[K.HEAD] += 0.18 * keys([0.1, 0.0, 0.5, 1.0, 1.5, 1.0, 1.7, 0.0], t)
				look_to(p, middle, 0.95 * rise(1.5, 1.72, t))
				var oh := rise(1.62, 1.75, t) * (1.0 - rise(3.7, 3.9, t))
				p[K.EARS] = 0.9 * oh
				p[K.HIP_Y] += 0.012 * absf(sin(t * 13.0)) * oh
				p[K.LID] = maxf(p[K.LID], oh)
				p[K.HIP_PITCH] += 0.07 * oh
				# Blow! Blow!
				for k in 3:
					var puff_ := hump(2.45 + 0.42 * k, 2.85 + 0.42 * k, t)
					p[K.MOUTH] = maxf(p[K.MOUTH], 0.30 * puff_)
					p[K.NECK] -= 0.12 * puff_
				var hm := rise(3.9, 4.2, t)
				p[K.LID] = lerpf(p[K.LID], 0.40, hm)
				p[K.EARS] = maxf(p[K.EARS], 0.55 * hm)
				p[K.FACE_TIP] += 0.24 * keys([4.2, 0.0, 4.6, 1.0, 5.2, 1.0, 5.6, 0.0], t)

	func hands() -> void:
		var size := lerpf(1.0, arm, 0.5)
		var close := _near()
		var butt := f * Vector3(0.030, -0.040 * arm, -fur - 0.040)
		# Out over the flames, turning slowly.
		var over := fire + Vector3(0.0, 0.235, 0.0)
		var along := (over - butt).normalized()
		var spin := time * 0.9
		if close > 0.0:
			# The sausage lies across before the mouth; the stick comes from the right and from below.
			var lips := mouth(lerpf(0.070, 0.018, clampf(close - 1.0, 0.0, 1.0)) + 0.05 * (1.0 - minf(close, 1.0)))
			var tip_dir := (h.basis * Vector3(-0.80, 0.52, -0.30)).normalized()
			var reach_ := 0.335 if _halves == 2 else 0.285
			var there := lips - tip_dir * reach_ * size
			var k := minf(close, 1.0)
			butt = butt.lerp(near(RIGHT, there), k)
			along = along.slerp((lips - butt).normalized(), k)
			spin = lerpf(fposmod(spin, TAU), 1.0, k) if act == "eat" else spin * 0.4
		put(STICK, butt, frame(along, Vector3(0.45, 0.72, 0.52)) * ry(spin), size)
		var stick: Transform3D = parts[STICK]
		var on_stick := frame(along, Vector3(0.45, 0.72, 0.52))
		grip(RIGHT, stick * Vector3(0.0, 0.0, 0.0), f.basis * Vector3(-0.75, 0.0, -0.6), f.basis * Vector3(-0.4, 0.4, -0.8), f.basis * Vector3(1.0, -0.6, 0.2))
		var fore := stick * Vector3(0.0, 0.070, 0.0)
		hang(LEFT)
		var rest: Transform3D = cat._goal[LEFT]
		grip(LEFT, near(LEFT, fore), f.basis * Vector3(0.75, 0.0, -0.6), f.basis * Vector3(0.4, 0.4, -0.8), f.basis * Vector3(-1.0, -0.6, 0.2))
		cat._goal[LEFT] = _between(rest, cat._goal[LEFT], 1.0 - minf(close, 1.0) * 0.999)
		var turned := stick.basis.orthonormalized()
		var at := stick * Vector3(0.0, 0.318, 0.0)
		var grown := size * (pop(0.2, 0.6, t) if act == "fresh" else 1.0)
		put(INNER, at, turned, maxf(grown * float(_halves >= 1), 0.001))
		var burnt := _black or act == "flames" and t > 2.0
		put(OUTER, at, turned, maxf(grown, 0.001) if _halves == 2 and not burnt else 0.001)
		put(BURNT, at, turned, maxf(grown, 0.001) if _halves == 2 and burnt else 0.001)
		var fierce := keys([0.9, 0.0, 1.3, 1.0, 2.55, 1.15, 2.75, 0.55, 2.95, 0.85, 3.15, 0.30, 3.40, 0.45, 3.60, 0.0], t) if act == "flames" else 0.0
		put(BLAZE, stick * Vector3(0.0, 0.345, 0.0), rz(0.25 * sin(t * 17.0)) * ry(t * 3.0), maxf(1.25 * fierce, 0.001))
		var own := 0.001 if cat.tool_place != Vector3.ZERO else 1.0
		put(FIRE, fire, Basis.IDENTITY, own)
		for i in 3:
			var flick := 0.85 + 0.20 * sin(time * (9.0 + i * 2.3) + i * 2.0) + 0.09 * sin(time * 21.0 + i)
			parts[FLAME + i] = Transform3D(ry(i * 2.1 + time * 0.6) * rz(0.12 * sin(time * 6.0 + i * 1.7)) * Basis.from_scale(Vector3(0.95, flick, 0.95) * own), fire + Vector3(sin(i * 2.1 + 0.4) * 0.036, 0.022, cos(i * 2.1 + 0.4) * 0.036))
			steam(STEAM + i, i, at + Vector3((i - 1) * 0.022, 0.018, 0.0), 0.9 if act != "fresh" else 0.001)

	func happen() -> void:
		match act:
			"hold":
				if at(0.8) or at(2.9):
					sound("cat_crackle", -5.0, 1.0)
			"smell":
				if at(0.8):
					sound("cat_sip", -7.0, 1.6)
			"eat":
				if at(1.0):
					sound("cat_sigh", -6.0, 1.5)
				if at(1.98):
					_halves = 1
					sound("cat_crunch", -4.0, 0.9)
				if at(3.88):
					_halves = 0
					sound("cat_crunch", -4.0, 0.9)
				if at(4.6):
					sound("cat_gulp", -6.0)
			"flames":
				if at(1.0):
					sound("cat_crackle", 0.0, 1.3)
				for k in 3:
					if at(2.5 + 0.42 * k):
						sound("cat_sigh", -2.0, 1.5)
				if at(2.0):
					_black = true


## In the sauna: it sits and sweats, throws water on the stones, whisks its back with birch leaves,
## and lets out a long breath. (Put "towel" or "felt" on its head.)
class Sauna extends Work:
	enum { BUCKET, LADLE, WHISK, DROP, CLOUD = 7 }
	const POURS := 1.72

	## The stones of the stove, seen from the cat.
	var stones := Vector3(0.0, 0.10, -0.75)
	var _drops: Array = []
	var _hot := 9.0         # seconds since the water was thrown
	var _from := Vector3.ZERO

	func _init() -> void:
		seats = ["chair"]
		lengths = {"sweat": 5.0, "pour": 4.6, "whisk": 4.4, "sigh": 3.2}
		main = ["sweat", "pour", "sweat", "whisk", "sigh"]
		rounds = Vector2i(20, 30)
		still = "sweat"
		waver = LEFT
		home = Vector3(0.14, 0.10, 0.02)

	func begin() -> void:
		take_tool("cat_bath")
		tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-0.9, -0.9, -1.8), Vector3(1.8, 2.2, 2.4))
		if cat.tool_place != Vector3.ZERO:
			stones = cat.tool_place
		for i in 4:
			_drops.append([Vector3.ZERO, Vector3.ZERO, 9.0])

	func _bucket() -> Vector3:
		return Vector3(0.185, 0.0, -0.035)

	func move(p: PackedFloat32Array) -> void:
		# When the steam comes the ears go down and the eyes shut.
		var heat := hump(0.5, 3.2, _hot)
		p[K.CHEST] += 0.03 * sin(time * 1.5)
		p[K.BELLY] += 0.06 * sin(time * 1.5)
		match act:
			"sweat":
				p[K.HIP_PITCH] -= 0.05
				p[K.CHEST] -= 0.10
				p[K.NECK] -= 0.06
				p[K.HEAD] -= 0.04 + 0.05 * sin(t * 1.3)
				p[K.FACE_TIP] += 0.12 * sin(t * 0.9)
				p[K.LEAN] += 0.035 * sin(t * 1.1)
				bliss(p, rise(0.3, 0.9, t) * (1.0 - hailing))
				p[K.MOUTH] = 0.22 * hump(2.0, 3.6, t)
			"pour":
				var dip := keys([0.1, 0.0, 0.65, 1.0, 0.95, 1.0, 1.35, 0.0], t)
				p[K.TWIST] += 0.24 * dip
				p[K.LEAN] += 0.20 * dip
				p[K.HIP_PITCH] -= 0.12 * dip
				look_to(p, _bucket() + Vector3(-0.02, 0.08, -0.16), dip)
				var out := hump(1.35, 2.2, t)
				p[K.HIP_PITCH] -= 0.16 * out
				p[K.TWIST] -= 0.14 * out
				look_to(p, stones, 0.9 * rise(1.2, 1.5, t) * (1.0 - rise(2.6, 2.9, t)))
			"whisk":
				var on := rise(0.3, 0.6, t) * (1.0 - rise(3.7, 4.1, t))
				p[K.CHEST] -= 0.12 * on
				p[K.HEAD] += 0.06 * on
				p[K.TWIST] += 0.16 * sin(t * TAU / 0.62) * on
				p[K.HIP_X] = 0.006 * sin(t * TAU / 0.62) * on
				bliss(p, on)
				p[K.TAIL_HOOK] = 0.4 * on
			"sigh":
				var oh := hump(0.3, 2.6, t)
				p[K.CHEST] += 0.12 * hump(0.1, 1.1, t) - 0.14 * hump(1.0, 2.8, t)
				p[K.HEAD] += 0.16 * oh
				p[K.MOUTH] = 0.45 * hump(1.0, 2.4, t)
				bliss(p, oh)
				p[K.LEAN] += 0.05 * sin(t * 2.0)
		p[K.EARS] = maxf(p[K.EARS], 0.75 * heat)
		if act != "pour" or t > 2.7:
			p[K.LID] = lerpf(p[K.LID], -0.2, heat)
			p[K.LID_LOW] = lerpf(p[K.LID_LOW], 0.0, heat)
		p[K.NECK] -= 0.10 * heat

	func hands() -> void:
		var size := fit()
		put(BUCKET, _bucket(), ry(0.4), size)
		# The paws rest on the knees.
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			paw(k, f * Vector3(0.062 * side * lerpf(1.0, fat, 0.6), -0.100 * arm, -fur - 0.030), Vector3(0.10 * side, -0.35, -0.9), Vector3(0.0, -0.9, 0.3), f.basis * Vector3(1.0 * side, -0.3, 0.2))
		var rest: Transform3D = cat._goal[RIGHT]
		var in_bucket := Transform3D(ry(-0.35) * rx(-1.05), _bucket() + Vector3(0.02, 0.215, 0.050) * size)
		var leans := Transform3D(ry(-0.5) * rx(-1.18), _bucket() + Vector3(0.012, 0.200, 0.040) * size)
		var ladle := leans
		if act == "pour":
			var ready := Transform3D(ry(-0.10) * rx(0.10), f * Vector3(0.050, -0.010 * arm, -fur - 0.060))
			var thrown := Transform3D(ry(0.05) * rx(0.55), f * Vector3(0.020, 0.045 * arm, -fur - 0.095))
			ladle = _between(leans, in_bucket, rise(0.4, 0.7, t))
			ladle = _between(ladle, ready, rise(0.95, 1.40, t))
			ladle = _between(ladle, thrown, keys([1.52, 0.0, POURS + 0.02, 1.0], t))
			ladle = _between(ladle, leans, rise(2.4, 3.2, t))
			ladle.origin.y += 0.04 * hump(0.9, 1.4, t) + 0.06 * hump(2.4, 3.2, t)
			var on := ladle.basis.orthonormalized()
			grip(RIGHT, near(RIGHT, ladle * Vector3(0.0, 0.0, 0.020)), on * Vector3(-0.8, -0.2, -0.3), on * Vector3(-0.2, -0.9, 0.0), f.basis * Vector3(1.0, -0.2, 0.4))
			cat._goal[RIGHT] = _between(rest, cat._goal[RIGHT], rise(0.0, 0.4, t) * (1.0 - rise(3.2, 3.8, t)))
		parts[LADLE] = Transform3D(ladle.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * size), ladle.origin)
		# The whisk goes over one shoulder and then over the other.
		var stands := Transform3D(rz(0.25) * rx(0.10), Vector3(-0.175, 0.030, -0.030))
		var whisk := stands
		if act == "whisk":
			var beat_ := sin(t * TAU / 0.62)
			var hit := smoothstep(-0.2, 1.0, sin(t * TAU / 0.31))
			var over := Transform3D(f.basis.orthonormalized() * rz(0.65 * clampf(beat_ * 2.0, -1.0, 1.0)) * rx(0.95 + 0.50 * hit), f * Vector3(-0.030 - 0.095 * clampf(beat_ * 2.0, -1.0, 1.0), 0.040 * arm, -fur - 0.015))
			whisk = _between(stands, over, keys([0.05, 0.0, 0.6, 1.0, 3.75, 1.0, 4.3, 0.0], t))
			var held: Transform3D = cat._goal[LEFT]
			grip(LEFT, near(LEFT, whisk.origin), f.basis * Vector3(0.6, 0.3, -0.7), f.basis * Vector3(0.7, 0.0, 0.7), f.basis * Vector3(-1.0, -0.5, 0.2))
			cat._goal[LEFT] = _between(held, cat._goal[LEFT], rise(0.0, 0.35, t) * (1.0 - rise(4.0, 4.4, t)))
		parts[WHISK] = Transform3D(whisk.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * size), whisk.origin)
		for i in 4:
			var drop: Array = _drops[i]
			put(DROP + i, drop[0], Basis.IDENTITY, 1.4 if drop[2] < 0.5 else 0.001)
			var s := (_hot - 0.25 - i * 0.16) / 2.6
			put(CLOUD + i, stones + Vector3(0.13 * sin(i * 2.2 + s), 0.05 + 0.52 * s, 0.10 * cos(i * 1.7) + 0.16 * s), ry(i * 1.9 + s), maxf(1.9 * hump(0.0, 1.0, s), 0.001))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta <= 0.0 or delta > 0.2:
			return
		_hot += delta
		for drop: Array in _drops:
			drop[2] += delta
			drop[1] += Vector3(0.0, -4.0 * delta, 0.0)
			drop[0] += drop[1] * delta
		match act:
			"pour":
				if at(0.75):
					sound("cat_plop", -4.0, 0.7)
				if at(POURS):
					var from: Vector3 = parts[LADLE] * Vector3(0.0, 0.0, -0.18)
					for i in 4:
						# (just so fast that they come down on the stones after 0.45 seconds)
						var long_ := 0.45 + 0.02 * i
						_drops[i] = [from, (stones + Vector3(0.05 * (i - 1.5), 0.0, 0.0) - from) / long_ + Vector3(0.0, 2.0 * long_, 0.0), 0.0]
					_hot = -0.35
				if at(POURS + 0.42):
					sound("cat_hiss", 0.0, 1.0)
			"whisk":
				for i in 9:
					if at(0.70 + 0.31 * i):
						sound("cat_rustle", -5.0, 1.3)
			"sigh":
				if at(1.1):
					sound("cat_sigh", -1.0, 0.8)
