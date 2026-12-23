extends "res://scripts/cat_works/work.gd"
## A cat plays the guitar, slowly and softly, picking one string after another; then it rests and looks into the fire.
## [listed in cat_works/all.gd as "guitar"; its tool is in models/lake_camp.py]
## The strings are made here, by the sum of Karplus and Strong: a pluck that rings and goes dull.

enum { GUITAR, NOTE, NOTE2, NOTE3 }

## Seconds from one string to the next.
const STEP := 0.40
## The chords, four strings each, in half tones from A (110 Hz); one bar of eight strings for each.
const CHORDS := [[3, 10, 15, 19], [2, 10, 14, 19], [0, 7, 12, 15], [-4, 8, 12, 15], [3, 10, 15, 19], [-4, 3, 12, 17], [-2, 5, 10, 14], [3, 10, 15, 22]]
const PICKS := [0, 1, 2, 3, 2, 1, 3, 2]
## Now and then a string of a melody over them: bar -> [which step, tone].
const SONG := [[4, 22], [0, 26], [4, 24], [2, 20], [4, 22], [4, 24], [6, 22], [6, 27]]
const RATE := 22050

static var _string: AudioStreamWAV

var _step := -1
var _pluck := 0.0
var _high := 0.0
var _high_to := 0.3
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


static func make(_what: String) -> RefCounted:
	return new()


func _init() -> void:
	seats = ["chair"]
	lengths = {"play": STEP * 64.0 + 2.0, "rest": 6.0}
	main = ["play", "rest"]
	rounds = Vector2i(20, 30)
	still = "rest"
	waver = LEFT


func begin() -> void:
	take_tool("cat_guitar")


func began() -> void:
	_step = -1


func next() -> String:
	return "rest" if act == "play" else "play"


func _playing() -> float:
	return smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(long - 1.4, long - 0.4, t)) if act == "play" else 0.0


func move(p: PackedFloat32Array) -> void:
	var on := _playing()
	var bar := t / (STEP * 8.0)
	p[K.LEAN] += 0.09 * sin(bar * PI) * on
	p[K.FACE_TIP] += 0.14 * sin(bar * PI - 0.5) * on
	p[K.HEAD] += 0.05 * on + 0.03 * sin(bar * TAU * 2.0) * on
	p[K.TAIL_HOOK] = 0.28 * sin(bar * PI) * on
	bliss(p, on * smoothstep(-0.1, 0.5, sin(bar * PI * 0.5 + 0.4)))
	if act == "rest":
		p[K.FACE_X] += 0.35 * sin(t * 0.8) * hump(1.0, 6.0, t) * (1.0 - hailing)


func hands() -> void:
	var size := fit()
	var on := _playing()
	var bar := t / (STEP * 8.0)
	var middle := f * Vector3(0.012, -0.060 * arm + 0.003 * sin(bar * PI), -fur - 0.040)
	var turn := f.basis * rz(0.30 + 0.03 * sin(bar * PI) * on) * ry(0.16) * rx(0.10)
	put(GUITAR, middle, turn, size)
	var frame := Transform3D(turn, middle)
	# The left paw picks the strings over the hole, the right one goes up and down the neck.
	var pick := frame * (Vector3(0.012 + 0.006 * sin(_pluck * PI), 0.024 - 0.030 * _pluck, -0.036) * size)
	paw(LEFT, pick, turn * Vector3(0.75, -0.55, -0.25), turn * Vector3(0.0, -0.1, 1.0), f.basis * Vector3(-1.0, -0.6, 0.2))
	var grip_at := frame * (Vector3(0.120 + 0.045 * _high, -0.006, -0.020) * size)
	paw(RIGHT, grip_at, turn * Vector3(-0.15, 0.9, -0.35), turn * Vector3(0.0, 0.2, 1.0), f.basis * Vector3(1.0, -0.8, 0.3))
	for i in 3:
		var s := fposmod(t / 4.2 + i / 3.0, 1.0)
		var out := (-1.0 if i % 2 else 1.0)
		var from := middle + Vector3(out * 0.08, 0.13, -0.02)
		put(NOTE + i, from + Vector3(out * (0.10 * s + 0.030 * sin(s * 9.0 + i)), 0.34 * s, -0.04 * s), ry(0.25 * sin(s * 7.0)) * rz(0.25 * sin(s * 8.0 + i)), on * size * 0.85 * hump(0.0, 1.0, s))


func happen() -> void:
	var delta := maxf(t - maxf(_t_before, 0.0), 0.0)
	_pluck = move_toward(_pluck, 0.0, delta * 4.0)
	_high = lerpf(_high, _high_to, 1.0 - exp(-9.0 * delta))
	if act != "play":
		return
	var now := int(floorf((t - 0.6) / STEP))
	if now == _step or now < 0 or now >= 64:
		return
	_step = now
	var chord: Array = CHORDS[now / 8]
	_pluck = 1.0
	_high_to = [0.0, -0.4, 0.6, 1.0][(now / 8) % 4]
	_play(chord[PICKS[now % 8]], -4.0 if now % 8 == 0 else -8.0)
	if int(SONG[now / 8][0]) == now % 8:
		_play(SONG[now / 8][1], -5.0)
	if now == 63:
		for tone: int in chord:
			_play(tone, -8.0)


func _play(tone: int, loud: float) -> void:
	var camera := cat.get_viewport().get_camera_3d() if cat.is_inside_tree() else null
	if camera == null or not cat.is_visible_in_tree():
		return
	var away := camera.global_position.distance_to(cat.global_position)
	if away > HEARD * 1.8:
		return
	if _string == null:
		_string = _strung()
	if _voices.size() < 6:
		var one := AudioStreamPlayer.new()
		one.stream = _string
		cat.add_child(one)
		_voices.append(one)
	var voice := _voices[_next % _voices.size()]
	_next += 1
	if not is_instance_valid(voice):
		return
	voice.volume_db = loud - 7.0 - 20.0 * smoothstep(3.0, HEARD * 1.8, away)
	voice.pitch_scale = pow(2.0, (tone - 12) / 12.0)
	voice.play()


## One string of 220 Hz.
static func _strung() -> AudioStreamWAV:
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	var period := 100
	var line := PackedFloat32Array()
	line.resize(period)
	var last := 0.0
	for i in period:
		last = lerpf(last, noise.randf_range(-1.0, 1.0), 0.45)  # (a soft paw, not a pick)
		line[i] = last
	var long_ := int(RATE * 2.4)
	var samples := PackedFloat32Array()
	samples.resize(long_)
	for i in long_:
		var k := i % period
		var after := (k + 1) % period
		var out := line[k]
		samples[i] = out * 0.75 * minf(1.0, float(long_ - i) / 4000.0)
		line[k] = (out * 0.52 + line[after] * 0.48) * 0.9968
	return Sfx._wav(samples)
