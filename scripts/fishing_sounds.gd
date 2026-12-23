extends Node
## The sounds of fishing: the rod in the air, the line that runs out and hums, drops,
## splashes, the clicks of the reel and the little tunes when she has a fish in her hands.
## They are made here from tones and hiss like the other sounds of the game (sfx.gd), one
## in each frame the first time she comes to water, so that nothing is felt of it.
##
##     sounds.play("strike")                 the names are in MADE
##     sounds.reel(0.8, delta)               clicks: how fast she reels, called every frame
##     sounds.hum(0.6)                       how hard the line sings, 0 = not at all
##
## fishing.gd makes one of these.

const RATE := 22050
## Every sound, by its name, and the function that makes it.
const MADE := {
	"whip": "_whip", "line": "_line", "drip": "_drip", "tick": "_tick", "nibble": "_nibble", "gulp_down": "_gulp",
	"plop_in": "_plop", "strike": "_strike", "perfect": "_perfect", "click": "_click", "heave": "_heave", "small_splash": "_small_splash",
	"big_splash": "_big_splash", "slap": "_slap", "hup": "_hup", "stamp": "_stamp", "crown": "_crown", "pling": "_pling",
	"tune": "_tune", "big_tune": "_big_tune", "legend": "_legend", "gold": "_gold", "wake": "_wake", "warn": "_warn", "wind": "_wind",
	"luck": "_luck", "found": "_found", "frog": "_frog", "coins": "_coins", "rank": "_rank", "whistle": "_whistle",
}
## What is played until a sound has been made.
const INSTEAD := {"line": "cast", "plop_in": "plop", "small_splash": "splash", "big_splash": "splash", "pling": "catch", "tune": "catch", "big_tune": "catch", "legend": "catch", "strike": "bite"}

var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _clicks: Array[AudioStreamPlayer] = []
var _next_click := 0
var _click_in := 0.0
var _hum: AudioStreamPlayer
var _hum_loud := 0.0
var _hum_goal := 0.0
var _hum_pitch := 1.0
var _todo: Array = []


func _ready() -> void:
	for k in 5:
		_voices.append(_voice())
	for k in 3:
		_clicks.append(_voice())
	_hum = _voice()
	set_process(false)


func _voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	return voice


## She has come to water: makes the sounds, one in a frame.
func prepare() -> void:
	if _todo.is_empty() and _sounds.is_empty():
		_todo = MADE.keys()
		set_process(true)


