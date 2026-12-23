extends RefCounted
## Work about the house: sweeping, cooking.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"sweep": return Sweep.new()
		"stir": return Stir.new()
	return null


## Sweeps on its hind legs with a broom of twigs. Leaves come sailing down, and it sweeps them away.
class Sweep extends Work:
	enum { BROOM, BRUSH, DUST, DUST2, DUST3, LEAF, LEAF2 }

	var foot := Vector3(0.0, 0.0, -0.24)   # where the broom touches the ground
	var lag := 0.0                          # how far its twigs trail behind
	var _was_x := 0.0
	var _leaves := [Vector3(0.10, 0.004, -0.27), Vector3(-0.05, 0.004, -0.30)]
	var _going := [Vector3.ZERO, Vector3.ZERO]
	var _gone := [0.0, 0.0]                 # seconds until the next one comes down
	var _turned := [0.0, 2.0]               # how each of them lies
	var _new := [9.0, 9.0]                  # seconds since it has come
	var _dust := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var _dust_age := [9.0, 9.0, 9.0]

	const LONG := 0.460                     # how long the broom is
	const COMES := 0.2                      # when the leaf of "leaf" comes, in seconds

	func _init() -> void:
		pose = "standing"
		seats = []
		uses = [true, true, true, true]
		lengths = {"stroke": 1.42, "short": 1.5, "lean": 4.4, "leaf": 3.4, "brow": 2.7}
		main = ["stroke", "stroke", "short"]
		rounds = Vector2i(5, 9)
		breaks = ["lean", "leaf", "brow"]
		still = "lean"
		waver = LEFT
		home = Vector3(0.10, 0.30, 0.13)

	func begin() -> void:
		take_tool("cat_broom")

	func began() -> void:
		if act == "leaf" and _gone[0] > 0.0:
			_gone[0] = 9.0  # (it comes at once, see happen)

	## Where the broom is across the cat, at this moment: right is plus.
	func _across() -> float:
		match act:
			"stroke": return flow([0.0, -0.10, 0.40, 0.235, 0.56, 0.20, 0.86, -0.20, 1.02, -0.225, 1.42, -0.10], t)
			"short": return flow([0.0, -0.10, 0.22, 0.10, 0.42, -0.11, 0.62, 0.09, 0.84, -0.12, 1.06, 0.08, 1.30, -0.13, 1.5, -0.10], t)
		return 0.0

	## 1 for a kitten, whose paw does not reach its brow.
	func _short() -> float:
		return clampf((0.9 - arm) * 6.0, 0.0, 1.0)

	func move(p: PackedFloat32Array) -> void:
		var x := _across()
		match act:
			"stroke", "short":
				var push := clampf(x / 0.22, -1.1, 1.1)
				# The hips go before the shoulders, and the weight from one leg to the other.
				p[K.TWIST] += push * 0.40
				p[K.HIP_TURN] = push * 0.16
				p[K.HIP_X] = push * 0.020
				p[K.LEAN] -= push * 0.09
				p[K.HIP_Y] -= 0.012 * hump(0.45, 0.95, t)
				p[K.CHEST] -= 0.10 * hump(0.4, 1.1, t)
				look_to(p, foot + Vector3(0.0, 0.05, 0.0))
				p[K.TAIL_YAW] = p[K.TAIL_YAW] - push * 0.5 * cat._handed
				p[K.EARS] = 0.12 * hump(0.4, 0.9, t)
			"lean":
				# Its paws on the end of the handle and its chin on its paws, one foot over the other.
				var rest := keys([0.0, 0.0, 0.7, 1.0, 3.9, 1.0, 4.4, 0.7], t)
				p[K.HIP_PITCH] -= 0.15 * rest
				p[K.HIP_Z] += 0.030 * rest
				p[K.HIP_X] = 0.020 * rest
				p[K.CHEST] += 0.10 * rest
				p[K.HEAD] -= 0.02 * rest
				p[K.FACE_TIP] += keys([0.8, 0.0, 1.4, 0.16, 2.3, 0.16, 2.9, -0.12, 3.8, -0.12, 4.2, 0.0], t)
				p[K.FACE_X] = keys([0.8, 0.0, 1.4, -0.50, 2.3, -0.50, 2.9, 0.42, 3.8, 0.35, 4.2, 0.0], t) * (1.0 - hailing)
				p[K.LID] = lerpf(1.0, 0.58, rest * hump(0.8, 2.6, t))
				p[K.TAIL_YAW] += 0.35 * sin(t * 1.9) * rest
			"leaf":
				var to: Vector3 = _leaves[0]
				look_to(p, to, rise(COMES, COMES + 0.40, t))
				# Not another one.
				var had := rise(2.3, 2.6, t)
				p[K.LID] = minf(p[K.LID], lerpf(1.0, 0.34, had))
				p[K.EARS] = 0.55 * had
				p[K.HIP_X] = 0.012
			"brow":
				var up := keys([0.1, 0.0, 0.6, 1.0, 1.9, 1.0, 2.5, 0.0], t)
				# With short arms the head comes down to meet the paw.
				var low := _short()
				p[K.HEAD] += lerpf(0.16, -0.30, low) * up
				p[K.FACE_TIP] -= lerpf(0.14, 0.34, low) * up
				p[K.LEAN] += lerpf(0.06, -0.10, low) * up
				p[K.CHEST] += lerpf(0.06, -0.08, low) * up
				bliss(p, up * 0.9)
				p[K.MOUTH] = 0.5 * hump(1.3, 2.3, t)

	func hands() -> void:
		var size := fit()
		var x := _across()
		var high := 0.0
		var top: Vector3
		match act:
			"stroke", "short":
				if act == "stroke":
					high = 0.050 * hump(0.02, 0.50, t) + 0.030 * hump(0.92, 1.42, t)
				else:
					high = 0.018 * maxf(0.0, sin(t * TAU / 0.42 - 0.6)) * hump(0.0, 1.5, t)
				foot = Vector3(x, high, -0.052 - sqrt(maxf(0.0, 0.056 - x * x * 0.75)))
				top = f * Vector3(-0.054 - x * 0.12, 0.010, -fur - 0.036)
			"lean":
				# The end of the handle under its chin; the broom stands as far ahead as it is long.
				top = h * Vector3(0.0, -0.082 * big, -0.062 * big) - Vector3(0.0, 0.046, 0.0)
				foot = Vector3(top.x * 0.5, 0.0, top.z - sqrt(maxf(0.0004, pow(LONG * size, 2.0) - top.y * top.y)))
			_:
				foot = Vector3(0.088, 0.0, -0.170) * Vector3(1.0, 1.0, lerpf(1.0, fat, 0.6))
				top = f * Vector3(0.074, 0.030, -fur - 0.045)
		var along := (top - foot).normalized()
		var broom := Transform3D(frame(along, Vector3.FORWARD) * size, foot)
		put_at(BROOM, broom)
		var bend := clampf(lag, -0.6, 0.6)
		var tie := foot + along * 0.158 * size
		put(BRUSH, tie, rz(bend) * frame(along, Vector3.FORWARD), size)

		var far := foot.distance_to(top)
		if act == "stroke" or act == "short":
			var low := foot + along * (far - 0.125 * arm)
			grip(LEFT, top, f.basis * Vector3(0.75, 0.10, 0.60), f.basis * Vector3(0.70, 0.10, -0.75), f.basis * Vector3(-1.0, -0.15, 0.1))
			grip(RIGHT, low, f.basis * Vector3(-0.80, 0.25, -0.45), f.basis * Vector3(-0.45, 0.10, -0.85), f.basis * Vector3(1.0, -0.6, 0.3))
		elif act == "lean":
			var end := foot + along * (LONG * size + 0.004)
			var aside := h.basis.x.normalized()
			paw(RIGHT, end + Vector3(0.0, 0.014, 0.0) + aside * 0.006, Vector3(-0.55, -0.12, -0.8), Vector3(0.1, -1.0, -0.1), Vector3(1.0, -0.45, 0.2))
			paw(LEFT, end + Vector3(0.0, 0.034, 0.002) - aside * 0.008, Vector3(0.60, -0.10, -0.8), Vector3(-0.1, -1.0, -0.1), Vector3(-1.0, -0.45, 0.2))
		else:
			var a := foot + along * (LONG * size - 0.030)
			var b := foot + along * (LONG * size - 0.092 * arm)
			grip(RIGHT, b, f.basis * Vector3(-0.35, 0.0, -0.9), f.basis * Vector3(-0.80, 0.35, 0.10), f.basis * Vector3(1.0, -0.5, 0.2))
			if act == "brow":
				var up := keys([0.1, 0.0, 0.6, 1.0, 1.9, 1.0, 2.5, 0.0], t)
				var wipe := keys([0.5, -0.5, 1.0, 0.8, 1.4, -0.5, 1.9, 0.8], t)
				var at := h * (Vector3(-0.020 - 0.050 * wipe, 0.058, -0.092).lerp(Vector3(-0.070 - 0.012 * wipe, -0.004 + 0.030 * wipe, -0.070), _short()) * big)
				hang(LEFT)
				var rest: Transform3D = cat._goal[LEFT]
				paw(LEFT, at, h.basis * Vector3(0.9, 0.45, 0.1), h.basis * Vector3(0.0, -0.3, 1.0), Vector3(-1.0, 0.1, -0.4))
				cat._goal[LEFT] = _between(rest, cat._goal[LEFT], up)
			else:
				grip(LEFT, a, f.basis * Vector3(0.5, -0.2, -0.8), f.basis * Vector3(0.85, 0.30, -0.1), f.basis * Vector3(-1.0, -0.7, 0.2))
		# The feet stand as they do; when it leans, one goes over the other and stands on its toes.
		var p: PackedFloat32Array = cat._now
		var over := keys([0.15, 0.0, 0.75, 1.0, 3.9, 1.0, 4.4, 0.5], t) if act == "lean" else 0.0
		for k in 2:
			var i := K.FOOT_LX + k * 4
			var side := -1.0 if k == 0 else 1.0
			var there := Vector3(p[i], p[i + 1], p[i + 2])
			var flat := p[i + 3]
			var toes := ry(-side * p[K.FEET_OUT]) * Vector3.FORWARD
			var sole := Vector3.DOWN
			if k == 1 and over > 0.0:
				there = there.lerp(Vector3(-there.x * 0.95, 0.030 * arm, there.z - 0.046 * arm), over) + Vector3(0.0, 0.02 * hump(0.0, 1.0, over), 0.0)
				toes = toes.lerp(Vector3(-0.18, -0.95, -0.32), over)
				sole = sole.lerp(Vector3(0.0, -0.30, 0.95), over)
				flat = lerpf(flat, 0.35, over)
			cat.put_foot(k, there, toes, sole, Vector3(side * 0.45, 0.1, -1.0), flat)
		for i in 2:
			var at: Vector3 = _leaves[i]
			var turn := ry(_turned[i]) * rz(sin(time * 5.0 + i) * 0.7 * smoothstep(0.004, 0.09, at.y))
			var there := smoothstep(0.0, 0.3, _new[i]) if _gone[i] <= 0.0 else 0.0
			if act == "leaf" and i == 0 and t < COMES:
				there *= 1.0 - rise(0.0, COMES - 0.03, t)
			put(LEAF + i, at, turn, there)
		for i in 3:
			var age: float = _dust_age[i]
			put(DUST + i, _dust[i] + Vector3(-0.16, 0.10, -0.02) * (1.0 - exp(-age * 3.0)) * (1.0 + 0.2 * i), ry(i * 2.0 + age), 0.62 * hump(-0.12, 0.72, age) * (1.0 - 0.18 * i))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		var x := _across()
		if act == "stroke":
			if at(0.50):
				sound("cat_sweep", 0.0, 0.95)
			for i in 3:
				if at(0.56 + 0.10 * i):
					_dust[i] = Vector3(x - 0.02, 0.02, foot.z - 0.03)
					_dust_age[i] = 0.0
		elif act == "short":
			for k in 3:
				if at(0.28 + 0.44 * k):
					sound("cat_sweep", -4.0, 1.25)
					_dust[k] = Vector3(x - 0.02, 0.02, foot.z - 0.03)
					_dust_age[k] = 0.1
		if delta <= 0.0 or delta > 0.2:
			_was_x = x
			return
		var quick := (x - _was_x) / delta
		_was_x = x
		lag = lerpf(lag, -quick * 0.34 if foot.y < 0.02 else -quick * 0.10, 1.0 - exp(-14.0 * delta))
		for i in 3:
			_dust_age[i] += delta
		if act == "leaf" and at(COMES):
			# Down comes one more, just as it thought it was done.
			_leaves[0] = Vector3(0.03, 0.95, -0.29)
			_going[0] = Vector3.ZERO
			_gone[0] = 0.0
			_new[0] = 0.0
			appears(LEAF, _leaves[0])
		for i in 2:
			if _gone[i] > 0.0:
				_gone[i] -= delta
				if _gone[i] <= 0.0:
					_leaves[i] = Vector3(dice.randf_range(-0.04, 0.16), 1.0, dice.randf_range(-0.31, -0.24))
					_going[i] = Vector3.ZERO
					_new[i] = 0.0
				continue
			_new[i] += delta
			var at_: Vector3 = _leaves[i]
			var go_: Vector3 = _going[i]
			if at_.y > 0.004:
				# It sails down from side to side.
				go_.y = maxf(go_.y - 5.0 * delta, -0.42)
				go_.x = lerpf(go_.x, sin(time * 3.0 + i * 1.7) * 0.22 + (go_.x if go_.x < -0.4 else 0.0), delta * 3.0)
				go_.z *= 1.0 - delta * 2.0
			else:
				go_ = Vector3(go_.x * maxf(0.0, 1.0 - delta * 9.0), 0.0, 0.0)
				if quick < -0.5 and foot.y < 0.03 and absf(at_.x - x) < 0.06:
					go_ = Vector3(-1.05 - 0.3 * i, 1.0, -0.10)
			at_ += go_ * delta
			at_.y = maxf(at_.y, 0.004)
			_turned[i] += delta * 2.2 * smoothstep(0.004, 0.05, at_.y)
			if at_.x < -0.42 and at_.y < 0.01:
				_gone[i] = dice.randf_range(1.5, 5.0)
			_leaves[i] = at_
			_going[i] = go_


