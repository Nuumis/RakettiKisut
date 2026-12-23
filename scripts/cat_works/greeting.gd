extends RefCounted
## Greeting and feeling: what a cat says with its paws.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"hold": return Hold.new()
		"wave": return Wave.new()
		"peek": return Peek.new()
	return null


## Holds something up that somebody gave it (hold() in walking_cat.gd): looks at it, shows it
## to everybody and is proud of it.
class Hold extends Work:
	func _init() -> void:
		lengths = {"idle": 3.4, "look": 2.8, "show": 3.4}
		main = ["idle"]
		rounds = Vector2i(1, 2)
		breaks = ["look", "show", "look"]
		still = "idle"

	func _up() -> float:
		return keys([0.1, 0.0, 0.7, 1.0, 2.6, 1.0, 3.2, 0.0], t) if act == "show" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var up := _up()
		p[K.LEAN] += 0.02 * sin(time * 1.3)
		p[K.HEAD] += 0.05
		p[K.CHEST] += 0.07 * up
		p[K.HIP_Y] += 0.004 * absf(sin(t * 4.2)) * up
		match act:
			"idle":
				p[K.FACE_X] = 0.30 * sin(time * 0.6)
				p[K.FACE_TIP] += 0.06 * sin(time * 0.43)
			"look":
				var there := (_place(LEFT) + _place(RIGHT)) * 0.5
				if not cat._held.has(2):
					there = _place(RIGHT if cat._held.has(RIGHT) else LEFT)
				look_to(p, there, hump(0.1, 2.7, t))
				p[K.FACE_TIP] += keys([0.4, 0.0, 0.9, 0.20, 1.5, 0.20, 2.0, -0.16, 2.5, 0.0], t)
				p[K.LID] = 0.85
			"show":
				p[K.FACE_TIP] += 0.12 * sin(t * 1.9) * up
				bliss(p, keys([1.1, 0.0, 1.4, 1.0, 2.3, 1.0, 2.6, 0.0], t))

	## Half the width of what is between its paws: they press on its sides.
	func _half() -> float:
		var held: Array = cat._held.get(2, [])
		if held.size() < 3:
			return 0.03
		var box: AABB = held[2]
		return clampf(minf(absf(box.position.x), absf(box.end.x)) if box.position.x < 0.0 and box.end.x > 0.0 else 0.02, 0.012, 0.085 * arm)

	func _place(k: int) -> Vector3:
		var side := -1.0 if k == LEFT else 1.0
		var up := _up()
		var sway := 0.004 * sin(time * 1.7)
		if cat._held.has(2):
			return f * Vector3((_half() + 0.013) * side, (-0.004 + 0.062 * up + sway) * arm, -fur - 0.060 - 0.016 * up)
		return f * Vector3((0.074 + 0.024 * up) * side, (0.002 + 0.066 * up + sway) * arm, -fur - 0.050 - 0.010 * up)

	func hands() -> void:
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			if cat._held.has(2):
				paw(k, _place(k), f.basis * Vector3(-0.10 * side, 0.42, -1.0), f.basis * Vector3(-side, 0.0, 0.0), f.basis * Vector3(1.0 * side, -0.9, 0.3))
			elif cat._held.has(k):
				# The sole looks ahead and the toes go round what stands in the paw.
				var lean := 0.10 * sin(time * 1.1) + 0.10 * _up()
				var up := (f.basis.y * 0.5 + Vector3.UP * 0.5).rotated(f.basis.z.normalized(), -(0.12 + lean) * side).normalized()
				var fingers := (f.basis * Vector3(-side, 0.0, -0.12))
				fingers = (fingers - up * fingers.dot(up)).normalized()
				paw(k, _place(k), fingers, up.cross(fingers) * -side, f.basis * Vector3(0.9 * side, -1.0, 0.2))
			else:
				hang(k, 0.004 * sin(time * 2.1 + k))


