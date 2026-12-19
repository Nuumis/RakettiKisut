extends "res://scripts/planet_quest.gd"
## The story of the winter planet. All the Christmas lights have gone out, and
## it is pitch dark.
##
##   1. Tiuku the elf asks her to press the eight big buttons. Each lights up
##      the place round it and plays the next bit of "Jingle Bells"; small
##      lights then run along the path to the next one.
##   2. The eighth button, on the square, makes the giant Christmas tree grow,
##      and the whole planet lights up.
##   3. Tiuku gives her an elf's hat and a string of lights to wear. There are
##      presents under the tree, and its button now changes the colours.

const Tonttu := preload("res://scripts/tonttu.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum STEP { START, LIGHTS, LIT, DONE }

const THANKS := 30
const LAST := 7
## Where Tiuku stands when the tree is there.
const BY_THE_TREE := Vector2(217.6, -4.6)

## The tune: how many half notes above the lowest one, and how many beats long.
const BEAT := 0.2
const TUNE := [
	[[4, 1.0], [4, 1.0], [4, 2.0]],
	[[4, 1.0], [4, 1.0], [4, 2.0]],
	[[4, 1.0], [7, 1.0], [0, 1.5], [2, 0.5], [4, 4.0]],
	[[5, 1.0], [5, 1.0], [5, 1.5], [5, 0.5]],
	[[5, 1.0], [4, 1.0], [4, 1.0], [4, 0.5], [4, 0.5]],
	[[4, 1.0], [2, 1.0], [2, 1.0], [4, 1.0]],
	[[2, 2.0], [7, 2.0]],
]
const ENDING := [[5, 1.0], [5, 1.0], [5, 1.5], [5, 0.5], [5, 1.0], [4, 1.0], [4, 1.0], [4, 0.5], [4, 0.5], [7, 1.0], [7, 1.0], [5, 1.0], [2, 1.0], [0, 4.0]]

const MODES := ["kaikki värit", "kullankeltainen", "jäänsininen", "sateenkaari"]

## What is in the presents: [what, how many].
const GIFTS := [["lollipop", 1], ["coins", 10], ["soda", 1], ["candy", 5], ["coins", 15], ["coins", 25]]

var buttons: Array[BigButton] = []

var _tiuku: StoryCat
var _gifts: Array[Present] = []
var _notes: Array = []  # [when, how high] still to be played
var _clock := 0.0
var _bursts: Array[float] = []
var _mode := 0


func _ready() -> void:
	key = "winter"
	_tiuku = add_friend("Tiuku", Tonttu.new(), world.round_dir(world.TIUKU_AT), world.village(Vector2.ZERO), _talk, 1.65)
	for i in world.BUTTONS.size():
		var button := BigButton.new()
		button.number = i
		button.quest = self
		var toward: Vector3 = world.round_dir(world.WAY[world.BUTTON_ON_WAY[i]])
		button.transform = Transform3D(world.planet.upright_basis(world.places[i]["dir"], toward), world.planet.ground_point(world.places[i]["dir"]))
		add_child(button)
		buttons.append(button)
	for i in GIFTS.size():
		var present := Present.new()
		present.number = i
		present.quest = self
		add_child(present)
		_gifts.append(present)
	_mode = clampi(int(Game.extra.get("winter_mode", 0)), 0, MODES.size() - 1)
	world.set_mode(_mode)
	restore()
	refresh.call_deferred()


## Puts on the lights that she has lit in an earlier game.
func restore() -> void:
	for i in lit():
		buttons[i].press(true)
		world.light_place(i, true)
	if step() >= STEP.LIT and not world.finished:
		world.finish_lights(true)
	_move_tiuku()
	_show_presents()


## The numbers of the buttons she has pressed.
func lit() -> Array[int]:
	var list: Array[int] = []
	if step() >= STEP.LIT:
		for i in 8:
			list.append(i)
		return list
	var saved = Game.extra.get("winter_lights", [])
	if typeof(saved) == TYPE_ARRAY:
		for number in saved:
			if (typeof(number) == TYPE_INT or typeof(number) == TYPE_FLOAT) and int(number) >= 0 and int(number) < LAST and not list.has(int(number)):
				list.append(int(number))
	return list


## The button the story wants next: the first dark one after the last she lit.
func next_button() -> int:
	var done := lit()
	for i in 8:
		if not done.has(i):
			return i
	return -1


# ------------------------------------------------------------ the buttons

func press(i: int) -> void:
	if step() >= STEP.LIT:
		if i == LAST:
			_change_colors()
		return
	var done := lit()
	if done.has(i):
		return
	if i == LAST and done.size() < LAST:
		Sfx.play("nope")
		buttons[i].shake()
		Game.toast.emit("Sytytä ensin muut valot! Vielä %d." % (LAST - done.size()))
		return
	buttons[i].press()
	world.light_place(i)
	Sfx.play("pop")
	player().girl.celebrate()
	var up: Vector3 = world.places[i]["dir"]
	Puffs.stars(player(), world.planet.ground_point(up) + up * 1.6, up)
	if i == LAST:
		_finale()
		return
	_play(TUNE[done.size()])
	done.append(i)
	Game.extra["winter_lights"] = done
	if step() == STEP.START:
		Game.extra[key] = STEP.LIGHTS
	Game.save_game()
	Game.changed.emit()
	refresh()
	if done.size() == LAST:
		Game.toast.emit("Enää yksi nappi! Se on ison aukion laidalla.")


func _finale() -> void:
	go_to(STEP.LIT)
	world.finish_lights()
	_notes.clear()
	for phrase in TUNE:
		_play(phrase)
	_play(ENDING)
	for k in 14:
		_bursts.append(_clock + 4.5 + k * 0.85)
	Sfx.play("go")
	Game.toast.emit("Katso! Jättiläisjoulukuusi kasvaa!")
	# She sees it best from a little further off, looking up.
	var rig: Node = world.rig
	rig.look_toward(world.square)
	var t := create_tween()
	t.tween_property(rig, "pitch", minf(0.12, rig.pitch + 0.6), 2.0).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
		_show_presents()
		_move_tiuku())


