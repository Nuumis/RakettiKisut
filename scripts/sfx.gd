extends Node
## Short effects are made here from simple tones and played by name with
## `Sfx.play("coin")`. The recorded voices of the characters (voices.gd) are played
## here too, and `Sfx.music` is the music (music.gd).

signal music_changed(on: bool)

const Music := preload("res://scripts/music.gd")
const RATE := 22050
## How much softer the narrator is than the characters: as loud as the effects.
const NARRATOR_DB := -7.0

var music: Music
var music_on: bool:
	get:
		return music.on

var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _speaker: AudioStreamPlayer  # what somebody says to her, or the narrator reads
var _callers: Array[AudioStreamPlayer] = []  # what is shouted round about
var _next_words: AudioStream  # a message that waits for its turn
var _calling: AudioStreamPlayer  # who called out last near her, and when
var _called_at := 0
var _next_voice := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = Music.new()
	add_child(music)
	for i in 8:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)

	_speaker = AudioStreamPlayer.new()
	add_child(_speaker)
	_speaker.finished.connect(_say_next)
	for i in 3:
		var caller := AudioStreamPlayer.new()
		add_child(caller)
		caller.finished.connect(_say_next)
		_callers.append(caller)

	# Each note is [start pitch, end pitch, start time, length, loudness].
	_sounds["blip"] = _tones([[700.0, 700.0, 0.0, 0.06, 0.3]])
	_sounds["open"] = _tones([[520.0, 520.0, 0.0, 0.07, 0.3], [780.0, 780.0, 0.06, 0.1, 0.3]])
	_sounds["close"] = _tones([[780.0, 780.0, 0.0, 0.06, 0.25], [520.0, 520.0, 0.05, 0.09, 0.25]])
	_sounds["coin"] = _tones([[988.0, 988.0, 0.0, 0.08, 0.35], [1319.0, 1319.0, 0.07, 0.24, 0.35]])
	_sounds["buy"] = _tones([[784.0, 784.0, 0.0, 0.08, 0.3], [988.0, 988.0, 0.07, 0.08, 0.3],
			[1175.0, 1175.0, 0.14, 0.26, 0.3]])
	_sounds["nope"] = _tones([[220.0, 170.0, 0.0, 0.18, 0.3]])
	_sounds["cast"] = _tones([[480.0, 900.0, 0.0, 0.2, 0.2]])
	_sounds["plop"] = _tones([[520.0, 160.0, 0.0, 0.14, 0.45]])
	_sounds["bite"] = _tones([[1047.0, 1047.0, 0.0, 0.07, 0.4], [1047.0, 1047.0, 0.11, 0.07, 0.4],
			[1319.0, 1319.0, 0.22, 0.14, 0.4]])
	_sounds["catch"] = _tones([[523.0, 523.0, 0.0, 0.1, 0.35], [659.0, 659.0, 0.09, 0.1, 0.35],
			[784.0, 784.0, 0.18, 0.1, 0.35], [1047.0, 1047.0, 0.27, 0.36, 0.4]])
	_sounds["jump"] = _tones([[330.0, 520.0, 0.0, 0.12, 0.2]])
	_sounds["flip"] = _tones([[420.0, 840.0, 0.0, 0.13, 0.2], [630.0, 1260.0, 0.07, 0.15, 0.14]])
	_sounds["dash"] = _noise(0.26, 0.5, 0.24, 0.0)
	_sounds["eat"] = _tones([[330.0, 260.0, 0.0, 0.09, 0.3], [300.0, 230.0, 0.12, 0.09, 0.3],
			[660.0, 880.0, 0.26, 0.16, 0.25]])
	_sounds["gulp"] = _tones([[260.0, 180.0, 0.0, 0.09, 0.3], [300.0, 200.0, 0.13, 0.09, 0.3],
			[340.0, 220.0, 0.26, 0.1, 0.3]])
	_sounds["sparkle"] = _tones([[1319.0, 1319.0, 0.0, 0.08, 0.22], [1568.0, 1568.0, 0.07, 0.08, 0.22],
			[2093.0, 2093.0, 0.14, 0.22, 0.22]])
	_sounds["chirp"] = _tones([[1500.0, 2000.0, 0.0, 0.07, 0.22], [1700.0, 2300.0, 0.1, 0.09, 0.22]])
	_sounds["bark"] = _tones([[420.0, 300.0, 0.0, 0.11, 0.4], [460.0, 310.0, 0.17, 0.13, 0.4]])
	_sounds["bleat"] = _tones([[760.0, 700.0, 0.0, 0.09, 0.24], [820.0, 700.0, 0.1, 0.09, 0.24], [780.0, 620.0, 0.2, 0.16, 0.24]])
	_sounds["monkey"] = _tones([[520.0, 640.0, 0.0, 0.1, 0.3], [560.0, 720.0, 0.13, 0.1, 0.32], [900.0, 1150.0, 0.28, 0.1, 0.26], [980.0, 1250.0, 0.4, 0.13, 0.28]])
	_sounds["drum"] = _drum()
	_sounds["pop"] = _tones([[260.0, 980.0, 0.0, 0.09, 0.5], [1320.0, 1760.0, 0.07, 0.12, 0.16]])
	_sounds["chime"] = _tones([[1047.0, 1047.0, 0.0, 0.5, 0.2], [1568.0, 1568.0, 0.1, 0.6, 0.18], [2093.0, 2093.0, 0.2, 0.7, 0.12]])
	_sounds["whoosh"] = _noise(0.55, 0.22, 0.12, 0.0)
	_sounds["snow"] = _noise(0.14, 0.4, 0.22, 60.0)
	_sounds["go"] = _tones([[784.0, 784.0, 0.0, 0.1, 0.35], [1175.0, 1175.0, 0.12, 0.4, 0.4]])
	_sounds["meow"] = _meow(0.0)
	_sounds["meow2"] = _meow(1.0)
	_sounds["whistle"] = _whistle()
	_sounds["sizzle"] = _noise(1.3, 0.16, 0.9, 0.0)
	_sounds["chug"] = _noise(0.16, 0.2, 0.25, 70.0)
	_sounds["land"] = _noise(0.09, 0.35, 0.15, 90.0)
	_sounds["step"] = _noise(0.05, 0.16, 0.35, 0.0)
	_sounds["splash"] = _noise(0.28, 0.3, 0.5, 0.0)
	# Her toys that shoot: a soft dart, a snowball, the string of the hook, a dart
	# that sticks, a hit, the drum that turns, and the gun coming up to her eye.
	_sounds["thwip"] = _shot(0.16, 1500.0, 300.0, 0.34, 0.5, 0.6)
	_sounds["foomp"] = _shot(0.3, 300.0, 62.0, 0.75, 0.42, 0.22)
	_sounds["twang"] = _tones([[190.0, 180.0, 0.0, 0.3, 0.34], [382.0, 360.0, 0.0, 0.2, 0.2], [1500.0, 700.0, 0.0, 0.05, 0.16]])
	_sounds["stick"] = _tones([[880.0, 250.0, 0.0, 0.05, 0.45], [300.0, 420.0, 0.05, 0.09, 0.2]])
	_sounds["hit"] = _tones([[660.0, 1320.0, 0.0, 0.07, 0.35], [1568.0, 1568.0, 0.06, 0.1, 0.28], [2093.0, 2093.0, 0.12, 0.22, 0.24]])
	_sounds["ratchet"] = _tones([[1900.0, 900.0, 0.1, 0.02, 0.4], [2400.0, 1100.0, 0.16, 0.02, 0.4], [1500.0, 700.0, 0.22, 0.03, 0.5]])
	_sounds["sight"] = _tones([[900.0, 1300.0, 0.0, 0.03, 0.3], [1500.0, 1500.0, 0.05, 0.05, 0.26]])

	_sounds["bell"] = _bell(349.23, 2.6)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sounds.has(sound):
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = _sounds[sound]
	voice.volume_db = volume_db - 6.0
	voice.pitch_scale = pitch
	voice.play()


