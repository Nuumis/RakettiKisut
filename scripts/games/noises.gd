extends RefCounted
## The sounds of the outdoor games: leather, nets, wood on wood, stones on water, chalk.
## Each is made the first time it is needed, or a little before that (warm()), and is then
## one of the sounds of Sfx like all others.
##
##   Noises.play("boot", -4.0, 1.1)          as Sfx.play()
##   Noises.at(world, point, "boot", -4.0)   softer the further from her it is

const RATE := 22050

## All that can be made, in the order in which they are likely to be needed.
const ALL := ["boot", "bounce", "boot_hard", "net", "post", "clack", "cheer", "ref", "ref_long", "clap",
		"skittle", "skittle_low", "skittle_down", "swish", "skip", "sink", "pebble", "hop", "chalk", "mallet", "croak", "giggle", "sneeze", "bubble", "pop_soft"]


static func play(sound: String, db := 0.0, pitch := 1.0) -> void:
	if not Sfx._sounds.has(sound):
		Sfx._sounds[sound] = make(sound)
	Sfx.play(sound, db, pitch)


## Heard from where she is: far away it is soft, and further still it is not heard at all.
static func at(world, point: Vector3, sound: String, db := 0.0, pitch := 1.0) -> void:
	var away: float = world.player.global_position.distance_to(point)
	if away < 30.0:
		play(sound, db - maxf(0.0, away - 4.0) * 0.85, pitch)


## Makes the next sound that is not there yet. True when there are no more.
static func warm() -> bool:
	for sound: String in ALL:
		if not Sfx._sounds.has(sound):
			Sfx._sounds[sound] = make(sound)
			return false
	return true


static func make(sound: String) -> AudioStreamWAV:
	match sound:
		"boot":  # a foot against leather
			return _wav(_struck([[118.0, 0.62, 0.13, 0.7], [236.0, 0.26, 0.08, 0.5], [420.0, 0.10, 0.05, 0.2]], [0.34, 0.035, 350.0, 2400.0], 0.16))
		"boot_hard":
			return _wav(_struck([[92.0, 0.80, 0.22, 1.0], [188.0, 0.40, 0.13, 0.7], [395.0, 0.16, 0.07, 0.3]], [0.60, 0.055, 350.0, 3200.0], 0.25))
		"bounce":  # the hollow sound of a ball that lands on grass
			return _wav(_struck([[176.0, 0.46, 0.15, 0.30], [352.0, 0.18, 0.09, 0.16], [610.0, 0.05, 0.05, 0.0]], [0.16, 0.040, 250.0, 1300.0], 0.17))
		"net":
			return _wav(_net())
		"post":  # wood, and it hums a little
			return _wav(_struck([[318.0, 0.42, 0.34, 0.02], [846.0, 0.26, 0.16, 0.0], [1490.0, 0.14, 0.09, 0.0], [2310.0, 0.07, 0.05, 0.0]], [0.30, 0.012, 900.0, 5000.0], 0.36))
		"clack":  # wooden beads against each other
			var two := _struck([[1080.0, 0.34, 0.07, 0.0], [1930.0, 0.20, 0.045, 0.0], [3150.0, 0.08, 0.02, 0.0]], [0.16, 0.006, 1500.0, 6000.0], 0.20)
			_add(two, _struck([[1210.0, 0.20, 0.06, 0.0], [2140.0, 0.11, 0.04, 0.0]], [0.08, 0.005, 1500.0, 6000.0], 0.08), 0.075, 1.0)
			return _wav(two)
		"cheer":
			return _wav(_cheer())
		"ref":
			return _wav(_pea([[0.0, 0.20]]))
		"ref_long":
			return _wav(_pea([[0.0, 0.16], [0.24, 0.16], [0.48, 0.62]]))
		"clap":  # soft paws
			return _wav(_struck([[310.0, 0.12, 0.04, 0.3]], [0.42, 0.030, 500.0, 2600.0], 0.06))
		"skittle":  # birch against birch
			return _wav(_struck([[742.0, 0.42, 0.13, 0.0], [1385.0, 0.27, 0.08, 0.0], [2290.0, 0.17, 0.05, 0.0], [3720.0, 0.07, 0.025, 0.0]], [0.34, 0.009, 1200.0, 6000.0], 0.15))
		"skittle_low":  # the thick stick against them
			return _wav(_struck([[412.0, 0.50, 0.17, 0.0], [905.0, 0.32, 0.10, 0.0], [1650.0, 0.18, 0.06, 0.0], [2900.0, 0.07, 0.03, 0.0]], [0.45, 0.014, 900.0, 5000.0], 0.19))
		"skittle_down":  # and against grass
			return _wav(_struck([[214.0, 0.36, 0.08, 0.35], [430.0, 0.15, 0.05, 0.2]], [0.30, 0.055, 180.0, 1100.0], 0.11))
		"swish":  # something thrown
			return _wav(_swish())
		"skip":  # a flat stone kisses the water
			return _wav(_skip())
		"sink":  # and sinks
			return _wav(_sink())
		"pebble":  # a stone against stones
			return _wav(_struck([[1620.0, 0.26, 0.05, 0.0], [2740.0, 0.17, 0.03, 0.0], [4300.0, 0.08, 0.015, 0.0]], [0.30, 0.010, 1500.0, 7000.0], 0.07))
		"hop":  # shoes on hard sand
			return _wav(_struck([[148.0, 0.42, 0.07, 0.5], [300.0, 0.14, 0.04, 0.3]], [0.34, 0.045, 700.0, 4200.0], 0.10))
		"chalk":
			return _wav(_chalk())
		"mallet":  # a note of a wooden xylophone (C, 523 Hz)
			return _wav(_struck([[523.25, 0.50, 0.75, 0.0], [2050.0, 0.12, 0.16, 0.0], [4800.0, 0.04, 0.04, 0.0]], [0.10, 0.008, 500.0, 3000.0], 0.80))
		"croak":  # a frog who is glad
			return _wav(_croak())
		"giggle":  # a kitten laughs behind its paw
			return _wav(_giggle())
		"sneeze":  # a kitten among dry leaves
			return _wav(_sneeze())
		"bubble":  # a soap bubble leaves the hoop
			return _wav(_struck([[330.0, 0.22, 0.16, -0.45], [660.0, 0.08, 0.10, -0.45]], [0.05, 0.10, 600.0, 2400.0], 0.20))
		"pop_soft":  # and bursts
			return _wav(_struck([[900.0, 0.18, 0.03, 0.9], [1500.0, 0.10, 0.02, 0.5]], [0.30, 0.012, 1500.0, 7000.0], 0.06))
	return AudioStreamWAV.new()


