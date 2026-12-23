extends AudioStreamPlayer
## The whistle of the steam engine, for playing on: it blows as long as the cord is pulled,
## so a short pull is a short toot and a long one goes on and on. It starts a little low and
## slides up, and sinks again as it stops, as a real one does.
##
## The loop is made here from three notes and some breath, the first time it is needed.

const RATE := 22050
## The three notes (they fit an even number of times into the half second of the loop).
const NOTES := [[494.0, 0.55], [740.0, 1.0], [988.0, 0.8]]
const LOUD := -14.0
## However short the pull, it sounds this long.
const SHORTEST := 0.16

static var _loop: AudioStreamWAV

## How loud it is where she is, 0 to 1.
var near := 1.0

## The tram has no steam: its gong goes kling-kling-kling as long as the cord is pulled.
var gong := false

var _held := false
var _next := 0.0
var _high := false
var _left := 0.0
var _breath := 0.0


func _ready() -> void:
	set_process(false)


func blow(on: bool) -> void:
	_held = on
	if not on:
		return
	_left = SHORTEST
	if gong:
		set_process(true)
		return
	if _loop == null:
		_loop = _make()
	stream = _loop
	if not playing:
		_breath = 0.0
		volume_db = -80.0
		play()
	set_process(true)


func is_blowing() -> bool:
	return _held or _left > 0.0


func _process(delta: float) -> void:
	_left -= delta
	var on := is_blowing()
	if gong:
		_next -= delta
		if _next <= 0.0 and on:
			_next = 0.21
			_high = not _high
			Sfx.play("rail_gong", -9.0 + linear_to_db(maxf(near, 0.01)), 1.06 if _high else 1.0)
		elif not on and _next <= 0.0:
			set_process(false)
		return
	_breath = move_toward(_breath, 1.0 if on else 0.0, delta / (0.09 if on else 0.24))
	if _breath <= 0.0 and not on:
		stop()
		set_process(false)
		return
	volume_db = LOUD + linear_to_db(maxf(_breath * near, 0.0001))
	pitch_scale = lerpf(0.86, 1.0, 1.0 - pow(1.0 - _breath, 2.0)) * (1.0 + 0.004 * sin(Time.get_ticks_msec() * 0.034))


static func _make() -> AudioStreamWAV:
	var length := RATE / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# The breath, whose end runs into its beginning.
	var air := PackedFloat32Array()
	air.resize(length)
	var low := 0.0
	for i in length + 400:
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.5)
		if i < length:
			air[i] = low
		else:
			air[i - length] = lerpf(low, air[i - length], (i - length) / 400.0)
	var bytes := PackedByteArray()
	bytes.resize(length * 2)
	for i in length:
		var t := float(i) / RATE
		var voice := air[i] * 0.22
		for note: Array in NOTES:
			voice += sin(TAU * float(note[0]) * t) * float(note[1]) * 0.34
			voice += sin(TAU * float(note[0]) * 2.0 * t) * float(note[1]) * 0.05
		bytes.encode_s16(i * 2, int(clampf(voice, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = length
	return wav
