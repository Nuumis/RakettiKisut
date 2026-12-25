extends Node3D
## The story: the girl fixes the old broken rocket with the help of her cat
## friends, then flies it to another planet.
##
##   1. The broken rocket needs two parts and a magic stone.
##   2. Mirri by the pond wants two fish, any two. She gives both parts, the
##      engine and the window, and tells of Unikki in the night town.
##   3. Unikki cannot sleep because of a noisy meteor. She gives a toy blaster,
##      and the meteor appears; one dart brings it down, and in its crater lies
##      the magic stone.
##   4. With both parts and the stone fitted she can fly the rocket herself
##      (rocket.gd), and finds the other planets, in whatever order she likes.
##      Each has a little story of its own (planet_quest.gd).
##
## Where she is in the story is one number, Game.extra["story"] (see STEP).
## Each story cat shows "!" when it has something new to say and "?" while it
## waits for something, and a sign always shows the way to whatever comes next
## (pointer.gd): this is the first story, and she is still learning how to play.
## world.gd makes this part, sets `world` and adds it.
## The rocket itself is in rocket.gd; this only decides what it is ready for.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const StoryCat := preload("res://scripts/story_cat.gd")

## The steps of the story, in order. The story was longer once: MEET_NOPO, MUSHROOMS,
## WINDOW and NIGHT_NEWS are only found in old saves, and _mend_old() moves those on.
enum STEP { START, MEET_MIRRI, FISH, ENGINE, MEET_NOPO, MUSHROOMS, WINDOW, NIGHT_NEWS, MEET_UNIKKI, METEOR, FLY, LANDED }

## How many fish Mirri wants. Any kind will do.
const FISH_WANTED := 2
## The parts of the rocket: [item id, its name in Game.extra["rocket_parts"]].
const PARTS := [["rocket_engine", "engine"], ["rocket_window", "window"], ["magic_stone", "stone"]]

## Where the story cats sit: day-town metres for Mirri and Nöpö, night-town metres for Unikki.
const MIRRI_AT := Vector2(17.2, 6.4)
const NOPO_AT := Vector2(-22.4, -5.4)
const UNIKKI_AT := Vector2(-3.4, -2.2)

## Set by world.gd before this part is added to the world.
var world

var _mirri: StoryCat
var _nopo: StoryCat
var _unikki: StoryCat
var _rocket: Node3D
var _hud_node: Node  # found once, as looking through four planets takes time


func _ready() -> void:
	add_to_group("pointed_at")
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
	_mend_old()
	Game.changed.connect(_refresh)
	# Put the meteor back as it was when the game was saved.
	var meteor: Node = world.get_node_or_null("Meteor")
	if meteor != null and step() == STEP.METEOR:
		if Game.extra.get("stone_dropped", false):
			meteor.restore_crater()
		elif not Game.has("magic_stone") and not _part_fitted("stone"):
			meteor.spawn()
	_refresh.call_deferred()


## In older versions the parts came one at a time, and a mushroom hunt in the
## park had to be done for the window. A save from that time gets what is missing
## of the two parts at once, and goes on from there.
func _mend_old() -> void:
	if step() == STEP.FISH and Game.has("rocket_engine"):
		Game.extra["story"] = STEP.ENGINE
	if step() in [STEP.ENGINE, STEP.MEET_NOPO, STEP.MUSHROOMS, STEP.WINDOW]:
		for pair in PARTS.slice(0, 2):
			if not _part_fitted(pair[1]):
				Game.owned[pair[0]] = true
		Game.extra["story"] = STEP.ENGINE
		if _part_fitted("engine") and _part_fitted("window"):
			Game.extra["story"] = STEP.MEET_UNIKKI
	elif step() == STEP.NIGHT_NEWS:
		Game.extra["story"] = STEP.MEET_UNIKKI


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
			_say("Mirri", ["Aiotko korjata raketin? Ihanaa!", "Minulla on raketin moottori ja ikkuna.",
					"Saat ne, jos tuot minulle kaksi kalaa.", "Mikä tahansa kala kelpaa!"],
					func() -> void: _go_to(STEP.FISH))
		STEP.FISH:
			var have := Game.fish_total()
			if have >= FISH_WANTED:
				# The story moves on at once, so that it is saved together with the parts.
				Game.extra["story"] = STEP.ENGINE
				_take_fish(FISH_WANTED)
				Game.owned["rocket_engine"] = true
				Game.add("rocket_window")
				_say("Mirri", ["Kaksi kalaa! Nam, kiitos paljon!", "Tässä ovat raketin moottori ja ikkuna. Vie ne raketille!",
						"Taikakivestä tietää Unikki. Unikki asuu yökylässä."],
						func() -> void: _go_to(STEP.ENGINE))
			elif Game.best_rod() == "":
				_say("Mirri", ["Tarvitset ongen. Sen saa tavarakaupasta.", "Sitten voit kalastaa vaikka tässä lammessa!"])
			else:
				_say("Mirri", ["Vielä yksi kala!" if have == 1 else "Toisitko kaksi kalaa?", "Lammessa ja joessa on paljon kaloja."])
		STEP.FLY:
			_say("Mirri", ["Miau! Raketti on korjattu!", "Lennä toiselle planeetalle ja kerro, millaista siellä on!"])
		STEP.LANDED:
			if _all_found():
				_say("Mirri", ["Miau! Olet käynyt jokaisella planeetalla!", "Olet oikea avaruuden tutkija!"])
			else:
				_say("Mirri", ["Miau! Sinä lensit raketilla!"] + _news_of_planets() + ["Joka planeetalla joku kaipaa apuasi!"])
		_:
			_say("Mirri", ["Miau! Toivottavasti raketti lentää pian!"])