static func _croak() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.30 * RATE))
	for part: Array in [[0.0, 0.10, 165.0], [0.13, 0.15, 205.0]]:
		var first := int(float(part[0]) * RATE)
		var many := int(float(part[1]) * RATE)
		var phase := 0.0
		for i in many:
			var t := float(i) / many
			phase += TAU * float(part[2]) * (1.0 + 0.25 * t) / RATE
			var buzz := 0.55 + 0.45 * sin(TAU * 38.0 * i / RATE)
			out[first + i] += (sin(phase) + 0.6 * sin(phase * 2.0) + 0.45 * sin(phase * 4.0) + 0.2 * sin(phase * 6.0)) * buzz * sin(PI * t) * 0.24
	_soften_end(out)
	return out


## Ah, ah ... tshii!
static func _sneeze() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.95 * RATE))
	for part: Array in [[0.0, 0.11, 620.0, 1.25, 0.10], [0.20, 0.15, 700.0, 1.35, 0.15], [0.50, 0.24, 1250.0, 0.62, 0.20]]:
		var first := int(float(part[0]) * RATE)
		var many := int(float(part[1]) * RATE)
		var phase := 0.0
		for i in many:
			var t := float(i) / many
			phase += TAU * float(part[2]) * lerpf(1.0, part[3], t) / RATE
			out[first + i] += (sin(phase) + 0.4 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0)) * pow(sin(PI * sqrt(t)), 1.3) * float(part[4])
	_add(out, _hiss(0.20, 2600.0, 7500.0, func(t: float) -> float: return sin(PI * sqrt(clampf(t / 0.20, 0.0, 1.0)))), 0.46, 0.30)
	_soften_end(out)
	return out


