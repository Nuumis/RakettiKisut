extends RefCounted
## A lantern to be lit, soap bubbles, a butterfly, a fiddle, and baskets that go from paw to paw.

const Art := preload("res://scripts/cat_works/art.gd")
const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"lantern": return Lantern.new()
		"bubbles": return Bubbles.new()
		"pounce": return Pounce.new()
		"fiddle": return Fiddle.new()
		"pass": return Pass.new()
	return null


## Lights a lantern on a post with a long stick, and is glad of the light. Then a breath of wind ... and once more.
class Lantern extends Work:
	enum { POST, DARK, LIT, STICK, FLAME, SMOKE }

	## Where the lantern hangs from, seen from the cat.
	var hook := Vector3.ZERO
	var _lit := false
	var _burns := true

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"light": 5.2, "glad": 4.0, "puff": 3.2, "wind": 3.6}
		main = ["light", "glad", "puff", "glad", "wind"]
		rounds = Vector2i(40, 50)
		still = "glad"
		waver = LEFT
		home = Vector3(0.05, 0.12, -0.1)

	func begin() -> void:
		take_tool("cat_lamp")
		hook = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.085, 0.672 * _grown(), -0.290)
		tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-0.8, -0.1, -0.9), Vector3(1.6, 1.4, 1.4))

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.8), 0.65, 1.10)

	func next() -> String:
		match act:
			"light": return "glad" if _burns else "puff"
			"glad":
				if not _lit:
					return "light"
				return "puff" if _burns else ("wind" if dice.randf() < 0.5 else "glad")
			"puff": return "glad"
			"wind": return "light"
		return "glad"

	func began() -> void:
		if act == "light":
			_burns = true

	func move(p: PackedFloat32Array) -> void:
		var lamp := hook + Vector3(0.0, -0.08, 0.0)
		match act:
			"light":
				var up := keys([0.2, 0.0, 1.3, 1.0, 3.7, 1.0, 4.7, 0.0], t)
				p[K.HIP_Y] += 0.026 * up
				p[K.CHEST] += 0.10 * up
				p[K.TOES] = lerpf(p[K.TOES], 1.0, up)
				look_to(p, lamp, 0.95 * up)
				p[K.MOUTH] = 0.12 * hump(1.4, 3.2, t)
				p[K.TAIL_HOOK] = 0.6 * sin(t * 6.0) * hump(1.2, 3.2, t)
				bliss(p, rise(3.3, 3.6, t))
			"glad":
				look_to(p, lamp, 0.7)
				p[K.FACE_TIP] += 0.13 * sin(t * 1.6)
				p[K.HIP_PITCH] += 0.08
				bliss(p, hump(1.0, 3.4, t))
				p[K.LEAN] += 0.05 * sin(t * 1.6)
			"puff":
				# It blows its own little flame out; that takes two tries.
				look_to(p, parts[STICK] * Vector3(0.0, 0.30, 0.0), 0.8)
				var draw := hump(0.5, 1.1, t) + hump(1.5, 2.1, t)
				p[K.CHEST] += 0.14 * draw
				p[K.HEAD] += 0.10 * draw
				var blow := hump(1.05, 1.35, t) + hump(2.05, 2.5, t)
				p[K.HEAD] -= 0.10 * blow
				p[K.MOUTH] = 0.20 * blow
				bliss(p, blow)
			"wind":
				var gust := hump(0.5, 1.9, t)
				p[K.LEAN] -= 0.14 * gust
				p[K.EARS] = 0.8 * gust
				p[K.LID] = lerpf(p[K.LID], 0.35, gust)
				p[K.TAIL_YAW] -= 1.0 * gust
				look_to(p, lamp, rise(1.8, 2.2, t))
				p[K.LID] = lerpf(p[K.LID], 1.0, rise(2.0, 2.2, t))
				p[K.FACE_TIP] += 0.20 * hump(2.4, 3.5, t)

	func hands() -> void:
		var size := _grown()
		var gust := hump(0.5, 2.6, t) if act == "wind" else 0.0
		var swing := rz(-0.55 * gust * (0.6 + 0.4 * sin(t * 8.0)) + 0.03 * sin(time * 1.3)) * rx(0.03 * sin(time * 1.7))
		put(POST, Vector3(hook.x + 0.110 * size, hook.y - 0.672 * size, hook.z), ry(PI), 0.001 if cat.tool_place != Vector3.ZERO else size)
		put(DARK, hook, swing, 0.001 if _lit else size * 1.25)
		put(LIT, hook, swing, size * 1.25 if _lit else 0.001)
		var butt := f * Vector3(0.072, -0.020 * arm, -fur - 0.040)
		var along := (f.basis * Vector3(0.05, 0.90, -0.34)).normalized()
		if act == "light":
			var up := keys([0.2, 0.0, 1.3, 1.0, 3.7, 1.0, 4.7, 0.0], t)
			var flame_at := hook + Vector3(0.004 + 0.010 * sin(t * 5.0), -0.135, 0.046) * size
			var from := near(RIGHT, f * Vector3(0.085, 0.085 * arm, -fur - 0.060))
			butt = butt.lerp(from, up)
			along = along.slerp((flame_at - from).normalized(), up)
			var far := (flame_at - from).length() - 0.31 * size
			butt += along * far * up * 0.8
		elif act == "puff":
			var to := mouth(0.085) - butt
			along = along.slerp(to.normalized(), hump(0.1, 3.1, t) * 0.8)
		put(STICK, butt, frame(along, Vector3(0.3, 0.2, 0.9)), size)
		var stick: Transform3D = parts[STICK]
		grip(RIGHT, near(RIGHT, stick * Vector3(0.0, 0.012, 0.0)), f.basis * Vector3(-0.85, 0.1, -0.35), f.basis * Vector3(-0.4, 0.25, -0.9), f.basis * Vector3(1.0, -0.6, 0.2))
		hang(LEFT)
		if act == "glad":
			var rest: Transform3D = cat._goal[LEFT]
			paw(LEFT, f * Vector3(-0.014, 0.010 * arm, -fur - 0.018), f.basis * Vector3(0.75, 0.55, -0.2), f.basis * Vector3(0.0, 0.0, 1.0), f.basis * Vector3(-1.0, -0.6, 0.1))
			cat._goal[LEFT] = _between(rest, cat._goal[LEFT], hump(0.5, 3.8, t))
		var flick := 1.0 + 0.16 * sin(time * 17.0) + 0.10 * sin(time * 29.0)
		if act == "puff":
			flick *= 1.0 - 0.6 * hump(1.05, 1.4, t)
		var burn := flick if _burns else 0.001
		parts[FLAME] = Transform3D(rz(0.12 * sin(time * 9.0) - 0.8 * gust - (1.0 * hump(1.05, 1.4, t) if act == "puff" else 0.0)) * Basis.from_scale(Vector3(0.95, maxf(burn, 0.001), 0.95) * (size * 1.6 if _burns else 0.001)), stick * Vector3(0.0, 0.304, 0.0))
		for i in 3:
			var s := clampf((t - 2.25 - i * 0.16) / 1.1, 0.0, 1.0) if act == "puff" else (clampf((t - 1.3 - i * 0.16) / 1.1, 0.0, 1.0) if act == "wind" else 1.0)
			var from: Vector3 = stick * Vector3(0.0, 0.31, 0.0) if act == "puff" else hook + Vector3(0.0, -0.05, 0.0)
			put(SMOKE + i, from + Vector3(0.02 * sin(s * 6.0 + i), 0.13 * s, 0.0), Basis.IDENTITY, maxf(1.2 * hump(0.0, 1.0, s), 0.001))

	func happen() -> void:
		match act:
			"light":
				if at(0.05):
					sound("cat_crackle", -10.0, 1.4)
				if at(3.0) and not _lit:
					_lit = true
					sound("cat_bell", -8.0, 0.8)
			"puff":
				if at(1.05):
					sound("cat_sigh", -6.0, 1.7)
				if at(2.15):
					_burns = false
					sound("cat_sigh", -3.0, 1.5)
			"wind":
				if at(0.5):
					sound("cat_flap", -4.0, 0.7)
				if at(1.25):
					_lit = false