func _change_colors() -> void:
	_mode = (_mode + 1) % MODES.size()
	world.set_mode(_mode)
	Game.extra["winter_mode"] = _mode
	buttons[LAST].press()
	Sfx.play("chime")
	Game.toast.emit("Valojen väri: %s" % MODES[_mode])
	Game.save_game()


## Plays some notes after those that are still to be played.
func _play(notes: Array) -> void:
	var at := _clock + 0.15
	if not _notes.is_empty():
		at = maxf(at, float(_notes[-1][0]) + float(_notes[-1][2]))
	for note in notes:
		_notes.append([at, note[0], note[1] * BEAT])
		at += note[1] * BEAT


# ------------------------------------------------------------ talking

func _talk() -> void:
	match step():
		STEP.START, STEP.LIGHTS when lit().is_empty():
			Game.extra[key] = STEP.LIGHTS
			say("Tiuku", ["Hei! Minä olen Tiuku, joulutonttu.", "Voi ei! Kaikki jouluvalot sammuivat. Täällä on aivan pimeää!",
					"Auta minua! Paina isoja punaisia nappeja, niin valot syttyvät.", "Nappeja on kahdeksan. Seuraa valopolkua napilta napille!"],
					func() -> void: go_to(STEP.LIGHTS))
		STEP.START, STEP.LIGHTS:
			say("Tiuku", ["Hienoa! Valot syttyvät!", "Seuraa valopolkua. Se vie seuraavan napin luo."])
		STEP.LIT:
			Game.extra[key] = STEP.DONE
			for gift in ["hat_santa", "necklace_lights"]:
				Game.add(gift)
			Game.coins += THANKS
			Game.changed.emit()
			say("Tiuku", ["Katso! Koko planeetta loistaa! Ja mikä kuusi!", "Kiitos sinulle! Nyt sinäkin olet joulutonttu.", "Saat tonttulakin, valonauhan ja %d kolikkoa." % THANKS,
					"Kuusen alla on lahjoja sinulle. Hyvää joulua!"],
					func() -> void:
						go_to(STEP.DONE)
						player().girl.celebrate()
						Sfx.play("catch"))
		_:
			say("Tiuku", ["Hyvää joulua!", ["Aukion napista voit vaihtaa valojen väriä.", "Yksi lahja on piilossa jäälinnan huipulla!", "Jäällä on hauska liukua pingviinien kanssa!"][randi() % 3]])


