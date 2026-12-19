extends "res://scripts/planet_quest.gd"
## The story of the cube planet. Palikka, a cat made of cubes, has no house.
##
##   1. Palikka gives her the magic hammer. She builds a house: a floor of at
##      least four pieces, walls all round it with a door and a window, and a
##      roof (blocks.gd looks at what is missing, and the list in the corner
##      tells it).
##   2. Palikka moves in, gives her a builder's helmet, and wishes for a bed, a
##      table and a lamp.
##   3. After that all pieces are hers, and she may build whatever she likes.

const CubeCat := preload("res://scripts/cube_cat.gd")
const Blocks := preload("res://scripts/blocks.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum STEP { START, BUILD, READY, FURNISH, COZY, DONE }

const THANKS := 25
const MORE_THANKS := 20
const FIRST := ["floor", "wall", "door", "window", "roof", "chimney", "stairs", "fence", "cube"]
const FURNITURE := ["bed", "table", "lamp", "sofa", "shelf", "flower", "bush", "tree"]
const EXTRAS := ["cactus", "crystal", "snowman", "trampoline", "balloons", "flag"]
const WISHES := ["bed", "table", "lamp"]

var _palikka: StoryCat
var _cat: CubeCat
var _house := {}
var _seen := -1  # the state of the pieces and of the story it was all last looked at in
var _cell := Vector2i(-1, -1)  # where Palikka is in the house


func _ready() -> void:
	key = "cube"
	_cat = CubeCat.new()
	_palikka = add_friend("Palikka", _cat, world.village(world.PALIKKA_AT), world.village(world.LANDING_AT), _talk, 2.0, "meow")
	_palikka.add_to_group("keep_clear")
	_palikka.set_meta("radius", 1.0)
	refresh.call_deferred()


## The pieces she has in her row.
func kinds() -> Array:
	var list := FIRST.duplicate()
	if step() >= STEP.FURNISH:
		list.append_array(FURNITURE)
	if step() >= STEP.DONE:
		list.append_array(EXTRAS)
	return list


func _talk() -> void:
	match step():
		STEP.START:
			Game.extra[key] = STEP.BUILD
			_give_hammer()
			say("Palikka", ["Miau! Minä olen Palikka. Täällä kaikki on kuutioita!", "Minulla ei ole omaa taloa. Rakennatko minulle talon?",
					"Saat taikavasaran! Paina △, valitse pala ja laita se paikalleen.", "Katso mallia tuolta: lattia, seinät, ovi, ikkuna ja katto!"],
					func() -> void:
						go_to(STEP.BUILD)
						Sfx.play("catch")
						Game.toast.emit("Sait taikavasaran! Paina △, niin rakennetaan."))
		STEP.BUILD:
			if not Game.has("builder_hammer"):
				_give_hammer()
			say("Palikka", [_hint()])
		STEP.READY:
			Game.extra[key] = STEP.FURNISH
			Game.add("builder_helmet")
			Game.coins += THANKS
			Game.changed.emit()
			say("Palikka", ["Oi! Oma talo! Se on hieno!", "Sinä olet oikea rakentaja. Saat kypärän ja %d kolikkoa!" % THANKS,
					"Muutan heti sisään. Mutta missä minä nukun?", "Laita taloon sänky, pöytä ja lamppu. Ne löytyvät nyt palojen joukosta!"],
					func() -> void:
						go_to(STEP.FURNISH)
						_cat.cheer()
						player().girl.celebrate()
						Sfx.play("catch"))
		STEP.FURNISH:
			var wishes := _missing()
			if _house.get("ready", false):
				say("Palikka", ["Kiva talo! Vielä puuttuu: %s." % ", ".join(wishes.map(func(kind: String) -> String: return String(Blocks.PIECES[kind]["name"]).to_lower()))])
			else:
				say("Palikka", ["Oho, talo on vähän rikki!", _hint()])
		STEP.COZY:
			Game.extra[key] = STEP.DONE
			Game.coins += MORE_THANKS
			Game.changed.emit()
			say("Palikka", ["Miten kotoisaa! Kiitos, kiitos!", "Saat %d kolikkoa, ja kaikki loputkin palat." % MORE_THANKS,
					"Nyt saat rakentaa ihan mitä haluat. Vaikka linnan!", "Planeetalla on kuusi sivua. Joka sivulla on tilaa!"],
					func() -> void:
						go_to(STEP.DONE)
						_cat.cheer()
						player().girl.celebrate()
						Sfx.play("catch"))
		_:
			say("Palikka", [["Trampoliini katolla olisi hauska!", "Portailla pääset toiseen kerrokseen.", "Kuution reunan yli voi kävellä. Kokeile!", "Rakennetaanko kissakylä?"][randi() % 4]])


func _give_hammer() -> void:
	Game.add("builder_hammer")
	var at := Game.bar_items().find("builder_hammer")
	if at >= 0:
		Game.bar_index = at
	Game.changed.emit()


## What to do next, in Palikka's words.
func _hint() -> String:
	if _house.is_empty() or _house["floors"] < 4:
		return "Tee ensin lattia. Laita neljä lattiapalaa vierekkäin!"
	if _house["walls"] > 0:
		return "Nyt seinät! Laita seinä lattian joka reunalle."
	if not _house["door"]:
		return "Mistä mennään sisään? Vaihda yksi seinä oveksi!"
	if not _house["window"]:
		return "Haluan katsoa ulos! Vaihda yksi seinä ikkunaksi."
	return "Enää katto puuttuu! Valitse katto ja katso taloa kohti."


## What Palikka still wishes for in the house.
func _missing() -> Array:
	return WISHES.filter(func(kind: String) -> bool: return not _house.get("things", {}).has(kind))


# ------------------------------------------------------------ watching the house grow

func refresh() -> void:
	if _palikka == null:
		return
	if world.blocks.version * 10 + step() != _seen:
		_seen = world.blocks.version * 10 + step()
		_house = world.blocks.best_house()
		_move_palikka()
		if step() == STEP.BUILD and _house.get("ready", false):
			_praise(STEP.READY, "Talo on valmis! Juttele Palikan kanssa.")
		elif step() == STEP.FURNISH and _house.get("ready", false) and _missing().is_empty():
			_praise(STEP.COZY, "Nyt talo on kotoisa! Juttele Palikan kanssa.")
	_palikka.set_mark("!" if step() in [STEP.START, STEP.READY, STEP.COZY] else ("?" if step() in [STEP.BUILD, STEP.FURNISH] else ""))


## (A moment later, as the piece is still being put down.)
func _praise(next: int, words: String) -> void:
	Game.extra[key] = next
	(func() -> void:
		world.build_mode.stop()
		go_to(next)
		Sfx.play("go")
		_cat.cheer()
		player().girl.celebrate()
		Game.toast.emit(words)).call_deferred()


## Palikka lives in the house once it is ready, where there is room between the things.
func _move_palikka() -> void:
	var was := _palikka.global_position
	_place_palikka()
	if was.distance_to(_palikka.global_position) > 0.5 and on_foot():
		for at: Vector3 in [was, _palikka.global_position]:
			Puffs.ring(world.player, at + world.planet.up_at(at) * 0.5, world.planet.up_at(at), 10, 1.1)


func _place_palikka() -> void:
	var dir: Vector3 = world.village(world.PALIKKA_AT)
	var toward: Vector3 = world.village(world.LANDING_AT)
	if step() >= STEP.FURNISH and _house.get("ready", false):
		var f: int = _house["f"]
		if not _house["cells"].has(_cell) or world.blocks.pieces.has(Blocks.key(f, 0, _cell.x, _cell.y, "t")):
			_cell = world.blocks.free_cell(_house)
		var at: Vector3 = world.blocks.frame(f) * Blocks.spot(0, _cell.x, _cell.y, "t")
		# (In the planet's own measures: she may be on another planet while the game starts.)
		_palikka.transform = Transform3D(world.blocks.frame(f).basis, at + world.blocks.frame(f).basis.y * 0.07)
		return
	_cell = Vector2i(-1, -1)
	_palikka.transform = Transform3D(world.planet.upright_basis(dir, toward), world.planet.ground_point(dir))


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Kuutioplaneetta", [["Juttele Palikan kanssa", false]]]
		STEP.BUILD:
			var floors: int = _house.get("floors", 0)
			var walls: int = _house.get("walls", 0)
			var roofs: int = _house.get("roofs", 0)
			return ["Palikan talo", [
				["Lattia %d/4" % mini(floors, 4), floors >= 4],
				["Seinät" if floors == 0 or walls == 0 else "Seinät, puuttuu %d" % walls, floors >= 4 and walls == 0],
				["Ovi", _house.get("door", false)], ["Ikkuna", _house.get("window", false)],
				["Katto", floors >= 4 and roofs == 0]]]
		STEP.READY:
			return ["Palikan talo", [["Talo on valmis!", true], ["Juttele Palikan kanssa", false]]]
		STEP.FURNISH:
			var missing := _missing()
			var list := []
			if not _house.get("ready", false):
				list.append(["Korjaa talo", false])
			for kind in WISHES:
				list.append([Blocks.PIECES[kind]["name"], not missing.has(kind)])
			return ["Palikan koti", list]
		STEP.COZY:
			return ["Palikan koti", [["Juttele Palikan kanssa", false]]]
	return []


func _enter_tree() -> void:
	super()
	add_to_group("pointed_at")


## The sign that points to Palikka.
func pointer_info() -> Dictionary:
	if not on_foot() or not step() in [STEP.START, STEP.READY, STEP.COZY]:
		return {}
	var at: Vector3 = _palikka.global_position
	return {} if away(at) < 6.0 else {"point": at + world.planet.up_at(at) * 2.4, "text": "Palikka", "color": Color("ffd24a"), "on_ground": true}
