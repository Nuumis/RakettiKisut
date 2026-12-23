extends RefCounted
## What cats do when nobody has asked them: a box that is too small, a mug that is in the way,
## their own tail, and a post for the claws.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"box": return Box.new()
		"push": return Push.new()
		"tail": return Tail.new()
		"claw": return Claw.new()
	return null


## Sits in a cardboard box that is too small for it and is quite content. Then there are only two ears
## to be seen; and then all of it again.
class Box extends Work:
	enum { BOX, FLAP }

	var _bulge := 1.0

	func _init() -> void:
		pose = "loaf"
		seats = []
		uses = [false, false, false, false]
		lengths = {"sit": 6.0, "duck": 5.4, "turn": 4.2, "yawn": 3.6}
		main = ["sit"]
		rounds = Vector2i(1, 3)
		breaks = ["duck", "turn", "yawn", "duck"]
		still = "sit"
		waver = -1
		home = Vector3(0.0, 0.0, 0.0)

	func begin() -> void:
		take_tool("cat_box")

	func _size() -> float:
		return clampf(lerpf(1.0, arm, 0.55) * lerpf(1.0, fat, 0.25), 0.7, 1.12)

	func _low() -> float:
		return keys([0.2, 0.0, 0.8, 1.0, 3.55, 1.0, 3.75, -0.35, 4.1, 0.0], t) if act == "duck" else 0.0

	func _rise() -> float:
		return keys([0.1, 0.0, 0.6, 1.0, 3.3, 1.0, 3.9, 0.0], t) if act == "turn" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var size := _size()
		var low := _low()
		var up := _rise()
		var under := maxf(low, 0.0)
		# It is moved back so that its breast is behind the front side, with the chin over the edge.
		for i in [K.HIP_Z, K.HAND_LZ, K.HAND_RZ, K.FOOT_LZ, K.FOOT_RZ]:
			p[i] = p[i] * 0.80 + 0.044 * size
		for i in [K.HAND_LY, K.HAND_RY, K.FOOT_LY, K.FOOT_RY]:
			p[i] += 0.012
		p[K.HIP_Y] += 0.006 + 0.050 * up - 0.030 * minf(low, 0.0)
		p[K.HIP_PITCH] += 0.10
		p[K.CHEST] += 0.10
		p[K.NECK] += 0.26 - 0.4 * minf(low, 0.0)
		p[K.HEAD] -= 0.05
		p[K.SPREAD] += 0.20
		p[K.TAIL_UP] = 0.35
		p[K.TAIL_BEND] = 0.10 + 0.08 * sin(time * 1.3)
		p[K.TAIL_YAW] = 0.5 + 0.3 * sin(time * 0.9)
		p[K.TAIL_TURN] = 0.10
		p[K.TAIL_HOOK] = 0.45 * sin(time * 1.7)
		if under > 0.0:
			# Flat as a pancake, the chin on the edge: nobody can see it now.
			p[K.HIP_Z] += 0.030 * under
			p[K.HIP_Y] -= 0.044 * under
			p[K.CHEST] -= 0.22 * under
			p[K.NECK] -= 0.86 * under
			p[K.HEAD] += 0.62 * under
			p[K.EARS] = 0.95 * under
			p[K.EYE_Y] = 0.35 * under
			p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], 0.75, under)
			p[K.TAIL_HOOK] = 0.9 * sin(t * 4.0)
		match act:
			"sit":
				p[K.FACE_X] = 0.42 * sin(t * 0.9) * (1.0 - hailing)
				p[K.LID] = lerpf(0.9, 0.30, hump(1.4, 4.4, t))
				bliss(p, hump(2.0, 4.0, t))
				p[K.FACE_TIP] += 0.10 * sin(t * 0.7)
			"duck":
				# It is not there at all. (Something is quivering.)
				p[K.HIP_X] = 0.007 * sin(t * 24.0) * hump(2.4, 3.6, t)
				p[K.LID] = 1.0
				p[K.MOUTH] = 0.5 * hump(3.7, 4.3, t)
				bliss(p, hump(4.2, 5.3, t))
			"turn":
				p[K.TURN] += TAU * rise(0.6, 3.4, t)
				p[K.HEAD] -= 0.10 * up
				p[K.HAND_LY] += 0.030 * maxf(0.0, sin(t * 9.0)) * up
				p[K.HAND_RY] += 0.030 * maxf(0.0, -sin(t * 9.0)) * up
				p[K.FOOT_LY] += 0.026 * maxf(0.0, -sin(t * 9.0)) * up
				p[K.FOOT_RY] += 0.026 * maxf(0.0, sin(t * 9.0)) * up
			"yawn":
				var wide := hump(0.3, 2.6, t)
				p[K.MOUTH] = 1.0 * wide
				p[K.HEAD] += 0.30 * wide
				p[K.EARS] = 0.6 * wide
				doze(p, wide)

	func hands() -> void:
		var size := _size()
		var low := _low()
		var give := 1.0 + 0.05 * _rise() * sin(t * 9.0) + 0.05 * hump(3.55, 4.1, t) * float(act == "duck")
		parts[BOX] = Transform3D(rz(0.010 * sin(t * 24.0) * hump(2.4, 3.6, t) * float(act == "duck")) * Basis.from_scale(Vector3(give, 1.0, 1.0) * size), Vector3.ZERO)
		var box: Transform3D = parts[BOX]
		# Its sides press the flaps out; when it hides they close a little over it.
		var down := 0.92 - 1.05 * maxf(low, 0.0) + 0.5 * hump(3.55, 4.2, t) * float(act == "duck") + 0.03 * sin(time * 1.6)
		for i in 4:
			var turn := [0.0, PI, PI * 0.5, -PI * 0.5][i] as float
			var far := 0.115 if i < 2 else 0.150
			var much := down if i < 2 else minf(down + 0.55, 1.45)
			put_at(FLAP + i, box * Transform3D(ry(turn) * rz(-much), ry(turn) * Vector3(far, 0.0, 0.0) + Vector3(0.0, 0.134, 0.0)))

	func happen() -> void:
		match act:
			"duck":
				if at(0.4) or at(3.6):
					sound("cat_rustle", -4.0, 0.9)
				if at(3.75):
					sound("cat_call", -8.0, 1.3)
			"turn":
				for i in 4:
					if at(0.8 + 0.6 * i):
						sound("cat_rustle", -7.0, 0.8 + 0.1 * (i % 2))


