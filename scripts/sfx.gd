extends Node
## Short effects are made here from simple tones and played by name with
## `Sfx.play("coin")`. The recorded voices of the characters (voices.gd) are played
## here too, and `Sfx.music` is the music (music.gd).

signal music_changed(on: bool)

const Music := preload("res://scripts/music.gd")
const AnimalSounds := preload("res://scripts/critters/animal_sounds.gd")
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

	# elaimet2: birds, frogs, seals and others: critters/animal_sounds.gd
	for name: String in AnimalSounds.NOTES:
		_sounds[name] = null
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
	_sounds["crunch"] = _crunch()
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
	# (The star cannon: a round, soft "pyow" with a little bell in it.)
	_sounds["starshot"] = _tones([[300.0, 520.0, 0.0, 0.16, 0.34], [784.0, 1047.0, 0.04, 0.2, 0.16], [1568.0, 2093.0, 0.1, 0.3, 0.08]])
	_sounds["twang"] = _tones([[190.0, 180.0, 0.0, 0.3, 0.34], [382.0, 360.0, 0.0, 0.2, 0.2], [1500.0, 700.0, 0.0, 0.05, 0.16]])
	_sounds["stick"] = _tones([[880.0, 250.0, 0.0, 0.05, 0.45], [300.0, 420.0, 0.05, 0.09, 0.2]])
	_sounds["hit"] = _tones([[660.0, 1320.0, 0.0, 0.07, 0.35], [1568.0, 1568.0, 0.06, 0.1, 0.28], [2093.0, 2093.0, 0.12, 0.22, 0.24]])
	_sounds["ratchet"] = _tones([[1900.0, 900.0, 0.1, 0.02, 0.4], [2400.0, 1100.0, 0.16, 0.02, 0.4], [1500.0, 700.0, 0.22, 0.03, 0.5]])
	_sounds["sight"] = _tones([[900.0, 1300.0, 0.0, 0.03, 0.3], [1500.0, 1500.0, 0.05, 0.05, 0.26]])

	_sounds["bell"] = _bell(349.23, 2.6)

	# yopuoli: the gong of the tram, and its wheels over a joint of the rails.
	_sounds["rail_gong"] = _bell(880.0, 0.9)
	_sounds["frog_song"] = _frog(220.0, 0.55)
	_sounds["rail_clack"] = _tones([[210.0, 130.0, 0.0, 0.06, 0.30], [185.0, 115.0, 0.13, 0.06, 0.24]])

	# talot: the bell over the door of a shop, hay one lands in, and a jelly.
	_sounds["doorbell"] = _tones([[1568.0, 1568.0, 0.0, 0.5, 0.16], [3136.0, 3136.0, 0.0, 0.2, 0.05], [2093.0, 2093.0, 0.11, 0.7, 0.14], [1568.0, 1568.0, 0.25, 0.5, 0.07]])
	_sounds["hay"] = _noise(0.24, 0.26, 0.55, 0.0)
	_sounds["blub"] = _tones([[252.0, 261.63, 0.0, 0.32, 0.34], [504.0, 523.25, 0.0, 0.22, 0.14], [784.9, 784.9, 0.0, 0.1, 0.06]])  # (one note of the singing fish: a C)
	_sounds["kukkuu"] = _tones([[515.0, 523.25, 0.0, 0.3, 0.3], [1046.5, 1046.5, 0.0, 0.2, 0.07], [1569.75, 1569.75, 0.0, 0.06, 0.05]])  # (one note of the clocks: a C)
	_sounds["boing"] = _tones([[150.0, 330.0, 0.0, 0.16, 0.34], [330.0, 230.0, 0.15, 0.14, 0.24], [230.0, 280.0, 0.28, 0.14, 0.14]])
	# leikkipuisto: a rope that creaks on its beam, a stump that rings like a marimba, and the joy of going fast.
	_sounds["creak"] = _tones([[176.0, 214.0, 0.0, 0.16, 0.10], [352.0, 424.0, 0.0, 0.12, 0.05], [205.0, 168.0, 0.20, 0.15, 0.07]])
	_sounds["log"] = _tones([[523.25, 523.25, 0.0, 0.42, 0.34], [2093.0, 2093.0, 0.0, 0.09, 0.07], [1046.5, 1046.5, 0.0, 0.16, 0.05]])
	_sounds["wee"] = _tones([[560.0, 1120.0, 0.0, 0.26, 0.13], [1120.0, 1240.0, 0.24, 0.16, 0.12], [1240.0, 830.0, 0.38, 0.30, 0.09]])
	# kalat: a leaf of the fish book that turns over.
	_sounds["page"] = _brush(0.30, 0.22, 0.55, 0.45)

	# sankari: the page where the hero is made (ui_maker.gd): a plucked string for every place on a shelf, the puff
	# of the dice, and the little tune when the child is ready.
	_sounds["maker_note"] = _tones([[523.25, 523.25, 0.0, 0.42, 0.26], [1046.5, 1046.5, 0.0, 0.16, 0.09], [1569.8, 1569.8, 0.0, 0.06, 0.04]])
	_sounds["maker_poof"] = _tones([[196.0, 620.0, 0.0, 0.16, 0.24], [784.0, 784.0, 0.10, 0.34, 0.15], [988.0, 988.0, 0.17, 0.34, 0.14], [1318.5, 1318.5, 0.24, 0.55, 0.13]])
	_sounds["maker_ready"] = _tones([[523.25, 523.25, 0.0, 0.30, 0.20], [659.26, 659.26, 0.11, 0.30, 0.20], [783.99, 783.99, 0.22, 0.34, 0.20], [1046.5, 1046.5, 0.33, 0.8, 0.22], [1568.0, 1568.0, 0.33, 0.5, 0.06]])

	# koti: cloth that whirls round her, clothes on a rail that she touches, a drawer, and three notes of a lullaby.
	_sounds["whirl"] = _noise(0.62, 0.20, 0.30, 0.0)
	_sounds["cloth"] = _noise(0.16, 0.12, 0.5, 0.0)
	_sounds["squeak"] = _tones([[2500.0, 3300.0, 0.0, 0.07, 0.16], [3100.0, 2600.0, 0.10, 0.08, 0.16]])
	_sounds["drawer"] = _tones([[170.0, 120.0, 0.0, 0.07, 0.35], [240.0, 180.0, 0.09, 0.05, 0.25]])
	_sounds["lullaby"] = _tones([[659.3, 659.3, 0.0, 0.9, 0.20], [784.0, 784.0, 0.75, 0.9, 0.18], [523.3, 523.3, 1.5, 1.8, 0.22]])

	# tavarat: one tube of wind chimes, and a wooden skittle that is knocked over.
	_sounds["tube"] = _tones([[1047.0, 1047.0, 0.0, 1.7, 0.20], [2889.0, 2889.0, 0.0, 0.7, 0.07], [5660.0, 5660.0, 0.0, 0.2, 0.03]])
	_sounds["wood"] = _tones([[520.0, 430.0, 0.0, 0.06, 0.34], [1240.0, 1100.0, 0.0, 0.03, 0.16], [2300.0, 1900.0, 0.0, 0.012, 0.10]])

	# kyla: the big bell of the village (made when it is first rung: it takes a moment), a coin that drops into water.
	_sounds["plop"] = _tones([[420.0, 900.0, 0.0, 0.07, 0.30], [700.0, 1500.0, 0.05, 0.06, 0.16], [2093.0, 2093.0, 0.12, 0.5, 0.08], [3136.0, 3136.0, 0.20, 0.6, 0.06]])
	# elaimet1: a cow, a pig and a pony, all of them soft and a little funny.
	_sounds["moo"] = _tones([[196.0, 233.0, 0.0, 0.26, 0.24], [392.0, 466.0, 0.0, 0.26, 0.10], [233.0, 165.0, 0.24, 0.62, 0.26], [466.0, 330.0, 0.24, 0.55, 0.10], [699.0, 495.0, 0.24, 0.35, 0.04]])
	_sounds["oink"] = _tones([[210.0, 340.0, 0.0, 0.08, 0.26], [630.0, 1020.0, 0.0, 0.07, 0.08], [240.0, 170.0, 0.13, 0.11, 0.26], [720.0, 510.0, 0.13, 0.09, 0.08]])
	_sounds["neigh"] = _tones([[620.0, 880.0, 0.0, 0.12, 0.17], [900.0, 800.0, 0.11, 0.08, 0.17], [860.0, 740.0, 0.18, 0.08, 0.16], [790.0, 670.0, 0.25, 0.08, 0.15], [710.0, 590.0, 0.32, 0.09, 0.13], [620.0, 440.0, 0.40, 0.20, 0.11]])

	# maatila: a hoof (clip and clop come from the pitch), a jet of milk into the pail, an egg into the basket, shears, a tug at a carrot.
	_sounds["hoof"] = _tones([[410.0, 300.0, 0.0, 0.05, 0.34], [980.0, 760.0, 0.0, 0.022, 0.16], [165.0, 120.0, 0.0, 0.06, 0.22]])
	_sounds["milk"] = _tones([[880.0, 1240.0, 0.0, 0.20, 0.07], [1320.0, 1860.0, 0.0, 0.17, 0.05], [2640.0, 3300.0, 0.0, 0.10, 0.025]])
	_sounds["snip"] = _tones([[2300.0, 2900.0, 0.0, 0.03, 0.10], [3100.0, 2500.0, 0.06, 0.035, 0.12]])
	_sounds["tug"] = _tones([[150.0, 235.0, 0.0, 0.14, 0.24], [300.0, 470.0, 0.0, 0.12, 0.08]])
	_sounds["crow"] = _tones([[520.0, 620.0, 0.0, 0.11, 0.2], [1040.0, 1240.0, 0.0, 0.10, 0.08], [640.0, 700.0, 0.14, 0.10, 0.2], [1280.0, 1400.0, 0.14, 0.09, 0.08], [760.0, 980.0, 0.27, 0.20, 0.24], [1520.0, 1960.0, 0.27, 0.18, 0.09], [980.0, 610.0, 0.46, 0.62, 0.24], [1960.0, 1220.0, 0.46, 0.5, 0.09]])
	_sounds["horn"] = _tones([[233.0, 233.0, 0.0, 0.34, 0.22], [294.0, 294.0, 0.0, 0.34, 0.20], [466.0, 466.0, 0.0, 0.30, 0.09], [588.0, 588.0, 0.0, 0.26, 0.06], [233.0, 233.0, 0.42, 0.20, 0.22], [294.0, 294.0, 0.42, 0.20, 0.20]])
	_sounds["plop"] = _tones([[260.0, 780.0, 0.0, 0.09, 0.32], [520.0, 1560.0, 0.0, 0.07, 0.10]])


