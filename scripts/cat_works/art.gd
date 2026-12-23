extends RefCounted
## Art and music.

const Work := preload("res://scripts/cat_works/work.gd")


static func make(what: String) -> Work:
	match what:
		"paint": return Paint.new()
		"accordion": return Accordion.new()
	return null


## Paints a fish at an easel that stands before it to its right, step by step: the water, the
## fish, its fins, its eye, the weeds. Then it looks at it for a while and takes a new sheet.
class Paint extends Work:
	enum { EASEL, CANVAS, WATER, FISH, FINS, EYE, WEEDS, BRUSH, DROP, PALETTE }
	## Where the easel stands, seen from the cat, and which way its picture looks.
	const AT := Vector3(0.315, 0.0, -0.130)
	const FACES := Vector3(-0.80, 0.0, -0.36)
	const BACK := 0.157   # how far the canvas leans back
	## Where the brush goes for each part of the picture.
	const SPOTS := [Vector3(-0.09, 0.06, 0.0), Vector3(-0.03, 0.0, 0.0), Vector3(0.08, 0.02, 0.0), Vector3(-0.05, 0.02, 0.0), Vector3(-0.11, -0.07, 0.0)]

	var done := 0            # how many parts of the picture are ready
	var _grow := 0.0         # how far the next one is
	var _spin := 0.0
	var _part := 0           # which part of the picture it paints in this act
	var _sheet := Transform3D.IDENTITY
	var _tip := Vector3.ZERO

	func _init() -> void:
		pose = "standing"
		seats = []
		lengths = {"mix": 1.7, "dab": 2.5, "look": 3.2, "proud": 3.6, "new": 1.8, "rest": 2.6}
		main = ["mix", "dab"]
		still = "rest"
		waver = RIGHT
		keeps = [BRUSH, DROP]
		home = Vector3(0.06, 0.18, 0.08)

	func begin() -> void:
		take_tool("cat_easel")
		done = dice.randi() % 4

	func next() -> String:
		match act:
			"mix": return "dab"
			"dab":
				if done >= 5:
					return "proud"
				return "look" if dice.randf() < 0.45 else "mix"
			"proud": return "new"
		return "mix"

	func began() -> void:
		_grow = 0.0
		_part = clampi(done, 0, 4)
		if act == "mix":
			_mix_time = 0.5  # (a long way round, from the picture to the paints)

	func _grown() -> float:
		return clampf(lerpf(1.0, arm, 0.70), 0.62, 1.08)

	func move(p: PackedFloat32Array) -> void:
		p[K.TURN] = 0.72
		p[K.TAIL_YAW] += 0.3
		var eye := _sheet.origin
		match act:
			"mix":
				look_to(p, _tip, 0.9)
				p[K.FACE_TIP] -= 0.08
				p[K.LID] = minf(p[K.LID], 0.6)
			"dab":
				look_to(p, _tip, 0.85)
				var go_ := keys([0.0, 0.0, 0.5, 1.0, 2.0, 1.0, 2.5, 0.0], t)
				p[K.HIP_PITCH] -= 0.09 * go_
				p[K.HIP_Z] -= 0.010 * go_
				p[K.TWIST] -= 0.16 * go_
				p[K.LID] = lerpf(1.0, 0.66, go_)
				p[K.FACE_TIP] += 0.07 * sin(t * 2.5) * go_
			"look", "proud":
				# Leans back, tips its head, measures with the brush and one eye.
				var back := keys([0.0, 0.0, 0.6, 1.0, long - 0.6, 1.0, long, 0.0], t)
				p[K.HIP_Z] += 0.026 * back
				p[K.HIP_PITCH] += 0.10 * back
				p[K.CHEST] += 0.05 * back
				look_to(p, eye, 1.0)
				p[K.FACE_TIP] += keys([0.5, 0.0, 0.9, 0.28, 1.6, 0.28, 2.1, -0.24, 2.7, -0.24, 3.1, 0.0], t)
				if act == "proud":
					bliss(p, keys([1.6, 0.0, 1.9, 1.0, 3.2, 1.0, 3.5, 0.0], t))
					p[K.HIP_Y] += 0.010 * absf(sin(t * 7.0)) * hump(1.6, 3.4, t)
					p[K.MOUTH] = 0.45 * hump(1.8, 2.8, t)
				else:
					p[K.LID] = lerpf(1.0, 0.45, hump(0.8, 2.6, t))
			"new":
				look_to(p, eye, 0.9)
				p[K.HEAD] += 0.10 * hump(0.3, 1.2, t)
			"rest":
				p[K.HEAD] += 0.02

	func hands() -> void:
		var size := _grown()
		var way := FACES.normalized()
		var stand := frame(Vector3.UP, -way)
		var at_ := Vector3(AT.x, 0.0, AT.z) * lerpf(1.0, size, 0.8)
		put(EASEL, at_, stand, size)
		# The canvas leans on the easel; a new one turns up from behind.
		var flip := keys([0.15, 0.0, 1.15, 1.0], t) if act == "new" else 0.0
		_sheet = Transform3D(stand * rx(-BACK) * ry(flip * TAU), at_ + stand * Vector3(0.0, 0.446, -0.012) * size)
		put(CANVAS, _sheet.origin + Vector3(0.0, 0.05 * hump(0.1, 1.2, t) * float(act == "new"), 0.0), _sheet.basis, size)
		_sheet.origin = parts[CANVAS].origin
		var blank := act == "new" and flip > 0.25
		for i in 5:
			var full := 1.0 if i < done else 0.001
			if act == "dab" and i == done:
				full = clampf(_grow, 0.001, 1.0)
			if blank:
				full = 0.001
			put(WATER + i, _sheet * (Vector3(0.0, 0.0, 0.0092 + 0.0010 * i) * size), _sheet.basis, size * full)
		# The palette lies on the left paw.
		var plate := f * Vector3(-0.075, -0.056 * arm, -fur - 0.045)
		var flat := f.basis * rz(0.32) * rx(0.30)
		put(PALETTE, plate, flat * ry(0.3), size * 0.95)
		paw(LEFT, plate + flat * Vector3(0.010, -0.020, 0.018), flat * Vector3(0.0, 0.10, -1.0), flat * Vector3(0.0, 1.0, 0.0), f.basis * Vector3(-1.0, -1.0, 0.2))
		# The brush. Those with short arms have a long one.
		var long_ := lerpf(size, 1.0, 0.7) if size < 1.0 else size
		var ready := f * Vector3(0.082, 0.004 * arm, -fur - 0.058)
		var aim := f.basis * Vector3(-0.15, 0.80, -0.55)
		var grip_ := ready
		match act:
			"mix":
				var over := keys([0.0, 0.0, 0.45, 1.0, 1.3, 1.0, 1.7, 0.0], t)
				var stir := Vector3(sin(t * 11.0) * 0.014, 0.0, cos(t * 11.0) * 0.012) * hump(0.35, 1.4, t)
				var to := plate + flat * (Vector3([-0.05, -0.04, 0.0, 0.04, 0.06][_part], 0.012, -0.02) + stir) * size
				aim = aim.lerp(f.basis * Vector3(-0.62, -0.45, -0.30), over)
				grip_ = ready.lerp(to - aim.normalized() * 0.110 * long_, over)
			"dab":
				var spot: Vector3 = SPOTS[_part]
				var go_ := keys([0.0, 0.0, 0.5, 1.0, 2.0, 1.0, 2.5, 0.0], t)
				# Little strokes, and between them the brush comes off the canvas.
				var stroke := Vector3(sin(t * 8.4) * 0.040, cos(t * 5.1) * 0.026, 0.0)
				var off := 0.016 * maxf(0.0, sin(t * 8.4 + 1.2))
				var to := _sheet * ((spot + stroke + Vector3(0.0, 0.0, 0.010 + off)) * size)
				aim = aim.lerp((to - f * Vector3(0.05, -0.02, -0.08)).normalized(), go_)
				grip_ = ready.lerp(to - aim.normalized() * 0.118 * long_, go_)
			"look":
				var up := keys([0.5, 0.0, 1.0, 1.0, 2.2, 1.0, 2.8, 0.0], t)
				aim = aim.lerp(Vector3.UP, up)
				grip_ = ready.lerp(f * Vector3(0.045, 0.075 * arm, -fur - 0.085), up)
			"proud":
				aim = aim.lerp(f.basis * Vector3(0.6, 1.0, 0.0), hump(0.3, 3.2, t))
		# It takes the brush off the canvas before it waves with it.
		grip_ = grip_.lerp(ready, smoothstep(0.0, 0.8, hailing))
		aim = aim.lerp(f.basis * Vector3(0.40, 0.80, -0.45), smoothstep(0.0, 0.8, hailing)).normalized()
		grip_ = near(RIGHT, grip_)
		put(BRUSH, grip_, frame(aim, f.basis.z * -1.0), long_)
		_tip = grip_ + aim * 0.114 * long_
		put(DROP, _tip, frame(aim, f.basis.z * -1.0), long_)
		var fingers := (aim.cross(f.basis * Vector3(1.0, 0.0, 0.25))).normalized()
		if fingers.dot(f.basis.z) > 0.0:
			fingers = -fingers
		paw(RIGHT, grip_ + f.basis * Vector3(0.012, -0.010, 0.012), fingers + aim * 0.5, f.basis * Vector3(-0.9, 0.1, -0.35), f.basis * Vector3(1.0, -0.8, 0.2))

	func happen() -> void:
		if act == "dab":
			if t > 0.55:
				_grow = keys([0.55, 0.0, 0.75, 0.35, 1.1, 0.40, 1.3, 0.75, 1.6, 0.80, 1.85, 1.0], t)
			for i in 3:
				if at(0.62 + i * 0.5):
					sound("cat_dab", -4.0, 1.0 + 0.1 * i)
			if at(2.3):
				done += 1
		elif act == "mix":
			if at(0.7):
				sound("cat_dab", -10.0, 0.8)
		elif act == "new":
			if at(0.15):
				sound("cat_rustle", -2.0, 0.8)
			if at(1.2):
				done = 0
				sound("cat_knock", -6.0, 1.2)