## Blows soap bubbles. The biggest one comes back and sits down on its nose.
class Bubbles extends Work:
	enum { CUP, WAND, BUBBLE, BURST = 8 }

	var _from := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var _born := [-99.0, -99.0, -99.0, -99.0, -99.0, -99.0]
	var _next := 0
	var _nose := 0.0

	func _init() -> void:
		pose = "standing"
		seats = ["chair"]
		lengths = {"dip": 2.2, "blow": 3.6, "watch": 3.4, "nose": 5.6}
		main = ["dip", "blow", "watch"]
		rounds = Vector2i(2, 3)
		breaks = ["nose"]
		still = "watch"
		waver = RIGHT
		home = Vector3(0.0, 0.20, 0.0)

	func begin() -> void:
		take_tool("cat_bubbles")
		tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-0.8, -0.1, -1.2), Vector3(1.6, 1.8, 1.7))

	func move(p: PackedFloat32Array) -> void:
		match act:
			"dip":
				look_to(p, parts[CUP].origin, 0.9)
				p[K.FACE_TIP] += 0.08 * sin(t * 8.0) * hump(0.6, 1.6, t)
			"blow":
				var draw := hump(0.2, 0.85, t)
				var blow := hump(0.8, 3.0, t)
				p[K.CHEST] += 0.16 * draw - 0.10 * blow
				p[K.HIP_PITCH] -= 0.07 * blow
				p[K.HEAD] += 0.12 * draw + 0.04 * blow
				p[K.MOUTH] = 0.16 * rise(0.8, 0.95, t) * (1.0 - rise(2.7, 3.0, t))
				p[K.LID] = lerpf(p[K.LID], 0.45, blow)
				look_to(p, parts[WAND] * Vector3(0.0, 0.146, 0.0), 0.5)
			"watch":
				look_to(p, _last(), 0.9)
				p[K.HEAD] += 0.06
				p[K.FACE_TIP] += 0.14 * sin(t * 1.8)
				p[K.MOUTH] = 0.22 * hump(0.4, 1.6, t)
				bliss(p, hump(1.8, 3.2, t))
			"nose":
				# There it comes, down, and sits. Do not move. Do not even breathe.
				var sits := rise(1.7, 2.0, t) * (1.0 - rise(4.0, 4.05, t))
				look_to(p, parts[BUBBLE].origin, 0.9 * (1.0 - rise(4.0, 4.2, t)))
				p[K.EYE_Y] = lerpf(p[K.EYE_Y], -0.55, sits)
				p[K.EYE_X] *= 1.0 - sits
				p[K.LID] = lerpf(p[K.LID], 1.0, rise(1.4, 1.8, t))
				p[K.HEAD] += 0.12 * sits
				p[K.HIP_X] = 0.0025 * sin(t * 30.0) * hump(2.6, 4.0, t)
				p[K.EARS] = 0.3 * sits
				var bang := hump(4.0, 4.7, t)
				p[K.HEAD] += 0.26 * bang
				p[K.HIP_Y] += 0.030 * hump(4.0, 4.35, t)
				p[K.EARS] += 0.9 * bang
				p[K.MOUTH] = 0.6 * bang
				bliss(p, rise(4.7, 5.0, t))

	## The middle of the bubble that sits on its nose.
	func _sits() -> Vector3:
		return mouth(0.0) + h.basis * Vector3(0.0, 0.030, -0.036) * big

	func _last() -> Vector3:
		var i := (_next + 5) % 6
		return parts[BUBBLE + i].origin if time - float(_born[i]) < 5.0 else mouth(0.3)

	func hands() -> void:
		var size := fit()
		var cup := f * Vector3(-0.040, -0.040 * arm, -fur - 0.055)
		put(CUP, cup, rz(0.05 * sin(time)) * rx(-0.05), size)
		grip(LEFT, parts[CUP] * Vector3(-0.030, 0.030, 0.0), f.basis * Vector3(1.0, 0.1, 0.0), f.basis * Vector3(0.25, 0.25, -1.0), f.basis * Vector3(-1.0, -0.6, 0.2))
		# The wand: in the cup, before the mouth, and aside.
		var aside := f * Vector3(0.100, 0.000, -fur - 0.050)
		var up := f.basis * Vector3(0.15, 0.9, -0.35)
		var at_mouth := mouth(0.052)
		var hold_ := aside
		var way := up
		if act == "dip":
			var deep := 0.018 * sin(t * 9.0) * hump(0.6, 1.6, t)
			var into: Vector3 = parts[CUP] * Vector3(0.0, 0.180 + 0.045, 0.0) + Vector3(0.0, deep, 0.0)
			var k := rise(0.05, 0.6, t) * (1.0 - rise(1.5, 2.1, t))
			hold_ = aside.lerp(into, k)
			way = up.slerp(Vector3(0.12, -1.0, 0.0).normalized(), k)
		elif act == "blow":
			var k := keys([0.0, 0.0, 0.7, 1.0, 3.0, 1.0, 3.5, 0.0], t)
			var stem := h.basis * Vector3(0.62, -0.78, -0.05)
			hold_ = aside.lerp(at_mouth + stem.normalized() * 0.146 * size, k)
			way = up.slerp(-stem.normalized(), k)
		var turned := frame(way.normalized(), h.basis * Vector3(0.0, 0.0, -1.0) if act == "blow" else f.basis * Vector3(0.0, -0.3, -1.0))
		hold_ = near(RIGHT, hold_)
		put(WAND, hold_, turned, size)
		grip(RIGHT, hold_ + turned * Vector3(0.0, 0.010, 0.0), f.basis * Vector3(-0.8, 0.0, -0.5), f.basis * Vector3(-0.4, 0.3, -0.85), f.basis * Vector3(1.0, -0.5, 0.2), 0.003)
		var ring: Vector3 = parts[WAND] * Vector3(0.0, 0.146, 0.0)
		for i in 6:
			var age := time - float(_born[i])
			var grown := [1.35, 0.7, 0.95, 0.6, 1.1, 0.8][i] as float
			if act == "nose" and i == 0:
				var sit := _sits()
				var come := keys([0.0, 0.0, 1.8, 1.0], t)
				var at := (sit + Vector3(0.22, 0.42, -0.34) * (1.0 - come) + Vector3(0.05 * sin(t * 4.0) * (1.0 - come), 0.0, 0.0))
				put(BUBBLE, at, to_viewer() * rz(0.2 * sin(t * 2.0)), size * 1.2 * minf(1.0, rise(0.0, 0.3, t)) if t < 4.0 else 0.001)
				continue
			if age > 5.0 or age < 0.0:
				put(BUBBLE + i, ring, Basis.IDENTITY, 0.001)
				continue
			var drift := smoothstep(0.0, 1.0, age / 5.0)
			var from: Vector3 = _from[i]
			var at := from + Vector3(0.16 * sin(i * 2.3 + age * 0.8), 0.10 * age + 0.03 * sin(age * 2.6 + i), -0.10 - 0.42 * drift - 0.05 * i * drift) * minf(age * 1.6, 1.0)
			var wobble := 0.10 * exp(-age * 1.6) * sin(age * 18.0)
			var how := size * grown * rise(0.0, 0.35, age) * (1.0 if age < 4.9 else 0.001)
			parts[BUBBLE + i] = Transform3D(to_viewer() * Basis.from_scale(Vector3(1.0 + wobble, 1.0 - wobble, 1.0) * maxf(how, 0.001)), at)
		var burst := clampf((t - 4.0) / 0.28, 0.0, 1.0) if act == "nose" else 0.0
		put(BURST, _sits(), to_viewer(), maxf(1.6 * burst * float(burst < 1.0), 0.001))

	func happen() -> void:
		match act:
			"dip":
				if at(0.7) or at(1.3):
					sound("cat_water", -10.0, 1.7)
			"blow":
				if at(0.9):
					sound("cat_sigh", -8.0, 1.8)
				for k in 5:
					if at(1.05 + 0.36 * k) and parts[WAND].origin.y > 0.1 * arm:
						_born[_next] = time
						_from[_next] = parts[WAND] * Vector3(0.0, 0.146, 0.0)
						_next = (_next + 1) % 6
						sound("cat_plop", -14.0, 1.5 + 0.12 * k)
			"nose":
				if at(4.0):
					sound("cat_plop", 0.0, 1.8)
				if at(4.1):
					sound("cat_sneeze", -6.0, 1.3)


