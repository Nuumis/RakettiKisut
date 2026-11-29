extends Node3D
## The story: the girl fixes the old broken rocket with the help of her cat
## friends, then flies it to another planet.
##
##   1. The broken rocket needs two parts and a magic stone.
##   2. Mirri by the pond wants three different fish: a taimen from the river,
##      and an ahven and a särki from the pond. She gives the rocket's engine.
##   3. Nöpö in the park wants mushrooms: three kantarelli and a taikasieni
##      (a valevahvero will not do). She gives the rocket's window, and tells
##      of someone in the night town who needs help.
##   4. Unikki in the night town cannot sleep because of a noisy meteor. Once
##      she has said so, the meteor appears. The night kiosk sells a foam
##      blaster; five darts bring the meteor down, and in its crater lies the
##      magic stone.
##   5. With both parts and the stone fitted, the rocket flies.
##
## Where she is in the story is one number, Game.extra["story"] (see STEP).
## Each story cat shows "!" when it has something new to say and "?" while it
## waits for something. world.gd makes this part, sets `world` and adds it.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Flight := preload("res://scripts/flight.gd")

## The steps of the story, in order.
enum STEP { START, MEET_MIRRI, FISH, ENGINE, MEET_NOPO, MUSHROOMS, WINDOW, NIGHT_NEWS, MEET_UNIKKI, METEOR, FLY }

## What Mirri and Nöpö want: item id -> how many.
const MIRRI_WANTS := {"trout": 1, "fish": 1, "roach": 1}
const NOPO_WANTS := {"chanterelle": 3, "magic_mushroom": 1}

## Where the story cats sit: day-town metres for Mirri and Nöpö, night-town metres for Unikki.
const MIRRI_AT := Vector2(11.5, 1.5)
const NOPO_AT := Vector2(-22.0, 4.0)
const UNIKKI_AT := Vector2(-3.4, -2.2)

## Set by world.gd before this part is added to the world.
var world

var _mirri: StoryCat
var _nopo: StoryCat
var _unikki: StoryCat
var _rocket: BrokenRocket


func _ready() -> void:
	_mirri = _cat("Mirri", world.village(MIRRI_AT), {"fur": Pal.GINGER, "belly": Pal.CREAM, "socks": Pal.WHITE}, _talk_mirri)
	_nopo = _cat("Nöpö", world.village(NOPO_AT), {"fur": Pal.GREY, "belly": Pal.WHITE, "ears": Pal.DARK}, _talk_nopo)
	_unikki = _cat("Unikki", world.night(UNIKKI_AT), {"fur": Pal.DARK, "belly": Pal.CREAM, "eyes_shine": true}, _talk_unikki)
	_rocket = BrokenRocket.new()
	_rocket.quests = self
	world.stand(_rocket, world.village(world.ROCKET_AT), world.planet.plaza_dir)
	Game.changed.connect(_refresh)
	# Put the meteor back as it was when the game was saved.
	var meteor: Node = world.get_node_or_null("Meteor")
	if meteor != null and step() == STEP.METEOR:
		if Game.extra.get("stone_dropped", false):
			meteor.restore_crater()
		elif not Game.has("magic_stone") and not _part_fitted("stone"):
			meteor.spawn()
	_refresh.call_deferred()


func step() -> int:
	return int(Game.extra.get("story", STEP.START))


func _go_to(next: int) -> void:
	Game.extra["story"] = next
	Game.save_game()
	_refresh()


func _part_fitted(part: String) -> bool:
	var parts = Game.extra.get("rocket_parts", {})
	return typeof(parts) == TYPE_DICTIONARY and parts.get(part, false)


func _hud() -> Node:
	return get_tree().root.find_child("Hud", true, false)


# ------------------------------------------------------------ talking

func _talk_mirri() -> void:
	match step():
		STEP.START:
			_say("Mirri", ["Hei! Oletko käynyt katsomassa vanhaa rakettia?", "Se on ollut rikki niin kauan kuin muistan."])
		STEP.MEET_MIRRI:
			_say("Mirri", ["Aiotko korjata raketin? Ihanaa!", "Minulla on vanha raketin moottori.",
					"Annan sen sinulle, jos tuot minulle kolme kalaa:", "taimenen joesta, ja ahvenen ja särjen lammesta."],
					func() -> void: _go_to(STEP.FISH))
		STEP.FISH:
			var missing := _missing(MIRRI_WANTS)
			if missing.is_empty():
				for id in MIRRI_WANTS:
					Game.counts[id] = Game.count(id) - MIRRI_WANTS[id]
				Game.add("rocket_engine")
				_say("Mirri", ["Taimen, ahven ja särki! Kiitos paljon!", "Tässä on raketin moottori. Vie se raketille!"],
						func() -> void: _go_to(STEP.ENGINE))
			else:
				_say("Mirri", ["Vielä puuttuu: " + ", ".join(missing) + ".", "Taimenia on joessa, ahvenia ja särkiä lammessa."])
		_:
			_say("Mirri", ["Miau! Toivottavasti raketti lentää pian!"])


func _talk_nopo() -> void:
	match step():
		STEP.MEET_NOPO:
			_say("Nöpö", ["Mirri kertoi, että korjaat rakettia!", "Minulla on raketin ikkuna. Saat sen,",
					"jos tuot minulle kolme kantarellia ja yhden taikasienen.", "Mutta varo valevahveroita: ne näyttävät melkein samalta!"],
					func() -> void: _go_to(STEP.MUSHROOMS))
		STEP.MUSHROOMS:
			var missing := _missing(NOPO_WANTS)
			if missing.is_empty():
				for id in NOPO_WANTS:
					Game.counts[id] = Game.count(id) - NOPO_WANTS[id]
				Game.add("rocket_window")
				_say("Nöpö", ["Ihania sieniä! Kiitos!", "Tässä on raketin ikkuna. Vie se raketille!"],
						func() -> void: _go_to(STEP.WINDOW))
			elif Game.count("false_chanterelle") > 0 and Game.count("chanterelle") < NOPO_WANTS["chanterelle"]:
				_say("Nöpö", ["Hyi, tuo on valevahvero!", "Oikeat kantarellit ovat vähän keltaisempia. Etsi lisää!"])
			else:
				_say("Nöpö", ["Vielä puuttuu: " + ", ".join(missing) + ".", "Sieniä kasvaa metsissä ympäri planeettaa."])
		STEP.NIGHT_NEWS:
			_say("Nöpö", ["Kuulin, että yökylässä joku tarvitsee apua.", "Mene junalla planeetan toiselle puolelle!"],
					func() -> void: _go_to(STEP.MEET_UNIKKI))
		_:
			_say("Nöpö", ["Mrrau! Kivaa päivää!"])


func _talk_unikki() -> void:
	match step():
		STEP.MEET_UNIKKI:
			_say("Unikki", ["Haukotus... En saa nukuttua.", "Joka yö meteori jyrisee taivaalla. Se pitää niin kovaa ääntä!",
					"Yökioskista saa vaahtopyssyn.", "Jos ammut meteorin alas, saan vihdoin nukkua."],
					func() -> void:
						var meteor: Node = world.get_node_or_null("Meteor")
						if meteor != null:
							meteor.spawn()
						_go_to(STEP.METEOR))
		STEP.METEOR:
			if Game.has("magic_stone") or _part_fitted("stone"):
				_say("Unikki", ["Ihanan hiljaista! Kiitos. Nyt nukun...", "Zzz..."])
			else:
				_say("Unikki", ["Kuuletko? Meteori jyrisee taas.", "Vaahtopyssyn saa yökioskista."])
		_:
			_say("Unikki", ["Zzz... miau... zzz..."])


func _say(speaker: String, lines: Array, done := Callable()) -> void:
	var hud := _hud()
	if hud != null:
		hud.say(speaker, lines, done)


## What is still missing from a wish list, in words: e.g. ["taimen", "2 x kantarelli"].
func _missing(wants: Dictionary) -> Array:
	var words := []
	for id in wants:
		var short: int = wants[id] - Game.count(id)
		if short > 0:
			var name := String(Game.Items.ITEMS[id]["name"]).to_lower()
			words.append(name if short == 1 else "%d x %s" % [short, name])
	return words