## What Mirri has heard of the planets she has not been to: three things at a time.
func _news_of_planets() -> Array:
	var news := []
	var told := 0
	for entry in [[[12, 13], ["Kaksi planeettaa on ihan vierekkäin.", "Toiselta voi hypätä toiselle!"]], [[11], ["Kiipeilyplaneetalla asuu oikea kissaninja!"]], [[10], ["Kuutioplaneetalla saa rakentaa oman talon!"]],
			[[8], ["Sokkeloplaneetalla on jättimäinen pensassokkelo!"]], [[9], ["Talviplaneetalla on aivan pimeää. Kaikki jouluvalot ovat sammuneet!"]],
			[[3, 4, 2], ["Rengasplaneetan renkaalla voi laskea mäkeä,", "Vesiplaneetalla pääsee merelle, ja Sieniplaneetalla on valtavia sieniä!"]],
			[[5, 6], ["Sakuraplaneetalla on kuulemma hohtavia peuroja,", "ja Marsissa asuu vihreitä kissoja!"]],
			[[7], ["Viidakkoplaneetalla voi ajaa kilpaa apinoiden kanssa!"]]]:
		var new_to_her := false
		for number in entry[0]:
			new_to_her = new_to_her or not visited().has(number)
		if new_to_her and told < 3:
			told += 1
			news.append_array(entry[1])
	return news


func _talk_nopo() -> void:
	match step():
		STEP.START, STEP.MEET_MIRRI, STEP.FISH:
			_say("Nöpö", ["Mrrau! Korjaatko rakettia?", "Mirri lammen luona osaa auttaa!"])
		STEP.ENGINE:
			_say("Nöpö", ["Mrrau! Sinulla on raketin osia!", "Vie ne raketille!"])
		STEP.MEET_UNIKKI, STEP.METEOR:
			_say("Nöpö", ["Unikki asuu yökylässä.", "Mene junalla planeetan toiselle puolelle!"])
		_:
			_say("Nöpö", ["Mrrau! Kivaa päivää!", "Metsissä kasvaa kantarelleja. Nam!"])


func _talk_unikki() -> void:
	match step():
		STEP.ENGINE, STEP.MEET_UNIKKI:
			# (With the parts still in her bag too: she may well take the train first.)
			_say("Unikki", ["Haukotus... En saa nukuttua.", "Joka yö meteori jyrisee taivaalla. Se pitää niin kovaa ääntä!",
					"Sinullahan on lelupyssy!" if Game.has("blaster") else "Saat tämän lelupyssyn! Se ampuu pehmeitä nuolia.",
					"Jos ammut meteorin alas, saan vihdoin nukkua."],
					func() -> void:
						var meteor: Node = world.get_node_or_null("Meteor")
						if meteor != null:
							meteor.spawn()
						if not Game.has("blaster"):
							_give_blaster()
						_go_to(STEP.METEOR))
		STEP.METEOR when not Game.has("blaster"):
			# (A save from when the toy blaster had to be bought.)
			_say("Unikki", ["Saat tämän lelupyssyn! Se ampuu pehmeitä nuolia.", "Ammu meteori alas, niin saan nukkua."], _give_blaster)
		STEP.METEOR:
			if Game.has("magic_stone") or _part_fitted("stone"):
				_say("Unikki", ["Ihanan hiljaista! Kiitos. Nyt nukun...", "Zzz..."])
			elif Game.extra.get("stone_dropped", false):
				_say("Unikki", ["Osuit! Nyt on ihanan hiljaista. Kiitos!", "Meteorin luona hohtaa jotain. Käy katsomassa!"])
			else:
				_say("Unikki", ["Kuuletko? Meteori jyrisee taas.", "Valitse lelupyssy, katso meteoria ja ammu!"])
		_:
			_say("Unikki", ["Zzz... miau... zzz..."])