## A butterfly. It watches it, creeps up, wags its rear, jumps, and has nothing. The butterfly sits down on
## its nose and rests a little.
class Pounce extends Work:
	enum { BODY, WING, WING2 }

	var _fly := Vector3(0.1, 0.5, -0.4)
	var _head := 0.0

	func _init() -> void:
		pose = "stand"
		seats = []
		uses = [false, false, false, false]
		lengths = {"watch": 4.4, "creep": 3.4, "leap": 1.7, "look": 2.4, "nose": 5.4}
		main = ["watch", "creep", "leap", "look", "nose"]
		rounds = Vector2i(40, 50)
		still = "watch"
		waver = -1
		home = Vector3(0.1, 0.5, -0.4)

	func begin() -> void:
		take_tool("cat_fly")
		tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-0.8, -0.1, -1.1), Vector3(1.6, 1.5, 1.5))

	func _nose() -> Vector3:
		return mouth(0.0) + h.basis * Vector3(0.0, 0.020, -0.006) * big

	func _wish() -> Vector3:
		var round_ := Vector3(0.16 * sin(time * 1.1), 0.44 * arm + 0.07 * sin(time * 2.3), -0.42 + 0.10 * cos(time * 1.4))
		match act:
			"creep":
				return Vector3(0.03, 0.10 + 0.020 * sin(time * 3.0), -0.44)
			"leap":
				return Vector3(0.03, 0.10, -0.44).lerp(Vector3(0.14, 0.85, -0.30), rise(0.42, 0.95, t))
			"look":
				return Vector3(0.14, 0.85, -0.30).lerp(Vector3(-0.10, 0.62, -0.32), rise(0.8, 2.3, t))
			"nose":
				return Vector3(-0.10, 0.62, -0.32).lerp(_nose(), rise(0.0, 1.1, t)) if t < 4.4 else _nose().lerp(round_, rise(4.4, 5.4, t))
		return round_

	## Both forepaws together, a little ahead, on what it has there.
	func _grab(p: PackedFloat32Array, much: float) -> void:
		for k in 2:
			var i := K.HAND_LX + k * 4
			p[i] = lerpf(p[i], -0.022 if k == 0 else 0.022, much)
			p[i + 2] -= 0.075 * much * arm

	func move(p: PackedFloat32Array) -> void:
		match act:
			"watch":
				look_to(p, _fly, 0.95)
				p[K.TAIL_HOOK] = 0.7 * maxf(0.0, sin(t * 5.0))
				p[K.LID] = 1.0
			"creep":
				var low := rise(0.1, 0.9, t)
				var wag := hump(1.5, 3.3, t)
				p[K.HIP_PITCH] -= 0.26 * low
				p[K.HIP_Y] -= 0.012 * low
				p[K.CHEST] += 0.06 * low
				p[K.NECK] -= 0.50 * low
				p[K.HEAD] += 0.30 * low
				p[K.HAND_LZ] -= 0.040 * low
				p[K.HAND_RZ] -= 0.030 * low
				p[K.HIP_X] = 0.014 * sin(t * 15.0) * wag
				p[K.HIP_TURN] = 0.10 * sin(t * 15.0) * wag
				p[K.FOOT_LY] += 0.010 * maxf(0.0, sin(t * 15.0)) * wag
				p[K.FOOT_RY] += 0.010 * maxf(0.0, -sin(t * 15.0)) * wag
				p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], 0.15, low)
				p[K.TAIL_YAW] += 0.35 * sin(t * 7.0) * low
				look_to(p, _fly, 0.8)
				p[K.LID] = 1.0
				p[K.EARS] = -0.1
			"leap":
				# As cats do it: up in a bow, and down on it with both forepaws.
				var s := clampf((t - 0.26) / 0.62, 0.0, 1.0)
				var up := 4.0 * s * (1.0 - s)
				var ready := hump(0.0, 0.36, t)
				var land := hump(0.80, 1.30, t)
				var rising := hump(0.24, 0.62, t)
				var falling := hump(0.52, 1.02, t)
				p[K.HIP_Y] += 0.165 * up * arm - 0.030 * ready - 0.020 * land
				p[K.HIP_PITCH] += 0.55 * rising - 0.62 * falling - 0.10 * land
				p[K.CHEST] -= 0.12 * falling
				p[K.NECK] += 0.25 * rising - 0.10 * falling
				p[K.FOOT_LY] += (0.150 * up + 0.060 * falling * up) * arm
				p[K.FOOT_RY] += (0.150 * up + 0.085 * falling * up) * arm
				p[K.FOOT_LZ] += 0.050 * rising + 0.030 * falling
				p[K.FOOT_RZ] += 0.050 * rising + 0.015 * falling
				p[K.FOOT_LT] = lerpf(p[K.FOOT_LT], 1.2, minf(up * 1.5, 1.0))
				p[K.FOOT_RT] = lerpf(p[K.FOOT_RT], 1.2, minf(up * 1.5, 1.0))
				_grab(p, rise(0.30, 0.66, t))
				p[K.HAND_LY] += 0.215 * up * arm
				p[K.HAND_RY] += 0.215 * up * arm
				p[K.SQUASH] -= 0.09 * up - 0.10 * land
				p[K.EARS] = 0.5 * up
				p[K.LID] = 1.0
				look_to(p, Vector3(0.02, 0.05, -0.34), 0.8 * rise(0.45, 0.7, t))
				p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], 0.9, up)
			"look":
				# Is it under this paw? Or under this one?
				var under := hump(0.15, 1.5, t)
				_grab(p, 1.0 - rise(1.5, 1.9, t))
				p[K.NECK] -= 0.75 * under
				p[K.HEAD] -= 0.12 * under
				p[K.FACE_X] = 0.24 * sin(t * 4.4) * under
				p[K.HAND_LY] += 0.040 * hump(0.3, 0.8, t)
				p[K.HAND_RY] += 0.040 * hump(0.8, 1.35, t)
				look_to(p, _fly, 0.9 * rise(1.5, 1.8, t))
			"nose":
				var sits := rise(1.0, 1.3, t) * (1.0 - rise(4.3, 4.5, t))
				look_to(p, _fly, 0.9 * (1.0 - sits))
				p[K.EYE_Y] = lerpf(p[K.EYE_Y], -0.45, sits)
				p[K.LID] = lerpf(p[K.LID], 1.0, sits)
				p[K.HEAD] += 0.06 * sits
				p[K.TAIL_HOOK] = 0.8 * sin(t * 3.0) * sits
				var tickle := hump(3.2, 4.4, t)
				p[K.HEAD_ROLL] += 0.05 * sin(t * 26.0) * tickle
				p[K.HEAD] += 0.20 * hump(3.5, 4.3, t)
				p[K.MOUTH] = 0.5 * hump(3.7, 4.45, t)
				p[K.EARS] = 0.7 * hump(3.4, 4.6, t)
				p[K.HEAD] -= 0.36 * hump(4.25, 4.75, t)

	func hands() -> void:
		var sits := rise(1.0, 1.3, t) * (1.0 - rise(4.35, 4.5, t)) if act == "nose" else 0.0
		var angle := lerpf(lerpf(-0.35, 1.15, 0.5 + 0.5 * sin(time * 34.0)), lerpf(0.5, 1.35, 0.5 + 0.5 * sin(time * 3.0)), sits)
		var flies := Transform3D(frame(Vector3(0.0, 1.0, 0.25), Vector3(sin(_head), 0.0, -cos(_head))), _fly)
		var it := _between(flies, Transform3D(h.basis.orthonormalized() * rx(-1.0), _nose()), sits)
		var at := it.origin
		var way := it.basis
		var size := 1.6
		put(BODY, at, way, size)
		put(WING, at, way * rz(-angle), size)
		put(WING2, at, way * rz(angle), size)

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta > 0.0 and delta < 0.2:
			var was := _fly
			_fly = _fly.lerp(_wish(), 1.0 - exp(-delta * (9.0 if act in ["leap", "nose"] else 4.0)))
			_fly.y += 0.010 * sin(time * 13.0) * float(act != "nose")
			var going := (_fly - was) / delta
			if Vector2(going.x, going.z).length() > 0.05:
				_head = lerp_angle(_head, atan2(going.x, -going.z), 1.0 - exp(-delta * 4.0))
		match act:
			"creep":
				if at(1.6) or at(2.4):
					sound("cat_rustle", -10.0, 1.3)
			"leap":
				if at(0.25):
					sound("cat_toss", -4.0, 1.2)
				if at(0.88):
					sound("cat_thud", -4.0, 1.2)
			"nose":
				if at(4.25):
					sound("cat_sneeze", 0.0, 1.2)


