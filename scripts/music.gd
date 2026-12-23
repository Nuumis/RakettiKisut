extends Node
## The music: three slow, warm pieces, made by music/make_music.py. They are played
## one at a time with a real silence between them. The first is always "home", and
## after that any of the three may come. sfx.gd has this as `Sfx.music`.

const NAMES := ["home", "hill", "photo"]
const FIRST := "home"
## How long nothing plays between two pieces: at least and at most, in seconds.
const SILENCE := Vector2(20.0, 30.0)
## The volume goes from 1 to LOUDEST. Each step is this many decibels.
const LOUDEST := 10
const STEP_DB := 3.0
## Quite quiet, until she chooses something else.
const AT_FIRST := 5
## How much softer it is while somebody speaks, and how quickly it gets so.
const UNDER_WORDS_DB := -8.0
const DB_IN_A_SECOND := 24.0
## What was chosen is kept here, for this computer and not for a save slot.
const FILE := "user://sound.cfg"

## Is it on? It can be off without her choosing so: in the second player's copy.
var on := true
var chosen_on := true
var volume := AT_FIRST
## The piece that plays or was played last, "" before the first.
var piece := ""
## True while somebody speaks.
var words := false

var pieces := {}  # name -> sound

var _player: AudioStreamPlayer
var _wait := 1.5  # seconds of silence left
var _under := 0.0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)
	for which in NAMES:
		pieces[which] = load("res://music/%s.mp3" % which)
		if Controls.in_browser:
			# A browser unpacks a whole piece before playing it. That stops the picture
			# for a moment, so it is done now, while the game is still loading.
			AudioServer.register_stream_as_sample(pieces[which])
	_remember()
	on = chosen_on


func _process(delta: float) -> void:
	_under = move_toward(_under, UNDER_WORDS_DB if words else 0.0, DB_IN_A_SECOND * delta)
	_player.volume_db = (volume - LOUDEST) * STEP_DB + _under
	if not on or _player.playing:
		return
	_wait -= delta
	if _wait <= 0.0:
		_play(next_piece())


func next_piece() -> String:
	return FIRST if piece == "" else NAMES.pick_random()


func _play(which: String) -> void:
	piece = which
	_wait = randf_range(SILENCE.x, SILENCE.y)  # this begins when the piece has ended
	_player.stream = pieces[which]
	_player.play()


## (koti) She puts on a record at home: this piece begins now, also if the music was off.
func put_on(which: String) -> void:
	_borrowed = _borrowed or not on
	on = true
	_player.stream_paused = false
	_play(which)


## She goes out: if the music was off before she put on a record, it is off again.
func give_back() -> void:
	if _borrowed:
		_borrowed = false
		turn(false)


var _borrowed := false


func is_playing() -> bool:
	return _player.playing


## Off, the piece waits where it was. Turned on in a silence, the next piece
## begins at once, or it would seem that nothing happened.
func turn(to: bool) -> void:
	on = to
	_player.stream_paused = not to
	_hurry()


## She turns it on or off herself.
func choose_on(to: bool) -> void:
	chosen_on = to
	turn(to)
	_write_down()


func choose_volume(to: int) -> void:
	volume = clampi(to, 1, LOUDEST)
	_hurry()
	_write_down()


func _hurry() -> void:
	if on and not _player.playing:
		_wait = minf(_wait, 0.3)


func _remember() -> void:
	if not Game.save_enabled:
		return
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	chosen_on = bool(file.get_value("music", "on", true))
	volume = clampi(int(file.get_value("music", "volume", AT_FIRST)), 1, LOUDEST)


func _write_down() -> void:
	if not Game.save_enabled:
		return
	var file := ConfigFile.new()
	file.set_value("music", "on", chosen_on)
	file.set_value("music", "volume", volume)
	file.save(FILE)