## Sits up and says hello: one paw goes up beside the ear and tips slowly from side to side.
class Wave extends Work:
	func _init() -> void:
		lengths = {"look": 2.4, "wave": 3.1, "both": 2.6}
		main = ["wave", "look"]
		rounds = Vector2i(4, 6)
		breaks = ["both"]
		still = "look"
		gazes = true

	func move(p: PackedFloat32Array) -> void:
		var sway := sin(time * 1.9)
		p[K.LEAN] += 0.02 * sway
		p[K.TAIL_HOOK] = 0.25 + 0.15 * sin(time * 2.3)
		match act:
			"wave":
				# Down a little first, then up, and the whole cat leans the other way.
				var up := keys([0.0, 0.0, 0.18, -0.35, 0.55, 1.12, 0.8, 1.0, 2.55, 1.0, 3.0, 0.0], t)
				p[K.LEAN] -= 0.15 * up
				p[K.HIP_X] -= 0.008 * up
				p[K.FACE_TIP] -= 0.15 * up + 0.05 * sin(t * 7.0) * up
				p[K.HEAD] += 0.12 * up
				p[K.CHEST] += 0.05 * up
				bliss(p, hump(0.7, 2.7, t))
				p[K.MOUTH] = 0.55 * hump(0.5, 1.5, t)
			"both":
				var hop := absf(sin(t * TAU * 1.15)) * hump(0.0, 2.6, t)
				p[K.HIP_Y] += 0.010 * hop
				p[K.CHEST] += 0.10 * hop
				p[K.HEAD] += 0.12
				p[K.MOUTH] = 0.8 * hump(0.2, 2.2, t)
				bliss(p, hump(0.3, 2.3, t))

	func hands() -> void:
		hang(LEFT, 0.004 * sin(time * 2.1))
		match act:
			"wave":
				wave(RIGHT, t)
			"both":
				wave(RIGHT, t * 1.15 + 0.1)
				wave(LEFT, t * 1.15 + 0.3)
			_:
				hang(RIGHT, 0.004 * sin(time * 2.1 + 0.8))