## Plays the fiddle with its eyes shut. For a band: BusyCat.group([...], {"as": "band"}); alone a slow air of its own.
class Fiddle extends Work:
	enum { FIDDLE, BOW, NOTE }
	const BEAT := 0.62
	## Half tones from A4, one for each beat; 99 is a rest.
	const AIR := [0, 4, 7, 7, 9, 7, 4, 0, 2, 5, 9, 9, 7, 5, 4, 2, 0, 4, 7, 12, 11, 7, 9, 5, 7, 4, 2, 4, 0, 0, 99, 99]

	var _beat := -1

	func _init() -> void:
		pose = "upright"
		seats = ["chair"]
		lengths = {"play": BEAT * 34.0, "rest": 5.0}
		main = ["play", "rest"]
		rounds = Vector2i(30, 40)
		still = "rest"
		waver = RIGHT
		home = Vector3(-0.08, 0.16, -0.08)

	func begin() -> void:
		take_tool("cat_fiddle")

	func next() -> String:
		if cat.beat > 0.0:
			return act
		return "rest" if act == "play" else "play"

	func fall_in(on: bool) -> void:
		go("play" if on else "rest")

	func _long() -> float:
		return cat.beat if cat.beat > 0.0 else BEAT

	func _where() -> float:
		return (time if cat.beat > 0.0 else maxf(t - 0.6, 0.0)) / _long()

	func _on() -> float:
		if act != "play":
			return 0.0
		return rise(0.0, 0.6, t) * (1.0 if cat.beat > 0.0 else 1.0 - rise(long - 0.8, long - 0.2, t))

	## A thing that points along `along` with its upper side to `up`.
	static func _lies(along: Vector3, up: Vector3) -> Basis:
		var x := along.normalized()
		var y := (up - x * up.dot(x)).normalized()
		return Basis(x, y, x.cross(y))

	## The bow goes out in one beat and back in the next.
	func _stroke() -> float:
		var w := _where()
		var q := smoothstep(0.0, 1.0, fposmod(w, 1.0))
		return (q if int(w) % 2 == 0 else 1.0 - q) * 2.0 - 1.0

	func move(p: PackedFloat32Array) -> void:
		var on := _on()
		var w := _where()
		p[K.TWIST] -= 0.16 * on
		p[K.LEAN] += (0.05 * sin(w * PI * 0.5) - 0.05) * on
		p[K.FACE_X] = -0.34 * on
		p[K.FACE_TIP] -= (0.26 + 0.05 * sin(w * PI * 0.5)) * on
		p[K.HEAD] -= 0.10 * on
		p[K.HIP_Y] += 0.004 * absf(sin(w * PI)) * on
		p[K.TAIL_YAW] += 0.4 * sin(w * PI * 0.5) * on
		if act == "play":
			# Its eyes are shut nearly all the time; now and then it looks whether anybody listens.
			bliss(p, on * smoothstep(-0.75, -0.6, sin(w * 0.35 + 1.0)))
		else:
			p[K.HEAD] += 0.06
			p[K.FACE_X] = 0.3 * sin(t * 1.3) * (1.0 - hailing)
			bliss(p, hump(0.5, 2.6, t))

	func hands() -> void:
		var on := _on()
		var size := fit() * 1.32
		# Under its chin, the neck out to the left and a little ahead; at rest it lies on its lap.
		var chin := h * (Vector3(-0.030, -0.094, -0.030) * big)
		var way := (f.basis * Vector3(-0.80, 0.06, -0.60)).normalized()
		var held := _lies(way, f.basis * Vector3(-0.10, 0.95, -0.25))
		var play := Transform3D(held, chin - held.y * 0.020)
		var low := Transform3D(_lies(f.basis * Vector3(-0.72, 0.50, -0.48), f.basis * Vector3(0.25, 0.60, -0.76)), f * Vector3(0.035, -0.135 * arm, -fur - 0.050))
		var it := _between(low, play, on)
		put(FIDDLE, it.origin, it.basis.orthonormalized(), size)
		var fiddle: Transform3D = parts[FIDDLE]
		var w := _where()
		var finger := 0.010 * sin(floorf(w) * 2.4)
		grip(LEFT, near(LEFT, fiddle * Vector3(0.168 + finger, 0.002, 0.0)), fiddle.basis.orthonormalized() * Vector3(0.0, 1.0, -0.2), fiddle.basis.orthonormalized() * Vector3(-0.5, 0.45, -0.8), f.basis * Vector3(-0.7, -0.9, 0.1), 0.006)
		# The bow lies across the strings; the paw draws it.
		var on_string: Vector3 = fiddle * Vector3(0.088, 0.0275, 0.0)
		var tilt := (held.z * -1.0 + held.y * (0.10 * sin(w * 1.7))).normalized()
		var draw := 0.115 + 0.070 * _stroke()
		var bow_x := tilt
		var bow_y := (held.y - bow_x * held.y.dot(bow_x)).normalized()
		var bow_play := Transform3D(Basis(bow_x, bow_y, bow_x.cross(bow_y)), on_string - bow_x * draw * size + bow_y * 0.0072 * size)
		var bow_low := Transform3D(_lies(f.basis * Vector3(-0.30, 0.85, -0.42), f.basis * Vector3(0.7, 0.5, 0.5)), f * Vector3(0.095, -0.070 * arm, -fur - 0.045))
		var bow := _between(bow_low, bow_play, on)
		var from := near(RIGHT, bow.origin)
		put(BOW, from, bow.basis.orthonormalized(), size)
		grip(RIGHT, from, (bow.basis * Vector3(0.2, -0.9, -0.3)).normalized(), (bow.basis * Vector3(0.75, -0.25, 0.1)).normalized(), f.basis * Vector3(1.0, -0.3, 0.25), 0.005)
		for i in 3:
			var s := fposmod(w / 6.0 + i / 3.0, 1.0)
			put(NOTE + i, chin + Vector3(-0.16 - 0.10 * s + 0.030 * sin(s * 9.0 + i), 0.10 + 0.30 * s, -0.10), to_viewer() * rz(0.2 * sin(s * 7.0)), maxf(1.05 * hump(0.0, 1.0, s) * on, 0.001))

	func happen() -> void:
		var now := int(_where())
		if now == _beat or _on() < 0.8:
			return
		_beat = now
		if cat.beat > 0.0:
			return
		var tone: int = AIR[posmod(now, AIR.size())]
		if tone < 50:
			sound("cat_fiddle", -4.0, pow(2.0, tone / 12.0))

	## In a band (cat_group.gd): the tune if it is the first, else long tones under it.
	func part(beat_: int, role: int) -> void:
		var tone := Art.Accordion.tune_at(beat_)
		if role == 0 and tone < 50:
			sound("cat_fiddle", -3.0, pow(2.0, tone / 12.0))
		elif role > 0 and beat_ % 3 > 0:
			sound("cat_fiddle", -11.0, pow(2.0, (Art.Accordion.BASS[posmod(beat_ / 3, 8)] + (0 if beat_ % 3 == 1 else 7)) / 12.0))


