extends RefCounted
## Hands at rest: knitting, reading, cocoa, lying on one's back.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"knit": return Knit.new()
		"read": return Read.new()
		"drink": return Drink.new()
		"lounge": return Lounge.new()
	return null


## Knits a striped scarf. The ball of yarn lies beside it and rolls when it pulls.
class Knit extends Work:
	enum { NEEDLE, NEEDLE2, CLOTH, CLOTH2, BALL, THREAD }

	var ball := Vector3(0.165, 0.044, -0.150)
	var _rolled := 0.0
	var _pulled := 0.0

	func _init() -> void:
		lengths = {"knit": 3.6, "pull": 2.1, "show": 3.6, "count": 2.8, "rest": 2.5}
		main = ["knit"]
		rounds = Vector2i(2, 3)
		breaks = ["pull", "show", "count"]
		still = "rest"

	func begin() -> void:
		take_tool("cat_knitting")
		if pose != "upright":
			ball = Vector3(0.150, 0.044, -0.020)

	## How eagerly it knits just now: it stops for a moment again and again.
	func _busy() -> float:
		return smoothstep(-0.75, -0.45, sin(time * 1.15) + 0.35 * sin(time * 2.7)) if act == "knit" else 0.0

	## Which stitch it counts just now: it goes on to the next one while the needle is up.
	func _stitch() -> float:
		var s := clampf((t - 0.5) / 0.42, 0.0, 4.0)
		return floorf(s) + smoothstep(0.25, 0.95, s - floorf(s))

	func move(p: PackedFloat32Array) -> void:
		var w := time * TAU * 2.1
		var busy := _busy()
		p[K.LEAN] += 0.02 * sin(time * 0.9)
		match act:
			"knit":
				look_to(p, f * Vector3(0.0, -0.050, -fur - 0.06), 0.85)
				p[K.HEAD] += 0.014 * sin(w) * busy
				p[K.LID] = minf(p[K.LID], 0.55)
				p[K.FACE_TIP] += 0.08 * sin(time * 0.7)
			"pull":
				var up := keys([0.2, 0.0, 0.75, 1.0, 0.95, 0.93, 1.1, 1.0, 1.75, 0.0], t)
				p[K.LEAN] -= 0.13 * up
				p[K.TWIST] += 0.12 * up
				p[K.FACE_X] = 0.55 * up
				p[K.HEAD] -= 0.20 * up
				p[K.EYE_X] = 0.6 * up
				p[K.EYE_Y] = -0.4 * up
			"show":
				# Holds it up and is pleased with it, from the left and from the right.
				var up := keys([0.2, 0.0, 0.8, 1.0, 2.9, 1.0, 3.5, 0.0], t)
				p[K.HIP_PITCH] += 0.06 * up
				p[K.CHEST] += 0.06 * up
				p[K.HEAD] += 0.04 * up
				p[K.FACE_TIP] += keys([0.8, 0.0, 1.2, 0.24, 1.8, 0.24, 2.3, -0.22, 2.8, -0.22, 3.2, 0.0], t)
				bliss(p, keys([1.9, 0.0, 2.2, 1.0, 2.9, 1.0, 3.2, 0.0], t))
			"count":
				look_to(p, f * Vector3(-0.03 + 0.016 * _stitch(), -0.030, -fur - 0.06), 1.0)
				p[K.HEAD] -= 0.07 * absf(sin((t - 0.5) / 0.42 * PI)) * hump(0.4, 2.3, t)
				p[K.LID] = 0.40
			"rest":
				p[K.HEAD] += 0.02

	func hands() -> void:
		var size := fit()
		var w := time * TAU * 2.1
		var busy := _busy()
		var show_ := keys([0.2, 0.0, 0.8, 1.0, 2.9, 1.0, 3.5, 0.0], t) if act == "show" else 0.0
		var pull := keys([0.2, 0.0, 0.75, 1.0, 0.95, 0.93, 1.1, 1.0, 1.75, 0.0], t) if act == "pull" else 0.0
		var low := 0.030 if act == "rest" else 0.0
		var c := f * Vector3(0.0, (-0.040 - low + 0.090 * show_) * arm, -fur - 0.052 - 0.030 * show_)
		var flat := f.basis
		# The left needle keeps still; the right one dips in, round and out again.
		var a := c + flat * Vector3(-0.050 - 0.008 * show_, -0.004 + 0.003 * sin(w + 2.0) * busy, 0.004)
		var b := c + flat * Vector3(0.046 + 0.008 * show_ + 0.009 * cos(w) * busy, -0.004 + 0.012 * sin(w) * busy, 0.002 + 0.008 * cos(w) * busy)
		var turn_a := flat * ry(-0.12) * rz(-1.02 + 0.25 * show_ + 0.05 * sin(w + 2.0) * busy) * rx(-0.20)
		var turn_b := flat * ry(0.12) * rz(1.00 - 0.25 * show_ + 0.20 * sin(w + 0.6) * busy) * rx(-0.25 + 0.16 * cos(w) * busy)
		if pull > 0.0:
			b = b.lerp(f * Vector3(0.130, 0.055 * arm, -fur - 0.040), pull)
			turn_b = flat * ry(0.12) * rz(1.00 - 0.55 * pull) * rx(-0.25)
		if act == "count":
			var stitch := clampf((t - 0.5) / 0.42, 0.0, 4.0)
			var tap := absf(sin(stitch * PI)) * hump(0.3, 2.4, t)
			b += flat * Vector3(-0.012 + 0.014 * _stitch(), 0.020 * tap + 0.012, -0.008)
			turn_b = flat * rz(1.25) * rx(-0.35)
		put(NEEDLE, a, turn_a, size)
		put(NEEDLE2, b, turn_b, size)
		paw(LEFT, a + flat * Vector3(-0.004, -0.016, 0.010), flat * Vector3(0.65, 0.15, -0.75), flat * Vector3(0.45, 0.80, -0.2), flat * Vector3(-1.0, -0.75, 0.25))
		paw(RIGHT, b + flat * Vector3(0.004, -0.016, 0.010), flat * Vector3(-0.65, 0.15, -0.75), flat * Vector3(-0.45, 0.80, -0.2), flat * Vector3(1.0, -0.75, 0.25))
		# What is ready hangs from the left needle and lies over its lap.
		var hang_at := a + turn_a * Vector3(0.0, 0.055, 0.0) * size + Vector3(0.0, -0.006, 0.0)
		var swing := 0.05 * sin(w * 0.5) * busy + 0.10 * hump(0.2, 0.9, t) * float(act == "show")
		var hangs := ry(flat.get_euler().y) * rz(0.05 * sin(time * 1.7)) * rx(0.10 + swing + 0.12 * show_)
		put(CLOTH, hang_at, hangs, size)
		var hem := hang_at + hangs * Vector3(0.0, -0.090, 0.0) * size
		# The lower half bends forward where the lap or the ground is.
		var room := clampf((hem.y - 0.020) / (0.128 * size), -0.2, 1.0)
		var bent := maxf(acos(clampf(room, -1.0, 1.0)), 0.10 + swing * 1.6)
		put(CLOTH2, hem, ry(flat.get_euler().y) * rz(0.05 * sin(time * 1.7 - 0.6)) * rx(bent), size)
		var hop := 0.045 * hump(0.45, 0.80, t) * float(act == "pull") + 0.018 * hump(0.80, 1.0, t) * float(act == "pull")
		var there := ball + Vector3(-0.030 * pull + 0.006 * sin(_rolled), hop, -0.010 * pull)
		put(BALL, there, rz(_rolled) * rx(_rolled * 0.4), size)
		var from := there + Vector3(-0.010, 0.036, 0.0) * size
		var to := b + turn_b * Vector3(0.0, 0.060, 0.0) * size
		var way := to - from
		put_at(THREAD, Transform3D(frame(way, Vector3.FORWARD) * Basis.from_scale(Vector3(1.0, way.length(), lerpf(1.0, 0.1, pull))), from))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if delta > 0.0 and delta < 0.2:
			_pulled = move_toward(_pulled, 1.0 if act == "pull" and t > 0.4 and t < 0.9 else 0.0, delta * 5.0)
			_rolled += delta * (7.0 * _pulled + 0.35 * _busy())
		if act == "knit" and _busy() > 0.6:
			var w := time * 2.1
			if fposmod(w, 1.0) < fposmod(w - delta * 2.1, 1.0) and int(w) % 2 == 0:
				sound("cat_needle", -6.0, 1.0)
		elif act == "count":
			for i in 4:
				if at(0.71 + i * 0.42):
					sound("cat_needle", -6.0, 0.9 + 0.05 * i)