## Looks over an edge: a wall, the side of a box or a boat, a counter. A paw on either side and
## the chin between them. When somebody comes it hides, so that only its ears are to be seen,
## waits, looks whether she is still there, and jumps up: there you are!
class Peek extends Work:
	var _found := false     # it hides because of somebody
	var _side := 1.0        # to which side it tips its head

	func _init() -> void:
		pose = "peek"
		seats = ["peek"]
		lengths = {"idle": 3.4, "look": 4.6, "chin": 5.2, "drum": 2.7, "hide": 4.3}
		main = ["look", "idle"]
		rounds = Vector2i(2, 4)
		breaks = ["chin", "drum", "hide", "chin"]

	func began() -> void:
		_side = 1.0 if dice.randf() < 0.5 else -1.0

	## How far it has gone down behind the edge: 0 not at all, 1 so far that its eyes are hidden.
	func _down() -> float:
		match act:
			"hide":
				return keys([0.02, 0.0, 0.14, -0.10, 0.36, 1.05, 0.55, 1.0, 1.75, 1.0, 2.35, 0.42, 3.10, 0.42, 3.24, 0.52], t) \
						if t < 3.24 else lerpf(0.52, 0.0, pop(3.24, 0.42, t))
			"chin":
				return 0.13 * keys([0.1, 0.0, 0.8, 1.0, 4.5, 1.0, 5.1, 0.0], t)
		return -0.02 * sin(time * 1.4)

	func move(p: PackedFloat32Array) -> void:
		_sink(p, _down())
		p[K.EARS] += 0.06 * sin(time * 0.9)
		match act:
			"idle":
				p[K.FACE_TIP] += 0.07 * sin(time * 0.5)
			"look":
				# The eyes go first, then the head, then the whole cat a little.
				var eyes := keys([0.2, 0.0, 0.5, -1.0, 1.7, -1.0, 2.0, 1.0, 3.5, 1.0, 3.9, 0.0], t)
				var head := keys([0.4, 0.0, 1.0, -1.0, 1.8, -1.0, 2.6, 1.0, 3.6, 1.0, 4.4, 0.0], t)
				p[K.EYE_X] = 0.75 * eyes
				p[K.FACE_X] = 0.72 * head
				p[K.FACE_TIP] += 0.09 * head
				p[K.LEAN] += 0.05 * head
				p[K.HIP_X] += 0.010 * head
			"chin":
				# The chin comes to lie on the edge. How long it takes until something happens ...
				var lies := keys([0.2, 0.0, 1.0, 1.0, 4.4, 1.0, 5.0, 0.0], t)
				p[K.FACE_TIP] += 0.20 * lies * _side
				p[K.LID] = lerpf(p[K.LID], 0.45, lies)
				p[K.EYE_X] = 0.6 * keys([1.4, 0.0, 1.7, 1.0, 2.6, 1.0, 2.9, -0.6, 3.6, -0.6, 3.9, 0.0], t)
				bliss(p, hump(3.4, 4.7, t))
				p[K.HIP_Y] += 0.004 * hump(1.9, 3.3, t)
			"drum":
				look_to(p, _edge(RIGHT) + Vector3(0.0, 0.02, 0.0), 0.75 * keys([0.1, 0.0, 0.5, 1.0, 1.9, 1.0, 2.5, 0.0], t))
				p[K.FACE_TIP] += 0.10 * hump(0.2, 2.4, t)
			"hide":
				# Eyes wide, down it goes, the ears flat; they come up first and listen.
				var hidden := rise(0.10, 0.32, t) * (1.0 - rise(1.75, 2.2, t))
				p[K.EARS] += 0.55 * keys([0.12, 0.0, 0.36, 1.0, 0.75, 0.2, 1.0, -0.2], t) * (1.0 - rise(3.2, 3.4, t))
				p[K.LID] = maxf(p[K.LID], 1.05)
				p[K.HEAD] += 0.10 * hidden
				p[K.EYE_X] = 0.85 * keys([2.35, 0.0, 2.5, -1.0, 2.68, -1.0, 2.8, 1.0, 2.98, 1.0, 3.1, 0.0], t)
				p[K.FACE_TIP] += 0.12 * keys([2.35, 0.0, 2.55, -1.0, 2.75, -1.0, 2.95, 1.0, 3.15, 0.0], t)
				var there := keys([3.26, 0.0, 3.42, 1.0, 3.75, 1.0, 4.2, 0.0], t)
				p[K.HEAD] += 0.16 * there
				p[K.MOUTH] = 0.8 * there
				bliss(p, keys([3.4, 0.0, 3.55, 1.0, 3.95, 1.0, 4.2, 0.0], t))

	## It goes down behind the edge as a cat does: the rump first, then the back lies down too, and
	## it draws its nose back. The hind feet stay on the ground.
	func _sink(p: PackedFloat32Array, down: float) -> void:
		var back := 0.080 * big * rise(0.0, 0.32, down) if act == "hide" else 0.0
		var tip := -0.36 * maxf(down, 0.0)
		var turned := rx(p[K.HIP_PITCH])
		var to := Vector3.ZERO      # from the hips to the neck
		for i: int in [1, 2, 3, Bone.NECK]:
			to += turned * cat._offsets[i]
			if i < 4:
				turned = turned * rx(p[K.SPINE - 1 + i])
		var moved := rx(tip) * to - to
		p[K.HIP_PITCH] += tip
		p[K.HIP_Y] -= 0.158 * big * down + moved.y
		p[K.HIP_Z] += back - moved.z
		p[K.TAIL_UP] += 0.30 * down
		for k in 2:
			p[K.HAND_LZ + (2 + k) * 4] += (back - moved.z) * 0.8

	## Where a paw lies on the edge.
	func _edge(k: int) -> Vector3:
		return Vector3(0.112 * big * (-1.0 if k == LEFT else 1.0), 0.0, 0.004)

	func hands() -> void:
		for k in 2:
			var side := -1.0 if k == LEFT else 1.0
			var at := _edge(k)
			var bent := 0.35
			if act == "drum" and k == RIGHT:
				var up := maxf(0.0, sin((t - 0.45) * TAU * 1.9)) * rise(0.4, 0.5, t) * (1.0 - rise(1.95, 2.05, t))
				at.y += 0.034 * up * arm
				bent -= 0.5 * up
			# When it hides, its paws slip off the edge, and one after the other comes back.
			var later := 0.0 if k == LEFT else 0.13
			var off := 0.0
			if act == "hide":
				off = keys([0.18, 0.0, 0.34, 1.0], t) if t < 2.6 else 1.0 - pop(3.30 + later, 0.26, t)
				at += Vector3(-0.020 * side, 0.0, 0.0) * off + Vector3(0.0, 0.045 * hump(3.28 + later, 3.54 + later, t), 0.0)
			at = at.lerp(Vector3(at.x * 0.8, -0.150 * big, 0.055), off)
			paw(k, at, Vector3(-0.12 * side, -bent, -1.0), Vector3(0.0, -1.0, bent), Vector3(0.8 * side, -0.9, 0.5), 1.0)

	## Hello: it hides, and there it is again.
	func hello(_seconds: float) -> void:
		if act != "hide" and _paused <= 0.0:
			_found = true
			go("hide", 0.12)

	func happen() -> void:
		match act:
			"drum":
				for i in 3:
					if at(0.98 + i / 1.9):
						sound("cat_dab", -3.0, 0.80 + 0.05 * i)
			"hide":
				if at(0.16):
					sound("cat_toss", -10.0, 1.5)
				if at(3.46) or at(3.59):
					sound("cat_dab", -5.0, 0.75)
				if at(3.44) and _found:
					_found = false
					Sfx.play("meow", -12.0, 1.35)