func _move_tiuku() -> void:
	var dir: Vector3 = world.round_dir(BY_THE_TREE if step() >= STEP.LIT else world.TIUKU_AT)
	var toward: Vector3 = world.round_dir(Vector2(211.0, 0.0)) if step() >= STEP.LIT else world.village(Vector2.ZERO)
	_tiuku.transform = Transform3D(world.planet.upright_basis(dir, toward), world.planet.ground_point(dir))


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Pimeä planeetta", [["Juttele Tiuku-tontun kanssa", false]]]
		STEP.LIGHTS:
			return ["Jouluvalot", [["Paina isoja nappeja: %d/8" % lit().size(), false]]]
		STEP.LIT:
			return ["Jouluvalot", [["Kaikki valot palavat!", true], ["Juttele Tiukun kanssa kuusen luona", false]]]
	return []


func refresh() -> void:
	if _tiuku == null:
		return
	_tiuku.set_mark("!" if step() in [STEP.START, STEP.LIT] else ("?" if step() == STEP.LIGHTS else ""))


func _enter_tree() -> void:
	super()
	add_to_group("pointed_at")


## The sign that points to Tiuku or to the next button.
func pointer_info() -> Dictionary:
	if not on_foot():
		return {}
	if step() in [STEP.START, STEP.LIT]:
		var at: Vector3 = _tiuku.global_position
		return {} if away(at) < 6.0 else {"point": at + at.normalized() * 2.2, "text": "Tiuku", "color": Color("ff6a5a"), "on_ground": true}
	if step() != STEP.LIGHTS:
		return {}
	var i := next_button()
	var dir: Vector3 = world.places[i]["dir"]
	if world.planet.arc(player().global_position.normalized(), dir) < 5.0:
		return {}
	return {"point": world.planet.ground_point(dir) + dir * 2.2, "text": "Iso nappi", "color": Color("ff6a5a"), "on_ground": true}


# ------------------------------------------------------------ the presents

## The numbers of the presents she has opened.
func opened() -> Array[int]:
	var list: Array[int] = []
	var saved = Game.extra.get("winter_gifts", [])
	if typeof(saved) == TYPE_ARRAY:
		for number in saved:
			if typeof(number) == TYPE_INT or typeof(number) == TYPE_FLOAT:
				list.append(int(number))
	return list


## Five lie under the tree when it has grown; the sixth is on top of the ice castle.
func _show_presents() -> void:
	var done := opened()
	for present in _gifts:
		var i := present.number
		present.ready_to_open = not done.has(i) and (step() >= STEP.LIT or i == 5)
		present.visible = present.ready_to_open
		if i == 5:
			var top: Vector3 = world.castle_top()
			present.transform = Transform3D(world.planet.upright_basis(top.normalized(), world.round_dir(Vector2(world.CASTLE_AT.x, 0.0))), top)
		else:
			var a := PI + (i - 2) * 0.62
			var dir: Vector3 = world.round_dir(world.TREE_AT + Vector2(cos(a), sin(a)) * (7.0 + 0.8 * (i % 2)))
			present.transform = Transform3D(world.planet.upright_basis(dir, world.round_dir(Vector2(211.0, 0.0))), world.planet.ground_point(dir))