## Reads a thick old book with its spectacles on. It licks its paw to turn the page, laughs
## at something funny, and nods off.
class Read extends Work:
	enum { COVER, COVER2, PAGE, PAGE2, GLASSES }
	const OPEN := 0.26

	var _book := Transform3D.IDENTITY

	func _init() -> void:
		lengths = {"read": 4.6, "turn": 2.7, "laugh": 2.4, "nod": 6.2, "rest": 2.4}
		main = ["read", "turn"]
		rounds = Vector2i(3, 5)
		breaks = ["laugh", "nod"]
		still = "rest"
		waver = RIGHT

	func begin() -> void:
		take_tool("cat_book")

	func _sunk() -> float:
		return keys([0.4, 0.0, 1.9, 0.55, 2.2, 0.40, 3.6, 1.0, 4.45, 1.0, 4.62, -0.35, 5.2, 0.0], t) if act == "nod" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var there := _book.origin if _book.origin != Vector3.ZERO else f * Vector3(0.0, 0.0, -0.18)
		match act:
			"read":
				look_to(p, there + _book.basis.y * 0.05, 0.75)
				# Its eyes go along the lines, and the head a little with them.
				var line := fmod(t * 1.05, 1.0)
				var along := lerpf(-1.0, 1.0, line) if line < 0.86 else lerpf(1.0, -1.0, (line - 0.86) / 0.14)
				p[K.EYE_X] = 0.42 * along
				p[K.EYE_Y] = -0.45 - 0.08 * floorf(t * 1.05)
				p[K.FACE_X] = 0.07 * along
				p[K.FACE_TIP] += 0.06 * sin(time * 0.6)
				p[K.LID] = maxf(p[K.LID], 0.50)
			"turn":
				look_to(p, there + _book.basis.y * 0.04, 0.7)
				var lick := hump(0.25, 1.05, t)
				p[K.HEAD] += 0.12 * lick
				p[K.FACE_X] = 0.30 * keys([0.9, 0.0, 1.2, 1.0, 1.9, -0.6, 2.4, 0.0], t) + 0.10 * lick
				p[K.EYE_X] = p[K.FACE_X]
				bliss(p, 0.7 * hump(0.4, 1.0, t))
				p[K.MOUTH] = 0.30 * hump(0.45, 0.9, t)
			"laugh":
				look_to(p, there, 0.4)
				var ha := absf(sin(t * TAU * 2.4)) * hump(0.2, 2.0, t)
				p[K.CHEST] += 0.05 * ha
				p[K.HIP_Y] += 0.004 * ha
				p[K.HEAD] += 0.16 * hump(0.2, 2.1, t) + 0.05 * ha
				bliss(p, hump(0.1, 2.3, t))
				p[K.MOUTH] = 0.75 * hump(0.2, 2.0, t)
			"nod":
				var sunk := _sunk()
				look_to(p, there, 0.7)
				p[K.HEAD] -= 0.42 * sunk
				p[K.NECK] -= 0.34 * sunk
				p[K.CHEST] -= 0.08 * sunk
				p[K.FACE_TIP] += 0.16 * sunk
				doze(p, smoothstep(0.25, 0.7, sunk))
				# Awake! Nobody saw that.
				var awake := hump(4.45, 5.9, t)
				p[K.LID] = maxf(p[K.LID], awake)
				p[K.EARS] = -0.25 * hump(4.45, 5.0, t)
				p[K.FACE_X] = 0.45 * sin((t - 4.8) * 6.0) * hump(4.8, 5.9, t)
			"rest":
				p[K.HEAD] += 0.03

	func hands() -> void:
		var size := fit()
		var sunk := _sunk()
		var down := 0.030 * maxf(sunk, 0.0) + (0.020 if act == "rest" else 0.0)
		var ha := absf(sin(t * TAU * 2.4)) * hump(0.2, 2.0, t) if act == "laugh" else 0.0
		var at_ := f * Vector3(0.0, (-0.030 - down) * arm + 0.004 * ha, -fur - 0.074)
		if pose == "back":
			at_ = f * Vector3(0.0, 0.010 * arm - down, -fur - 0.120)
		var to_eye := (h.origin - at_).normalized()
		var z := (to_eye * 0.45 + f.basis.z * 0.60).normalized()
		var y := (f.basis.y - z * f.basis.y.dot(z)).normalized()
		var basis := Basis(y.cross(z), y, z) * rx(0.012 * sin(time * 1.3) + 0.22 * maxf(sunk, 0.0))
		_book = Transform3D(basis, at_)
		put(COVER, at_, basis * ry(OPEN), size)
		put(COVER2, at_, basis * ry(-OPEN), size)
		# A page: its outer half goes first, the inner one follows.
		var goes := keys([1.25, 0.0, 1.95, 1.0], t) if act == "turn" else 0.0
		var after := keys([1.36, 0.0, 2.10, 1.0], t) if act == "turn" else 0.0
		var inner := basis * ry(-lerpf(OPEN + 0.04, PI - OPEN - 0.04, after))
		var outer := basis * ry(-lerpf(OPEN + 0.04, PI - OPEN - 0.04, goes))
		var there := goes > 0.0 and after < 1.0
		var hinge := at_ + basis * Vector3(0.0, 0.0, 0.014) * size
		var edge := hinge + inner * Vector3(0.067, 0.0, 0.0) * size
		put(PAGE, hinge, inner, size if there else 0.001)
		put(PAGE2, edge, outer, size if there else 0.001)
		# It rests on the paws as on two little trays.
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			paw(k, at_ + basis * Vector3(0.076 * side, -0.106, 0.012) * size, basis * Vector3(0.10 * side, 0.30, -1.0), basis * Vector3(0.0, 1.0, 0.25), f.basis * Vector3(side, -0.9, 0.2))
		if act == "turn":
			var rest: Transform3D = cat._goal[RIGHT]
			var bow: Vector3 = cat._bow[RIGHT]
			# To the mouth, to the corner of the page, over with it, and home.
			var lips := Transform3D(frame(Vector3(0.0, -0.5, 1.0), Vector3(-0.5, 1.0, 0.0)), mouth(0.016) + Vector3(0.004, -0.012, 0.0))
			var tip := edge + outer * Vector3(0.050, -0.030, 0.0) * size
			if goes <= 0.0:
				tip = hinge + basis * ry(-OPEN) * Vector3(0.118, -0.030, 0.006) * size
			paw(RIGHT, tip, basis * Vector3(-0.7, 0.5, -0.45), basis * Vector3(-0.45, 0.0, -0.9), f.basis * Vector3(1.0, -0.5, 0.2))
			var page: Transform3D = cat._goal[RIGHT]
			var to_lips := keys([0.10, 0.0, 0.50, 1.0, 0.85, 1.0, 1.20, 0.0], t)
			var to_page := keys([0.85, 0.0, 1.20, 1.0, 2.05, 1.0, 2.50, 0.0], t)
			var where := _between(_between(rest, page, to_page), lips, to_lips)
			cat._goal[RIGHT] = where
			cat._bow[RIGHT] = bow.lerp(f.basis * Vector3(1.0, -0.4, 0.2), maxf(to_lips, to_page))
		put(GLASSES, h.origin, h.basis, 0.001 if "glasses" in cat.gear else big)

	func happen() -> void:
		if act == "turn":
			if at(0.55):
				sound("cat_sip", -14.0, 1.5)
			if at(1.40):
				sound("cat_rustle", 0.0, 1.0)