## A mug stands on a stool. It moves it a little, and looks at you. And a little more, and looks at you.
class Push extends Work:
	enum { STOOL, MUG }
	const TOP := 0.235
	const FALLS := 4.55

	## The middle of the stool's top, seen from the cat.
	var middle := Vector3.ZERO
	var _far := -0.030          # where the mug is, to the right of the middle

	func _init() -> void:
		pose = "sit"
		seats = []
		uses = [true, false, false, false]
		lengths = {"look": 3.0, "push": 6.6, "innocent": 4.4, "again": 3.4}
		main = ["look", "push", "innocent", "again"]
		rounds = Vector2i(40, 50)
		still = "look"
		waver = -1
		home = Vector3(0.0, 0.10, -0.24)

	func begin() -> void:
		take_tool("cat_pushed")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, TOP * _grown(), -0.205 - 0.110 * _grown())

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.8), 0.65, 1.08)

	func began() -> void:
		if act == "push" or act == "look":
			_far = -0.030

	func _you(p: PackedFloat32Array, much: float) -> void:
		look_to(p, viewer(), much)

	func _slid() -> float:
		return flow([0.0, -0.030, 0.95, -0.030, 1.35, 0.012, 2.35, 0.012, 2.75, 0.052, 3.70, 0.052, 4.45, 0.098, FALLS, 0.108], t)

	func move(p: PackedFloat32Array) -> void:
		var mug: Vector3 = parts[MUG].origin
		match act:
			"look":
				look_to(p, mug, 0.9 * hump(0.2, 2.9, t) if t < 1.6 else 0.9)
				p[K.FACE_TIP] += 0.24 * sin((t - 0.8) * 2.4) * hump(0.6, 2.8, t)
				p[K.TAIL_HOOK] = 0.6 * maxf(0.0, sin(t * 4.0))
			"push":
				look_to(p, mug + Vector3(0.0, 0.04, 0.0), 0.8)
				var you := keys([1.45, 0.0, 1.65, 1.0, 2.15, 1.0, 2.35, 0.0, 2.85, 0.0, 3.05, 1.0, 4.35, 1.0, 4.45, 0.4, 4.6, 0.0], t)
				_you(p, 0.95 * you)
				p[K.LID] = lerpf(p[K.LID], 0.45, you)
				p[K.EYE_Y] *= 0.5
				p[K.CHEST] -= 0.06
				p[K.HIP_PITCH] -= 0.05
				p[K.TWIST] += 0.10 * rise(2.4, 4.4, t)
				p[K.TAIL_YAW] += 0.5 * sin(t * 2.6)
				# Down it goes. How interesting.
				var down := rise(FALLS + 0.05, FALLS + 0.3, t)
				look_to(p, Vector3(0.20, 0.0, -0.28), 0.95 * down)
				p[K.LID] = lerpf(p[K.LID], 1.0, down)
				p[K.EARS] = -0.1 * down
				p[K.NECK] -= 0.14 * down
			"innocent":
				_you(p, 0.95 * keys([0.1, 0.0, 0.4, 1.0, 1.5, 1.0, 1.8, 0.0], t))
				# Then it has to wash a paw. At once.
				var wash := keys([1.6, 0.0, 2.1, 1.0, 3.7, 1.0, 4.2, 0.0], t)
				p[K.NECK] -= 0.30 * wash
				p[K.HEAD] -= 0.24 * wash + 0.07 * sin(t * 11.0) * wash
				p[K.FACE_X] -= 0.20 * wash
				p[K.MOUTH] = 0.22 * maxf(0.0, sin(t * 11.0)) * wash
				bliss(p, wash)
			"again":
				var down := keys([0.1, 0.0, 0.8, 1.0, 1.05, 1.0, 1.9, 0.0], t)
				p[K.HIP_PITCH] -= 0.20 * down
				p[K.CHEST] -= 0.34 * down
				p[K.TWIST] += 0.62 * down
				p[K.LEAN] += 0.34 * down
				p[K.NECK] -= 0.62 * down
				p[K.FACE_X] = 0.40 * down
				p[K.HEAD] -= 0.10 * down
				var up := hump(1.6, 2.6, t)
				p[K.NECK] -= 0.20 * up
				p[K.CHEST] -= 0.08 * up
				look_to(p, middle + Vector3(-0.03, 0.05, 0.0), 0.8 * rise(2.2, 2.5, t))

	func hands() -> void:
		var size := _grown()
		put(STOOL, Vector3(middle.x, middle.y - TOP * size, middle.z), ry(0.5), 0.001 if cat.tool_place != Vector3.ZERO else size)
		var ground := Vector3(middle.x + 0.205 * size, 0.0, middle.z + 0.02)
		if cat.tool_place != Vector3.ZERO:
			ground.y = middle.y - TOP
		var lies := Transform3D(ry(0.7) * rz(-PI * 0.5), ground + Vector3(-0.03, 0.036 * size, 0.0))
		var on := Transform3D(ry(2.4), middle + Vector3(_far * size, 0.0, 0.030 * size))
		var mug := on
		if act == "push":
			_far = _slid()
			on.origin = middle + Vector3(_far * size, 0.0, 0.030 * size)
			mug = on
			var tip := rise(FALLS - 0.18, FALLS + 0.06, t)
			mug.basis = rz(-0.75 * tip) * on.basis
			mug.origin.y -= 0.010 * tip
			if t > FALLS:
				var s := clampf((t - FALLS) / 0.30, 0.0, 1.0)
				mug = _between(mug, lies, s)
				mug.origin.y = lerpf(on.origin.y - 0.010, lies.origin.y, s * s)
				mug.basis = rz(-0.75 - 0.82 * s) * on.basis
				# It hops once and rolls.
				var after := clampf((t - FALLS - 0.30) / 0.8, 0.0, 1.0)
				mug.origin += Vector3(0.05 * after, 0.05 * absf(sin(after * PI * 1.6)) * (1.0 - after), 0.02 * after)
				mug.basis = ry(0.9 * after) * mug.basis
		elif act == "innocent" or act == "again":
			mug = Transform3D(ry(0.9) * rz(-1.57) * ry(2.4), lies.origin + Vector3(0.05, 0.0, 0.02))
			if act == "again":
				var in_mouth := Transform3D(h.basis.orthonormalized() * ry(PI * 0.5) * rz(0.2), mouth(0.020) + h.basis * Vector3(0.0, -0.050, -0.020) * size)
				mug = _between(mug, in_mouth, rise(0.70, 0.95, t))
				var back := Transform3D(ry(2.4), middle + Vector3(-0.030 * size, 0.0, 0.030 * size))
				mug = _between(mug, back, rise(1.75, 2.35, t))
				mug.origin.y += 0.06 * hump(1.75, 2.35, t)
		parts[MUG] = Transform3D(mug.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * size), mug.origin)
		# The paw: on the ground like the other one, and at the mug.
		var p: PackedFloat32Array = cat._now
		paw(LEFT, Vector3(p[K.HAND_LX], 0.0, p[K.HAND_LZ] - 0.014), Vector3.FORWARD, Vector3.DOWN, Vector3(-0.2, 0.1, 1.0), 1.0)
		var rest: Transform3D = cat._goal[LEFT]
		if act == "push":
			var ready := on.origin + Vector3(-0.062, 0.048, 0.004) * size
			# It lets go each time it looks up, and nobody has seen anything.
			var off := hump(1.35, 2.3, t) * 0.028
			paw(LEFT, near(LEFT, ready - Vector3(off, 0.0, 0.0)), Vector3(0.35, 0.05, -0.9), Vector3(1.0, -0.1, 0.1), Vector3(-1.0, -0.3, 0.3))
			cat._goal[LEFT] = _between(rest, cat._goal[LEFT], keys([0.25, 0.0, 0.8, 1.0, FALLS + 0.25, 1.0, FALLS + 0.9, 0.0], t))
		elif act == "innocent":
			var lick := 0.012 * sin(t * 11.0)
			paw(LEFT, near(LEFT, mouth(0.012) + Vector3(-0.004, -0.030 + lick, 0.0)), h.basis * Vector3(0.45, 0.80, 0.1), h.basis * Vector3(-0.2, 0.2, -1.0), Vector3(-0.8, -0.8, 0.0))
			cat._goal[LEFT] = _between(rest, cat._goal[LEFT], keys([1.5, 0.0, 2.0, 1.0, 3.75, 1.0, 4.3, 0.0], t))

	func happen() -> void:
		if act == "push":
			for moment: float in [1.0, 2.45, 3.9]:
				if at(moment):
					sound("cat_scrape", -4.0, 1.0)
			if at(FALLS + 0.30):
				sound("cat_clink", 0.0, 0.55)
				sound("cat_knock", 1.0, 0.8)
			if at(FALLS + 0.55):
				sound("cat_knock", -5.0, 1.1)
		elif act == "innocent" and (at(2.3) or at(3.1)):
			sound("cat_sip", -9.0, 1.5)
		elif act == "again" and at(2.35):
			sound("cat_knock", -3.0, 1.0)


