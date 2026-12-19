extends "res://scripts/planet_quest.gd"
## The story of the maze planet. Siiri the hedgehog's little one, Nappi, has
## hidden in the giant maze and cannot find the way out.
##
##   1. Siiri stands by the gate. She gives a magic ball of yarn: with △ it
##      rolls off and shows the way (yarn.gd).
##   2. Nappi is in the heart of the maze, with the butterflies. She gets wings
##      from them (wings.gd), and from then on she may fly over the hedges.
##   3. Siiri thanks her. After that Nappi wants to play hide and seek again
##      and again: every time in a new place.
##
## A coin turns round in most of the dead ends, so that it is never in vain to
## have gone the wrong way.

const Critter := preload("res://scripts/critter.gd")
const Maze := preload("res://scripts/maze.gd")
const Yarn := preload("res://scripts/yarn.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum STEP { START, SEARCH, FOUND, DONE }

const COIN_WORTH := 3
const THANKS := 25
const HIDE_PRIZE := 5
## Where Nappi sits at home, in metres from the middle of the garden.
const NAPPI_HOME := Vector2(4.9, -20.2)

var _siiri: StoryCat
var _nappi: StoryCat
var _yarn: Yarn
var _coins: Array[Dictionary] = []  # {number, node, dir}
## The cell Nappi hides in while they play again, or -1.
var _hiding := -1
var _giggle := 4.0


func _ready() -> void:
	key = "maze"
	_siiri = add_friend("Siiri", _hedgehog(2.1), world.village(world.SIIRI_AT), world.village(Vector2(0.0, -14.0)), _talk_siiri, 1.15)
	_nappi = add_friend("Nappi", _hedgehog(1.25), world.maze.middle, world.night(Vector2(0.0, 4.0)), _talk_nappi, 0.8)
	_move_nappi()
	_yarn = Yarn.new()
	_yarn.world = world
	_yarn.quest = self
	add_child(_yarn)
	_lay_coins()
	if solved():
		world.open_sky()
	refresh.call_deferred()


func solved() -> bool:
	return step() >= STEP.FOUND


func _hedgehog(size: float) -> Critter:
	var h := Critter.new()
	h.species = "hedgehog"
	h.scale = Vector3.ONE * size
	return h


# ------------------------------------------------------------ where Nappi is

func _nappi_place() -> Vector3:
	if _hiding >= 0:
		return world.maze.place(_hiding)
	if step() == STEP.DONE:
		return world.village(NAPPI_HOME)
	return world.night(Vector2(3.8, 3.4))


func _move_nappi() -> void:
	var dir := _nappi_place()
	var toward: Vector3 = world.maze.middle
	if _hiding >= 0:
		toward = (dir + dir.cross(world.maze.middle) * 0.1).normalized()
	elif step() == STEP.DONE:
		toward = world.village(Vector2(0.0, -14.0))
	_nappi.transform = Transform3D(world.planet.upright_basis(dir, toward), world.planet.ground_point(dir))


## The cell the yarn leads to: Nappi's, or the way out when he has been found.
func goal() -> int:
	if _hiding >= 0:
		return _hiding
	return world.maze.outside if solved() else Maze.HEART_CELL


# ------------------------------------------------------------ talking

func _talk_siiri() -> void:
	match step():
		STEP.START:
			# The story moves on at once, so that it is saved together with the yarn.
			Game.extra[key] = STEP.SEARCH
			_give("magic_yarn")
			say("Siiri", ["Voi voi! Pikku-Nappi leikkii piilosta sokkelossa, eikä osaa tulla pois.", "Etsitkö hänet? Nappi on sokkelon keskellä.",
					"Katso ruusuja! Reunalla ne ovat keltaisia, ja keskellä punaisia.", "Saat taikakerän. Paina △, niin se vierii edellä ja näyttää tien!"],
					func() -> void:
						go_to(STEP.SEARCH)
						Sfx.play("catch")
						Game.toast.emit("Sait taikakerän! Paina △, niin se näyttää tien."))
		STEP.SEARCH:
			say("Siiri", ["Nappi on sokkelon keskellä, punaisten ruusujen luona.", "Jos eksyt, paina △. Taikakerä näyttää tien!"])
		STEP.FOUND:
			Game.extra[key] = STEP.DONE
			if not Game.has("magic_yarn"):
				_give("magic_yarn")
			Game.coins += THANKS
			Game.changed.emit()
			say("Siiri", ["Nappi tuli jo kotiin. Kiitos, kun löysit hänet!", "Tässä sinulle %d kolikkoa." % THANKS, "Miten hienot siivet sinulla on!"],
					func() -> void:
						go_to(STEP.DONE)
						player().girl.celebrate()
						Sfx.play("catch"))
		_ when _hiding >= 0:
			say("Siiri", ["Nappi on taas piilossa! Löydätkö hänet?"])
		_:
			say("Siiri", ["Ihana päivä puutarhassa!", "Nappi haluaisi leikkiä piilosta."])


## Gives her a thing for the action bar and puts it in her hand.
func _give(id: String) -> void:
	Game.add(id)
	var at := Game.bar_items().find(id)
	if at >= 0:
		Game.bar_index = at
		Game.changed.emit()


func _talk_nappi() -> void:
	if _hiding >= 0:
		say("Nappi", ["Hihii! Löysit minut taas!", "Saat %d kolikkoa. Nyt juoksen kotiin!" % HIDE_PRIZE], _found_again)
		return
	match step():
		STEP.START, STEP.SEARCH:
			Game.extra[key] = STEP.FOUND
			_give("butterfly_wings")
			world.open_sky()
			say("Nappi", ["Hihii! Löysit minut! Olen maailman paras piiloutuja.", "Täällä asuvat perhoset. Ne antavat sinulle siivet!",
					"Hyppää isoon kukkaan! Pidä sitten ✕ pohjassa, niin leijut sokkelon yli.", "Nähdään kotona äidin luona!"],
					func() -> void:
						go_to(STEP.FOUND)
						player().girl.celebrate()
						Sfx.play("catch")
						Game.toast.emit("Sait perhossiivet! Hyppää isoon kukkaan ja pidä ✕ pohjassa!"))
		STEP.FOUND:
			say("Nappi", ["Hyppää isoon kukkaan! Pidä sitten ✕ pohjassa, niin leijut.", "Nähdään kotona äidin luona!"])
		_:
			say("Nappi", ["Leikitäänkö piilosta? Minä menen piiloon sokkeloon!", "Laske kolmeen ja tule etsimään!"], _play_again)


func _found_again() -> void:
	if _hiding < 0:
		return
	var up := _nappi.global_position.normalized()
	Puffs.stars(player(), _nappi.global_position + up * 0.4, up)
	_hiding = -1
	Game.coins += HIDE_PRIZE
	Sfx.play("catch")
	player().girl.celebrate()
	_move_nappi()
	Game.save_game()
	Game.changed.emit()


func _play_again() -> void:
	var maze: Maze = world.maze
	while _hiding < 0 or maze.ring_of(_hiding) > Maze.RINGS - 4:  # (not right behind the gate)
		_hiding = randi_range(1, maze.outside - 1)
	Puffs.ring(player(), _nappi.global_position, _nappi.global_position.normalized(), 8, 0.6)
	Sfx.play("dash")
	_move_nappi()
	_give("magic_yarn")  # (so that △ rolls the yarn, whatever she had chosen)
	Game.toast.emit("Nappi meni piiloon! Seuraa taikakerää tai etsi itse.")
	Game.changed.emit()


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Pensassokkelo", [["Juttele Siirin kanssa portilla", false]]]
		STEP.SEARCH:
			return ["Pensassokkelo", [["Etsi Nappi sokkelon keskeltä", false], ["Taikakerä (△) näyttää tien", false]]]
		STEP.FOUND:
			return ["Pensassokkelo", [["Löysit Napin!", true], ["Palaa Siirin luo portille", false]]]
	if _hiding >= 0:
		return ["Piilosilla", [["Etsi Nappi sokkelosta", false]]]
	return []


func refresh() -> void:
	if _siiri == null:
		return
	_siiri.set_mark("!" if step() in [STEP.START, STEP.FOUND] else ("?" if step() == STEP.SEARCH else ""))
	_nappi.set_mark("!" if step() <= STEP.SEARCH or _hiding >= 0 else "")
	if step() != STEP.FOUND:
		_nappi.listening = true


# ------------------------------------------------------------ the coins in the dead ends

func _lay_coins() -> void:
	var taken := _taken()
	for cell: int in world.maze.dead_ends():
		var dir: Vector3 = world.maze.place(cell)
		if taken.has(cell) or _hidden_thing_at(dir):
			continue
		var node := Decor.paw_coin()
		node.transform = Transform3D(world.planet.upright_basis(dir, world.maze.middle), world.planet.ground_point(dir) + dir * 0.75)
		add_child(node)
		_coins.append({"number": cell, "node": node, "dir": dir})


func _hidden_thing_at(dir: Vector3) -> bool:
	for plan in world.secrets._plan:
		if plan[1] != Vector3.ZERO and world.planet.arc(plan[1], dir) < 2.0:
			return true
	return false


## The numbers of the cells whose coin she has taken.
func _taken() -> Array[int]:
	var list: Array[int] = []
	var saved = Game.extra.get("maze_coins", [])
	if typeof(saved) == TYPE_ARRAY:
		for number in saved:
			if typeof(number) == TYPE_INT or typeof(number) == TYPE_FLOAT:
				list.append(int(number))
	return list


func _process(delta: float) -> void:
	var girl: Vector3 = player().global_position
	for i in range(_coins.size() - 1, -1, -1):
		var node: Node3D = _coins[i]["node"]
		if node.global_position.distance_squared_to(girl) > 2500.0:
			continue
		node.rotate(_coins[i]["dir"], 2.4 * delta)
		if node.global_position.distance_to(girl + girl.normalized() * 0.5) < 1.0 and on_foot():
			var list := _taken()
			list.append(_coins[i]["number"])
			Game.extra["maze_coins"] = list
			Game.coins += COIN_WORTH
			Sfx.play("coin")
			Puffs.stars(player(), node.global_position, girl.normalized())
			node.queue_free()
			_coins.remove_at(i)
			Game.save_game()
			Game.changed.emit()
	if step() == STEP.DONE and _hiding < 0:
		if _nappi.position.normalized().dot(_nappi_place()) < 0.9999:
			_move_nappi()  # he has run home by himself
	elif step() == STEP.FOUND and away(_nappi.global_position) > 30.0 and _nappi.position.normalized().dot(world.village(NAPPI_HOME)) < 0.9999:
		# Once she has flown off he runs home too, and waits there with his mother.
		var home: Vector3 = world.village(NAPPI_HOME)
		_nappi.transform = Transform3D(world.planet.upright_basis(home, world.village(Vector2(0.0, -14.0))), world.planet.ground_point(home))
		_nappi.listening = false  # (his mother speaks first)
	elif _hiding >= 0 and away(_nappi.global_position) < 16.0:
		# He cannot help giggling when she comes near.
		_giggle -= delta
		if _giggle <= 0.0:
			_giggle = randf_range(3.0, 5.0)
			Sfx.play("chirp", lerpf(-4.0, -18.0, away(_nappi.global_position) / 16.0), randf_range(1.3, 1.5))