# ------------------------------------------------------------ the rocket

## □ at the rocket: start the story, fit a part, or fly.
func use_rocket() -> void:
	if step() == STEP.START:
		_say("Raketti", ["Vanha raketti on rikki.", "Siitä puuttuu moottori ja ikkuna, ja taikakivi, joka saa sen lentämään.",
				"Ehkä kissat tietävät, mistä osia saa?"], func() -> void: _go_to(STEP.MEET_MIRRI))
		return
	for pair in [["rocket_engine", "engine"], ["rocket_window", "window"], ["magic_stone", "stone"]]:
		if Game.has(pair[0]) and not _part_fitted(pair[1]):
			_fit(pair[0], pair[1])
			return
	if step() == STEP.FLY:
		Flight.launch(world, _rocket, 2)
		return
	_say("Raketti", ["Vielä puuttuu: " + ", ".join(_rocket_missing()) + "."])


func _fit(item: String, part: String) -> void:
	Game.owned.erase(item)
	var parts = Game.extra.get("rocket_parts", {})
	if typeof(parts) != TYPE_DICTIONARY:
		parts = {}
	parts[part] = true
	Game.extra["rocket_parts"] = parts
	Sfx.play("sparkle")
	match part:
		"engine":
			Game.toast.emit("Moottori paikallaan!")
			_go_to(STEP.MEET_NOPO)
		"window":
			Game.toast.emit("Ikkuna paikallaan!")
			_go_to(STEP.NIGHT_NEWS)
		"stone":
			Game.extra["rocket_fixed"] = true
			Game.toast.emit("Taikakivi hohtaa! Raketti on korjattu!")
			_go_to(STEP.FLY)
	Game.changed.emit()


func _rocket_missing() -> Array:
	var words := []
	if not _part_fitted("engine"):
		words.append("moottori")
	if not _part_fitted("window"):
		words.append("ikkuna")
	if not _part_fitted("stone"):
		words.append("taikakivi")
	return words


# ------------------------------------------------------------ markers and the task list

func _refresh() -> void:
	var s := step()
	_mirri.set_mark("!" if s in [STEP.START, STEP.MEET_MIRRI] and s != STEP.START else ("?" if s == STEP.FISH else ""))
	_nopo.set_mark("!" if s in [STEP.MEET_NOPO, STEP.NIGHT_NEWS] else ("?" if s == STEP.MUSHROOMS else ""))
	_unikki.set_mark("!" if s == STEP.MEET_UNIKKI else ("?" if s == STEP.METEOR and not Game.has("magic_stone") and not _part_fitted("stone") else ""))
	var rocket_wants := s == STEP.START or s == STEP.FLY or Game.has("rocket_engine") or Game.has("rocket_window") or Game.has("magic_stone")
	_rocket.set_mark("!" if rocket_wants else "")
	_rocket.show_parts(_part_fitted("engine"), _part_fitted("window"), _part_fitted("stone"))
	var hud := _hud()
	if hud == null:
		return
	match s:
		STEP.START:
			hud.set_tasks("Tehtävä", [["Katso vanhaa rakettia", false]])
		STEP.MEET_MIRRI:
			hud.set_tasks("Korjaa raketti", [["Juttele Mirrin kanssa lammen luona", false]])
		STEP.FISH:
			hud.set_tasks("Mirrin kalat", [["Taimen (joki)", Game.count("trout") > 0], ["Ahven (lampi)", Game.count("fish") > 0],
					["Särki (lampi)", Game.count("roach") > 0], ["Vie kalat Mirrille", false]])
		STEP.ENGINE:
			hud.set_tasks("Korjaa raketti", [["Vie moottori raketille", false]])
		STEP.MEET_NOPO:
			hud.set_tasks("Korjaa raketti", [["Juttele Nöpön kanssa puistossa", false]])
		STEP.MUSHROOMS:
			hud.set_tasks("Nöpön sienet", [["Kantarellit %d/3" % mini(Game.count("chanterelle"), 3), Game.count("chanterelle") >= 3],
					["Taikasieni", Game.count("magic_mushroom") > 0], ["Vie sienet Nöpölle", false]])
		STEP.WINDOW:
			hud.set_tasks("Korjaa raketti", [["Vie ikkuna raketille", false]])
		STEP.NIGHT_NEWS:
			hud.set_tasks("Korjaa raketti", [["Juttele vielä Nöpön kanssa", false]])
		STEP.MEET_UNIKKI:
			hud.set_tasks("Yökylä", [["Mene junalla yökylään", world.day < 0.3], ["Etsi Unikki", false]])
		STEP.METEOR:
			var got_stone := Game.has("magic_stone") or _part_fitted("stone")
			hud.set_tasks("Meteori", [["Osta vaahtopyssy yökioskista", Game.has("blaster")],
					["Ammu meteori alas", Game.extra.get("stone_dropped", false) or got_stone],
					["Poimi taikakivi", got_stone], ["Vie taikakivi raketille", false]])
		STEP.FLY:
			hud.set_tasks("Raketti on korjattu!", [["Lennä raketilla", false]])
		_:
			hud.set_tasks("", [])