## The toy blaster is hers, and in her hand at once.
func _give_blaster() -> void:
	Game.add("blaster")
	var at := Game.bar_items().find("blaster")
	if at >= 0:
		Game.bar_index = at
		Game.changed.emit()
	Sfx.play("catch")
	world.player.girl.celebrate()
	Game.toast.emit("Sait lelupyssyn! Ammu △:lla.")


## Takes this many fish from her bag, the cheapest first.
func _take_fish(amount: int) -> void:
	var kinds: Array = Game.Items.FISH.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return int(Game.Items.ITEMS[a]["sell"]) < int(Game.Items.ITEMS[b]["sell"]))
	for id in kinds:
		var some := mini(amount, Game.count(id))
		Game.counts[id] = Game.count(id) - some
		amount -= some


func _say(speaker: String, lines: Array, done := Callable()) -> void:
	var hud := _hud()
	if hud != null:
		hud.say(speaker, lines, done)


# ------------------------------------------------------------ the rocket

## □ at the rocket: start the story, fit a part, or fly.
func use_rocket() -> void:
	if step() == STEP.START:
		_say("Raketti", ["Vanha raketti on rikki.", "Siitä puuttuu moottori ja ikkuna, ja taikakivi, joka saa sen lentämään.",
				"Ehkä kissat tietävät, mistä osia saa?"], func() -> void: _go_to(STEP.MEET_MIRRI))
		return
	if _fit_parts():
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
		var title: String = land.title_found if land.title_found != "" else land.title.trim_suffix("ta") + "an"
		Sfx.play("catch")
		if _all_found():
			Game.toast.emit("Perillä! Nyt olet löytänyt kaikki planeetat!")
		else:
			Game.toast.emit("Perillä! Löysit %s!" % title)
		_go_to(maxi(step(), STEP.LANDED))
	else:
		Game.toast.emit("Pehmeä lasku!")
		_refresh()


## Puts every part she carries in its place. False if she carries none.
func _fit_parts() -> bool:
	var parts = Game.extra.get("rocket_parts", {})
	if typeof(parts) != TYPE_DICTIONARY:
		parts = {}
	var some := false
	for pair in PARTS:
		if Game.has(pair[0]) and not parts.get(pair[1], false):
			Game.owned.erase(pair[0])
			parts[pair[1]] = true
			some = true
	if not some:
		return false
	Game.extra["rocket_parts"] = parts
	Sfx.play("sparkle")
	if _rocket_missing().is_empty():
		Game.extra["rocket_fixed"] = true
		Game.toast.emit("Taikakivi hohtaa! Raketti on korjattu!")
		_go_to(STEP.FLY)
	elif _part_fitted("engine") and _part_fitted("window"):
		Game.toast.emit("Moottori ja ikkuna paikallaan!")
		_go_to(maxi(step(), STEP.MEET_UNIKKI))
	else:
		Game.save_game()
	Game.changed.emit()
	return true


func _rocket_missing() -> Array:
	var words := []
	if not _part_fitted("engine"):
		words.append("moottori")
	if not _part_fitted("window"):
		words.append("ikkuna")
	if not _part_fitted("stone"):
		words.append("taikakivi")
	return words


# ------------------------------------------------------------ the way, the markers and the task list

## The sign to what comes next in the story, all the time until she flies.
func pointer_info() -> Dictionary:
	var girl: Node3D = world.player
	if _rocket.in_flight() or girl.riding or girl.indoors or girl.fishing.is_active():
		return {}
	match step():
		STEP.START, STEP.ENGINE, STEP.FLY:
			return _to_rocket()
		STEP.MEET_MIRRI:
			return _sign(_mirri.global_position, "Mirri")
		STEP.FISH:
			if Game.fish_total() >= FISH_WANTED:
				return _sign(_mirri.global_position, "Mirri")
			if Game.best_rod() == "":
				return _sign(world.planet.ground_point(world.village(world.GOODS_AT)), "Tavarakauppa", 4.0)
			return _sign(world.planet.ground_point(world.planet.pond_dir), "Lampi", 1.5, world.planet.pond_radius + 4.0)
		STEP.MEET_UNIKKI:
			return _sign(_unikki.global_position, "Unikki")
		STEP.METEOR:
			if Game.has("magic_stone"):
				return _to_rocket()
			if not Game.has("blaster"):
				return _sign(_unikki.global_position, "Unikki")
			# Near the meteor and near the stone there is a sign of their own (meteor.gd).
			var meteor: Node3D = world.get_node_or_null("Meteor")
			if meteor != null and not _part_fitted("stone") and meteor.pointer_info().is_empty():
				return _sign(world.planet.ground_point(world.night(Vector2.ZERO)), "Yökylä", 4.0, 20.0)
			if _part_fitted("stone"):
				return _to_rocket()
	return {}


