extends "res://scripts/planet_quest.gd"
## The stories of the two planets that hang close together (pair_planet.gd), one after the other.
##
## The lost meteors: Tuike, who looks at the stars on the lake planet, gives her the star cannon. Six small meteors have
## lost their way and go round the two planets, three round the clearing here and three over the forest next door.
##
## The big one: it flies fast between the two planets and takes three hits. It leaves the sky stone by the clearing. The
## stone belongs in the jetpack: with it she can fly as far as she likes (jetpack.gd, soar.gd). If she has no jetpack, it
## waits in her bag until she has bought one.
##
## Both planets have this, for she may be on either; Tuike sits only on the first. What flies is in sky_meteors.gd, one
## for both. Nothing here can go wrong, and nothing is lost by missing.

const Critter := preload("res://scripts/critter.gd")
const SkyMeteors := preload("res://scripts/sky_meteors.gd")
const Jetpack := preload("res://scripts/jetpack.gd")

enum STEP { START, METEORS, TELL, BIG, STONE, CARRY, DONE }

const SAVED := "sky"
## Where Tuike sits, in metres from the landing place: beside the path, near the clearing.
const TOWER_AT := Vector2(9.0, -17.5)
## Where the stone lies: this far from the middle of the clearing.
const STONE_FROM := 5.0
const MANY := 6
const COINS := 25

var _tuike: StoryCat
var _stone: Node3D
var _time := 0.0


func _init() -> void:
	key = SAVED


func _ready() -> void:
	add_to_group("interactable")
	if here_lives_tuike():
		_tuike = add_friend("Tuike", null, world.village(TOWER_AT), world.clearing(3.0), _talk, 1.0, "meow", {"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE, "gear": "scarf_yellow"})
	if not world.space.has_node("SkyMeteors"):
		var sky := SkyMeteors.new()
		sky.name = "SkyMeteors"
		sky.space = world.space
		world.space.add_child(sky)
	_stone = Node3D.new()
	Jetpack.gem(_stone, 0.2)
	Build.no_shadows(_stone)
	Critter.halo(_stone, Color("c9a6ff"), Vector3.ZERO, 2.6)
	add_child(_stone)
	refresh.call_deferred()


func here_lives_tuike() -> bool:
	return world.neighbour_is_ahead()


## Which of the small meteors are down.
static func shot() -> Array:
	var list: Variant = Game.extra.get("sky_shot", [])
	return list.map(func(n: Variant) -> int: return int(n)) if typeof(list) == TYPE_ARRAY else []


## Meteor number `k` is down.
static func down(k: int) -> void:
	if int(Game.extra.get(SAVED, 0)) != STEP.METEORS:
		return
	var list := shot()
	if not list.has(k):
		list.append(k)
	Game.extra["sky_shot"] = list
	if list.size() >= MANY:
		Game.extra[SAVED] = STEP.TELL
	Game.save_game()
	Game.changed.emit()


## The big one has come down on the planet with this number.
static func big_down(number: int) -> void:
	Game.extra["sky_stone_on"] = number
	Game.extra[SAVED] = STEP.STONE
	Game.save_game()
	Game.changed.emit()


# ------------------------------------------------------------ talking

func _talk() -> void:
	match step():
		STEP.START:
			Game.extra[key] = STEP.METEORS
			Game.add("star_cannon")
			say("Tuike", ["Miau! Minä olen Tuike. Katselen tähtiä.", "Kuusi pientä meteoria on eksynyt tänne.", "Ota tähtitykki! Sen tähdet lentävät kauas.",
					"Kolme meteoria kiertää täällä ja kolme naapurissa.", "Hyppää aukiolla ylös, niin pääset naapuriin!"], _give_cannon)
		STEP.METEORS:
			var here_done := [0, 1, 2].all(func(k: int) -> bool: return shot().has(k))
			say("Tuike", ["Hyppää aukiolla ylös, niin pääset naapuriin!"] if here_done else ["Kolme meteoria kiertää täällä ja kolme naapurissa.", "Hyppää aukiolla ylös, niin pääset naapuriin!"])
		STEP.TELL:
			Game.extra[key] = STEP.BIG
			Game.coins += COINS
			say("Tuike", ["Kaikki kuusi! Kiitos!", "Hetkinen, kaukoputkessa näkyy vielä yksi.", "Se on iso ja nopea! Se lentää planeettojen välissä.",
					"Osu siihen kolme kertaa."], func() -> void: go_to(STEP.BIG))
		STEP.BIG:
			say("Tuike", ["Iso meteori lentää planeettojen välissä.", "Osu siihen kolme kertaa."])
		STEP.STONE:
			say("Tuike", ["Osuit! Se putosi aukiolle.", "Siellä hohtaa jotain. Käy katsomassa!" if _stone_is_here() else "Hyppää aukiolla ylös, niin pääset naapuriin!"])
		STEP.CARRY:
			say("Tuike", ["Löysit lentokiven! Se kuuluu rakettireppuun.", "Sellaisen saa Sieniplaneetan kaupasta."])
		_:
			say("Tuike", ["Lentokivi on repussasi. Nyt voit lentää niin kauas kuin haluat!", "Kokeile! Mene kauas aukiolta, hyppää ja pidä hyppynappi pohjassa."] if Game.extra.get("sky_stone", false)
					else ["Taivas on taas rauhallinen."])


func _give_cannon() -> void:
	var at := Game.bar_items().find("star_cannon")
	if at >= 0:
		Game.bar_index = at
	Sfx.play("chime")
	go_to(STEP.METEORS)


# ------------------------------------------------------------ the stone

func _stone_is_here() -> bool:
	return step() == STEP.STONE and int(Game.extra.get("sky_stone_on", 12)) == world.space.lands.find(world) + 1


func reach_distance(from: Vector3) -> float:
	return from.distance_to(_stone.global_position - _stone.global_position.normalized() * 0.6) if _stone.visible else INF


func prompt() -> String:
	return "[E]  Poimi hohtava kivi"


func interact(_who: Node) -> void:
	if not _stone.visible:
		return
	_stone.visible = false
	Sfx.play("sparkle")
	Game.extra.erase("sky_stone_on")
	Game.extra[key] = STEP.CARRY
	if Game.has("jetpack"):
		player().jetpack.take_stone()
	else:
		Game.toast.emit("Lentokivi! Se kuuluu rakettireppuun.")
		go_to(STEP.CARRY)


func _process(delta: float) -> void:
	_time += delta
	if _stone.visible:
		_place_stone()


func _place_stone() -> void:
	var dir: Vector3 = world.clearing(STONE_FROM)
	_stone.transform = Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir).rotated(dir, _time * 0.8), world.planet.ground_point(dir) + dir * (0.62 + 0.07 * sin(_time * 1.9)))


# ------------------------------------------------------------ marks, tasks and signs

func refresh() -> void:
	if _stone == null:
		return
	var s := step()
	_stone.visible = _stone_is_here()
	_place_stone()
	if _tuike != null:
		_tuike.set_mark("!" if s in [STEP.START, STEP.TELL] else ("?" if s in [STEP.METEORS, STEP.BIG] else ""))


func tasks() -> Array:
	match step():
		STEP.START:
			return [world.title, [["Juttele Tuikkeen kanssa" if here_lives_tuike() else "Hyppää aukiolla ylös", false]]]
		STEP.METEORS:
			return ["Eksyneet meteorit", [["Ammu meteorit alas %d/%d" % [shot().size(), MANY], false]]]
		STEP.TELL:
			return ["Eksyneet meteorit", [["Ammu meteorit alas %d/%d" % [MANY, MANY], true], ["Kerro Tuikkeelle", false]]]
		STEP.BIG:
			return ["Iso meteori", [["Osu isoon meteoriin", false]]]
		STEP.STONE:
			return ["Iso meteori", [["Osu isoon meteoriin", true], ["Käy aukiolla" if _stone_is_here() else "Hyppää aukiolla ylös", false]]]
		STEP.CARRY:
			return ["Lentokivi", [["Hanki rakettireppu", false]]]
	return []


func way() -> Dictionary:
	if not on_foot():
		return {}
	var middle: Vector3 = world.planet.ground_point(world.clearing())
	var over := {"point": middle + middle.normalized() * 1.6, "text": world.neighbour.title, "color": Color("ffd45e"), "on_ground": true}
	match step():
		STEP.START, STEP.TELL:
			if _tuike == null:
				return over
			if away(_tuike.global_position) < 7.0:
				return {}
			return {"point": _tuike.global_position + _tuike.global_position.normalized() * 1.6, "text": "Tuike", "color": Color("ffd45e"), "on_ground": true}
		STEP.METEORS, STEP.BIG:
			var rock: Node3D = world.space.get_node(^"SkyMeteors").nearest(player().global_position, world)
			if rock == null:
				return over
			return {"point": rock.global_position + rock.global_position.normalized() * 1.6, "text": "Meteori", "color": Color("ff9a3c")}
		STEP.STONE:
			if not _stone.visible:
				return over
			return {"point": _stone.global_position + _stone.global_position.normalized(), "text": "Kivi", "color": Color("c9a6ff"), "on_ground": true}
	return {}