func _process(_delta: float) -> void:
	# The night-town tick ("Mene junalla yökylään") follows her as she travels.
	if step() == STEP.MEET_UNIKKI and Engine.get_process_frames() % 30 == 0:
		_refresh()


func _cat(cat_name: String, dir: Vector3, coat: Dictionary, talk: Callable) -> StoryCat:
	var cat := StoryCat.new()
	cat.cat_name = cat_name
	cat.coat = coat
	cat.talk = talk
	cat.player = world.player
	world.stand(cat, dir, world.player.global_position.normalized() if false else world.planet.plaza_dir)
	return cat


# ============================================================ a story cat

## A named cat that sits in one place, turns to watch her, and has something
## to say. A "!" or "?" floats above it when the story needs it.
class StoryCat extends Node3D:
	const WalkingCat := preload("res://scripts/walking_cat.gd")
	var cat_name := ""
	var coat := {}
	var talk: Callable
	var player: Node3D
	var _model: Node3D
	var _mark: Label3D
	var _time := 0.0

	func _ready() -> void:
		add_to_group("interactable")
		_model = WalkingCat.new()
		for part in coat:
			_model.set(part, coat[part])
		add_child(_model)
		_model.set("sitting", true)
		var label := Label3D.new()
		label.text = cat_name
		label.font_size = 48
		label.pixel_size = 0.006
		label.modulate = Pal.COFFEE
		label.outline_size = 12
		label.outline_modulate = Pal.LEMON
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(0.0, 0.85, 0.0)
		add_child(label)
		_mark = Label3D.new()
		_mark.font_size = 120
		_mark.pixel_size = 0.008
		_mark.modulate = Pal.SCARLET
		_mark.outline_size = 28
		_mark.outline_modulate = Pal.LEMON
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.position = Vector3(0.0, 1.35, 0.0)
		add_child(_mark)

	func set_mark(text: String) -> void:
		_mark.text = text
		_mark.visible = text != ""

	func _process(delta: float) -> void:
		_time += delta
		_mark.position.y = 1.35 + sin(_time * 3.0) * 0.06
		if player != null:
			var near := global_position.distance_to(player.global_position) < 6.0
			_model.set("watching", near)
			_model.set("watch_point", player.global_position + player.global_position.normalized() * 0.8)

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position) - 0.3

	func prompt() -> String:
		return "[E]  Juttele (%s)" % cat_name

	func interact(_who: Node) -> void:
		Sfx.play("meow", 0.0, randf_range(0.95, 1.2))
		talk.call()


# ============================================================ the broken rocket