## There is something behind it. It is orange, and it is quick. Got it! And now everything goes round.
class Tail extends Work:
	func _init() -> void:
		pose = "stand"
		seats = []
		uses = [false, false, false, false]
		lengths = {"see": 3.0, "chase": 3.8, "got": 2.6, "dizzy": 4.0}
		main = ["see", "chase", "got", "dizzy"]
		rounds = Vector2i(50, 60)
		still = "see"
		waver = -1

	func _spin() -> float:
		# Three times round, slower and slower.
		return TAU * 3.0 * keys([0.1, 0.0, 3.5, 1.0], t) if act == "chase" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var bend := 0.0
		var trot := 0.0
		match act:
			"see":
				bend = keys([0.4, 0.0, 1.0, 0.55, 1.6, 0.55, 1.9, 0.75, 2.7, 0.9], t)
				# Low in front, the rear up and wagging: ready ...
				var crouch := rise(1.9, 2.3, t)
				p[K.HIP_X] = 0.012 * sin(t * 16.0) * crouch
				p[K.LID] = 1.0
			"chase":
				bend = 1.0
				trot = hump(0.0, 3.8, t) + 0.3
				p[K.EARS] = 0.6
				p[K.MOUTH] = 0.35
			"got":
				bend = keys([0.0, 1.0, 1.9, 1.0, 2.6, 0.2], t)
				bliss(p, hump(0.2, 2.2, t))
				p[K.HEAD_ROLL] += 0.05 * sin(t * 12.0) * hump(0.1, 1.8, t)
			"dizzy":
				var round_ := 1.0 - rise(2.6, 3.7, t)
				p[K.HIP_ROLL] = 0.10 * sin(t * 3.3) * round_
				p[K.HIP_X] = 0.022 * sin(t * 3.3) * round_
				p[K.FACE_X] = 0.45 * sin(t * 3.3 + 1.0) * round_
				p[K.FACE_TIP] += 0.30 * cos(t * 3.3) * round_
				p[K.EYE_X] = 0.8 * sin(t * 6.6) * round_
				p[K.EYE_Y] = 0.8 * cos(t * 6.6) * round_
				p[K.EARS] = 0.4 * round_
				p[K.LID] = 0.75
				trot = 0.35 * round_
		p[K.TURN] += _spin()
		p[K.CURL] += 0.62 * bend
		p[K.HEAD_YAW] += 1.05 * bend
		p[K.HEAD] -= 0.24 * bend
		p[K.NECK] -= 0.16 * bend
		p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], -0.10, bend)
		p[K.TAIL_BEND] = lerpf(p[K.TAIL_BEND], 0.02, bend)
		p[K.TAIL_YAW] -= 0.85 * bend + 0.25 * sin(t * 7.0) * float(act == "see")
		p[K.TAIL_TURN] -= 0.30 * bend
		var w := t * 21.0
		for k in 4:
			var i := [K.HAND_LY, K.HAND_RY, K.FOOT_LY, K.FOOT_RY][k] as int
			var there := maxf(0.0, sin(w + (0.0 if k in [0, 3] else PI)))
			p[i] += 0.030 * there * trot
		p[K.HIP_Y] -= 0.012 * bend

	func hands() -> void:
		pass

	func happen() -> void:
		if act == "chase":
			for i in 9:
				if at(0.2 + 0.36 * i):
					sound("cat_thud", -11.0, 1.4 + 0.2 * (i % 2))
		elif act == "got" and at(0.1):
			sound("cat_call", -9.0, 1.4)