func play(what: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sounds.has(what):
		if INSTEAD.has(what):
			Sfx.play(INSTEAD[what], volume_db, pitch)
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = _sounds[what]
	voice.volume_db = volume_db - 6.0
	voice.pitch_scale = pitch
	voice.play()


## She reels: `fast` 0 to 1 (0: the reel stands still), `near` 0 to 1 (1: the fish is almost here).
## Gives back how far the handle of the reel turns in this frame, in radians.
func reel(fast: float, near: float, delta: float) -> float:
	if fast <= 0.02:
		_click_in = 0.0
		return 0.0
	var many := lerpf(6.0, 13.0, fast) * lerpf(0.85, 1.35, near)
	_click_in -= delta * many
	if _click_in <= 0.0:
		_click_in += 1.0
		if _sounds.has("click"):
			var voice := _clicks[_next_click]
			_next_click = (_next_click + 1) % _clicks.size()
			voice.stream = _sounds["click"]
			voice.volume_db = -17.0 + 3.0 * near
			voice.pitch_scale = lerpf(0.86, 1.45, near) * randf_range(0.97, 1.03)
			voice.play()
	return many * delta * TAU / 7.0


## The line sings: `loud` 0 to 1.
func hum(loud: float, pitch := 1.0) -> void:
	_hum_goal = loud
	_hum_pitch = pitch
	if loud > 0.0:
		set_process(true)


func quiet() -> void:
	_hum_goal = 0.0


func _process(delta: float) -> void:
	if not _todo.is_empty():
		var what: String = _todo.pop_front()
		_sounds[what] = call(MADE[what])
		if _todo.is_empty():
			_hum.stream = _singing()
	_hum_loud = move_toward(_hum_loud, _hum_goal, delta * 6.0)
	if _hum_loud > 0.01 and _hum.stream != null:
		if not _hum.playing:
			_hum.play()
		_hum.volume_db = linear_to_db(_hum_loud) - 21.0
		_hum.pitch_scale = lerpf(_hum.pitch_scale, _hum_pitch, 1.0 - exp(-10.0 * delta))
	else:
		if _hum.playing:
			_hum.stop()
		if _todo.is_empty() and _hum_goal <= 0.0:
			set_process(false)


# ------------------------------------------------------------ each of them

## One more little star: a single clear note.
func _luck() -> AudioStreamWAV:
	var out := _empty(0.9)
	_pluck(out, 0.0, 1046.5, 0.3, 5.0)
	_pluck(out, 0.045, 1568.0, 0.14, 6.0)
	return _wav(out)


## That is no fish: a wooden "tok", and three notes that ask what it is.
func _found() -> AudioStreamWAV:
	var out := _empty(1.3)
	_blip(out, 0.0, 0.05, 330.0, 240.0, 0.5)
	_pluck(out, 0.1, 523.25, 0.3, 6.0)
	_pluck(out, 0.24, 659.26, 0.3, 6.0)
	_pluck(out, 0.42, 932.33, 0.34, 4.0)
	_pluck(out, 0.42, 698.46, 0.16, 4.5)
	return _wav(out)


## Kurr, kurr.
func _frog() -> AudioStreamWAV:
	var out := _empty(0.52)
	for part: Array in [[0.0, 0.2, 1.0], [0.27, 0.22, 1.08]]:
		var from := int(float(part[0]) * RATE)
		var many := int(float(part[1]) * RATE)
		for i in many:
			var t := float(i) / many
			var at := float(i) / RATE
			var hz: float = lerpf(150.0, 185.0, sin(t * PI)) * float(part[2])
			var beat := 0.5 + 0.5 * sin(TAU * 34.0 * at)
			var tone := sin(TAU * hz * at) * 0.4 + sin(TAU * hz * 3.0 * at) * 0.32 + sin(TAU * hz * 5.0 * at) * 0.2
			out[from + i] += tone * beat * beat * sin(PI * minf(t * 1.15, 1.0)) * 0.6
	return _wav(out)


## Coins that fall into her bag.
func _coins() -> AudioStreamWAV:
	var out := _empty(0.75)
	var notes := [2093.0, 2637.0, 2349.3, 3136.0, 2793.8, 3520.0]
	for k in notes.size():
		_pluck(out, k * 0.062, notes[k], 0.13, 11.0)
		_blip(out, k * 0.062, 0.01, 3900.0, 3300.0, 0.07)
	return _wav(out)


## A new rank: a small fanfare on the thumb piano.
func _rank() -> AudioStreamWAV:
	return _song([[0.0, "G4"], [0.0, "C5"], [0.12, "C5"], [0.24, "E5"], [0.36, "G5"], [0.36, "C5"], [0.62, "E5"], [0.74, "G5"], [0.74, "E5"], [0.74, "C4"], [1.0, "C6"], [1.0, "G5"], [1.0, "E5"], [1.0, "C4"], [1.24, "E6"], [1.24, "G4"]], 2.6)


## The whistle of the contest: one long pea-whistle.
func _whistle() -> AudioStreamWAV:
	var out := _empty(0.75)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		var at := float(i) / RATE
		phase += TAU * (2050.0 + 130.0 * sin(TAU * 27.0 * at)) / RATE
		var loud := minf(at * 30.0, 1.0) * minf((1.0 - t) * 9.0, 1.0) * (0.8 + 0.2 * sin(TAU * 27.0 * at))
		out[i] = (sin(phase) * 0.8 + sin(phase * 2.0) * 0.1) * loud * 0.34
	return _wav(out)


## The rod goes back over her shoulder: a soft breath of air.
func _wind() -> AudioStreamWAV:
	return _wav(_air(0.2, 0.2, 500.0, 900.0, 1.2, 3))


## ...and whips forward.
func _whip() -> AudioStreamWAV:
	return _wav(_air(0.24, 0.75, 700.0, 2600.0, 2.2, 4))


## The line runs out: a thin whistle that sinks, over the whirr of the reel.
func _line() -> AudioStreamWAV:
	var out := _air(0.62, 0.3, 2900.0, 1500.0, 7.0, 5)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		phase += TAU * lerpf(1650.0, 880.0, t * t) * (1.0 + 0.006 * sin(t * 60.0)) / RATE
		out[i] += sin(phase) * 0.07 * sin(PI * minf(t * 1.6, 1.0)) * (1.0 - t)
	var tick := 0.0
	while tick < 0.52:
		_blip(out, tick, 0.006, 2100.0, 1500.0, 0.1 * (1.0 - tick))
		tick += 0.024 + tick * 0.05
	return _wav(out)


## A small drop: what falls into water rings upward.
func _drip() -> AudioStreamWAV:
	var out := _empty(0.12)
	_blip(out, 0.0, 0.07, 820.0, 1500.0, 0.34)
	_blip(out, 0.045, 0.05, 1300.0, 2000.0, 0.12)
	return _wav(out)


func _nibble() -> AudioStreamWAV:
	var out := _empty(0.16)
	_blip(out, 0.0, 0.05, 520.0, 700.0, 0.42)
	_blip(out, 0.055, 0.06, 640.0, 980.0, 0.3)
	return _wav(out)


func _plop() -> AudioStreamWAV:
	var out := _water(0.34, 0.34, 0.5, 0.06, 5)
	_blip(out, 0.0, 0.05, 420.0, 190.0, 0.4)
	_blip(out, 0.05, 0.11, 280.0, 640.0, 0.62)
	_blip(out, 0.15, 0.06, 620.0, 1100.0, 0.2)
	return _wav(out)


## The float goes under.
func _gulp() -> AudioStreamWAV:
	var out := _water(0.5, 0.25, 0.35, 0.04, 9)
	_blip(out, 0.0, 0.13, 330.0, 120.0, 0.75)
	_blip(out, 0.12, 0.15, 150.0, 470.0, 0.7)
	_blip(out, 0.29, 0.06, 520.0, 900.0, 0.22)
	_blip(out, 0.36, 0.05, 700.0, 1150.0, 0.16)
	return _wav(out)


## The rod flies up and the hook holds.
func _strike() -> AudioStreamWAV:
	var out := _air(0.42, 0.5, 900.0, 3200.0, 2.5, 6)
	_pluck(out, 0.03, 392.0, 0.3, 9.0)
	_pluck(out, 0.09, 587.3, 0.34, 8.0)
	return _wav(out)


func _perfect() -> AudioStreamWAV:
	var out := _empty(1.05)
	for k in 4:
		_ring(out, 0.05 + k * 0.065, [1046.5, 1318.5, 1568.0, 2093.0][k], 0.2 + 0.03 * k, 5.0)
	return _wav(out)


func _click() -> AudioStreamWAV:
	var out := _empty(0.03)
	_blip(out, 0.0, 0.012, 2300.0, 1700.0, 0.55)
	_blip(out, 0.002, 0.022, 1050.0, 900.0, 0.5)
	return _wav(out)


func _heave() -> AudioStreamWAV:
	var out := _water(0.3, 0.22, 0.4, 0.08, 13)
	_blip(out, 0.0, 0.16, 300.0, 720.0, 0.4)
	_pluck(out, 0.07, 784.0, 0.2, 9.0)
	return _wav(out)


## A little warning before the fish pulls: the line gives a twang.
func _warn() -> AudioStreamWAV:
	var out := _empty(0.16)
	_blip(out, 0.0, 0.12, 330.0, 262.0, 0.3)
	return _wav(out)


func _small_splash() -> AudioStreamWAV:
	return _wav(_water(0.42, 0.5, 0.62, 0.07, 7))


func _big_splash() -> AudioStreamWAV:
	var out := _water(1.0, 0.8, 0.5, 0.025, 14)
	_blip(out, 0.0, 0.16, 170.0, 70.0, 0.6)
	return _wav(out)


## A tail on the water.
func _slap() -> AudioStreamWAV:
	var out := _water(0.22, 0.6, 0.8, 0.1, 3)
	_blip(out, 0.0, 0.04, 260.0, 120.0, 0.5)
	return _wav(out)


## The fish lands in her arms.
func _hup() -> AudioStreamWAV:
	var out := _water(0.18, 0.22, 0.3, 0.05, 2)
	_blip(out, 0.0, 0.1, 210.0, 95.0, 0.65)
	return _wav(out)


func _wake() -> AudioStreamWAV:
	var out := _empty(0.4)
	_blip(out, 0.0, 0.1, 300.0, 760.0, 0.4)
	_blip(out, 0.13, 0.16, 460.0, 1180.0, 0.4)
	return _wav(out)


func _tick() -> AudioStreamWAV:
	var out := _empty(0.05)
	_blip(out, 0.0, 0.03, 1250.0, 1180.0, 0.26)
	return _wav(out)


## A rubber stamp on the card.
func _stamp() -> AudioStreamWAV:
	var out := _air(0.16, 0.35, 900.0, 300.0, 1.0, 8)
	_blip(out, 0.0, 0.09, 180.0, 80.0, 0.8)
	return _wav(out)


func _crown() -> AudioStreamWAV:
	var out := _empty(1.1)
	_ring(out, 0.0, 1568.0, 0.3, 4.0)
	_ring(out, 0.09, 2093.0, 0.26, 3.6)
	_ring(out, 0.18, 2637.0, 0.16, 4.0)
	return _wav(out)


# ---- The tunes are plucked on a little thumb piano, all in the key of C.

## A usual fish: two notes that lean on each other.
func _pling() -> AudioStreamWAV:
	var out := _empty(0.95)
	_pluck(out, 0.0, 523.25, 0.34, 5.5)
	_pluck(out, 0.11, 783.99, 0.38, 5.0)
	_pluck(out, 0.11, 659.26, 0.16, 5.5)
	return _wav(out)


func _tune() -> AudioStreamWAV:
	return _song([[0.0, "C5"], [0.11, "E5"], [0.22, "G5"], [0.36, "C6"], [0.36, "E5"], [0.36, "C4"]], 1.5)


func _big_tune() -> AudioStreamWAV:
	return _song([[0.0, "G4"], [0.0, "C4"], [0.13, "C5"], [0.26, "E5"], [0.39, "G5"], [0.39, "C4"], [0.58, "A5"], [0.58, "F4"], [0.58, "C5"], [0.77, "G5"], [0.96, "C6"], [0.96, "E5"], [0.96, "C4"], [0.96, "G4"]], 2.3)


func _legend() -> AudioStreamWAV:
	var out := _song([[0.0, "C4"], [0.0, "G4"], [0.0, "C5"], [0.17, "D5"], [0.34, "E5"], [0.34, "C4"], [0.6, "G5"], [0.6, "E4"], [0.86, "A5"], [0.86, "F4"], [0.86, "C5"], [1.03, "B5"], [1.2, "C6"], [1.2, "F4"], [1.2, "A4"],
			[1.46, "B5"], [1.46, "G4"], [1.46, "D5"], [1.72, "D6"], [1.72, "G4"], [1.98, "C6"], [1.98, "C4"], [1.98, "G4"], [1.98, "E5"], [2.12, "E6"], [2.26, "G6"]], 3.7, false)
	return out


func _gold() -> AudioStreamWAV:
	var out := _empty(1.7)
	for k in 9:
		_ring(out, k * 0.07, [1046.5, 1318.5, 1568.0, 2093.0, 2637.0, 3136.0, 2637.0, 3136.0, 4186.0][k], 0.12, 3.6)
	return _wav(out)


# ------------------------------------------------------------ what they are made of

func _empty(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## One round tone that slides from one pitch to another and dies away.
func _blip(out: PackedFloat32Array, start: float, seconds: float, from: float, to: float, loud: float) -> void:
	var first := int(start * RATE)
	var many := mini(int(seconds * RATE), out.size() - first)
	var phase := 0.0
	var slope := pow(to / from, 1.0 / maxi(many, 1))
	var pitch := from
	for i in many:
		var t := float(i) / many
		pitch *= slope
		phase += TAU * pitch / RATE
		out[first + i] += sin(phase) * loud * minf(1.0, i / 40.0) * (1.0 - t) * (1.0 - t)


## A tongue of metal on a wooden box.
func _pluck(out: PackedFloat32Array, start: float, hz: float, loud: float, fades: float) -> void:
	var first := int(start * RATE)
	var a := TAU * hz / RATE
	for i in out.size() - first:
		var t := float(i) / RATE
		var soft := exp(-fades * t) * minf(1.0, i / 24.0)
		if soft < 0.004 and i > 200:
			break
		out[first + i] += loud * soft * (sin(a * i) + 0.28 * sin(a * 2.0 * i) * exp(-6.0 * t) + 0.16 * sin(a * 5.4 * i) * exp(-34.0 * t))


## A little bell.
func _ring(out: PackedFloat32Array, start: float, hz: float, loud: float, fades: float) -> void:
	var first := int(start * RATE)
	var a := TAU * hz / RATE
	for i in out.size() - first:
		var t := float(i) / RATE
		var soft := exp(-fades * t) * minf(1.0, i / 30.0)
		if soft < 0.004 and i > 200:
			break
		out[first + i] += loud * soft * (sin(a * i) + 0.24 * sin(a * 2.76 * i) * exp(-9.0 * t))


## Air that is cut: hiss through a gate that slides from one pitch to another. The higher
## `sharp`, the more it whistles.
func _air(seconds: float, loud: float, from: float, to: float, sharp: float, seeded: int) -> PackedFloat32Array:
	var out := _empty(seconds)
	var rng := RandomNumberGenerator.new()
	rng.seed = seeded
	var low := 0.0
	var band := 0.0
	var many := out.size()
	for i in many:
		var t := float(i) / many
		var f := 2.0 * sin(PI * lerpf(from, to, t) / RATE)
		var high := rng.randf_range(-1.0, 1.0) - low - band / sharp
		band += f * high
		low += f * band
		out[i] = band * loud * sin(PI * pow(t, 0.7)) * 0.7
	return out


## Water: hiss that gets darker as it falls back, and `drops` drops after it.
func _water(seconds: float, loud: float, bright: float, dark: float, drops: int) -> PackedFloat32Array:
	var out := _empty(seconds)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seconds * 1000.0) + drops
	var soft := 0.0
	var softer := 0.0
	var many := out.size()
	for i in many:
		var t := float(i) / many
		var open := lerpf(bright, dark, sqrt(t))
		soft += (rng.randf_range(-1.0, 1.0) - soft) * open
		softer += (soft - softer) * open
		out[i] = (soft * 0.5 + softer) * loud * minf(1.0, i / 60.0) * (1.0 - t) * (1.0 - t) * 1.5
	for k in drops:
		var at := rng.randf_range(0.04, 0.8) * seconds
		var hz := rng.randf_range(520.0, 1500.0)
		_blip(out, at, minf(rng.randf_range(0.025, 0.06), seconds - at - 0.005), hz, hz * rng.randf_range(1.4, 1.9), loud * rng.randf_range(0.1, 0.24))
	return out


## [when, note] and so on, on the thumb piano.
func _song(notes: Array, seconds: float, _soft := true) -> AudioStreamWAV:
	const STEPS := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
	var out := _empty(seconds)
	for note: Array in notes:
		var name_: String = note[1]
		var step: int = STEPS[name_[0]] + (int(name_[1]) - 4) * 12
		var hz := 261.63 * pow(2.0, step / 12.0)
		var low := int(name_[1]) == 4
		_pluck(out, note[0], hz, 0.13 if low else 0.27, 2.6 if low else 4.2)
	return _wav(out)


## The taut line: a string that never stops. Every tone fits a whole number of times into it.
func _singing() -> AudioStreamWAV:
	var out := _empty(0.5)
	var many := out.size()
	for i in many:
		var t := float(i) / many
		var tone := sin(TAU * 110.0 * t) * 0.4 + sin(TAU * 220.0 * t) * 0.3 + sin(TAU * 332.0 * t) * 0.2 + sin(TAU * 554.0 * t) * 0.1
		out[i] = tone * (0.72 + 0.28 * sin(TAU * 8.0 * t)) * 0.6
	var wav := _wav(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = many
	return wav


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav
