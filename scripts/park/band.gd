extends Node3D
## The band of the park. Four instruments stand on the stage of the bandstand. Three cats sit by theirs and wait:
## Pauke at the drum, Töttö at the horn, Kilinä with an accordion. The glockenspiel in front is hers: □ and she stands
## behind it, stick: which bar, □: strike it (without the stick it goes on along a little tune by itself). All its bars
## fit together, so there are no wrong notes. When she has played a few, the drum joins, then the horn, then the accordion,
## and when she stops, the band plays its last bars and rests.
##
## town_park.gd makes it, sets `world` and puts it on the floor of the bandstand: -z is where the steps are.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Strip := preload("res://scripts/picnic/strip.gd")

const BEAT := 0.52
const GLOCK := Vector3(0.0, 0.0, -1.02)
const HER := Vector3(0.0, 0.0, -0.56)
## Half tones over the C of the lowest bar.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]
const TUNE := [2, 3, 5, 4, 3, 2, 3, 3, 1, 2, 3, 2, 1, 0, 2, 2, 5, 6, 7, 6, 5, 4, 5, 5, 3, 4, 3, 2, 1, 2, 0, 0]
## Under each bar of four beats: the bass, and the three tones of the accordion.
const CHORDS := [[0, [0, 4, 7]], [-3, [-3, 0, 4]], [5, [0, 5, 9]], [-5, [-1, 2, 7]]]
const JOINS := [4, 9, 15]      # after how many strikes each one joins
const PATIENCE := 7.0          # so long after her last strike they play on

## Set by town_park.gd.
var world

var cats: Array = []           # drum, horn, accordion
var playing := 0               # how many of them play
var strikes := 0

var _glock: Node3D
var _seat: Node3D
var _riding := false
var _strip: Strip
var _hud
var _mallet: Node3D
var _hits: Array[float] = [9.0, 9.0]
var _bar := 2
var _step := 0
var _hand := 0
var _own_way := 0.0            # she chooses the bars herself for so long still
var _stick := false
var _since := 99.0
var _beats := 0.0
var _last_beat := -1
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _sounds := {}


func _ready() -> void:
	process_physics_priority = -10
	add_to_group("interactable")
	add_to_group("ride")
	_glock = Props.make("park_glockenspiel")
	_glock.position = GLOCK
	add_child(_glock)
	_seat = _spot(HER, 0.0)
	_place("park_drum", Vector3(-1.20, 0.0, 0.10), -24.0)
	_place("park_horn", Vector3(1.02, 0.0, 0.02), 78.0)
	var drum := _spot(Vector3(-1.34, 0.0, 0.40), -24.0)
	var horn := _spot(Vector3(1.48, 0.0, 0.12), 78.0)
	var stool := Props.make("stool")
	stool.position = Vector3(0.66, 0.0, 0.98)
	add_child(stool)
	cats = [
		BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Pauke", "coat": {"build": "round", "fur": Cast.SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "sock_height": 0.5, "bib": 1.0, "blaze": 0.8, "tail_tip": Pal.WHITE, "gear": "bowtie_yellow"}, "work": "park_drum", "on": drum, "greets": false,
				"lines": ["Pum! Lyö sinä kelloja, minä lyön rumpua.", "Rumpu odottaa vain, että joku aloittaa.", "Kellopelissä ei ole yhtään väärää ääntä."]}),
		BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Töttö", "coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": Cast.TABBY, "socks": Pal.WHITE, "gear": "cap_red"}, "work": "park_horn", "on": horn, "greets": false,
				"lines": ["Töt! Se tarkoittaa hyvää päivää.", "Torvi on kuin nurinpäin oleva kello.", "Soitetaanko yhdessä?"]}),
		BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Kilinä", "coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Cast.SOOT, Pal.GINGER], "tail_tip": Cast.SOOT, "tip_length": 0.6, "gear": "scarf_red"}, "work": "", "seat": _spot(Vector3(0.66, 0.31, 0.93), 14.0), "greets": false,
				"lines": ["Haitari hengittää, kun sitä soittaa.", "Minä tulen aina viimeisenä mukaan. Se on taidetta."]}),
	]
	for cat: Node3D in cats:
		cat.body.beat = BEAT


func _place(what: String, at: Vector3, turn: float) -> void:
	var node := Props.make(what)
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	add_child(node)


func _spot(at: Vector3, turn: float) -> Node3D:
	var node := Node3D.new()
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	add_child(node)
	return node


# ------------------------------------------------------------ the button

func is_ridden() -> bool:
	return _riding and world.player.riding and world.player._seat == _seat


func reach_distance(from: Vector3) -> float:
	return -1.0 if _riding else from.distance_to(to_global(HER + Vector3(0.0, 0.3, 0.0))) * 0.9


func prompt() -> String:
	return "[E]  Soita"


func interact(_who: Node) -> void:
	if _riding:
		_strike()
		return
	_riding = true
	_step = 0
	_bar = TUNE[0]
	_own_way = 0.0
	_make_sounds()
	world.player.board(_seat)
	world.player.girl.pose_as(_posture, 0.2)
	_mallet = Props.make("park_mallet")
	_mallet.rotation.x = deg_to_rad(-62.0)
	world.player.girl.hold_thing(_mallet)
	world.player.rig.show_from(_camera, 1.2, true)
	_hud = get_tree().root.find_child("Hud", true, false)
	if _hud != null:
		_hud.show_guide("band", true)
		_strip = Strip.new()
		_strip.buttons = [["ps_square", "Soita"], ["ps_circle", "Lopeta"]]
		_hud.add_child(_strip)
	Sfx.play("blip")


func show_off() -> void:
	pass


func _stop() -> void:
	if not _riding:
		return
	_riding = false
	var player = world.player
	if is_instance_valid(_strip):
		_strip.leave()
	if is_instance_valid(_hud):
		_hud.show_guide("")
	player.girl.pose_as()
	player.girl.hold_thing(null)
	player.rig.stop_showing()
	if player.riding and player._seat == _seat:
		var spot := to_global(Vector3(0.0, 0.0, -0.1))
		player.leave(spot.normalized(), to_global(Vector3(0.0, 0.0, -4.0)).normalized())
		player.global_position = spot + spot.normalized() * 0.04


func _physics_process(delta: float) -> void:
	if _riding:
		if not is_ridden():
			_stop()
		else:
			_buttons(delta)
	for k in 2:
		_hits[k] += delta
	_since += delta
	_own_way = maxf(0.0, _own_way - delta)
	if playing > 0:
		_play(delta)


func _buttons(_delta: float) -> void:
	if Game.input_blocked():
		_stick = true
		return
	if Input.is_action_just_pressed("back") or Input.is_physical_key_pressed(KEY_BACKSPACE):
		_stop()
		return
	var way := Input.get_axis("move_left", "move_right")
	var step := int(Input.is_action_just_pressed("ui_right")) - int(Input.is_action_just_pressed("ui_left"))
	if absf(way) > 0.5:
		if not _stick:
			step = signi(int(signf(way)))
		_stick = true
	elif absf(way) < 0.3:
		_stick = false
	if step != 0:
		# (She looks at us: what is to the right on the screen is to her left.)
		_bar = clampi(_bar - step, 0, 9)
		_own_way = 4.0


func _strike() -> void:
	_voice("bar", -5.0, pow(2.0, SCALE[_bar] / 12.0))
	_hand = 1
	_hits[_hand] = 0.0
	_since = 0.0
	strikes += 1
	Puffs.one(self, _over_bar(_bar) + global_basis.y * 0.10, global_basis.y * 0.25, 0.035)
	if _own_way <= 0.0:
		_step = (_step + 1) % TUNE.size()
		_bar = TUNE[_step]
	if playing < 3 and strikes >= JOINS[playing]:
		if playing == 0:
			_beats = 0.0
			_last_beat = -1
		_fall_in(playing, true)
		playing += 1


func _over_bar(which: int) -> Vector3:
	# (The model's lowest bar is at -x, and that is at her left: she stands behind it and looks along -z.)
	return _glock.to_global(Vector3(-0.535 + which * 1.07 / 9.0, 0.515, 0.06))


func _fall_in(which: int, on: bool) -> void:
	var cat = cats[which]
	cat.body.set_meta("plays", on)
	cat.body.set_meta("beats", 0.0)
	if on:
		Puffs.ring(self, cat.global_position + global_basis.y * 0.5, global_basis.y, 5, 0.3)
	if which == 2:
		cat.work = "accordion" if on else ""


func _play(delta: float) -> void:
	_beats += delta / BEAT
	for k in playing:
		cats[k].body.set_meta("beats", _beats)
	var beat := int(floorf(_beats * 2.0))   # (in halves)
	if beat == _last_beat:
		return
	_last_beat = beat
	var bar := (beat / 8) % 4
	var at := beat % 8
	if at == 0 and _since > PATIENCE:
		# The last bars are over. They bow.
		for k in playing:
			_fall_in(k, false)
		_voice("bar", -9.0, 1.0)
		_voice("bar", -9.0, 2.0)
		if playing == 3:
			Puffs.stars(self, to_global(Vector3(0.0, 1.0, 0.4)), global_basis.y)
		playing = 0
		strikes = 0
		return
	var soft := -3.0 if _riding else -5.0
	if at in [0, 4]:
		_voice("boom", soft - 2.0, 1.0 if at == 0 else 1.12)
	elif at in [2, 6]:
		_voice("brush", soft - 9.0, 1.0)
	elif playing > 1 and at == 7:
		_voice("brush", soft - 14.0, 1.2)
	if playing > 1 and at in [0, 3, 4]:
		_voice("toot", soft - 7.0, pow(2.0, (CHORDS[bar][0] + (7 if at == 4 else 0) - (12 if at == 4 and CHORDS[bar][0] > 0 else 0)) / 12.0))
	if playing > 2 and at in [2, 6]:
		for tone: int in CHORDS[bar][1]:
			_voice("reed", soft - 13.0, pow(2.0, tone / 12.0))


# ------------------------------------------------------------ sounds

func _make_sounds() -> void:
	if not _sounds.is_empty():
		return
	# All of them on C: the bars from C5, the bass from C3, the accordion from C4.
	_sounds["bar"] = Sfx._tones([[523.25, 523.25, 0.0, 1.5, 0.26], [1443.0, 1443.0, 0.0, 0.5, 0.09], [2824.0, 2824.0, 0.0, 0.16, 0.05]])
	_sounds["boom"] = Sfx._tones([[118.0, 62.0, 0.0, 0.30, 0.55], [260.0, 160.0, 0.0, 0.05, 0.16]])
	_sounds["brush"] = Sfx._noise(0.09, 0.5, 0.8, 0.0)
	_sounds["toot"] = Sfx._tones([[128.0, 130.8, 0.0, 0.34, 0.30], [261.6, 261.6, 0.0, 0.28, 0.13], [392.4, 392.4, 0.0, 0.2, 0.06]])
	_sounds["reed"] = Sfx._tones([[261.6, 261.6, 0.0, 0.42, 0.12], [263.2, 263.2, 0.0, 0.42, 0.10], [784.8, 784.8, 0.0, 0.3, 0.05], [1308.0, 1308.0, 0.0, 0.22, 0.02]])
	for k in 14:
		var one := AudioStreamPlayer.new()
		add_child(one)
		_voices.append(one)


func _voice(which: String, loud: float, pitch: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(global_position) if camera != null else 0.0
	if away > 34.0:
		return
	var one := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	one.stream = _sounds[which]
	one.volume_db = loud - 5.0 - maxf(0.0, away - 7.0) * 0.9
	one.pitch_scale = pitch
	one.play()


# ------------------------------------------------------------ how it looks

func _camera() -> Transform3D:
	var eye := to_global(Vector3(0.12, 1.22, -3.25))
	return Transform3D(Basis(), eye).looking_at(to_global(Vector3(0.0, 0.52, 0.1)), global_basis.y)


## She stands behind the glockenspiel, the mallet over the next bar.
func _posture(_seconds: float, _girl: Node) -> Dictionary:
	var side := lerpf(-1.0, 1.0, _bar / 9.0)     # from her left to her right
	var since := _hits[1]
	var down := maxf(0.0, 1.0 - absf(since - 0.05) / 0.09)
	var up_ := smoothstep(0.08, 0.22, since)
	var beat := sin(_beats * PI) if playing > 0 else sin(Time.get_ticks_msec() * 0.002)
	var pose := [0.03, 0.03, 0.0, 0.0, 0.62, 0.78 + 0.22 * up_ - 0.30 * down, 0.25, 0.10 - 0.05 * side, 0.7, 0.55 + 0.30 * up_ - 0.2 * down, 0.07, 0.03]
	return {"pose": pose, "up": 0.0, "turn": Vector3.ZERO, "head": Vector3(-0.22 + 0.05 * beat, -0.38 * side, 0.06 * beat), "laugh": since < 0.5 or playing == 3, "tail": 0.9}
