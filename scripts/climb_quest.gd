extends "res://scripts/planet_quest.gd"
## The story of the climbing planet.
##
##   1. Mestari Tassu, the ninja master, sits on top of the easy cat tree by the
##      landing place. She jumps up to him, and he gives her the grappling hook
##      (hook.gd).
##   2. Five tall cat trees have a bell on top that has fallen silent. She rings them all.
##   3. The master waits on top of the tallest one. He makes her a ninja, with
##      the clothes to go with it.
##   4. After that she can ring the five bells again against the clock.
##
## Coins float along the ways up.

const NinjaCat := preload("res://scripts/ninja_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum STEP { START, BELLS, GIANT, DONE }

const THANKS := 30
const COIN_WORTH := 2
const RUN_PRIZE := 5
const RECORD_PRIZE := 10
const BELL_TUNES := [1.0, 1.122, 1.26, 1.335, 1.498]

## True while she rings the bells against the clock.
var running := false

var _tassu: StoryCat
var _coins: Array[Dictionary] = []  # {number, node, up}
var _clock := 0.0
var _again: Array = []  # the bells she has rung on this run
var _ring_rest := 0.0
## He stays where he is until he has said all he has to say: the step he is
## still at, or -1.
var _staying := -1


func _ready() -> void:
	key = "climb"
	var cat := NinjaCat.new()
	cat.scale = Vector3.ONE * 1.5
	_tassu = add_friend("Mestari Tassu", cat, world.village(world.TASSU_HOME), world.village(world.LANDING_AT), _talk, 1.3, "meow")
	_tassu.add_to_group("keep_clear")
	_tassu.set_meta("radius", 1.0)
	_lay_coins()
	refresh.call_deferred()


func solved() -> bool:
	return step() >= STEP.DONE


## The numbers of the bells she has rung in the story.
func rung() -> Array[int]:
	return _numbers("climb_bells", world.bells.size())


## A saved list of numbers below `count`.
func _numbers(word: String, count: int) -> Array[int]:
	var list: Array[int] = []
	var saved = Game.extra.get(word, [])
	if typeof(saved) == TYPE_ARRAY:
		for number in saved:
			if (typeof(number) == TYPE_INT or typeof(number) == TYPE_FLOAT) and int(number) >= 0 and int(number) < count and not list.has(int(number)):
				list.append(int(number))
	return list


# ------------------------------------------------------------ Mestari Tassu

## On top of the easy tree, then on top of the tallest, and at last on the ground.
func _move_tassu() -> void:
	var tree: Node3D = null
	var at := Vector3.ZERO
	match _staying if _staying >= 0 else step():
		STEP.START, STEP.BELLS:
			tree = world.lesson
			at = Vector3(0.0, 8.95, -0.5)
		STEP.GIANT:
			tree = world.giant
			at = Vector3(0.0, world.GIANT_HIGH + 0.3, -1.9)
	if tree != null:
		# (They look toward -Z, and a tree's front is +Z.)
		_tassu.global_transform = Transform3D((tree.global_basis * Basis(Vector3.UP, PI)).orthonormalized(), tree.global_transform * at)
		return
	var dir: Vector3 = world.village(world.TASSU_HOME)
	_tassu.transform = Transform3D(world.planet.upright_basis(dir, world.village(world.LANDING_AT)), world.planet.ground_point(dir))


func _talk() -> void:
	match step():
		STEP.START when rung().size() >= world.bells.size():
			# She has rung them all before she came to him.
			_staying = STEP.START
			Game.extra[key] = STEP.GIANT
			_give_hook()
			say("Mestari Tassu", ["Miau! Sinä osaat hyppiä. Olen Mestari Tassu, kissaninja.", "Saat tarttumakoukun! Tähtää, paina △ ja lennä perään."],
					func() -> void:
						_puff_away()
						go_to(STEP.GIANT)
						Sfx.play("catch")
						Game.toast.emit("Kaikki kellot soivat! Mestari Tassu odottaa jättipuun huipulla."))
		STEP.START:
			Game.extra[key] = STEP.BELLS
			_give_hook()
			say("Mestari Tassu", ["Miau! Sinä osaat hyppiä. Olen Mestari Tassu, kissaninja.", "Viiden kiipeilypuun kellot ovat hiljenneet. Soitatko ne taas?",
					"Saat tarttumakoukun! Tähtää, paina △ ja lennä perään.", "Keltainen rengas näyttää, mihin koukku tarttuu. Harjoittele vaikka heti!"],
					func() -> void:
						go_to(STEP.BELLS)
						player().girl.celebrate()
						Sfx.play("catch")
						Game.toast.emit("Sait tarttumakoukun! Tähtää ja paina △."))
		STEP.BELLS:
			if not Game.has("grapple"):
				_give_hook()
			say("Mestari Tassu", [["Nuoli näyttää lähimmän kellon. Kiipeä puun huipulle!", "Koukku tarttuu reunoihin, seiniin ja renkaisiin.", "Jos putoat, yritä uudestaan. Niin ninjatkin tekevät!"][randi() % 3]])
		STEP.GIANT:
			_staying = STEP.GIANT
			Game.extra[key] = STEP.DONE
			Game.coins += THANKS
			Game.add("dress_ninja")
			Game.add("ninja_band")
			Game.changed.emit()
			say("Mestari Tassu", ["Sinä pääsit tänne asti! Kuuletko, miten kellot soivat?", "Nyt sinäkin olet ninja. Saat ninjan asun ja %d kolikkoa!" % THANKS,
					"Koukku on nyt sinun. Se toimii joka planeetalla!", "Minä menen alas. Haluatko joskus soittaa kellot kilpaa aikaa vastaan?"],
					func() -> void:
						_puff_away()
						go_to(STEP.DONE)
						player().girl.celebrate()
						Sfx.play("catch")
						Game.toast.emit("Olet ninja! Sait ninjan asun."))
		_ when running and _again.size() > 1 and _clock < 120.0:
			say("Mestari Tassu", ["Aika juoksee! Soita loputkin kellot!"])
		_ when running:
			say("Mestari Tassu", ["Aloitetaanko alusta? Aika alkaa nyt!"], _start_run)
		_:
			var best := float(Game.extra.get("climb_best", 0.0))
			say("Mestari Tassu", ["Soita kaikki viisi kelloa niin nopeasti kuin osaat!", "Ennätyksesi on %s. Valmiina?" % _time_text(best) if best > 0.0 else "Valmiina? Aika alkaa nyt!"], _start_run)


## He leaves like a ninja.
func _puff_away() -> void:
	var up: Vector3 = world.planet.up_at(_tassu.global_position)
	Puffs.ring(player(), _tassu.global_position + up * 0.5, up, 12, 1.2)
	_staying = -1


func _give_hook() -> void:
	Game.add("grapple")
	var at := Game.bar_items().find("grapple")
	if at >= 0:
		Game.bar_index = at
	Game.changed.emit()


# ------------------------------------------------------------ the bells

func _ring(i: int) -> void:
	var bell = world.bells[i]
	bell.ring()
	_ring_rest = 1.6
	var up: Vector3 = world.planet.up_at(bell.global_position)
	Sfx.play("chime", 2.0, BELL_TUNES[i])
	Sfx.play("chime", -4.0, BELL_TUNES[i] * 0.5)
	if running:
		if _again.has(i):
			return
		_again.append(i)
		bell.rung = true
		Puffs.stars(player(), bell.global_position, up)
		if _again.size() >= world.bells.size():
			_end_run()
		else:
			hud().show_big(str(_again.size()))
		Game.changed.emit()
		return
	var list := rung()
	if step() > STEP.BELLS or list.has(i):
		return
	list.append(i)
	Game.extra["climb_bells"] = list
	bell.rung = true
	player().girl.celebrate()
	Puffs.stars(player(), bell.global_position, up)
	Puffs.ring(player(), bell.global_position, up, 10, 1.6)
	if step() == STEP.BELLS and list.size() >= world.bells.size():
		go_to(STEP.GIANT)
		Sfx.play("go")
		hud().show_big("DING DONG!")
		Game.toast.emit("Kaikki kellot soivat! Mestari Tassu odottaa jättipuun huipulla.")
	else:
		Game.save_game()
		Game.changed.emit()
		Game.toast.emit("Ding dong! Kello soi! %d/%d" % [list.size(), world.bells.size()])


static func _time_text(seconds: float) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _start_run() -> void:
	running = true
	_clock = 0.0
	_again.clear()
	for bell in world.bells:
		bell.rung = false
	_give_hook()
	hud().show_big("NYT!")
	Sfx.play("go", 2.0)
	Game.changed.emit()


## `won` is false when she has gone off somewhere in the middle of it.
func _end_run(won := true) -> void:
	running = false
	hud().show_race("")
	for bell in world.bells:
		bell.rung = true
	if won:
		var best := float(Game.extra.get("climb_best", 0.0))
		var record := best <= 0.0 or _clock < best
		if record:
			Game.extra["climb_best"] = _clock
		Game.coins += RECORD_PRIZE if record else RUN_PRIZE
		hud().show_big("ENNÄTYS!" if record else "HIENOA!")
		Game.toast.emit("Aikasi oli %s. Saat %d kolikkoa!" % [_time_text(_clock), RECORD_PRIZE if record else RUN_PRIZE])
		player().girl.celebrate()
		Sfx.play("catch", 2.0)
		Game.save_game()
	else:
		Game.toast.emit("Kellojahti jäi kesken. Juttele Mestari Tassulle, niin pääset uudestaan!")
	Game.changed.emit()


## She goes to another planet (world.gd).
func left() -> void:
	_staying = -1
	if running:
		_end_run(false)


# ------------------------------------------------------------ what the screen tells

func tasks() -> Array:
	match step():
		STEP.START:
			return ["Kiipeilyplaneetta", [["Hypi kiipeilypuun huipulle", false], ["Juttele Mestari Tassun kanssa", false]]]
		STEP.BELLS:
			var many := rung().size()
			return ["Kiipeilyplaneetta", [["Soita kellot %d/%d" % [many, world.bells.size()], false], ["Tarttumakoukku: △", false]]]
		STEP.GIANT:
			return ["Kiipeilyplaneetta", [["Kellot soivat!", true], ["Nouse jättipuun huipulle", false]]]
	if running:
		return ["Kellojahti", [["Kellot %d/%d" % [_again.size(), world.bells.size()], false]]]
	return []


func refresh() -> void:
	if _tassu == null:
		return
	_tassu.set_mark("!" if step() in [STEP.START, STEP.GIANT] else ("?" if step() == STEP.BELLS else ""))
	var done := rung()
	for i in world.bells.size():
		world.bells[i].rung = _again.has(i) if running else (step() >= STEP.GIANT or done.has(i))
	_move_tassu()


func _enter_tree() -> void:
	super()
	add_to_group("pointed_at")


## The sign points to Tassu, or to the nearest silent bell.
func pointer_info() -> Dictionary:
	if not on_foot():
		return {}
	if step() in [STEP.START, STEP.GIANT]:
		var at: Vector3 = _tassu.global_position
		return {} if away(at) < 4.0 else {"point": at + world.planet.up_at(at) * 1.9, "text": "Mestari Tassu", "color": Color("ffd24a")}
	if step() != STEP.BELLS and not running:
		return {}
	var silent := -1
	for i in world.bells.size():
		if not world.bells[i].rung and (silent < 0 or away(world.bells[i].global_position) < away(world.bells[silent].global_position)):
			silent = i
	if silent < 0:
		return {}
	var there: Vector3 = world.bells[silent].global_position
	return {} if away(there) < 3.0 else {"point": there + world.planet.up_at(there) * 0.9, "text": "Kello", "color": Color("ffd24a")}


# ------------------------------------------------------------ the coins

func _lay_coins() -> void:
	var number := 0
	for tree in world.trees:
		for at: Vector3 in tree.coins:
			_coins.append({"number": number, "at": tree.global_transform * at, "up": tree.global_basis.y.normalized()})
			number += 1
	var taken := _numbers("climb_coins", number)
	for i in range(_coins.size() - 1, -1, -1):
		var coin := _coins[i]
		if taken.has(coin["number"]):
			_coins.remove_at(i)
			continue
		var node := Decor.paw_coin()
		node.transform = Transform3D(world.planet.upright_basis(coin["at"], Vector3(0.3, 1.0, 0.2)), coin["at"])
		add_child(node)
		coin["node"] = node


func _process(delta: float) -> void:
	var girl: Vector3 = player().global_position
	var up: Vector3 = player().up_direction
	for i in range(_coins.size() - 1, -1, -1):
		var node: Node3D = _coins[i]["node"]
		var far := node.global_position.distance_squared_to(girl)
		node.visible = far < 4900.0
		if not node.visible:
			continue
		node.rotate(_coins[i]["up"], 2.4 * delta)
		if far < 4.0 and node.global_position.distance_to(girl + up * 0.5) < 1.05 and on_foot():
			var list := _numbers("climb_coins", 10000)
			list.append(_coins[i]["number"])
			Game.extra["climb_coins"] = list
			Game.coins += COIN_WORTH
			Sfx.play("coin")
			Puffs.stars(player(), node.global_position, up)
			node.queue_free()
			_coins.remove_at(i)
			Game.save_game()
			Game.changed.emit()
	_ring_rest = maxf(0.0, _ring_rest - delta)
	if _ring_rest <= 0.0 and on_foot() and not player().riding:
		for i in world.bells.size():
			if world.bells[i].touches(girl, up):
				_ring(i)
				break
		if world.golden.touches(girl, up) and _ring_rest <= 0.0:
			_ring_rest = 1.6
			world.golden.ring()
			Sfx.play("chime", 2.0, 0.75)
			Sfx.play("chime", -2.0, 0.375)
			Puffs.stars(player(), world.golden.global_position, up)
	if running:
		_clock += delta
		hud().show_race("Aika %s   ·   Kellot %d/%d" % [_time_text(_clock), _again.size(), world.bells.size()])
		if not on_foot() or _clock > 900.0:
			_end_run(false)