## Drinks cocoa from a mug that it holds between both paws.
class Drink extends Work:
	enum { MUG, STEAM, STEAM2, STEAM3 }

	var _mug := Vector3.ZERO

	func _init() -> void:
		lengths = {"hold": 3.2, "blow": 2.1, "sip": 2.9, "sigh": 2.4, "cheers": 2.4}
		main = ["hold", "blow", "sip", "sigh"]
		rounds = Vector2i(8, 12)
		breaks = ["cheers"]
		still = "hold"

	func begin() -> void:
		take_tool("cat_mug")

	func _up() -> float:
		match act:
			"sip": return keys([0.1, 0.0, 0.80, 1.0, 2.05, 1.0, 2.75, 0.0], t)
			"blow": return 0.55 * keys([0.0, 0.0, 0.6, 1.0, 1.6, 1.0, 2.1, 0.0], t)
		return 0.0

	func move(p: PackedFloat32Array) -> void:
		match act:
			"hold":
				p[K.FACE_X] = 0.45 * sin(time * 0.55) * (1.0 - hailing)
				p[K.HEAD] += 0.04 + 0.05 * sin(time * 0.8)
				p[K.FACE_TIP] += 0.08 * sin(time * 0.7 + 1.0)
				p[K.LID] = lerpf(1.0, 0.55, 0.5 + 0.5 * sin(time * 0.6))
				p[K.LEAN] += 0.025 * sin(time * 1.1)
			"blow":
				var up := _up() / 0.55
				look_to(p, _mug, 0.6 * up)
				p[K.NECK] -= 0.12 * up
				p[K.HEAD] += 0.03 * up
				p[K.CHEST] += 0.05 * hump(0.4, 0.9, t) - 0.07 * hump(0.8, 1.6, t)
				p[K.MOUTH] = 0.26 * hump(0.75, 1.65, t)
				p[K.LID] = lerpf(1.0, 0.45, up)
			"sip":
				var up := _up()
				# It bows to the mug, and then the head goes back with it.
				var tip := keys([0.75, 0.0, 1.35, 1.0, 1.85, 1.0, 2.2, 0.0], t)
				p[K.NECK] -= 0.16 * up * (1.0 - tip)
				p[K.HEAD] -= (0.20 - 0.40 * tip) * up
				p[K.HIP_PITCH] += 0.05 * tip
				p[K.CHEST] += 0.07 * tip
				bliss(p, smoothstep(0.55, 0.95, up))
				p[K.TAIL_HOOK] = 0.35 * up
			"sigh":
				var oh := hump(0.15, 1.7, t)
				p[K.CHEST] += 0.08 * hump(0.0, 0.7, t) - 0.10 * hump(0.6, 1.9, t)
				p[K.HEAD] += 0.12 * oh
				p[K.LEAN] += 0.05 * sin(t * 2.2)
				bliss(p, oh)
				p[K.MOUTH] = 0.34 * hump(0.45, 1.5, t)
				p[K.FACE_TIP] += 0.12 * oh
			"cheers":
				var up := keys([0.2, 0.0, 0.7, 1.0, 1.6, 1.0, 2.2, 0.0], t)
				p[K.HEAD] += 0.08 * up
				p[K.FACE_TIP] -= 0.14 * up
				p[K.LEAN] += 0.06 * up
				bliss(p, hump(0.6, 2.0, t))

	func hands() -> void:
		var size := fit()
		var up := _up()
		var tip := keys([0.75, 0.0, 1.35, 1.0, 1.85, 1.0, 2.2, 0.0], t) if act == "sip" else 0.0
		var low := f * Vector3(0.0, -0.046 * arm + 0.002 * sin(time * 1.6), -fur - 0.046)
		# Its rim comes to the lips.
		var rim := mouth(0.004)
		var tilt := f.basis * rx(0.30 * up + 0.70 * tip + 0.10)
		var high := rim - tilt * Vector3(0.0, 0.040, 0.030) * size
		_mug = low.lerp(high, up)
		if act == "cheers":
			var rise_ := keys([0.2, 0.0, 0.7, 1.0, 1.6, 1.0, 2.2, 0.0], t)
			_mug = low.lerp(f * Vector3(0.075, 0.070 * arm, -fur - 0.075), rise_)
			tilt = f.basis * rz(-0.22 * rise_)
		put(MUG, _mug, tilt * ry(0.95), size)
		var off := (0.0395 + 0.012) * size
		var one := hailing if act != "cheers" else keys([0.1, 0.0, 0.5, 1.0, 1.8, 1.0, 2.3, 0.0], t)
		paw(LEFT, _mug + tilt * Vector3(-off, -0.006, 0.0), tilt * Vector3(0.35, 0.28, -0.9), tilt * Vector3(1.0, 0.12, 0.0), f.basis * Vector3(-1.0, -0.75, 0.2))
		paw(RIGHT, _mug + tilt * Vector3(off, -0.006, 0.0), tilt * Vector3(-0.35, 0.28, -0.9), tilt * Vector3(-1.0, 0.12, 0.0), f.basis * Vector3(1.0, -0.75, 0.2))
		if act == "cheers":
			var held: Transform3D = cat._goal[LEFT]
			hang(LEFT)
			cat._goal[LEFT] = _between(held, cat._goal[LEFT], one)
		var wind := Vector3(0.0, 0.0, -0.22) * hump(0.75, 1.75, t) if act == "blow" else Vector3.ZERO
		for i in 3:
			steam(STEAM + i, i, _mug + Vector3((i - 1) * 0.013, 0.034 * size, 0.0), size * (1.0 - 0.9 * up * float(act == "sip")), f.basis * wind)

	func happen() -> void:
		match act:
			"blow":
				if at(0.75):
					sound("cat_sigh", -6.0, 1.5)
			"sip":
				if at(0.95):
					sound("cat_sip", 0.0)
				if at(1.75) or at(2.05):
					sound("cat_gulp", -6.0, 1.0)
			"sigh":
				if at(0.5):
					sound("cat_sigh", -2.0, 0.9)


