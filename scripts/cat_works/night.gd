extends RefCounted
## At night: looking at the stars, and sleeping on its back.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"telescope": return Telescope.new()
		"snooze": return Snooze.new()
	return null


## Looks at the stars through a telescope on three legs. It does not know what that leaves round its eye.
class Telescope extends Work:
	enum { TRIPOD, TUBE, RING, STAR }

	## The head of the tripod, seen from the cat.
	var head := Vector3.ZERO
	var _aim := Vector3(0.0, 0.5, -1.0)

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"look": 6.0, "wow": 3.6, "point": 3.6}
		main = ["look", "wow", "look", "point"]
		rounds = Vector2i(30, 40)
		still = "wow"
		waver = LEFT
		home = Vector3(0.0, 0.20, -0.20)

	func begin() -> void:
		take_tool("cat_scope")
		head = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.048 * big, 0.600 * _grown() , -0.150 - 0.155 * _grown())

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.75), 0.62, 1.08)

	func _at_it() -> float:
		match act:
			"look": return rise(0.1, 0.8, t) * (1.0 - rise(5.6, 6.0, t))
		return 0.0

	func move(p: PackedFloat32Array) -> void:
		var on := _at_it()
		match act:
			"look":
				# The rear sticks out and wags while the front holds quite still.
				p[K.HIP_PITCH] -= 0.24 * on
				p[K.HIP_Y] -= 0.026 * on
				p[K.HIP_Z] += 0.020 * on
				p[K.CHEST] += 0.03 * on
				p[K.HEAD] += 0.24 * on
				p[K.NECK] -= 0.06 * on
				p[K.TAIL_YAW] += 0.8 * sin(t * 4.0) * hump(1.5, 4.5, t)
				p[K.HIP_X] = 0.014 * sin(t * 4.0) * hump(1.5, 4.5, t)
				p[K.HIP_TURN] = 0.12 * sin(t * 4.0) * hump(1.5, 4.5, t)
				p[K.LID] = lerpf(1.0, 0.42, on)
				p[K.MOUTH] = 0.30 * hump(3.6, 5.2, t)
			"wow":
				var up := keys([0.1, 0.0, 0.6, 1.0, 3.0, 1.0, 3.5, 0.0], t) * (1.0 - hailing)
				p[K.HIP_PITCH] += 0.10 * up
				p[K.HEAD] += 0.36 * up
				p[K.NECK] += 0.14 * up
				p[K.EYE_Y] = 0.6 * up
				p[K.MOUTH] = 0.40 * hump(0.5, 2.0, t)
				p[K.FACE_X] = 0.5 * sin(t * 1.4) * up
				bliss(p, hump(2.0, 3.4, t))
			"point":
				var up := keys([0.1, 0.0, 0.7, 1.0, 2.8, 1.0, 3.4, 0.0], t)
				p[K.HIP_PITCH] += 0.10 * up
				p[K.HEAD] += 0.28 * up
				p[K.NECK] += 0.10 * up
				p[K.LEAN] += 0.10 * up
				p[K.TWIST] += 0.24 * up
				p[K.FACE_X] = 0.42 * up
				p[K.MOUTH] = 0.35 * hump(0.9, 1.5, t) + 0.35 * hump(1.7, 2.3, t)

	func hands() -> void:
		var size := _grown()
		var on := _at_it()
		var own := 0.001 if cat.tool_place != Vector3.ZERO else size
		put(TRIPOD, Vector3(head.x, head.y - 0.600 * size, head.z), ry(0.3), own)
		# Its small end stays at the eye: so it turns the way the head goes.
		var eye := h * (Vector3(0.046, 0.004, -0.112) * big)
		var free := Vector3(0.30 * sin(t * 0.9 + 1.0), 0.62, -1.0)
		var way := free.normalized().lerp((head - eye).normalized() + Vector3(0.05 * sin(t * 1.1), 0.0, 0.0), on).normalized()
		_aim = _aim.lerp(way, 0.25) if act != "look" else way
		put(TUBE, head, frame(_aim.cross(Vector3.UP).normalized().cross(_aim), _aim), size)
		var tube: Transform3D = parts[TUBE]
		hang(LEFT)
		hang(RIGHT)
		var rest_l: Transform3D = cat._goal[LEFT]
		var rest_r: Transform3D = cat._goal[RIGHT]
		# One paw on the tube, the other turns the little wheel.
		grip(LEFT, near(LEFT, tube * Vector3(-0.022, -0.012, 0.045)), Vector3(0.35, 0.6, -0.7), Vector3(0.8, 0.55, 0.0), f.basis * Vector3(-1.0, -0.7, 0.1), 0.0)
		cat._goal[LEFT] = _between(rest_l, cat._goal[LEFT], on)
		var fiddle := 0.006 * sin(t * 9.0) * hump(1.4, 3.6, t)
		grip(RIGHT, near(RIGHT, tube * Vector3(0.040, -0.016 + fiddle, 0.030)), Vector3(-0.2, 0.55, -0.8), Vector3(-0.9, 0.3, 0.0), f.basis * Vector3(1.0, -0.7, 0.1), 0.0)
		cat._goal[RIGHT] = _between(rest_r, cat._goal[RIGHT], on)
		if act == "point":
			paw(RIGHT, f * Vector3(0.105 * arm, 0.120 * arm, -0.115 * arm), f.basis * Vector3(0.45, 0.75, -0.55), f.basis * Vector3(-0.2, -0.4, -0.9), f.basis * Vector3(1.0, -0.5, 0.2))
			cat._goal[RIGHT] = _between(rest_r, cat._goal[RIGHT], keys([0.1, 0.0, 0.7, 1.0, 2.8, 1.0, 3.4, 0.0], t))
		put(RING, h.origin, h.basis, big if act != "look" and t > 0.0 or act == "look" and t < 0.5 and time > 12.0 else 0.001)
		# A star shoots by.
		var s := (t - 1.3) / 0.75 if act == "wow" else -1.0
		put(STAR, h.origin + Vector3(-0.55 + 1.0 * s, 0.62 - 0.22 * s * s, -0.55), rz(-s * 6.0), maxf(1.1 * hump(-0.05, 1.05, s), 0.001) if s > 0.0 and s < 1.0 else 0.001)

	func happen() -> void:
		match act:
			"look":
				for k in 4:
					if at(1.5 + k * 0.5):
						sound("cat_needle", -8.0, 0.6)
			"wow":
				if at(1.3):
					sound("cat_bell", -7.0, 1.3)