func _to_rocket() -> Dictionary:
	if not _rocket.pointer_info().is_empty():
		return {}  # it shows its own
	var info := _sign(_rocket.global_position, "Raketti", 6.5, 10.0)
	if info.get("text", "") == "Raketti":
		info["color"] = Pal.SCARLET
		info["rocket"] = true
	return info


## A sign this high above a place, or above the train if that is the quicker way
## there. There is none when she is nearer than `until`, in metres.
func _sign(at: Vector3, text: String, high := 2.1, until := 6.0) -> Dictionary:
	var here: Vector3 = world.player.global_position.normalized()
	var left: float = world.planet.arc(here, at.normalized())
	for station in [world.village(world.STATION_AT), world.night(world.STATION_AT)]:
		var walk: float = world.planet.arc(here, station)
		if walk < left * 0.5 and left > 90.0:
			if walk < 9.0:
				return {}  # the train is coming
			at = world.planet.ground_point(station)
			text = "Juna"
			high = 4.5
			left = walk
	if left < until:
		return {}
	return {"point": at + at.normalized() * high, "text": text, "color": Pal.YELLOW[0], "on_ground": true}



func _refresh() -> void:
	var s := step()
	_mirri.set_mark("!" if s == STEP.MEET_MIRRI or (s == STEP.FISH and Game.fish_total() >= FISH_WANTED) else ("?" if s == STEP.FISH else ""))
	_nopo.set_mark("")
	_unikki.set_mark("!" if s in [STEP.ENGINE, STEP.MEET_UNIKKI] or (s == STEP.METEOR and not Game.has("blaster")) else ("?" if s == STEP.METEOR and not Game.has("magic_stone") and not _part_fitted("stone") else ""))
	var rocket_wants := s == STEP.START or s == STEP.FLY or Game.has("rocket_engine") or Game.has("rocket_window") or Game.has("magic_stone")
	_rocket.set_mark("!" if rocket_wants else "")
	_rocket.show_parts(_part_fitted("engine"), _part_fitted("window"), _part_fitted("stone"))
	var hud := _hud()
	if hud == null:
		return
	var here = world.space.here
	# On another planet: what there is to do there. (Here too, while she brings somebody a box.)
	var tasks: Array = here.side_quest.tasks() if here.side_quest != null else []
	if here != world and tasks.is_empty() and here.quest != null:
		tasks = here.quest.tasks()
	if not tasks.is_empty():
		hud.set_tasks(tasks[0], tasks[1])
		return
	match s:
		STEP.START:
			hud.set_tasks("Tehtävä", [["Katso vanhaa rakettia", false]])
		STEP.MEET_MIRRI:
			hud.set_tasks("Korjaa raketti", [["Juttele Mirrin kanssa lammen luona", false]])
		STEP.FISH:
			var fish := mini(Game.fish_total(), FISH_WANTED)
			var list := [["Kalat %d/%d" % [fish, FISH_WANTED], fish >= FISH_WANTED], ["Vie kalat Mirrille", false]]
			if Game.best_rod() == "":
				list.push_front(["Hae onki tavarakaupasta", false])
			hud.set_tasks("Mirrin kalat", list)
		STEP.ENGINE:
			hud.set_tasks("Korjaa raketti", [["Vie moottori ja ikkuna raketille", false]])
		STEP.MEET_UNIKKI:
			hud.set_tasks("Yökylä", [["Mene junalla yökylään", world.day < 0.3], ["Etsi Unikki", false]])
		STEP.METEOR:
			var got_stone := Game.has("magic_stone") or _part_fitted("stone")
			var list := [["Hae lelupyssy Unikilta", Game.has("blaster")],
					["Ammu meteori alas yökylän yltä", Game.extra.get("stone_dropped", false) or got_stone],
					["Poimi taikakivi", got_stone], ["Vie taikakivi raketille", _part_fitted("stone")]]
			if not (_part_fitted("engine") and _part_fitted("window")):
				list.append(["Vie moottori ja ikkuna raketille", false])
			hud.set_tasks("Meteori", list)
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