## Lies on its back with its paws behind its head, one leg over the other and a stalk of grass
## in its mouth. For the grass, a deck chair or a hammock (`slope`).
class Lounge extends Work:
	enum { STRAW, BUG, WING, WING2 }

	var _bug := Vector3(0.0, 0.6, -0.3)
	var _flap := 0.0
	var _ahead := Vector3.FORWARD    # where it flies

	func _init() -> void:
		pose = "back"
		seats = ["back"]
		uses = [true, true, true, true]
		lengths = {"lie": 5.0, "scratch": 3.0, "stretch": 3.4, "nap": 7.5, "butterfly": 8.0}
		main = ["lie"]
		rounds = Vector2i(2, 3)
		breaks = ["scratch", "stretch", "nap", "butterfly"]
		still = "lie"
		waver = RIGHT

	func begin() -> void:
		take_tool("cat_straw")

	func began() -> void:
		if act == "butterfly":
			for i in 3:
				appears(BUG + i, h.origin + Vector3(0.55, 0.60, -0.40))

	func _asleep() -> float:
		return keys([0.2, 0.0, 1.6, 1.0, 6.7, 1.0, 7.3, 0.0], t) if act == "nap" else 0.0

	func move(p: PackedFloat32Array) -> void:
		p[K.CHEST] += 0.012 * sin(time * 1.6)
		p[K.BELLY] += 0.05 * sin(time * 1.6)
		match act:
			"lie":
				p[K.FACE_X] = 0.34 * sin(time * 0.5)
				p[K.FACE_TIP] += 0.10 * sin(time * 0.37)
				p[K.LID] = lerpf(1.0, 0.45, 0.5 + 0.5 * sin(time * 0.45))
			"scratch":
				bliss(p, hump(0.2, 2.8, t))
				p[K.LEAN] += 0.05 * sin(t * 12.0) * hump(0.4, 2.4, t)
				p[K.HEAD] += 0.08 * hump(0.2, 2.6, t)
			"stretch":
				var long := keys([0.1, 0.0, 1.0, 1.0, 1.9, 1.0, 2.7, 0.0], t)
				p[K.SQUASH] -= 0.13 * long
				p[K.HEAD] += 0.22 * long
				p[K.CHEST] += 0.10 * long
				p[K.MOUTH] = 1.0 * hump(0.5, 2.2, t)
				doze(p, long)
				p[K.EARS] = 0.5 * long
			"nap":
				doze(p, _asleep())
				p[K.FACE_TIP] += 0.24 * _asleep()
				p[K.HEAD] += 0.06 * _asleep()
				p[K.MOUTH] = 0.16 * maxf(0.0, sin(time * 1.6)) * _asleep()
			"butterfly":
				# It sits on its nose: now only the eyes follow it, and the head does not move at all.
				look_to(p, _bug, 0.9 - 0.8 * keys([2.8, 0.0, 3.5, 1.0, 6.1, 1.0, 7.2, 0.0], t))
				var sits := keys([3.4, 0.0, 3.7, 1.0, 6.0, 1.0, 6.2, 0.0], t)
				p[K.EYE_X] *= 1.0 - sits
				p[K.EYE_Y] = lerpf(p[K.EYE_Y], -0.75, sits)
				p[K.LID] = 1.0
				p[K.HEAD] += 0.05 * hump(3.4, 3.8, t)

	func hands() -> void:
		var stretch := keys([0.1, 0.0, 1.0, 1.0, 1.9, 1.0, 2.7, 0.0], t) if act == "stretch" else 0.0
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			# Behind the head, the elbows out to the sides.
			paw(k, h * Vector3(0.066 * side * big, -0.030, 0.082 * big), h.basis * Vector3(-0.9 * side, 0.25, 0.2), h.basis * Vector3(-0.1 * side, 0.2, -1.0), f.basis * Vector3(1.0 * side, 0.45, 0.10))
			if stretch > 0.0:
				var rest: Transform3D = cat._goal[k]
				paw(k, f * Vector3(0.080 * side, 0.215 * arm, -0.020), f.basis * Vector3(0.25 * side, 1.0, 0.0), f.basis * Vector3(0.0, 0.0, -1.0), f.basis * Vector3(side, 0.2, 0.2))
				cat._goal[k] = _between(rest, cat._goal[k], stretch)
		if act == "scratch":
			var to := keys([0.0, 0.0, 0.4, 1.0, 2.4, 1.0, 2.9, 0.0], t)
			var rub := sin(t * 24.0) * hump(0.3, 2.5, t)
			var rest: Transform3D = cat._goal[RIGHT]
			paw(RIGHT, f * Vector3(0.022, (-0.085 + 0.016 * rub) * lerpf(1.0, arm, 0.5), -fur - 0.020), f.basis * Vector3(-0.8, -0.5, 0.0), f.basis * Vector3(0.0, 0.0, 1.0), f.basis * Vector3(1.0, -0.2, -0.6))
			cat._goal[RIGHT] = _between(rest, cat._goal[RIGHT], to)
		# One leg over the other, and its foot goes up and down with a tune in its head.
		var p: PackedFloat32Array = cat._now
		var under := Vector3(p[K.FOOT_LX], p[K.FOOT_LY], p[K.FOOT_LZ])
		var toes := Basis(Vector3.RIGHT, p[K.FOOT_LT] - 1.0)
		cat.put_foot(0, under, toes * Vector3(-0.15, 0.0, -1.0), toes * Vector3(0.0, -1.0, 0.0), Vector3(-0.35, 1.0, -0.3), 1.0)
		var bob := sin(time * 3.4) * (1.0 - _asleep()) * (0.4 + 0.6 * maxf(0.0, sin(time * 0.31)))
		var over := under + Vector3(-under.x * 1.0 - 0.006, 0.128 * arm, 0.012 * arm)
		cat.put_foot(1, over, Vector3(-0.45, 0.42 + 0.40 * bob, -0.8), Vector3(-0.25, -0.75 + 0.3 * bob, -0.60), Vector3(0.75, 1.0, -0.15), 0.9)
		# The stalk goes up and down as it chews.
		var chew := sin(time * 5.0) * maxf(0.0, sin(time * 0.8)) * (1.0 - _asleep())
		var lost := keys([0.3, 0.0, 0.7, 1.0, 2.2, 1.0, 2.6, 0.0], t) if act == "stretch" else 0.0
		put(STRAW, h * (Vector3(0.017, -0.045, -0.106) * big), h.basis * ry(-0.55) * rx(0.32 + 0.16 * chew - 0.30 * _asleep()), big * (0.6 if arm < 0.8 else 1.0) * (1.0 - lost))
		_fly_about()

	## A butterfly comes, sits down on its nose for a while and is off again.
	func _fly_about() -> void:
		if act != "butterfly":
			for i in 3:
				put(BUG + i, _bug, Basis.IDENTITY, 0.001)
			return
		var nose := h * (Vector3(0.0, -0.002, -0.118) * big)
		# (From somewhere above it: not seen from the head, or it would run away from every look.)
		var from := h.origin + Vector3(0.55, 0.60, -0.40)
		var away := h.origin + Vector3(-0.60, 0.85, -0.15)
		var s := keys([0.0, 0.0, 3.4, 1.0], t)
		var g := keys([6.0, 0.0, 7.9, 1.0], t)
		var wander := Vector3(sin(t * 2.6) * 0.10, sin(t * 3.7) * 0.05, cos(t * 2.1) * 0.08)
		_bug = from.lerp(nose, s) + wander * sin(s * PI)
		if t > 6.0:
			_bug = nose.lerp(away, g) + wander * sin(g * PI)
		var sits := rise(3.15, 3.5, t) * (1.0 - rise(5.95, 6.2, t))
		_flap = lerpf(0.35 + 0.85 * sin(t * 34.0), 0.75 + 0.55 * sin(t * 3.0), sits)
		var ahead := (nose if t < 6.0 else away) - _bug
		ahead.y = 0.0
		if ahead.length() > 0.12:
			_ahead = ahead
		var flies := frame(Vector3.UP, _ahead).get_rotation_quaternion()
		var turn := Basis(flies.slerp(frame(h.basis.y.lerp(-h.basis.z, 0.5), h.basis.y).get_rotation_quaternion(), sits))
		var size := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(7.4, 7.9, t))
		put(BUG, _bug, turn, 1.4 * size)
		put(WING, _bug, turn * rz(-_flap), 1.4 * size)
		put(WING2, _bug, turn * rz(_flap), 1.4 * size)

	func happen() -> void:
		if act == "scratch" and (at(0.5) or at(1.1) or at(1.7)):
			sound("cat_rustle", -8.0, 1.3)
		if act == "stretch" and at(0.9):
			sound("cat_sigh", -4.0, 0.8)