## The old rocket by the day town. It starts broken (tilted, with a hole for
## the engine, an empty window and a dark socket for the magic stone) and
## shows each part as it is fitted.
class BrokenRocket extends Node3D:
	const Decor := preload("res://scripts/decor.gd")
	var quests
	var _engine: Node3D
	var _window: Node3D
	var _stone: Node3D
	var _holes: Array[Node3D] = []
	var _mark: Label3D
	var _smoke: CPUParticles3D
	var _time := 0.0

	func _ready() -> void:
		add_to_group("interactable")
		add_child(Decor.rocket())
		var dark := Mat.pair(Pal.DARK)
		# The holes, shown while the parts are missing.
		_holes.append(Build.cylinder(self, 0.5, 0.5, 0.05, dark, Vector3(0.0, 0.32, 0.0), Vector3.ZERO, 12))
		_holes.append(Build.cylinder(self, 0.3, 0.3, 0.14, dark, Vector3(0.0, 2.3, -0.79), Vector3(90.0, 0.0, 0.0), 14))
		_holes.append(Build.cylinder(self, 0.18, 0.18, 0.12, dark, Vector3(0.0, 1.65, -0.8), Vector3(90.0, 0.0, 0.0), 10))
		# The parts, shown once fitted.
		_engine = Build.pivot(self)
		Build.cylinder(_engine, 0.55, 0.42, 0.45, Mat.pair(Pal.RED), Vector3(0.0, 0.25, 0.0), Vector3.ZERO, 12)
		Build.cylinder(_engine, 0.3, 0.3, 0.1, Mat.glow(Color("ffb050")), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 10)
		_window = Build.pivot(self)
		Build.cylinder(_window, 0.29, 0.29, 0.16, Mat.cel(Color("8fd8f0"), Color("5aa8c0")), Vector3(0.0, 2.3, -0.8),
				Vector3(90.0, 0.0, 0.0), 14)
		_stone = Build.pivot(self)
		Build.cylinder(_stone, 0.0, 0.14, 0.3, Mat.glow(Color("8ff0ff")), Vector3(0.0, 1.72, -0.86), Vector3(90.0, 0.0, 0.0), 6)
		_smoke = CPUParticles3D.new()
		var puff := SphereMesh.new()
		puff.radius = 0.15
		puff.height = 0.3
		puff.radial_segments = 6
		puff.rings = 3
		_smoke.mesh = puff
		_smoke.material_override = Mat.pair(Pal.GREY)
		_smoke.amount = 6
		_smoke.lifetime = 2.5
		_smoke.direction = Vector3.UP
		_smoke.gravity = Vector3.ZERO
		_smoke.initial_velocity_min = 0.3
		_smoke.initial_velocity_max = 0.5
		_smoke.position = Vector3(0.2, 3.2, -0.5)
		add_child(_smoke)
		_mark = Label3D.new()
		_mark.text = "!"
		_mark.font_size = 140
		_mark.pixel_size = 0.01
		_mark.modulate = Pal.SCARLET
		_mark.outline_size = 30
		_mark.outline_modulate = Pal.LEMON
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.position = Vector3(0.0, 5.4, 0.0)
		add_child(_mark)

	func show_parts(engine: bool, window: bool, stone: bool) -> void:
		_engine.visible = engine
		_window.visible = window
		_stone.visible = stone
		_holes[0].visible = not engine
		_holes[1].visible = not window
		_holes[2].visible = not stone
		var fixed := engine and window and stone
		_smoke.emitting = not fixed
		# A broken rocket leans a little; a fixed one stands straight.
		rotation_degrees.z = 0.0 if fixed else 7.0

	func set_mark(text: String) -> void:
		_mark.text = text
		_mark.visible = text != ""

	func _process(delta: float) -> void:
		_time += delta
		_mark.position.y = 5.4 + sin(_time * 3.0) * 0.08

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position) - 0.6

	func prompt() -> String:
		if quests.step() == quests.STEP.FLY:
			return "[E]  Lennä!"
		for pair in [["rocket_engine", "moottori"], ["rocket_window", "ikkuna"], ["magic_stone", "taikakivi"]]:
			if Game.has(pair[0]):
				return "[E]  Laita " + pair[1] + " paikalleen"
		return "[E]  Katso rakettia"

	func interact(_who: Node) -> void:
		quests.use_rocket()