## Stirs a big pot over a little fire, tastes, and throws in a pinch of something.
class Stir extends Work:
	enum { POT, FIRE, FLAME, FLAME2, FLAME3, LADLE, STEAM, STEAM2, STEAM3, BIT, BIT2, BIT3 }

	## The middle of the soup, seen from the cat.
	var middle := Vector3(0.0, 0.225, -0.285)
	var bowl := Vector3.ZERO

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"stir": 2.5, "taste": 3.7, "pinch": 2.5, "sniff": 2.5, "rest": 2.6}
		main = ["stir"]
		rounds = Vector2i(2, 4)
		breaks = ["taste", "pinch", "sniff"]
		still = "rest"
		waver = LEFT
		home = Vector3(0.0, 0.10, 0.02)

	func begin() -> void:
		take_tool("cat_pot")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, 0.225 * _grown(), -0.150 - 0.135 * _grown())

	## The pot of a kitten is smaller.
	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.75), 0.6, 1.1)

	func _round() -> float:
		return time * TAU / 1.45

	func move(p: PackedFloat32Array) -> void:
		var w := _round()
		match act:
			"stir":
				# The whole cat goes round with the ladle, a little behind it.
				p[K.HIP_X] = 0.014 * sin(w - 0.5)
				p[K.LEAN] += 0.085 * sin(w - 0.35)
				p[K.TWIST] += 0.12 * sin(w - 0.2)
				p[K.HIP_PITCH] -= 0.05 + 0.035 * cos(w - 0.5)
				p[K.CHEST] -= 0.06
				look_to(p, middle + Vector3(0.03 * sin(w), 0.0, 0.0), 0.8)
				p[K.FACE_TIP] += 0.05 * sin(w - 0.8)
			"taste":
				var up := keys([0.3, 0.0, 0.95, 1.0, 1.75, 1.0, 2.3, 0.0], t)
				p[K.HEAD] += 0.02 - 0.20 * up
				p[K.NECK] -= 0.10 * up
				bliss(p, hump(0.75, 1.9, t))
				p[K.MOUTH] = 0.5 * hump(0.8, 1.3, t)
				# Hm. What does it need? Nothing!
				var think := keys([1.9, 0.0, 2.2, 1.0, 2.75, 1.0, 2.95, 0.0], t)
				p[K.EYE_Y] = 0.8 * think
				p[K.EYE_X] = 0.6 * think
				p[K.FACE_TIP] += 0.20 * think
				p[K.HEAD] -= 0.22 * hump(2.9, 3.25, t) + 0.16 * hump(3.2, 3.55, t)
				bliss(p, rise(2.9, 3.1, t) * (1.0 - rise(3.5, 3.7, t)))
			"pinch":
				look_to(p, middle + Vector3(-0.02, 0.10, 0.0), 0.9)
				var up := keys([0.2, 0.0, 0.7, 1.0, 1.7, 1.0, 2.2, 0.0], t)
				p[K.LEAN] += 0.10 * up
				p[K.CHEST] += 0.08 * up
				p[K.FACE_TIP] += 0.10 * up
			"sniff":
				var down := keys([0.1, 0.0, 0.7, 1.0, 1.7, 1.0, 2.4, 0.0], t)
				p[K.HIP_PITCH] -= 0.20 * down
				p[K.CHEST] -= 0.12 * down
				p[K.HIP_Z] += 0.018 * down
				p[K.NECK] -= 0.12 * down
				p[K.HEAD] += -0.12 * down + 0.03 * sin(t * 14.0) * down
				bliss(p, down)
			"rest":
				p[K.FACE_X] = 0.3 * sin(t * 1.6) * (1.0 - hailing)

	func hands() -> void:
		var size := _grown()
		var w := _round()
		var round_ := Vector3(sin(w) * 0.062, 0.0, cos(w) * 0.050) * size
		var top := f * Vector3(0.036, 0.020, -fur - 0.066) + Vector3(0.0, 0.030 * hump(0.1, 2.4, t) if act == "sniff" else 0.0, 0.0)
		var tall := 0.205 * size
		bowl = middle + round_ * (1.0 if act in ["stir", "pinch"] else 0.4) - Vector3(0.0, 0.010, 0.0) * size  # (half in the soup)
		var along := (top - bowl).normalized()
		var far := minf(tall, maxf(bowl.distance_to(top), 0.165 * size))
		if act == "taste":
			var up := keys([0.2, 0.0, 0.95, 1.0, 1.75, 1.0, 2.35, 0.0], t)
			var to := mouth(0.020) + Vector3(0.0, -0.012, 0.0)
			bowl = bowl.lerp(to, up) + Vector3(0.0, 0.07 * hump(0.2, 0.95, t) + 0.05 * hump(1.75, 2.35, t), 0.0)
			# The bowl swings up in front of the paw, and comes to the mouth from above, almost flat.
			var turn := lerpf(atan2(along.y, along.z), -2.234, up)
			var aside := lerpf(along.x, 0.457, up)
			along = Vector3(aside, sin(turn) * sqrt(1.0 - aside * aside), cos(turn) * sqrt(1.0 - aside * aside))
			far = lerpf(far, 0.165 * lerpf(size, arm, 0.5), up)
		# (Its right side stays to the right however it is held: so it never spins round its handle.)
		var right := (Vector3.RIGHT - along * along.x).normalized()
		put(LADLE, bowl, Basis(right, along, right.cross(along)), size)
		var a := bowl + along * far
		var b := a - along * 0.075 * arm
		grip(RIGHT, a, f.basis * Vector3(-0.75, 0.0, -0.55), f.basis * Vector3(-0.55, 0.25, -0.80), f.basis * Vector3(1.0, -0.4, 0.2))
		if act == "pinch":
			var up := keys([0.2, 0.0, 0.7, 1.0, 1.7, 1.0, 2.2, 0.0], t)
			hang(LEFT)
			var rest: Transform3D = cat._goal[LEFT]
			var rub := sin(t * 21.0) * hump(0.8, 1.7, t)
			var at := middle + Vector3(-0.045 + 0.006 * rub, 0.235 * size, 0.055)
			paw(LEFT, at, Vector3(0.30, -0.55, -0.8), Vector3(0.0, -0.9, 0.45), Vector3(-1.0, 0.3, 0.2))
			cat._goal[LEFT] = _between(rest, cat._goal[LEFT], up)
		elif act == "taste" or act == "sniff" and arm < 0.75:
			hang(LEFT, 0.01)
		else:
			grip(LEFT, b, f.basis * Vector3(0.80, 0.0, -0.45), f.basis * Vector3(0.55, 0.15, -0.80), f.basis * Vector3(-1.0, -0.4, 0.2))
		var own := Vector3(middle.x, 0.0, middle.z)
		var there := 0.001 if cat.tool_place != Vector3.ZERO else size
		put(POT, own, ry(0.4) * rz(0.008 * sin(w)), there)
		put(FIRE, own, ry(0.2), there)
		for i in 3:
			var flick := 0.80 + 0.22 * sin(time * (11.0 + i * 2.3) + i * 2.0) + 0.10 * sin(time * 23.0 + i)
			parts[FLAME + i] = Transform3D(ry(i * 2.1) * rz(0.10 * sin(time * 7.0 + i * 1.7)) * Basis.from_scale(Vector3(0.95, flick, 0.95) * there), own + Vector3(sin(i * 2.1 + 0.4) * 0.030, 0.022, cos(i * 2.1 + 0.4) * 0.030) * size)
			steam(STEAM + i, i, middle + Vector3((i - 1) * 0.055, 0.02, 0.02 * (i % 2)) * size, 1.25 * size)
			# A pinch falls in, one bit after the other.
			var s := (t - 0.95 - i * 0.17) / 0.30 if act == "pinch" else -1.0
			var from := middle + Vector3(-0.045, 0.205 * size, 0.045)
			put(BIT + i, from + Vector3(0.018 * (i - 1), -0.20 * size * s * s, -0.02 * s), rx(s * 7.0) * rz(i * 2.0), size * 0.8 if s > 0.0 and s < 1.0 else 0.001)

	func happen() -> void:
		match act:
			"stir":
				if at(0.35) or at(1.75):
					sound("cat_knock", -8.0, 0.8)
				if at(1.1):
					sound("cat_plop", -10.0, 0.7)
			"taste":
				if at(1.05):
					sound("cat_sip", -2.0)
			"pinch":
				for i in 3:
					if at(1.22 + i * 0.17):
						sound("cat_plop", -7.0, 1.2 + 0.12 * i)