static func _giggle() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.62 * RATE))
	var pitches := [780.0, 900.0, 840.0, 980.0, 880.0]
	for k in pitches.size():
		var first := int((0.012 + k * 0.112) * RATE)
		var many := int(0.082 * RATE)
		var phase := 0.0
		for i in many:
			var t := float(i) / many
			phase += TAU * float(pitches[k]) * (1.12 - 0.30 * t) / RATE
			out[first + i] += (sin(phase) + 0.35 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0)) * pow(sin(PI * minf(1.0, t * 1.1)), 1.4) * (0.24 - 0.018 * k)
	_add(out, _hiss(0.55, 1800.0, 6000.0, func(t: float) -> float: return 0.5 + 0.5 * sin(t * TAU * 4.9)), 0.0, 0.05)
	_soften_end(out)
	return out


## Something is struck: every tone is [pitch, loudness, seconds until it is all but gone, how
## much higher it begins], and `air` is [loudness, seconds, from this pitch, to this one], the
## slap or the rustle that goes with it.
static func _struck(tones: Array, air: Array, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var length := int(seconds * RATE)
	out.resize(length)
	for tone: Array in tones:
		var pitch: float = tone[0]
		var loud: float = tone[1]
		var fades := exp(-4.6 / (float(tone[2]) * RATE))
		var bend: float = tone[3]
		var bends := exp(-1.0 / (0.012 * RATE))
		var phase := 0.0
		var step := TAU / RATE
		for i in mini(length, int(float(tone[2]) * RATE * 1.25)):
			phase += step * pitch * (1.0 + bend)
			bend *= bends
			out[i] += sin(phase) * loud * minf(1.0, i * 0.03)
			loud *= fades
	if not air.is_empty():
		_add(out, _hiss(float(air[1]) * 1.4, float(air[2]), float(air[3]), func(t: float) -> float: return exp(-t * 6.0)), 0.0, float(air[0]))
	_soften_end(out)
	return out


## Noise between two pitches, as loud as `shape` (0 to 1 through the sound) says.
static func _hiss(seconds: float, low: float, high: float, shape: Callable, seed_number := 5) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	var out := PackedFloat32Array()
	var length := int(seconds * RATE)
	out.resize(length)
	var a := 1.0 - exp(-TAU * high / RATE)
	var b := 1.0 - exp(-TAU * low / RATE)
	var one := 0.0
	var two := 0.0
	var under := 0.0
	var gain := 1.6 / sqrt(a)
	var loud := 0.0
	for i in length:
		one += (rng.randf() * 2.0 - 1.0 - one) * a
		two += (one - two) * a
		under += (two - under) * b
		if i % 16 == 0:
			loud = shape.call(float(i) / length)
		out[i] = (two - under) * gain * loud
	return out


static func _add(to: PackedFloat32Array, what: PackedFloat32Array, when: float, loud: float) -> void:
	var first := int(when * RATE)
	for i in mini(what.size(), to.size() - first):
		to[first + i] += what[i] * loud


static func _soften_end(out: PackedFloat32Array) -> void:
	var last := out.size()
	for i in mini(220, last):
		out[last - 1 - i] *= i / 220.0


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	return Sfx._wav(samples)


## The strings give way, and swing back.
static func _net() -> PackedFloat32Array:
	var out := _hiss(0.42, 1400.0, 5200.0, func(t: float) -> float: return smoothstep(0.0, 0.06, t) * (exp(-t * 7.0) + 0.25 * exp(-pow((t - 0.55) * 7.0, 2.0))) * 0.55)
	_add(out, _hiss(0.16, 260.0, 1100.0, func(t: float) -> float: return smoothstep(0.0, 0.2, t) * exp(-t * 4.0), 9), 0.0, 0.34)
	_soften_end(out)
	return out


## Those who watch: "jee!" from small throats, and clapping paws.
static func _cheer() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(1.7 * RATE))
	for voice: Array in [[0.00, 610.0, 0.62, 0.11], [0.05, 770.0, 0.50, 0.085], [0.12, 505.0, 0.74, 0.10], [0.22, 910.0, 0.44, 0.06]]:
		var first := int(float(voice[0]) * RATE)
		var length := int(float(voice[2]) * RATE)
		var phase := 0.0
		for i in length:
			var t := float(i) / length
			# (It leaps up, stays, and falls a little at the end.)
			var pitch: float = voice[1] * (0.78 + 0.30 * smoothstep(0.0, 0.18, t) - 0.16 * smoothstep(0.45, 1.0, t)) * (1.0 + 0.010 * sin(i * 0.0026))
			phase += TAU * pitch / RATE
			var s := sin(phase)
			out[first + i] += (s + 0.5 * sin(phase * 2.0) * (1.0 - 0.5 * t) + 0.28 * s * s * s) * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.62, t) * float(voice[3])
	var clap := _struck([[310.0, 0.10, 0.03, 0.3]], [0.40, 0.026, 500.0, 2400.0], 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for paws in 3:
		var when := 0.16 + paws * 0.05
		while when < 1.58:
			_add(out, clap, when, (0.55 - 0.32 * when / 1.6) * rng.randf_range(0.7, 1.0))
			when += rng.randf_range(0.125, 0.165)
	_soften_end(out)
	return out


## A small wooden whistle with a pea in it.
static func _pea(blows: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int((float(blows[-1][0]) + float(blows[-1][1]) + 0.05) * RATE))
	for blow: Array in blows:
		var first := int(float(blow[0]) * RATE)
		var length := int(float(blow[1]) * RATE)
		var phase := 0.0
		var pea := 0.0
		for i in length:
			var t := float(i) / RATE
			var left := (length - i) / float(RATE)
			pea += TAU * 31.0 / RATE
			var flutter := sin(pea)
			phase += TAU * (1720.0 + 46.0 * flutter - 220.0 * exp(-t * 70.0)) / RATE
			var loud := minf(1.0, t / 0.012) * minf(1.0, left / 0.030)
			out[first + i] += (sin(phase) + 0.34 * sin(phase * 1.186) + 0.10 * sin(phase * 2.0)) * (0.74 + 0.26 * flutter) * loud * 0.22
		_add(out, _hiss(float(blow[1]), 1500.0, 4200.0, func(t: float) -> float: return smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.85, t)), float(blow[0]), 0.05)
	return out


