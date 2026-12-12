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
##      she has said so, the meteor appears. The night kiosk sells a toy
##      blaster; one dart brings the meteor down, and in its crater lies the
##      magic stone.
##   5. With both parts and the stone fitted she can fly the rocket herself
##      (rocket.gd), and finds the other planets, in whatever order she likes.
##      Each has a little story of its own (planet_quest.gd).
##
## Where she is in the story is one number, Game.extra["story"] (see STEP).
## Each story cat shows "!" when it has something new to say and "?" while it
## waits for something. world.gd makes this part, sets `world` and adds it.
## The rocket itself is in rocket.gd; this only decides what it is ready for.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const StoryCat := preload("res://scripts/story_cat.gd")

## The steps of the story, in order.
enum STEP { START, MEET_MIRRI, FISH, ENGINE, MEET_NOPO, MUSHROOMS, WINDOW, NIGHT_NEWS, MEET_UNIKKI, METEOR, FLY, LANDED }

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
var _rocket: Node3D
var _hud_node: Node  # found once, as looking through four planets takes time


func _ready() -> void:
	_mirri = _cat("Mirri", world.village(MIRRI_AT), {"fur": Pal.GINGER, "belly": Pal.CREAM, "socks": Pal.WHITE}, _talk_mirri)
	_nopo = _cat("Nöpö", world.village(NOPO_AT), {"fur": Pal.GREY, "belly": Pal.WHITE, "ears": Pal.DARK}, _talk_nopo)
	_unikki = _cat("Unikki", world.night(UNIKKI_AT), {"fur": Pal.DARK, "belly": Pal.CREAM, "eyes_shine": true}, _talk_unikki)
	_rocket = world.space.rocket
	_rocket.quests = self
	# Saves from before the rocket could be flown by hand: she is already there.
	if int(Game.extra.get("planet", 1)) == 2 and step() == STEP.FLY:
		Game.extra["story"] = STEP.LANDED
	# ...and from before there were more planets to find than one.
	if step() == STEP.LANDED and visited().is_empty():
		Game.extra["visited"] = [2]
	_mend_half_done()
	Game.changed.connect(_refresh)
	# Put the meteor back as it was when the game was saved.
	var meteor: Node = world.get_node_or_null("Meteor")
	if meteor != null and step() == STEP.METEOR:
		if Game.extra.get("stone_dropped", false):
			meteor.restore_crater()
		elif not Game.has("magic_stone") and not _part_fitted("stone"):
			meteor.spawn()
	_refresh.call_deferred()


## Older versions could save in the middle of a trade: she has got the part, but
## the cat would still ask for everything again.
func _mend_half_done() -> void:
	if step() == STEP.FISH and Game.has("rocket_engine"):
		Game.extra["story"] = STEP.ENGINE
	elif step() == STEP.MUSHROOMS and Game.has("rocket_window"):
		Game.extra["story"] = STEP.WINDOW


func step() -> int:
	return int(Game.extra.get("story", STEP.START))


## The numbers of the planets she has landed on, besides home.
func visited() -> Array[int]:
	var found: Array[int] = []
	var saved = Game.extra.get("visited", [])
	if typeof(saved) == TYPE_ARRAY:
		for number in saved:
			if (typeof(number) == TYPE_INT or typeof(number) == TYPE_FLOAT) and not found.has(int(number)):
				found.append(int(number))
	return found


func _all_found() -> bool:
	return visited().size() >= world.space.lands.size() - 1


func _go_to(next: int) -> void:
	Game.extra["story"] = next
	Game.save_game()
	_refresh()


func _part_fitted(part: String) -> bool:
	var parts = Game.extra.get("rocket_parts", {})
	return typeof(parts) == TYPE_DICTIONARY and parts.get(part, false)