## Somebody says something: one voice at a time. The music is softer meanwhile.
func speak(words: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	_next_words = null
	_speaker.stream = words
	_speaker.volume_db = volume_db
	_speaker.pitch_scale = pitch
	_speaker.play()


## The narrator reads a message when what is being said has been said. If several messages
## come meanwhile, only the newest of them is read.
func speak_next(words: AudioStream) -> void:
	if speaking() and _speaker.stream == words:
		return
	# The very end of a recording is silence, and need not be waited for.
	var busy := speaking() and _speaker.stream.get_length() - _speaker.get_playback_position() > 0.25
	var called_just_now := _calling != null and _calling.playing and Time.get_ticks_msec() - _called_at < 100
	if busy or called_just_now:
		_next_words = words
	else:
		speak(words, 1.0, NARRATOR_DB)


func _say_next() -> void:
	if _next_words != null and not speaking():
		speak(_next_words, 1.0, NARRATOR_DB)


func hush() -> void:
	_next_words = null
	_speaker.stop()


## Stops these words, if they are being said. A message that waits is then read.
func cut_short(words: AudioStream) -> void:
	if words != null and speaking() and _speaker.stream == words:
		_speaker.stop()
		_say_next()


func speaking() -> bool:
	return _speaker.playing


## Somebody (`who`) calls out `away` metres from the camera. It is heard over the
## others, but softly while somebody is talking to her. Nobody talks over themselves.
func call_out(who: Node, words: AudioStream, away: float, pitch := 1.0) -> void:
	if away > 45.0:
		return
	var free: AudioStreamPlayer = null
	for caller in _callers:
		if caller.playing and caller.get_meta("who", 0) == who.get_instance_id():
			free = caller
			break
		if free == null and not caller.playing:
			free = caller
	if free == null:
		return
	free.set_meta("who", who.get_instance_id())
	free.stream = words
	free.volume_db = -2.0 - 0.45 * away - (9.0 if speaking() else 0.0)
	free.pitch_scale = pitch
	free.play()
	if away < 12.0:
		_calling = free
		_called_at = Time.get_ticks_msec()


## Turns the music on or off in this copy of the game, without remembering it.
func set_music(on: bool) -> void:
	music.turn(on)
	music_changed.emit(on)


## She turns it on or off herself, and it stays so.
func choose_music(on: bool) -> void:
	music.choose_on(on)
	music_changed.emit(on)


func toggle_music() -> void:
	choose_music(not music_on)
	Game.toast.emit("Musiikki päällä" if music_on else "Musiikki pois")


func _process(_delta: float) -> void:
	music.words = speaking()


## Builds a sound out of one or more beeps that can slide in pitch.
func _tones(notes: Array) -> AudioStreamWAV:
	var total := 0.0
	for note in notes:
		total = maxf(total, float(note[2]) + float(note[3]))
	var buffer := PackedFloat32Array()
	buffer.resize(int(total * RATE) + 2)
	for note in notes:
		var from_pitch: float = note[0]
		var to_pitch: float = note[1]
		var first := int(float(note[2]) * RATE)
		var length := int(float(note[3]) * RATE)
		var loudness: float = note[4]
		var phase := 0.0
		for i in length:
			var t := float(i) / float(length)
			phase += TAU * lerpf(from_pitch, to_pitch, t) / RATE
			var envelope := minf(1.0, float(i) / (0.004 * RATE)) * pow(1.0 - t, 1.6)
			buffer[first + i] += (sin(phase) + 0.3 * sin(phase * 2.0)) * envelope * loudness
	return _wav(buffer)


## A soft burst of hiss, optionally with a low thump under it: footsteps, landing, splash.
func _noise(seconds: float, loudness: float, brightness: float, thump_pitch: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var hiss := 0.0
	var phase := 0.0
	for i in length:
		var t := float(i) / float(length)
		hiss = lerpf(hiss, rng.randf_range(-1.0, 1.0), brightness)
		phase += TAU * thump_pitch / RATE
		var envelope := minf(1.0, float(i) / (0.003 * RATE)) * pow(1.0 - t, 2.0)
		buffer[i] = (hiss + sin(phase) * 0.6) * envelope * loudness
	return _wav(buffer)


## A shot of a toy: a tone that drops from one pitch to another, and a puff of air.
func _shot(seconds: float, from: float, to: float, tone: float, air: float, brightness: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var hiss := 0.0
	var phase := 0.0
	for i in length:
		var t := float(i) / float(length)
		phase += TAU * lerpf(to, from, exp(-t * 9.0)) / RATE
		hiss = lerpf(hiss, rng.randf_range(-1.0, 1.0), brightness)
		var start := minf(1.0, float(i) / (0.002 * RATE))
		buffer[i] = (sin(phase) * tone * pow(1.0 - t, 2.2) + hiss * air * pow(1.0 - t, 3.5)) * start
	return _wav(buffer)


## A steady rumble that can be repeated for ever without a seam: the meteor,
## and the rocket's engine. It has some middle tones as well as low ones, so
## that small laptop speakers can play it too.
func rumble() -> AudioStreamWAV:
	var seconds := 2.0
	var length := int(seconds * RATE)
	var blend := int(0.25 * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hiss := PackedFloat32Array()
	hiss.resize(length + blend)
	var deep := 0.0
	var mid := 0.0
	for i in length + blend:
		var raw := rng.randf_range(-1.0, 1.0)
		deep = lerpf(deep, raw, 0.02)
		mid = lerpf(mid, raw, 0.09)
		hiss[i] = deep * 3.2 + mid * 1.1
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	for i in length:
		var t := float(i) / RATE
		var rough := hiss[i]
		if i < blend:
			# The end of the sound melts into its beginning.
			rough = lerpf(hiss[length + i], hiss[i], float(i) / blend)
		# Every tone fits a whole number of times into the sound.
		var tones := sin(TAU * 55.0 * t) * 0.5 + sin(TAU * 82.5 * t) * 0.35 + sin(TAU * 110.0 * t) * 0.25
		buffer[i] = (rough + tones) * (0.8 + 0.2 * sin(TAU * 3.0 * t)) * 0.42
	var wav := _wav(buffer)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = length
	return wav


## The putter of a small engine, to be repeated for ever. It is played faster
## when the bike goes faster (dirt_bike.gd).
func engine() -> AudioStreamWAV:
	var length := int(0.5 * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var soft := 0.0
	for i in length:
		var t := float(i) / length
		# Every tone fits a whole number of times into the sound: 24 puffs in all.
		var puff := fposmod(t * 24.0, 1.0)
		var beat := exp(-puff * 4.5) * minf(1.0, puff * 14.0)
		soft = lerpf(soft, rng.randf_range(-1.0, 1.0), 0.16)
		var tone := sin(TAU * 48.0 * t) * 0.5 + sin(TAU * 96.0 * t) * 0.42 + sin(TAU * 144.0 * t) * 0.24 + sin(TAU * 12.0 * t) * 0.1
		buffer[i] = (tone * (0.35 + beat * 0.8) + soft * beat * 0.5) * 0.5
	var wav := _wav(buffer)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = length
	return wav


## Three beats on a hollow wooden drum.
func _drum() -> AudioStreamWAV:
	var length := int(0.8 * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	for beat in [[0.0, 150.0, 0.5], [0.2, 190.0, 0.4], [0.36, 150.0, 0.55]]:
		var phase := 0.0
		var first := int(float(beat[0]) * RATE)
		for i in length - first:
			var t := float(i) / RATE
			phase += TAU * float(beat[1]) * (1.0 + 0.5 * exp(-t * 40.0)) / RATE
			buffer[first + i] += (sin(phase) + 0.3 * sin(phase * 2.4)) * exp(-t * 13.0) * minf(1.0, t * 500.0) * float(beat[2])
	return _wav(buffer)


## A cat's meow: the pitch climbs quickly and then falls away. `shape` 0 to 1
## gives slightly different cats.
func _meow(shape: float) -> AudioStreamWAV:
	var seconds := 0.5 + shape * 0.12
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var phase := 0.0
	for i in length:
		var t := float(i) / float(length)
		var pitch := 0.0
		if t < 0.28:
			pitch = lerpf(560.0, 900.0, sin(t / 0.28 * PI * 0.5))
		else:
			pitch = lerpf(900.0, 470.0 - shape * 60.0, pow((t - 0.28) / 0.72, 0.8))
		pitch *= 1.0 + 0.012 * sin(t * seconds * TAU * 9.0)
		phase += TAU * pitch / RATE
		var voice := sin(phase) + 0.55 * sin(phase * 2.0) + 0.4 * sin(phase * 3.0) + 0.18 * sin(phase * 5.0)
		var envelope := minf(1.0, t / 0.06) * minf(1.0, (1.0 - t) / 0.25)
		buffer[i] = voice * envelope * 0.2
	return _wav(buffer)


## A train whistle: two soft toots of two notes at once.
func _whistle() -> AudioStreamWAV:
	var seconds := 0.75
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in length:
		var t := float(i) / RATE
		var toot := 0.0
		if t < 0.26:
			toot = sin(t / 0.26 * PI)
		elif t > 0.34:
			toot = sin((t - 0.34) / (seconds - 0.34) * PI)
		var voice := sin(TAU * 740.0 * t) + 0.8 * sin(TAU * 988.0 * t) + rng.randf_range(-0.2, 0.2)
		buffer[i] = voice * toot * 0.16
	return _wav(buffer)


## One music-box note that rings and fades.
func _bell(pitch: float, seconds: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	for i in length:
		var t := float(i) / RATE
		var ring := sin(TAU * pitch * t) * exp(-t * 2.2)
		ring += 0.32 * sin(TAU * pitch * 2.0 * t) * exp(-t * 3.5)
		ring += 0.12 * sin(TAU * pitch * 4.0 * t) * exp(-t * 6.0)
		buffer[i] = ring * minf(1.0, t / 0.006) * 0.5
	return _wav(buffer)


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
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