## One in a row: takes a basket from the left, swings it over and gives it on to the right. Several side by side,
## 0.44 m apart, pass the baskets on: BusyCat.group([a, b, c, d], {"as": "row"}) (from the first to the last).
class Pass extends Work:
	enum { BASKET, APPLES, BREAD, WOOL }
	const HAND := 1.35

	## Which one in the row it is (cat_group.gd).
	var number := 0
	var _count := 0

	func _init() -> void:
		pose = "standing"
		seats = []
		uses = [true, true, true, true]
		lengths = {"pass": HAND * 2.0}
		main = ["pass"]
		rounds = Vector2i(60, 80)
		still = "pass"
		waver = -1
		home = Vector3(-0.1, 0.2, -0.1)

	func begin() -> void:
		take_tool("cat_basket")
		_count = dice.randi() % 3

	## 0: both paws at the right, 1: at the left, 2: at the right again. From 1 to 2 there is a basket in them.
	func _where() -> float:
		return fposmod(time / HAND - number, 2.0)

	func _side() -> float:
		# +1 right, -1 left; it waits a little at both ends.
		var c := cos(PI * _where())
		return clampf(c * 1.35, -1.0, 1.0)

	func move(p: PackedFloat32Array) -> void:
		var s := _side()
		var w := _where()
		var full := float(w > 1.0)
		p[K.TWIST] += 0.58 * s
		p[K.HIP_TURN] = 0.24 * s
		p[K.HIP_X] = 0.022 * s
		p[K.LEAN] += 0.10 * s - 0.05 * s * full
		p[K.HIP_Y] -= 0.012 * hump(1.0, 1.5, w)
		p[K.FACE_X] = lerpf(p[K.FACE_X], 0.42 * s, 0.9)
		p[K.TAIL_YAW] -= 0.7 * s
		p[K.EARS] = 0.25 * full
		p[K.MOUTH] = 0.12 * full
		bliss(p, hump(0.2, 0.9, w))

	func hands() -> void:
		var w := _where()
		var s := _side()
		var full := w > 1.0
		var size := lerpf(1.0, arm, 0.6)
		var turn := s * 0.80
		var hold_ := Vector3(sin(turn) * 0.225, f.origin.y - (0.062 - 0.045 * (1.0 - s * s)) * arm, -cos(turn) * 0.190 - 0.008)
		var basket := Transform3D(ry(-turn) * rx(0.05 * sin(w * 9.0)), hold_)
		put(BASKET, basket.origin, basket.basis, size if full else 0.001)
		for i in 3:
			put(APPLES + i, basket.origin, basket.basis, size if full and _what() == i else 0.001)
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			var wide := 0.082 if full else 0.082 + 0.018 * sin(PI * clampf(w, 0.0, 1.0))
			var at := basket * (Vector3(wide * side, 0.046, 0.010) * size)
			paw(k, near(k, at), basket.basis * Vector3(-0.35 * side, 0.15, -0.9), basket.basis * Vector3(-0.9 * side, 0.4, 0.0), f.basis * Vector3(1.0 * side, -0.5, 0.2))
			# It steps from one foot to the other.
			var p: PackedFloat32Array = cat._now
			var i := K.FOOT_LX + k * 4
			var free := smoothstep(0.45, 1.0, -s * side)
			cat.put_foot(k, Vector3(p[i], p[i + 1] + 0.012 * free, p[i + 2]), ry(-side * p[K.FEET_OUT] - 0.2 * s) * Vector3.FORWARD, Vector3.DOWN, Vector3(side * 0.5, 0.1, -1.0), lerpf(p[i + 3], 0.9, free))

	## Which basket it is: the same one goes through all paws.
	func _what() -> int:
		return posmod(floori((time / HAND - number - 1.0) * 0.5) + (_count if cat.beat <= 0.0 else 0), 3)

	var _last := 0.0

	func happen() -> void:
		var w := _where()
		if _last <= 1.0 and w > 1.0 and w < 1.4:
			sound("cat_rustle", -7.0, 1.0)
		_last = w