## Plays the accordion: a slow waltz of its own, and then a good long rest. With `beat` it
## plays to the music of others and only moves with it.
class Accordion extends Work:
	enum { LEFT_BOX, RIGHT_BOX, FOLD, NOTE = 9, NOTE2, NOTE3 }
	const BEAT := 0.50
	## The melody: how many beats, how many half tones from A. And under each bar its bass.
	const TUNE := [[2, 7], [1, 3], [2, 5], [1, 8], [1, 5], [1, 2], [1, -2], [3, 3], [1, 0], [1, 3], [1, 8], [1, 7], [1, 5], [1, 3], [2, 2], [1, -1], [3, 0]]
	const BASS := [0, 5, -2, 3, -4, 5, -5, 0]

	var _note := -1          # which one of the melody sounds
	var _step := -1          # which beat
	var _starts := PackedFloat32Array()
	var _press := 0.0
	var _high := 0.0         # how high up on the keys its paw is, and where it goes
	var _high_to := 0.0
	var _wind := 0.5

	func _init() -> void:
		lengths = {"play": 12.6, "rest": 7.0, "bow": 2.4}
		main = ["play", "rest"]
		rounds = Vector2i(20, 30)
		still = "rest"
		waver = RIGHT
		var from := 0.0
		for note: Array in TUNE:
			_starts.append(from)
			from += note[0]

	func begin() -> void:
		take_tool("cat_accordion")

	func began() -> void:
		_note = -1
		_step = -1
		if act == "play" and cat.beat <= 0.0:
			long = 24.6 * BEAT

	func next() -> String:
		if cat.beat > 0.0:
			return "play"
		return "rest" if act == "play" else "play"

	## The band begins, or rests.
	func fall_in(on: bool) -> void:
		go("play" if on else "rest", 0.8)

	func _long_beat() -> float:
		return cat.beat if cat.beat > 0.0 else BEAT

	## Beats since the tune began.
	func _where() -> float:
		return (time if cat.beat > 0.0 else t) / _long_beat()

	func _playing() -> float:
		return keys([0.0, 0.0, 0.5, 1.0, long - 0.9, 1.0, long - 0.2, 0.0], t) if act == "play" else 0.0

	func move(p: PackedFloat32Array) -> void:
		var on := _playing()
		var bar := _where() / 3.0
		var sway := sin(bar * PI) * on
		p[K.LEAN] += 0.12 * sway
		p[K.HIP_X] += 0.010 * sway
		p[K.FACE_TIP] += 0.16 * sin(bar * PI - 0.5) * on
		p[K.FACE_X] = 0.22 * sin(bar * PI * 0.5) * on
		p[K.HEAD] += 0.08 * on + 0.03 * sin(_where() * TAU) * on
		p[K.TAIL_HOOK] = 0.30 * sin(bar * PI) * on
		p[K.HIP_Y] += 0.004 * maxf(0.0, sin(_where() / 3.0 * TAU)) * on
		var deep := on * smoothstep(-0.2, 0.3, sin(bar * PI * 0.25 + 0.6))
		bliss(p, deep)
		if act == "rest":
			p[K.HEAD] += 0.05 * hump(0.0, 1.5, t)
			look_to(p, f * Vector3(0.05, -0.05, -0.2), 0.6 * hump(1.0, 3.0, t))
			p[K.FACE_X] += 0.4 * sin(t * 0.9) * hump(3.0, 7.0, t) * (1.0 - hailing)

	func hands() -> void:
		var size := fit()
		var on := _playing()
		var bar := _where() / 3.0
		# Out through one bar and in through the next.
		_wind = lerpf(0.10, 0.5 - 0.5 * cos(bar * PI), on)
		var wide := lerpf(0.055 * size, 0.258 * lerpf(1.0, arm, 0.9), _wind)
		var middle := f * Vector3(0.0, -0.046 * arm + 0.004 * sin(bar * PI), -fur - 0.056)
		var fan := 0.10 + 0.62 * _wind
		var ends: Array[Transform3D] = []
		for s: float in [-1.0, 1.0]:
			# When it opens the boxes swing outward and lean apart like a fan.
			var turn := f.basis * ry(0.20 * s * _wind) * rz(-0.5 * fan * s)
			ends.append(Transform3D(turn, middle + f.basis * Vector3(s * (wide * 0.5 + 0.020 * size), -0.010 * _wind, 0.006 * _wind)))
		put(LEFT_BOX, ends[0].origin, ends[0].basis, size)
		put(RIGHT_BOX, ends[1].origin, ends[1].basis, size)
		var a := ends[0].origin + ends[0].basis * Vector3(0.022, 0.0, 0.0) * size
		var b := ends[1].origin - ends[1].basis * Vector3(0.022, 0.0, 0.0) * size
		for i in 7:
			var k := (i + 0.5) / 7.0
			var bow := -0.022 * _wind * sin(k * PI) * size
			var turn := Basis(ends[0].basis.get_rotation_quaternion().slerp(ends[1].basis.get_rotation_quaternion(), k))
			parts[FOLD + i] = Transform3D(turn * Basis.from_scale(Vector3(clampf(wide / 7.0 / 0.034 / size, 0.25, 1.25), 1.0, 1.0) * size), a.lerp(b, k) + f.basis.y * bow * -1.0)
		var left: Transform3D = ends[0]
		var right: Transform3D = ends[1]
		paw(LEFT, left * (Vector3(-0.040, 0.004, 0.022) * size), left.basis * Vector3(0.10, 0.15, -1.0), left.basis * Vector3(1.0, 0.0, 0.0), f.basis * Vector3(-1.0, -0.9, 0.35))
		paw(RIGHT, right * (Vector3(0.062, _high * 0.045, -0.020) * size) - right.basis.x * 0.006 * _press, right.basis * Vector3(-0.35, 0.10, -0.95), right.basis * Vector3(-1.0, 0.0, -0.25), f.basis * Vector3(1.0, -0.8, 0.3))
		# Notes fly up from it.
		for i in 3:
			var s := fposmod(_where() / 9.0 + i / 3.0, 1.0)
			var out := (-1.0 if i % 2 else 1.0)
			var from := middle + Vector3(out * 0.10, 0.10, -0.02)
			put(NOTE + i, from + Vector3(out * (0.10 * s + 0.030 * sin(s * 9.0 + i)), 0.34 * s, -0.04 * s), ry(0.25 * sin(s * 7.0)) * rz(0.25 * sin(s * 8.0 + i)), on * size * 0.85 * hump(0.0, 1.0, s))

	func happen() -> void:
		var delta := t - maxf(_t_before, 0.0)
		_press = move_toward(_press, 0.0, maxf(delta, 0.0) * 5.0)
		_high = lerpf(_high, _high_to, 1.0 - exp(-16.0 * maxf(delta, 0.0)))
		if act != "play":
			return
		var where := _where()
		var led: bool = cat.beat > 0.0
		if int(floorf(where)) != _step:
			_step = int(floorf(where))
			if led:
				_press = 1.0
				_high_to = [0.4, -0.6, 0.8, -0.2, 0.1][_step % 5]
				if cat.on_beat.is_valid():
					cat.on_beat.call(_step)
		if led:
			return
		var on := where - 0.6
		for i in range(_note + 1, TUNE.size()):
			if on < _starts[i]:
				break
			_note = i
			var tone: int = TUNE[i][1]
			_press = 1.0
			_high_to = clampf(tone / 6.0 - 0.4, -1.0, 1.0)
			if on - _starts[i] < 0.5:
				_reed(tone + 12, TUNE[i][0] > 1, -7.0)
				if fposmod(_starts[i], 3.0) < 0.1:
					_reed(BASS[int(_starts[i] / 3.0) % 8] - 12, true, -9.0)
				if cat.on_beat.is_valid():
					cat.on_beat.call(i)

	## In a band that makes its own music (cat_group.gd): the tune if it is the first, else the bass and the chords.
	func part(beat_: int, role: int) -> void:
		var tone := tune_at(beat_)
		if role == 0:
			if tone < 50:
				_reed(tone + 12, true, -7.0)
		elif beat_ % 3 == 0:
			_reed(BASS[posmod(beat_ / 3, 8)] - 12, true, -9.0)
		else:
			_reed(BASS[posmod(beat_ / 3, 8)] + 7, false, -14.0)

	## The tone of the tune that begins on this beat, 99 if none does.
	static func tune_at(beat_: int) -> int:
		var left := posmod(beat_, 24)
		for note: Array in TUNE:
			if left == 0:
				return note[1]
			left -= note[0]
			if left < 0:
				break
		return 99

	func _reed(tone: int, long_: bool, loud: float) -> void:
		var camera := cat.get_viewport().get_camera_3d() if cat.is_inside_tree() else null
		if camera == null or not cat.is_visible_in_tree():
			return
		var away := camera.global_position.distance_to(cat.global_position)
		if away < HEARD * 1.5:
			Sfx.paws("cat_reed_long" if long_ else "cat_reed", loud - 18.0 * smoothstep(2.0, HEARD * 1.5, away), pow(2.0, tone / 12.0))
