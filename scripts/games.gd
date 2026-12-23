extends Node3D
## Small games a child knows from life, out on the home planet: walk up to one, press □ and
## play. Each is in a script of its own in scripts/games/; what they share is here:
##
##   games.count("football", "goals")          one more of these, ever; gives how many now
##   games.best("stones", "most", 7)           a record: true if it is a new one
##   games.reward("molkky", 5)                 coins, with a soft clink
##   games.won("molkky")                       the first time in each game: a parcel with a garment
##   games.noted("stones", "most")             what is remembered (0 if nothing)
##
## All of it is kept in Game.extra["games"].

const Pal := preload("res://scripts/pal.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Sets := preload("res://scripts/clothes_sets.gd")
const Noises := preload("res://scripts/games/noises.gd")
const Parcel := preload("res://scripts/games/parcel.gd")

const FILES := "res://scripts/games/%s.gd"
const GAMES := ["football", "molkky", "stones", "hopscotch", "hide", "tag", "bubbles", "course"]

## Set by add_part().
var world
## The games by name.
var games := {}

var _warm := false


func _ready() -> void:
	_keep_clear()
	if OS.has_feature("web"):
		# (No threads there: the biggest one while the loading picture is still up.)
		_build("football")
		return
	for game: String in GAMES:
		ResourceLoader.load_threaded_request(FILES % game)


## One of them, unless it is there already.
func _build(game: String) -> void:
	if games.has(game):
		return
	var part: Node3D = (load(FILES % game) as GDScript).new()
	part.set("games", self)
	games[game] = part
	world.add_part(part, "Game" + game.to_pascal_case())


## All of them at once: for tests and pictures.
func finish() -> void:
	for game: String in GAMES:
		_build(game)


## Nothing wild grows where the games are put up a moment later: [village metres, half its size east and south, how far the long grass keeps off].
func _keep_clear() -> void:
	for place: Array in [
		[world.MEADOW_AT + Vector2(6.5, 2.5), Vector2(4.2, 2.0), 1.3],
		[world.FIELD_AT, Vector2(6.2, 4.2), 0.0],
		[Vector2(55.6, 4.4), Vector2(6.0, 3.0), 1.3],
		[Vector2(51.6, 0.7), Vector2(2.4, 1.6), 0.0],
		[Vector2(39.7, 35.7), Vector2(2.0, 2.0), 0.0],
	]:
		var half: Vector2 = place[1]
		for x in range(int(ceil(half.x)) + 1):
			for y in range(int(ceil(half.y)) + 1):
				var at := (Vector2(x / ceilf(half.x), y / ceilf(half.y)) * 2.0 - Vector2.ONE) * half
				var dir: Vector3 = world.village((place[0] as Vector2) + at)
				world.note_thing(dir, 0.95)
				if float(place[2]) > 0.0:
					world.mown.append([dir, place[2]])


## The games are put up one by one while she already looks about, and after them the sounds are made.
func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 6 != 0:
		return
	for game: String in GAMES:
		if games.has(game):
			continue
		if OS.has_feature("web") or ResourceLoader.load_threaded_get_status(FILES % game) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_build(game)
		return
	if not _warm:
		_warm = Noises.warm()
	else:
		set_process(false)


func _book(game: String) -> Dictionary:
	var all: Variant = Game.extra.get("games")
	if not all is Dictionary:
		all = {}
		Game.extra["games"] = all
	var one: Variant = all.get(game)
	if not one is Dictionary:
		one = {}
		all[game] = one
	return one


func noted(game: String, what: String) -> float:
	var all: Variant = Game.extra.get("games")
	if not all is Dictionary or not all.get(game) is Dictionary:
		return 0.0
	var value: Variant = all[game].get(what, 0.0)
	return float(value) if value is float or value is int else 0.0


func count(game: String, what: String) -> int:
	var now := int(noted(game, what)) + 1
	_book(game)[what] = now
	return now


## A record: `less` when a smaller number is the better one.
func best(game: String, what: String, value: float, less := false) -> bool:
	var before := noted(game, what)
	if before != 0.0 and (value >= before if less else value <= before):
		return false
	_book(game)[what] = value
	Game.save_game()
	return true


func reward(_game: String, coins: int) -> void:
	Game.coins += coins
	Game.changed.emit()
	Sfx.play("coin", -6.0)
	Game.save_game()


## She has won (or done it all): the first time a parcel falls from the sky for her. `where`: on the ground, or beside her.
func won(game: String, where := Vector3.INF) -> void:
	if count(game, "won") == 1:
		prize(where)
	else:
		Game.save_game()


## A parcel with a garment she does not have yet.
func prize(where := Vector3.INF) -> void:
	var look: Dictionary = Game.look()
	var id := Sets.gift("games", "boy" if look.get("kind", "girl") == "boy" else "girl", Game.has)
	var parcel := Parcel.new()
	parcel.world = world
	parcel.id = id
	var player: CharacterBody3D = world.player
	parcel.at = where if where != Vector3.INF else player.global_position + player.facing * 1.15
	world.add_child(parcel)
