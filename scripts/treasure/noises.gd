extends RefCounted
## The sounds of the treasure hunt, made from tones and noise like those in sfx.gd, but
## only when they are first needed: Noises.play("dig").

const RATE := 22050


static func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not Sfx._sounds.has(sound):
		var made := _make(sound)
		if made.is_empty():
			return
		Sfx._sounds[sound] = Sfx._wav(made)
	Sfx.play(sound, volume_db, pitch)


static func _make(sound: String) -> PackedFloat32Array:
	match sound:
		"paper":
			return _rustle(0.75, 0.5)
		"map_away":
			return _rustle(0.34, 0.34)
		"dig":
			# The blade goes into soil: a short crunch over a low push.
			return _sum([_grit(0.20, 0.62, 0.30, 24.0), _tones([[128.0, 78.0, 0.0, 0.14, 0.42]])])
		"throw":
			return _grit(0.24, 0.30, 0.55, 9.0)
		"soil":
			return _sum([_grit(0.34, 0.42, 0.22, 7.0), _tones([[96.0, 70.0, 0.02, 0.12, 0.25]])])
		"tok":
			# A box of old wood under the ground, and its echo.
			return _tones([[392.0, 372.0, 0.0, 0.10, 0.70], [784.0, 760.0, 0.0, 0.05, 0.30], [196.0, 186.0, 0.0, 0.22, 0.62], [294.0, 286.0, 0.19, 0.10, 0.20], [147.0, 143.0, 0.19, 0.18, 0.20]])
		"pop_up":
			return _sum([_tones([[220.0, 560.0, 0.0, 0.13, 0.55]]), _grit(0.16, 0.26, 0.5, 18.0)])
		"thump":
			return _sum([_tones([[118.0, 62.0, 0.0, 0.20, 0.75], [240.0, 190.0, 0.0, 0.06, 0.32]]), _grit(0.10, 0.20, 0.3, 26.0)])
		"lock":
			return _tones([[1240.0, 1180.0, 0.0, 0.035, 0.26], [1660.0, 1600.0, 0.10, 0.035, 0.24], [620.0, 600.0, 0.11, 0.06, 0.24]])
		"creak":
			return _creak(0.80)
		"fanfare":
			# Four horns far away, and bells at the end: C, E, G, C.
			return _tones([[261.6, 261.6, 0.0, 0.17, 0.30], [329.6, 329.6, 0.0, 0.17, 0.20], [392.0, 392.0, 0.17, 0.17, 0.28], [329.6, 329.6, 0.17, 0.17, 0.18],
					[523.3, 523.3, 0.34, 0.95, 0.32], [392.0, 392.0, 0.34, 0.95, 0.20], [329.6, 329.6, 0.34, 0.95, 0.16], [261.6, 261.6, 0.34, 0.95, 0.14],
					[1046.5, 1046.5, 0.52, 0.5, 0.12], [1318.5, 1318.5, 0.64, 0.5, 0.11], [1568.0, 1568.0, 0.76, 0.6, 0.10], [2093.0, 2093.0, 0.88, 0.7, 0.08]])
		"rise":
			return _tones([[523.3, 523.3, 0.0, 0.3, 0.16], [659.3, 659.3, 0.11, 0.3, 0.16], [784.0, 784.0, 0.22, 0.3, 0.16], [987.8, 987.8, 0.33, 0.35, 0.15], [1174.7, 1174.7, 0.44, 0.4, 0.14], [1568.0, 1568.0, 0.55, 0.7, 0.13]])
		"mole":
			# Somebody small who was asleep.
			return _tones([[210.0, 260.0, 0.0, 0.11, 0.5], [265.0, 180.0, 0.12, 0.15, 0.5], [195.0, 235.0, 0.34, 0.09, 0.45], [240.0, 150.0, 0.44, 0.22, 0.5]])
		"squeak":
			return _tones([[620.0, 900.0, 0.0, 0.08, 0.3], [900.0, 720.0, 0.09, 0.10, 0.3]])
		"near":
			return _tones([[880.0, 880.0, 0.0, 0.30, 0.10], [1318.5, 1318.5, 0.08, 0.40, 0.08]])
	return PackedFloat32Array()


## Soft tones: [from Hz, to Hz, when, how long, how loud], with a little of the octave above.
static func _tones(notes: Array) -> PackedFloat32Array:
	var seconds := 0.0
	for note: Array in notes:
		seconds = maxf(seconds, float(note[2]) + float(note[3]))
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE) + 1)
	for note: Array in notes:
		var many := int(float(note[3]) * RATE)
		var first := int(float(note[2]) * RATE)
		var turn := 0.0
		for i in many:
			var t := float(i) / many
			turn += lerpf(note[0], note[1], t) / RATE
			var swell := minf(1.0, i / (0.006 * RATE)) * pow(1.0 - t, 1.6)
			out[first + i] += (sin(turn * TAU) + 0.28 * sin(turn * TAU * 2.0) + 0.10 * sin(turn * TAU * 3.0)) * swell * float(note[4]) * 0.75
	return out


## Soil and small stones: noise with grains in it. `bright` 0 to 1; `quick`: how fast it dies.
static func _grit(seconds: float, loud: float, bright: float, quick: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := 0.0
	var grain := 1.0
	for i in out.size():
		if i % 160 == 0:
			grain = rng.randf_range(0.35, 1.0)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), lerpf(0.10, 0.75, bright))
		var t := float(i) / RATE
		out[i] = low * grain * loud * minf(1.0, t * 220.0) * exp(-t * quick) * (1.0 - float(i) / out.size()) * lerpf(2.6, 1.0, bright)
	return out


## An old hinge: a row of small knocks that get quicker and higher.
static func _creak(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var turn := 0.0
	var body := 0.0
	var speed := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		turn += lerpf(26.0, 74.0, t * t) * (1.0 + 0.25 * sin(t * 23.0)) / RATE
		var knock := 1.0 if fposmod(turn, 1.0) < 0.06 else 0.0
		# (The knocks ring in the wood of the lid.)
		speed += (knock * 0.5 - body * 0.030 - speed * 0.055)
		body += speed * 0.32
		out[i] = clampf(body * 0.10, -0.6, 0.6) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.7, t)
	return out


static func _sum(all: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for one: PackedFloat32Array in all:
		if one.size() > out.size():
			out.resize(one.size())
		for i in one.size():
			out[i] += one[i]
	return out


## Paper that is unrolled: many small crackles close together, over a soft hiss.
static func _rustle(seconds: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var soft := 0.0
	var sharp := 0.0
	var crackle := 0.0
	var next := 0
	for i in out.size():
		var t := float(i) / out.size()
		if i >= next:
			crackle = rng.randf_range(0.25, 1.0) * (0.45 + 0.55 * sin(PI * t))
			next = i + int(RATE * rng.randf_range(0.006, 0.034))
		crackle *= 0.9935
		var raw := rng.randf_range(-1.0, 1.0)
		soft = lerpf(soft, raw, 0.22)
		sharp = raw - soft
		var swell := minf(1.0, t * 9.0) * pow(1.0 - t, 0.8)
		out[i] = (sharp * crackle * 0.55 + soft * (0.12 + 0.35 * crackle)) * swell * loud
	return out