## Sleeps on its back with all four paws in the air: a bubble at its nose, and in its dream it runs.
## For roofs, hammocks, hay and warm stones ("lies" 0 to 1).
class Snooze extends Work:
	enum { BUBBLE, Z, Z2, Z3 }

	func _init() -> void:
		pose = "back"
		seats = ["back"]
		uses = [true, true, true, true]
		lengths = {"nap": 7.6, "run": 4.2, "pop": 5.6}
		main = ["nap"]
		rounds = Vector2i(2, 4)
		breaks = ["run", "pop"]
		still = "nap"
		waver = RIGHT

	func begin() -> void:
		take_tool("cat_snore")

	func _breath() -> float:
		return sin(time * TAU / 3.8)

	func _awake() -> float:
		return keys([2.0, 0.0, 2.08, 1.0, 3.6, 1.0, 4.6, 0.0], t) if act == "pop" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var breath := _breath()
		var wake := _awake()
		p[K.BELLY] += 0.16 * breath
		p[K.CHEST] += 0.02 * breath
		doze(p, 1.0)
		p[K.FACE_TIP] += 0.26
		p[K.MOUTH] = 0.14 + 0.12 * breath
		p[K.EARS] = 0.15
		match act:
			"run":
				var go := hump(0.4, 3.8, t)
				p[K.LEAN] += 0.05 * sin(t * 13.0) * go
				p[K.FACE_X] = 0.10 * sin(t * 13.0) * go
				p[K.MOUTH] = 0.30 * absf(sin(t * 6.5)) * go
				p[K.TAIL_HOOK] += 0.3 * sin(t * 11.0) * go
			"pop":
				# One eye opens. All is as it should be.
				p[K.LID] = lerpf(p[K.LID], 0.62, wake)
				p[K.LID_LOW] = lerpf(p[K.LID_LOW], -0.8, wake)
				p[K.EYE_X] = keys([2.3, 0.0, 2.5, -0.7, 2.9, -0.7, 3.1, 0.7, 3.5, 0.5], t)
				p[K.HEAD] += 0.10 * hump(2.0, 2.5, t)
				p[K.MOUTH] = lerpf(p[K.MOUTH], 0.25 * maxf(0.0, sin(t * 10.0)), rise(3.2, 3.5, t) * (1.0 - rise(4.4, 4.7, t)))

	func hands() -> void:
		var breath := _breath()
		var go := hump(0.4, 3.8, t) if act == "run" else 0.0
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			# The paws hang in the air over the breast, bent at the wrist.
			var trot := sin(t * 13.0 + (0.0 if k == LEFT else PI)) * go
			paw(k, f * Vector3(0.062 * side, (-0.085 + 0.045 * trot) * arm, -fur - 0.056 - 0.010 * breath + 0.018 * trot), f.basis * Vector3(0.15 * side, -0.85 + 0.6 * go, -0.45), f.basis * Vector3(0.0, -0.45, 0.9),
					f.basis * Vector3(0.9 * side, -0.6, 0.1))
			# And the hind legs lie open, the toes up.
			var p: PackedFloat32Array = cat._now
			var i := K.FOOT_LX + k * 4
			var kick := sin(t * 13.0 + (PI if k == LEFT else 0.0)) * go
			var there := Vector3(p[i] * 1.75, p[i + 1] + (0.055 + 0.030 * kick + 0.045 * go) * arm, p[i + 2] + (0.012 - 0.035 * kick) * arm)
			cat.put_foot(k, there, Vector3(0.35 * side, 0.75 + 0.2 * kick, -0.55), Vector3(0.1 * side, -0.55, -0.8), Vector3(1.0 * side, 0.55, -0.2), 1.0)
		var nose := h * (Vector3(0.012, -0.012, -0.112) * big)
		var full := lerpf(0.35, 1.25, 0.5 + 0.5 * breath)
		if act == "pop":
			full = 0.9 + 1.2 * rise(0.0, 1.9, t) if t < 2.0 else 0.4 * rise(4.7, 5.5, t)
		put(BUBBLE, nose, frame(Vector3.UP, h.basis * Vector3(0.45, 0.0, -1.0)) * rx(0.2), maxf(full * big, 0.001))
		for i in 3:
			var s := fposmod(time / 3.8 + i / 3.0, 1.0)
			var there := hump(0.0, 1.0, s) * (1.0 - _awake())
			put(Z + i, h.origin + Vector3(0.06 + 0.10 * s + 0.025 * sin(s * 9.0 + i), 0.12 + 0.34 * s, 0.02), to_viewer() * rz(0.25 * sin(s * 6.0 + i)), maxf((0.55 + 1.15 * s) * there, 0.001))

	func happen() -> void:
		if act == "pop" and at(2.0):
			sound("cat_plop", 0.0, 1.5)
		if act != "pop" and at(1.0) or act == "nap" and at(4.8):
			sound("cat_snore", -5.0, 1.0)
