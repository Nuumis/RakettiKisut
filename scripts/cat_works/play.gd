extends RefCounted
## Play: throwing.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"throw": return Throw.new()
	return null


## Throws under-arm: weighs the thing in its paw, swings back, lets go and looks after it.
## With throw_to() in walking_cat.gd it throws something of yours to a place of yours.
class Throw extends Work:
	enum { BALL, STICK, STONE }
	const LETS_GO := 0.92   # when it leaves the paw, in seconds from the beginning of the swing

	## Which of its own things it throws: "ball", "stick" or "stone" (tool_colors["thing"]).
	var own := BALL
	var _at := Vector3.ZERO      # the thing on its way, seen from the cat
	var _go := Vector3.ZERO
	var _spin := 0.0
	var _away := 9.0             # seconds since it left the paw
	var _lies := 1.0             # how long it has lain on the ground; after a second it is gone
	var _got := false            # whether it has something in its paw
	# Throwing something for a game.
	var aims: Array = []         # [place in the world, thing, seconds, done], one after the other
	var _aim: Array = []
	var _from := Vector3.ZERO
	## Called when the thing of a game has just left its paw.
	var lets_go := Callable()
	var _coming: Node3D          # what it is about to catch, and in how many seconds
	var _comes_in := 0.0
	var _has: Node3D             # what it has caught

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"ready": 1.5, "swing": 1.75, "watch": 2.0, "glad": 1.6, "shrug": 1.5, "wait": 2.5, "catch": 1.5}
		main = ["ready", "swing", "watch"]
		rounds = Vector2i(5, 6)
		breaks = ["glad", "shrug"]
		still = "wait"
		waver = LEFT
		home = Vector3(0.09, 0.22, 0.13)

	func begin() -> void:
		take_tool("cat_throwing")
		own = {"stick": STICK, "stone": STONE}.get(cat.tool_kind, BALL)

	func next() -> String:
		if act == "swing":
			return "watch"
		if act == "catch":
			_coming = null
			return "swing" if not aims.is_empty() else "wait"
		if act == "watch":
			if not cat.on_throw.is_null():
				return "wait"
			return ["glad", "glad", "shrug"][dice.randi() % 3]
		if act == "ready":
			return "swing"
		return "ready" if cat.on_throw.is_null() or not aims.is_empty() else "wait"

	func began() -> void:
		if act == "swing":
			_aim = aims.pop_front() if not aims.is_empty() else []
			_has = null
		elif act == "ready" or act == "wait" and _lies >= 1.0:
			# (In a game it only has what was thrown to it.)
			var has: bool = cat.on_throw.is_null() or _has != null or not aims.is_empty()
			if has and not _got:
				appears(own, home)
			_got = has
			_lies = 1.0

	## Where it holds its paws to catch something, seen from the cat.
	func catch_at() -> Vector3:
		return Vector3(0.0, 0.395 * lerpf(1.0, arm, 0.8), -0.185)

	## Something comes flying and is there in `seconds`: it lifts both paws and catches it.
	func catch(thing: Node3D, seconds: float) -> void:
		_coming = thing
		_comes_in = seconds
		go("catch", 0.25)
		long = seconds + 1.1

	## Where the throwing paw is, from the shoulder, in arm's lengths.
	func _swing(s: float) -> Vector3:
		var x := flow([0.0, 0.10, 0.45, 0.42, 0.72, 0.40, 0.92, 0.16, 1.15, -0.10, 1.75, 0.0], s)
		var y := flow([0.0, -0.42, 0.24, -0.88, 0.52, -0.62, 0.66, -0.78, 0.80, -0.92, 0.92, -0.42, 1.12, 0.55, 1.30, 0.62, 1.75, -0.35], s)
		var z := flow([0.0, -0.80, 0.24, -0.10, 0.52, 0.78, 0.66, 0.60, 0.80, -0.25, 0.92, -0.95, 1.12, -0.80, 1.30, -0.70, 1.75, -0.60], s)
		return Vector3(x, y, z)

	func move(p: PackedFloat32Array) -> void:
		match act:
			"ready", "wait":
				var weigh := sin(t * 6.2) * hump(0.1, 1.4, t)
				p[K.HIP_X] = 0.010 * sin(t * 3.0)
				p[K.HIP_Y] -= 0.006 * weigh
				look_to(p, Vector3(0.0, 0.25, -2.4), rise(0.4, 0.9, t))
				if t < 0.6 and _got:
					look_to(p, cat.paw_now(RIGHT).origin, 1.0 - rise(0.3, 0.6, t))
				p[K.LID] = lerpf(p[K.LID], 0.62, rise(0.6, 1.0, t))
			"swing":
				var coil := flow([0.0, 0.0, 0.50, 1.0, 0.70, 0.95, 0.95, -0.55, 1.15, -0.75, 1.75, 0.0], t)
				p[K.TWIST] += 0.42 * coil
				p[K.HIP_TURN] = 0.16 * coil
				p[K.HIP_PITCH] -= 0.16 * hump(0.15, 0.85, t) - 0.10 * hump(0.85, 1.7, t)
				p[K.HIP_Y] += flow([0.0, 0.0, 0.50, -0.034, 0.74, -0.034, 0.96, 0.024, 1.15, 0.016, 1.75, 0.0], t)
				p[K.HIP_Z] += flow([0.0, 0.0, 0.50, 0.022, 0.74, 0.016, 0.98, -0.022, 1.75, 0.0], t)
				look_to(p, Vector3(0.0, 0.25, -2.4).lerp(_at, rise(LETS_GO, LETS_GO + 0.24, t)), 0.9)
				p[K.LID] = lerpf(p[K.LID], 0.62, 1.0 - rise(0.8, 0.95, t))
				p[K.EARS] = 0.30 * hump(0.2, 1.0, t)
			"catch":
				var there := long - 1.1
				var ball: Vector3 = cat.to_local(_coming.global_position) if is_instance_valid(_coming) else catch_at()
				look_to(p, ball, 1.0)
				p[K.LID] = 1.0
				# Up to meet it, and the whole cat gives way when it comes.
				var up := keys([0.0, 0.0, there * 0.7, 1.0, there, 1.0, there + 0.25, -0.8, there + 0.8, 0.0], t)
				p[K.HIP_Y] += 0.016 * up
				p[K.CHEST] += 0.08 * maxf(up, 0.0)
				p[K.HIP_PITCH] += 0.10 * hump(there, there + 0.7, t)
				bliss(p, keys([there + 0.2, 0.0, there + 0.4, 1.0, long - 0.2, 1.0, long, 0.0], t))
				p[K.MOUTH] = 0.5 * hump(there + 0.1, long, t)
			"watch":
				look_to(p, _at, 1.0)
				p[K.CHEST] += 0.06
				p[K.LEAN] += 0.05 * sin(t * 2.0)
			"glad":
				var hop := absf(sin(t * TAU * 0.95)) * hump(0.0, 1.6, t)
				p[K.HIP_Y] += 0.022 * hop
				p[K.HEAD] += 0.12
				bliss(p, hump(0.1, 1.5, t))
				p[K.MOUTH] = 0.6 * hump(0.1, 1.2, t)
			"shrug":
				var up := hump(0.1, 1.3, t)
				p[K.FACE_TIP] += 0.26 * up
				p[K.CHEST] += 0.05 * up
				p[K.EARS] = 0.4 * up
				p[K.LID] = lerpf(1.0, 0.55, up)

	func hands() -> void:
		var size := fit()
		var side := f.basis * Vector3(1.0, -0.4, 0.5)
		hang(LEFT)
		var s := t if act == "swing" else (1.75 if act in ["watch"] else 0.0)
		var shoulder: Vector3 = cat._places[Bone.ARM_R]
		var reach := _swing(s) * 0.190 * arm
		var at_ := shoulder + Basis(Vector3.UP, f.basis.get_euler().y * 0.0) * reach
		match act:
			"ready", "wait" when _got:
				# Weighs it in its paw.
				at_ += Vector3(0.0, 0.012 * absf(sin(t * 6.2)) * hump(0.1, 1.4, t), 0.0)
				paw(RIGHT, at_, Vector3(-0.25, 0.10, -1.0), Vector3(0.0, 1.0, -0.1), side)
			"swing":
				# The arm swings like a pendulum, and the sole looks to where it will swing.
				var arm_way := (at_ - shoulder).normalized()
				paw(RIGHT, at_, arm_way + Vector3(0.0, 0.10, 0.0), Vector3.RIGHT.cross(arm_way) + Vector3(0.0, 0.25, -0.35), side)
				# The other paw keeps the balance.
				var out := hump(0.1, 1.5, t)
				var rest: Transform3D = cat._goal[LEFT]
				paw(LEFT, f * Vector3(-0.150 * arm, -0.010, -0.110), f.basis * Vector3(-0.7, 0.1, -0.7), Vector3(0.0, -1.0, 0.0), f.basis * Vector3(-1.0, -0.5, 0.3))
				cat._goal[LEFT] = _between(rest, cat._goal[LEFT], out)
			"catch":
				var there := long - 1.1
				var open := keys([0.0, 0.0, there * 0.6, 1.0, there - 0.04, 1.0, there + 0.03, 0.0], t)
				var give := keys([there, 0.0, there + 0.16, 1.0, there + 0.7, 0.6], t)
				var c := catch_at() + Vector3(0.0, -0.045 * give, 0.030 * give)
				for k in 2:
					var q := -1.0 if k == LEFT else 1.0
					var rest: Transform3D = cat._goal[k]
					paw(k, c + Vector3(q * (0.058 + 0.030 * open), -0.010, 0.0), Vector3(-0.35 * q, 0.55, -0.8), Vector3(-q, 0.10, -0.20), f.basis * Vector3(q, -0.6, 0.2))
					if t < 0.3:
						cat._goal[k] = _between(rest, cat._goal[k], rise(0.0, 0.3, t)) if k == LEFT else cat._goal[k]
				if t >= there and is_instance_valid(_coming):
					_has = _coming
					_got = true
					_has.global_transform = cat.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.5 * give), c)
			"glad":
				var up := keys([0.0, 0.0, 0.25, 1.0, 1.25, 1.0, 1.6, 0.0], t)
				for k in 2:
					var q := -1.0 if k == LEFT else 1.0
					hang(k)
					var rest: Transform3D = cat._goal[k]
					paw(k, f * Vector3(0.105 * q, 0.125 * arm, -0.085), f.basis * Vector3(0.2 * q, 1.0, -0.1), f.basis * Vector3(-0.2 * q, 0.0, -1.0), f.basis * Vector3(q, -0.5, 0.2))
					cat._goal[k] = _between(rest, cat._goal[k], up)
			"shrug":
				var up := hump(0.0, 1.4, t)
				for k in 2:
					var q := -1.0 if k == LEFT else 1.0
					hang(k)
					var rest: Transform3D = cat._goal[k]
					paw(k, f * Vector3(0.135 * q * arm, 0.0, -fur - 0.045), f.basis * Vector3(0.75 * q, 0.1, -0.7), Vector3(0.0, 1.0, 0.0), f.basis * Vector3(q, -1.0, 0.2))
					cat._goal[k] = _between(rest, cat._goal[k], up)
			_:
				hang(RIGHT)
		for i in 3:
			put(i, Vector3.ZERO, Basis.IDENTITY, 0.001)
		var held: bool = _got and (act in ["ready", "wait"] or act == "swing")
		var in_paw: Transform3D = cat._goal[RIGHT] * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.016 - _thick() * size, -0.018))
		if held:
			_from = in_paw.origin
			var stand := in_paw.basis * (rx(PI * 0.5) * rz(PI * 0.5) if own == STICK else Basis.IDENTITY)
			_place(Transform3D(stand, in_paw.origin), size)
		elif _aim.is_empty():
			_place(Transform3D(rx(_spin) * (rz(PI * 0.5) if own == STICK else Basis.IDENTITY), _at), size * (1.0 - smoothstep(0.75, 1.0, _lies)))

	func _thick() -> float:
		return [0.040, 0.018, 0.012][own]

	func _place(where: Transform3D, size: float) -> void:
		if not _aim.is_empty() or not aims.is_empty() or _has != null:
			var thing: Node3D = _aim[1] if not _aim.is_empty() else (aims[0][1] if not aims.is_empty() else _has)
			if thing != null and is_instance_valid(thing):
				thing.global_transform = cat.global_transform * where
				return
		if not cat.on_throw.is_null():
			return  # (it plays with a thing of somebody else, and does not have it now)
		put(own, where.origin, where.basis, size)

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		if act == "swing" and at(0.62):
			sound("cat_toss", 0.0, 0.9)
		if act == "swing" and at(LETS_GO):
			_got = false
			_away = 0.0
			_lies = 0.0
			_at = _from
			_spin = 0.0
			_go = Vector3(dice.randf_range(-0.10, 0.10), 2.05, -2.35) * lerpf(1.0, arm, 0.5)
			if not _aim.is_empty():
				_fly()
				if lets_go.is_valid():
					lets_go.call()
			if not cat.on_throw.is_null():
				cat.on_throw.call()
		if _away < 8.0 and delta > 0.0 and delta < 0.2 and not (act == "swing" and t < LETS_GO):
			_away += delta
			if not _aim.is_empty():
				return
			var low := _thick() * fit()
			_go.y -= 5.2 * delta
			_at += _go * delta
			_spin += _go.z * delta * (9.0 if own == STICK else 22.0)
			if _at.y < low and _go.y < 0.0:
				_at.y = low
				if _go.y < -0.35:
					sound("cat_thud", -3.0, 1.0)
				_go = Vector3(_go.x * 0.6, -_go.y * (0.45 if own == BALL else 0.22), _go.z * 0.62)
				if absf(_go.y) < 0.2:
					_go.y = 0.0
			if _go.length() < 0.35:
				_lies += delta

	## The thing of a game flies to its place in a fine bow.
	func _fly() -> void:
		var aim := _aim
		var thing: Node3D = aim[1]
		if thing == null or not is_instance_valid(thing):
			return
		var from: Vector3 = cat.global_transform * _from
		var to: Vector3 = aim[0]
		var up: Vector3 = cat.global_basis.y.normalized()
		var seconds: float = aim[2]
		var turned := thing.global_basis
		var way := thing.create_tween()
		way.tween_method(func(s: float) -> void:
			if is_instance_valid(thing):
				var where := from.lerp(to, s) + up * 1.3 * seconds * seconds * 4.0 * s * (1.0 - s) * 0.95
				_at = cat.to_local(where)
				thing.global_transform = Transform3D(turned.rotated(turned.x.normalized(), -s * TAU * 1.5), where), 0.0, 1.0, seconds)
		var done: Callable = aim[3]
		way.tween_callback(func() -> void:
			if done.is_valid():
				done.call())