func _hud() -> Node:
	if not is_instance_valid(_hud_node):
		_hud_node = get_tree().root.find_child("Hud", true, false)
	return _hud_node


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
				# The story moves on at once, so that it is saved together with the part.
				Game.extra["story"] = STEP.ENGINE
				for id in MIRRI_WANTS:
					Game.counts[id] = Game.count(id) - MIRRI_WANTS[id]
				Game.add("rocket_engine")
				_say("Mirri", ["Taimen, ahven ja särki! Kiitos paljon!", "Tässä on raketin moottori. Vie se raketille!"],
						func() -> void: _go_to(STEP.ENGINE))
			else:
				_say("Mirri", ["Vielä puuttuu: " + ", ".join(missing) + ".", "Taimenia on joessa, ahvenia ja särkiä lammessa."])
		STEP.FLY:
			_say("Mirri", ["Miau! Raketti on korjattu!", "Lennä toiselle planeetalle ja kerro, millaista siellä on!"])
		STEP.LANDED:
			if _all_found():
				_say("Mirri", ["Miau! Olet käynyt jokaisella planeetalla!", "Olet oikea avaruuden tutkija!"])
			else:
				_say("Mirri", ["Miau! Sinä lensit raketilla!", "Rengasplaneetan renkaalla voi laskea mäkeä,",
						"Vesiplaneetalla pääsee merelle, ja Sieniplaneetalla on valtavia sieniä!",
						"Sakuraplaneetalla on kuulemma hohtavia peuroja,", "ja Marsissa asuu vihreitä kissoja!", "Joka planeetalla joku kaipaa apuasi!"])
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
				Game.extra["story"] = STEP.WINDOW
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
					"Yökioskista saa lelupyssyn.", "Jos ammut meteorin alas, saan vihdoin nukkua."],
					func() -> void:
						var meteor: Node = world.get_node_or_null("Meteor")
						if meteor != null:
							meteor.spawn()
						_go_to(STEP.METEOR))
		STEP.METEOR:
			if Game.has("magic_stone") or _part_fitted("stone"):
				_say("Unikki", ["Ihanan hiljaista! Kiitos. Nyt nukun...", "Zzz..."])
			elif Game.extra.get("stone_dropped", false):
				_say("Unikki", ["Osuit! Nyt on ihanan hiljaista. Kiitos!", "Meteorin luona hohtaa jotain. Käy katsomassa!"])
			else:
				_say("Unikki", ["Kuuletko? Meteori jyrisee taas.", "Lelupyssyn saa yökioskista."])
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
	if can_fly():
		_rocket.climb_in(world.player)
		return
	_say("Raketti", ["Vielä puuttuu: " + ", ".join(_rocket_missing()) + "."])


func can_fly() -> bool:
	return step() >= STEP.FLY


## The rocket has landed on the planet with this number (1 is home) with her inside.
func has_landed(number: int) -> void:
	var found := visited()
	if number > 1 and not found.has(number):
		found.append(number)
		Game.extra["visited"] = found
		var land = world.space.lands[number - 1]
		# "Sieniplaneetta" -> "Sieniplaneetan"
		var title: String = land.title_found if land.title_found != "" else land.title.trim_suffix("ta") + "n"
		Sfx.play("catch")
		if _all_found():
			Game.toast.emit("Perillä! Nyt olet löytänyt kaikki planeetat!")
		else:
			Game.toast.emit("Perillä! Löysit %s!" % title)
		_go_to(maxi(step(), STEP.LANDED))
	else:
		Game.toast.emit("Pehmeä lasku!")
		_refresh()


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
	_mirri.set_mark("!" if s == STEP.MEET_MIRRI else ("?" if s == STEP.FISH else ""))
	_nopo.set_mark("!" if s in [STEP.MEET_NOPO, STEP.NIGHT_NEWS] else ("?" if s == STEP.MUSHROOMS else ""))
	_unikki.set_mark("!" if s == STEP.MEET_UNIKKI else ("?" if s == STEP.METEOR and not Game.has("magic_stone") and not _part_fitted("stone") else ""))
	var rocket_wants := s == STEP.START or s == STEP.FLY or Game.has("rocket_engine") or Game.has("rocket_window") or Game.has("magic_stone")
	_rocket.set_mark("!" if rocket_wants else "")
	_rocket.show_parts(_part_fitted("engine"), _part_fitted("window"), _part_fitted("stone"))
	var hud := _hud()
	if hud == null:
		return
	var here = world.space.here
	if here != world:
		# On another planet: what there is to do there.
		var tasks: Array = here.quest.tasks() if here.quest != null else []
		if not tasks.is_empty():
			hud.set_tasks(tasks[0], tasks[1])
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
			hud.set_tasks("Meteori", [["Osta lelupyssy yökioskista", Game.has("blaster")],
					["Ammu meteori alas yökylän yltä", Game.extra.get("stone_dropped", false) or got_stone],
					["Poimi taikakivi", got_stone], ["Vie taikakivi raketille", false]])
		STEP.FLY:
			hud.set_tasks("Raketti on korjattu!", [["Lennä toiselle planeetalle", false]])
		STEP.LANDED when not _all_found():
			# The planets still to find.
			var list := []
			for i in range(1, world.space.lands.size()):
				list.append([world.space.lands[i].title, visited().has(i + 1)])
			hud.set_tasks("Tutki planeetat", list)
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
	world.stand(cat, dir, world.planet.plaza_dir)
	return cat