## True if there is a sound of this name.
func has_sound(sound: String) -> bool:
	return _sounds.has(sound)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if sound == "tower_bell" and not _sounds.has(sound):
		_sounds[sound] = _great_bell(5.5)
	if not _sounds.has(sound):
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	if _sounds[sound] == null:  # (elaimet2: the voice of an animal, made when it is first heard)
		_sounds[sound] = AnimalSounds.make(sound)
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


## A bite of something crisp: three little cracks, each softer than the one before it.
func _crunch() -> AudioStreamWAV:
	var length := int(0.2 * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var low := 0.0
	for i in length:
		var t := float(i) / RATE
		var loud := 0.0
		for crack: Array in [[0.0, 0.5], [0.05, 0.36], [0.112, 0.2]]:
			if t >= crack[0]:
				loud += crack[1] * exp(-(t - crack[0]) * 60.0)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.45)
		buffer[i] = low * loud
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


## (area yopuoli) One note of a frog who can sing: a warm tone that purrs.
func _frog(pitch: float, seconds: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	for i in length:
		var t := float(i) / RATE
		var purr := 0.62 + 0.38 * sin(TAU * 31.0 * t)
		var bend := pitch * (1.0 - 0.10 * exp(-t * 22.0))
		var tone := sin(TAU * bend * t) + 0.42 * sin(TAU * bend * 2.0 * t) + 0.20 * sin(TAU * bend * 3.0 * t) + 0.08 * sin(TAU * bend * 5.0 * t)
		buffer[i] = tone * purr * minf(1.0, t / 0.02) * pow(maxf(0.0, 1.0 - t / seconds), 0.8) * 0.36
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


# ------------------------------------------------------------ kissat: the soft sounds of cats at work

## Sounds of scripts/cat_works/ and stroking.gd. Each is made when it is first heard.
func paws(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sounds.has(sound):
		var made := _paw_sound(sound)
		if made == null:
			return
		_sounds[sound] = made
	play(sound, volume_db, pitch)


func _paw_sound(sound: String) -> AudioStreamWAV:
	match sound:
		"cat_sweep": return _brush(0.42, 0.20, 0.34, 0.5)
		"cat_rustle": return _brush(0.26, 0.13, 0.62, 0.35)
		"cat_needle": return _tones([[2100.0, 1900.0, 0.0, 0.018, 0.12], [2650.0, 2500.0, 0.045, 0.016, 0.09]])
		"cat_sip": return _brush(0.34, 0.12, 0.75, 0.8)
		"cat_gulp": return _tones([[300.0, 170.0, 0.0, 0.09, 0.20]])
		"cat_sigh": return _brush(0.55, 0.09, 0.30, 0.25)
		"cat_dab": return _tones([[340.0, 240.0, 0.0, 0.035, 0.16]])
		"cat_knock": return _tones([[430.0, 360.0, 0.0, 0.045, 0.22], [980.0, 800.0, 0.0, 0.018, 0.08]])
		"cat_call": return _tones([[620.0, 840.0, 0.0, 0.11, 0.13], [840.0, 560.0, 0.10, 0.20, 0.12]])
		"cat_crackle": return _noise(0.05, 0.16, 0.80, 0.0)
		"cat_hiss": return _brush(1.40, 0.24, 0.85, 0.12)
		"cat_fiddle": return _tones([[440.0, 441.0, 0.0, 0.58, 0.10], [880.0, 883.0, 0.02, 0.52, 0.045], [1320.0, 1322.0, 0.03, 0.44, 0.025], [1760.0, 1762.0, 0.03, 0.36, 0.012]])
		"cat_squeak": return _tones([[1150.0, 1420.0, 0.0, 0.10, 0.045], [1380.0, 1080.0, 0.13, 0.12, 0.04]])
		"cat_rattle": return _brush(0.12, 0.24, 0.95, 0.2)
		"cat_scrape": return _brush(0.34, 0.17, 0.42, 0.45)
		"cat_dough": return _noise(0.13, 0.17, 0.10, 150.0)
		"cat_sneeze": return _brush(0.30, 0.34, 0.62, 0.22)
		"cat_crunch": return _noise(0.09, 0.22, 0.55, 260.0)
		"cat_water": return _brush(0.70, 0.14, 0.80, 0.4)
		"cat_grain": return _brush(0.20, 0.15, 0.90, 0.3)
		"cat_clink": return _tones([[1560.0, 1540.0, 0.0, 0.10, 0.11], [2330.0, 2320.0, 0.0, 0.07, 0.06]])
		"cat_flap": return _brush(0.22, 0.24, 0.24, 0.3)
		"cat_bell": return _tones([[1320.0, 1318.0, 0.0, 0.42, 0.13], [2640.0, 2636.0, 0.0, 0.22, 0.05]])
		"cat_pluck": return _tones([[392.0, 390.0, 0.0, 0.34, 0.16], [784.0, 780.0, 0.0, 0.14, 0.05]])
		"cat_snore": return _brush(1.10, 0.13, 0.12, 0.6)
		"cat_plop": return _tones([[240.0, 620.0, 0.0, 0.055, 0.26]])
		"cat_toss": return _brush(0.24, 0.16, 0.30, 0.6)
		"cat_thud": return _noise(0.08, 0.20, 0.14, 120.0)
		"cat_pet": return _brush(0.55, 0.085, 0.42, 0.45)
		"cat_reed": return _reed(0.62)
		"cat_reed_long": return _reed(1.45)
		"cat_purr": return _purr(1.92)
		# luonto: a mushroom that is hopped on (middle C; spring_mushrooms.gd plays the other tones), gnomes that run home
		# giggling, and the breath of a bear asleep (played slowly).
		"mushroom": return _tones([[261.63, 261.63, 0.0, 0.85, 0.40], [1046.5, 1046.5, 0.0, 0.14, 0.12], [523.25, 523.25, 0.0, 0.35, 0.08]])
		"gnome_giggle": return _tones([[1180.0, 1420.0, 0.0, 0.06, 0.13], [1320.0, 1560.0, 0.09, 0.06, 0.13], [1240.0, 1480.0, 0.18, 0.06, 0.11], [1420.0, 1720.0, 0.28, 0.09, 0.12]])
		# (metsat) An owl far in the wood: hu ... hu-huu.
		"metsat_owl": return _tones([[392.0, 370.0, 0.0, 0.24, 0.30], [392.0, 381.0, 0.55, 0.13, 0.22], [415.0, 349.0, 0.74, 0.55, 0.32]])
		# (metsat) What one hears now and then among the trees: a cuckoo, a tit, and the glass bells of the magic forest.
		"metsat_cuckoo": return _tones([[622.0, 612.0, 0.0, 0.17, 0.26], [494.0, 486.0, 0.34, 0.30, 0.26]])
		"metsat_tit": return _tones([[1480.0, 1465.0, 0.0, 0.13, 0.10], [1245.0, 1230.0, 0.19, 0.20, 0.10], [1480.0, 1465.0, 0.52, 0.13, 0.08], [1245.0, 1230.0, 0.71, 0.20, 0.08]])
		"metsat_glass": return _tones([[784.0, 784.0, 0.0, 0.9, 0.10], [1175.0, 1175.0, 0.16, 1.1, 0.07], [1568.0, 1568.0, 0.34, 1.2, 0.04]])
		"bear_snore":
			var breath := _purr(1.92)
			breath.loop_mode = AudioStreamWAV.LOOP_DISABLED
			return breath
	return null


## A soft breath of air that swells and dies: a broom, a page, a sip. `most`: when it is loudest (0 to 1).
func _brush(seconds: float, loudness: float, brightness: float, most: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var low := 0.0
	var before := 0.0
	for i in length:
		var t := float(i) / length
		low = lerpf(low, rng.randf_range(-1.0, 1.0), brightness)
		before = lerpf(before, low, 0.04)
		var swell := pow(sin(PI * pow(t, log(0.5) / log(most))), 1.5)
		buffer[i] = (low - before) * loudness * swell
	return _wav(buffer)


## One note of an accordion (220 Hz): two reeds that are not quite in tune.
func _reed(seconds: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	for i in length:
		var t := float(i) / RATE
		var sum := 0.0
		for tone: float in [220.0, 221.6]:
			var w := TAU * tone * t
			sum += sin(w) + 0.46 * sin(w * 2.0) + 0.34 * sin(w * 3.0) + 0.14 * sin(w * 4.0) + 0.10 * sin(w * 5.0)
		buffer[i] = sum * 0.085 * minf(1.0, t / 0.05) * minf(1.0, (seconds - t) / 0.16)
	return _wav(buffer)


## A cat that purrs: in and out, it can be played round and round.
func _purr(seconds: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	var low := 0.0
	for i in length:
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.10)
		# 25 little thuds in a second; breathing in is higher and softer than breathing out.
		var into := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.80, 0.92, t))
		var out := smoothstep(0.98, 1.10, t) * (1.0 - smoothstep(1.76, 1.90, t))
		var beat := pow(0.5 + 0.5 * sin(TAU * 25.0 * t), 3.0)
		buffer[i] = beat * (low * 0.9 + 0.16 * sin(TAU * 74.0 * t)) * (0.62 * into + 0.85 * out) * 0.8
	var wav := _wav(buffer)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = length
	return wav


## The purring itself, for a player of its own (stroking.gd).
func purring() -> AudioStreamWAV:
	if not _sounds.has("cat_purr"):
		_sounds["cat_purr"] = _purr(1.92)
	return _sounds["cat_purr"]


## kyla: a deep old church bell of bronze: the tones of a real one, each with a time of its own to fade away.
func _great_bell(seconds: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	# How high (the strike is 196 Hz), how loud, how fast it fades, and how slowly it beats against its twin.
	var tones := [[98.0, 0.34, 0.75, 0.4], [196.0, 0.40, 1.1, 0.7], [233.1, 0.22, 1.6, 0.9], [294.0, 0.13, 2.0, 1.1], [392.0, 0.24, 2.2, 1.3], [523.0, 0.08, 3.4, 0.0], [588.0, 0.09, 3.8, 0.0], [784.0, 0.06, 5.0, 0.0], [1050.0, 0.03, 8.0, 0.0]]
	for tone: Array in tones:
		var w: float = TAU * tone[0] / RATE
		var beat: float = TAU * tone[3] / RATE
		var fade := exp(-float(tone[2]) / RATE)
		var loud: float = tone[1] * 0.62
		for i in length:
			buffer[i] += sin(w * i) * loud * (0.86 + 0.14 * cos(beat * i))
			loud *= fade
	for i in length:
		var t := float(i) / RATE
		buffer[i] *= minf(1.0, t / 0.008) * minf(1.0, (seconds - t) / 0.8)
	return _wav(buffer)