func open_present(i: int) -> void:
	var done := opened()
	if done.has(i):
		return
	done.append(i)
	Game.extra["winter_gifts"] = done
	var what: String = GIFTS[i][0]
	var many: int = GIFTS[i][1]
	if what == "coins":
		Game.coins += many
		Game.toast.emit("Paketissa oli %d kolikkoa!" % many)
	else:
		Game.add(what, many)
		Game.toast.emit("Paketista tuli: %s!" % Game.Items.ITEMS[what]["name"])
	Sfx.play("catch")
	player().girl.celebrate()
	var up := _gifts[i].global_position.normalized()
	Puffs.stars(player(), _gifts[i].global_position + up * 0.5, up)
	_gifts[i].ready_to_open = false
	_gifts[i].visible = false
	Game.save_game()
	Game.changed.emit()


# ------------------------------------------------------------ the tune and the fireworks

func _process(delta: float) -> void:
	_clock += delta
	while not _notes.is_empty() and float(_notes[0][0]) <= _clock:
		var note: Array = _notes.pop_front()
		Sfx.play("bell", -3.0, pow(2.0, float(note[1]) / 12.0))
		if step() >= STEP.LIT:
			Sfx.play("bell", -9.0, pow(2.0, (float(note[1]) - 12.0) / 12.0))
	while not _bursts.is_empty() and _bursts[0] <= _clock:
		_bursts.pop_front()
		_burst()


## One rocket of fireworks over the square.
func _burst() -> void:
	var up: Vector3 = world.square
	var across: Vector3 = world.planet.plaza_east.rotated(up, randf() * TAU)
	var at: Vector3 = world.planet.ground_point(up) + up * randf_range(19.0, 29.0) + across * randf_range(9.0, 15.0)
	var spark := SphereMesh.new()
	spark.radius = 0.14
	spark.height = 0.28
	spark.radial_segments = 6
	spark.rings = 3
	var burst := CPUParticles3D.new()
	burst.mesh = spark
	burst.material_override = Mat.glow([Color("ff6a5a"), Color("ffd84a"), Color("7fe88a"), Color("7fc4ff"), Color("ff9ad8")][randi() % 5])
	burst.amount = 46
	burst.lifetime = 1.7
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.local_coords = false
	burst.direction = Vector3.UP
	burst.spread = 180.0
	burst.initial_velocity_min = 5.5
	burst.initial_velocity_max = 7.0
	burst.damping_min = 2.6
	burst.damping_max = 3.2
	burst.gravity = -up * 1.6
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(0.6, 0.8))
	fade.add_point(Vector2(1.0, 0.0))
	burst.scale_amount_curve = fade
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	get_tree().create_timer(2.2, false).timeout.connect(burst.queue_free)
	Sfx.play("land", -2.0, randf_range(0.7, 1.0))
	Sfx.play("sparkle", -10.0, randf_range(0.8, 1.2))