## Stretches up against a post wound with rope and pulls its claws down it, one after the other.
class Claw extends Work:
	enum { POST, BOBBLE }

	var middle := Vector3.ZERO
	var _swing := 0.0
	var _speed := 0.0

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"pull": 4.2, "bat": 3.6, "proud": 2.6}
		main = ["pull", "pull", "proud"]
		rounds = Vector2i(3, 5)
		breaks = ["bat"]
		still = "proud"
		waver = LEFT
		home = Vector3(0.0, 0.1, -0.2)

	func begin() -> void:
		take_tool("cat_post")
		middle = cat.tool_place if cat.tool_place != Vector3.ZERO else Vector3(0.0, 0.0, -0.215)

	func _down(k: int) -> float:
		# Each paw: up quickly, and slowly down with all its weight.
		var s := fposmod(t / 0.84 + 0.5 * k, 1.0)
		return keys([0.0, 1.0, 0.22, 0.0, 0.30, 0.0, 1.0, 1.0], s)

	func move(p: PackedFloat32Array) -> void:
		match act:
			"pull":
				var on := rise(0.0, 0.4, t) * (1.0 - rise(3.8, 4.2, t))
				var s := _down(LEFT) - _down(RIGHT)
				p[K.HIP_PITCH] -= 0.10 * on
				p[K.HIP_Z] += 0.036 * on
				p[K.HIP_Y] -= 0.012 * on
				p[K.CHEST] += 0.16 * on
				p[K.SQUASH] -= 0.08 * on
				p[K.TWIST] += 0.13 * s * on
				p[K.LEAN] += 0.09 * s * on
				p[K.HEAD] += 0.12 * on
				p[K.EARS] = 0.75 * on
				bliss(p, on)
				p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], 0.7, on)
				p[K.FLOOR] = 1.0 - on
				p[K.TAIL_BEND] = lerpf(p[K.TAIL_BEND], 0.14, on)
				p[K.TAIL_HOOK] = 0.5 * sin(t * 7.0) * on
			"bat":
				look_to(p, parts[BOBBLE] * Vector3(0.0, -0.14, 0.0), 0.95)
				p[K.LID] = 1.0
				p[K.HIP_X] = 0.010 * sin(t * 9.0) * hump(0.0, 0.9, t)
			"proud":
				p[K.HIP_PITCH] += 0.10
				p[K.FACE_X] = 0.4 * sin(t * 1.7) * (1.0 - hailing)
				bliss(p, hump(0.6, 2.4, t))

	func hands() -> void:
		var size := lerpf(1.0, arm, 0.5)
		put(POST, middle, Basis.IDENTITY, 0.001 if cat.tool_place != Vector3.ZERO else size)
		var hook := middle + Vector3(0.050, 0.494, 0.020) * size
		put(BOBBLE, hook, rx(_swing) * rz(0.12 + _swing * 0.3), size)
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			hang(k)
			var rest: Transform3D = cat._goal[k]
			if act == "pull":
				var d := _down(k)
				var top: float = f.origin.y + 0.125 * arm
				var there := Vector3(middle.x + 0.026 * side, lerpf(top, top - 0.155 * arm, d), middle.z + (0.062 + 0.020 * hump(0.0, 0.25, fposmod(t / 0.84 + 0.5 * k, 1.0))) * size)
				paw(k, near(k, there), Vector3(-0.15 * side, 0.92, -0.35), Vector3(-0.25 * side, -0.25, -1.0), f.basis * Vector3(1.0 * side, -0.4, 0.4))
				cat._goal[k] = _between(rest, cat._goal[k], rise(0.0, 0.35, t) * (1.0 - rise(3.85, 4.2, t)))
			elif act == "bat" and k == RIGHT:
				var ball: Vector3 = hook + Vector3(0.0, -0.14, 0.0) * size
				var hit := hump(0.75, 1.10, t) + hump(1.55, 1.90, t) + hump(2.30, 2.65, t)
				paw(k, near(k, ball + Vector3(0.045, 0.02, 0.055 - 0.060 * hit)), Vector3(-0.3, 0.55 - 0.7 * hit, -0.8), Vector3(-0.5, -0.4, -0.8), f.basis * Vector3(1.0, -0.4, 0.3))
				cat._goal[k] = _between(rest, cat._goal[k], rise(0.1, 0.6, t) * (1.0 - rise(3.0, 3.5, t)))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta <= 0.0 or delta > 0.2:
			return
		_speed += (-_swing * 60.0 - _speed * 1.6) * minf(delta, 0.03)
		_swing += _speed * minf(delta, 0.03)
		if act == "pull":
			for i in 4:
				if at(0.45 + 0.84 * i) or at(0.87 + 0.84 * i):
					sound("cat_scrape", -3.0, 1.2)
			_speed += 0.2 * sin(t * 15.0)
		elif act == "bat":
			for moment: float in [0.92, 1.72, 2.47]:
				if at(moment):
					_speed += 7.0
					sound("cat_thud", -8.0, 1.8)