static func _swish() -> PackedFloat32Array:
	var out := _hiss(0.34, 240.0, 1500.0, func(t: float) -> float: return pow(sin(PI * pow(t, 0.7)), 2.0))
	for i in out.size():
		out[i] *= 0.62
	return out


## A little drop of a sound that leaps up, with a crown of small drops after it.
static func _skip() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.24 * RATE))
	var phase := 0.0
	for i in int(0.085 * RATE):
		var t := float(i) / RATE
		phase += TAU * lerpf(430.0, 1180.0, smoothstep(0.0, 0.07, t)) / RATE
		out[i] += sin(phase) * 0.46 * minf(1.0, i / 24.0) * exp(-t * 34.0)
	_add(out, _hiss(0.13, 900.0, 5200.0, func(t: float) -> float: return smoothstep(0.0, 0.05, t) * exp(-t * 5.5)), 0.0, 0.42)
	for drop: Array in [[0.095, 1500.0, 0.10], [0.135, 1900.0, 0.07], [0.165, 1650.0, 0.05]]:
		var first := int(float(drop[0]) * RATE)
		for i in int(0.03 * RATE):
			var t := float(i) / RATE
			out[first + i] += sin(TAU * (float(drop[1]) + 6000.0 * t) * t) * float(drop[2]) * minf(1.0, i / 12.0) * exp(-t * 120.0)
	_soften_end(out)
	return out


static func _sink() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.55 * RATE))
	var phase := 0.0
	for i in int(0.22 * RATE):
		var t := float(i) / RATE
		phase += TAU * (190.0 + 330.0 * smoothstep(0.02, 0.17, t)) / RATE
		out[i] += (sin(phase) + 0.25 * sin(phase * 2.0)) * 0.50 * minf(1.0, i / 40.0) * exp(-t * 15.0)
	_add(out, _hiss(0.34, 400.0, 3000.0, func(t: float) -> float: return smoothstep(0.0, 0.04, t) * exp(-t * 6.0)), 0.0, 0.46)
	for bubble: Array in [[0.24, 520.0, 0.16], [0.33, 640.0, 0.11], [0.40, 760.0, 0.07]]:
		var first := int(float(bubble[0]) * RATE)
		for i in int(0.06 * RATE):
			var t := float(i) / RATE
			out[first + i] += sin(TAU * (float(bubble[1]) + 2600.0 * t) * t) * float(bubble[2]) * minf(1.0, i / 30.0) * exp(-t * 55.0)
	_soften_end(out)
	return out


## A piece of chalk on stone: one stroke.
static func _chalk() -> PackedFloat32Array:
	var out := _hiss(0.22, 1700.0, 5600.0, func(t: float) -> float: return smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.55, t) * (0.75 + 0.25 * sin(t * 90.0)))
	for i in out.size():
		out[i] *= 0.40
	return out