## One of the eight buttons: a big red one on a striped post. It glows a little
## in the dark until it has been pressed.
class BigButton extends Node3D:
	const Pal := preload("res://scripts/pal.gd")
	const Mat := preload("res://scripts/mat.gd")
	const Build := preload("res://scripts/build.gd")
	const Decor := preload("res://scripts/decor.gd")
	const Critter := preload("res://scripts/critter.gd")

	var number := 0
	var quest
	var pressed := false

	var _cap: Node3D
	var _dark: Node3D
	var _bright: Node3D

	func _ready() -> void:
		add_to_group("interactable")
		for part in 5:
			Build.cylinder(self, 0.2, 0.2, 0.2, Mat.pair(Pal.RED if part % 2 == 0 else Pal.WHITE), Vector3(0.0, part * 0.2, 0.0), Vector3.ZERO, 14)
		Build.cylinder(self, 0.42, 0.5, 0.2, Mat.pair(Pal.WHITE), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 18)
		Build.cylinder(self, 0.52, 0.44, 0.16, Mat.pair(Pal.YELLOW), Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 22)
		for k in 8:
			Build.sphere(self, 0.05, Mat.pair(Pal.WHITE), Vector3(sin(k * TAU / 8.0) * 0.5, 1.06, cos(k * TAU / 8.0) * 0.5), Vector3.ONE, 8)
		Build.bake(self)
		_cap = Build.pivot(self, Vector3(0.0, 1.1, 0.0))
		_dark = Build.pivot(_cap)
		Build.sphere(_dark, 0.36, Mat.glow(Color("d8343c")), Vector3.ZERO, Vector3(1.0, 0.72, 1.0), 20)
		Build.sphere(_dark, 0.12, Mat.glow(Color("ff9a94")), Vector3(0.1, 0.18, -0.1), Vector3(1.0, 0.6, 1.0), 10)
		_soft(Critter.halo(_dark, Color("ff4a44"), Vector3(0.0, 0.1, 0.0), 2.6), 0.07)
		_bright = Build.pivot(_cap)
		Build.sphere(_bright, 0.36, Mat.glow(Color("ffd23e")), Vector3.ZERO, Vector3(1.0, 0.72, 1.0), 20)
		Build.sphere(_bright, 0.12, Mat.glow(Color("fff4b8")), Vector3(0.1, 0.18, -0.1), Vector3(1.0, 0.6, 1.0), 10)
		_soft(Critter.halo(_bright, Color("ffcf6a"), Vector3(0.0, 0.1, 0.0), 2.6), 0.06)
		_bright.visible = pressed
		_dark.visible = not pressed
		Decor.solid_cylinder(self, 0.45, 1.1)

	func _soft(halo: MeshInstance3D, strength: float) -> void:
		halo.material_override.set_shader_parameter("strength", strength)

	func press(at_once := false) -> void:
		pressed = true
		_bright.visible = true
		_dark.visible = false
		if at_once:
			return
		var t := create_tween()
		t.tween_property(_cap, "position:y", 0.94, 0.08)
		t.tween_property(_cap, "position:y", 1.1, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func shake() -> void:
		var t := create_tween()
		for k in 4:
			t.tween_property(_cap, "position:x", 0.06 if k % 2 == 0 else -0.06, 0.05)
		t.tween_property(_cap, "position:x", 0.0, 0.05)

	func reach_distance(from: Vector3) -> float:
		if pressed and not (number == 7 and quest.step() >= 2):
			return INF
		# One that she has not pressed yet comes before a tame animal that is standing in the way.
		var away := from.distance_to(global_position) - 0.5
		return away if pressed or away > 2.4 else away * 0.3

	func prompt() -> String:
		return "[E]  Vaihda valojen väriä" if pressed else "[E]  Paina nappia"

	func interact(_who: Node) -> void:
		quest.press(number)


## A present to open.
class Present extends Node3D:
	const Build := preload("res://scripts/build.gd")
	const Pal := preload("res://scripts/pal.gd")
	const WinterPlanet := preload("res://scripts/winter_planet.gd")

	var number := 0
	var quest
	var ready_to_open := false
	var _box: Node3D
	var _time := randf() * 9.0

	func _ready() -> void:
		add_to_group("interactable")
		_box = Build.pivot(self)
		var size: float = [0.8, 0.65, 0.95, 0.7, 0.85, 0.8][number]
		var inside := Build.pivot(_box, Vector3(0.0, size * 0.4, 0.0), Vector3(0.0, number * 25.0, 0.0))
		WinterPlanet.gift_box(inside, size, [Pal.RED, Pal.DENIM, Pal.LEAF, Pal.PINK, Pal.YELLOW, Pal.PLUM][number], [Pal.YELLOW, Pal.WHITE, Pal.RED, Pal.WHITE, Pal.RED, Pal.YELLOW][number])
		Build.bake(inside)

	func _process(delta: float) -> void:
		# Now and then it gives a little hop: there is something in it!
		_time += delta
		var part := fmod(_time, 4.0)
		_box.position.y = absf(sin(part * 12.0)) * 0.1 if part < 0.52 else 0.0

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position) - 0.4 if ready_to_open else INF

	func prompt() -> String:
		return "[E]  Avaa lahja"

	func interact(_who: Node) -> void:
		quest.open_present(number)
