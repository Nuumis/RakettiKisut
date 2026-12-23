extends Node3D
## (kalastus) The fishing contest at the lake. A cat with a whistle sits on a box beside a
## little podium; two cats fish from the shore. She talks to him, hops to her place between
## them, 3, 2, 1, and for two minutes they all catch what they can. By turns it is all
## centimetres together that count, or the longest fish. A fish that is on her line when the
## whistle blows may still be brought in. Then all three hop onto the podium: everybody gets
## coins, and the first time she wins a cup to take home.
##
## Nobody can lose anything: if she walks away it simply ends. The cats fish about as well
## as she does (see _plan), so that it stays exciting and she wins some two times out of three.
##
## home_planet.gd makes this part, sets `world` and adds it to the world. Where all of it
## stands is worked out from the shore of the lake: change MIDDLE to move it. Kept in
## Game.extra["fisher"]: "contests", "cups", "best_sum", "best_long".

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const Decor := preload("res://scripts/decor.gd")
const Items := preload("res://scripts/items.gd")
const Facts := preload("res://scripts/fishing_facts.gd")
const Fisher := preload("res://scripts/fisher.gd")
const Things := preload("res://scripts/fishing_things.gd")
const ShoreCat := preload("res://scripts/shore_cat.gd")
const StoryCat := preload("res://scripts/story_cat.gd")
const Strip := preload("res://scripts/ui_contest.gd")
const Marks := preload("res://scripts/water_marks.gd")
const CLOTH := "res://scripts/cloth.gd"  # (the props kit: little flags on a rope)

enum Stage { REST, HOP, COUNT, ON, LAST, WHISTLE, UP, PARTY, DOWN }

## Which place on the shore is hers, as an angle round the lake in degrees (90: its south side,
## 180: its west side, 210: the beach), and where the others are from there: metres along the shore toward the beach,
## and metres from the water.
const MIDDLE := 74.0  # (jarvi: the south shore, behind the islet; the west one is the beach)
const HER_PLACE := Vector2(0.0, 0.5)
const CATS_AT := [Vector2(2.7, 0.75), Vector2(-2.7, 0.75)]
const PODIUM_AT := Vector2(6.9, 1.5)
const JUDGE_AT := Vector2(4.6, 2.6)
const POLES_AT := [Vector2(3.95, 1.3), Vector2(10.0, 1.4)]
## How long it takes, in seconds, and how long she may still fight with her last fish.
const SECONDS := 120.0
const LAST_FISH := 14.0
## She has gone away when she is this far, in metres.
const GONE := 17.0
const PRIZES := [25, 15, 10]
const JUDGE := "Tuomari Tassula"
const CATS := [
	{"name": "Sintti", "face": {"fur": Color("ea9550"), "face": Color("fffbe2"), "mark": Color("fffbe2")}, "cushion": Pal.YELLOW, "bucket": Pal.LEAF, "size": 1.25, "rod": "rod",
			"cm": [9.0, 26.0], "every": [6.5, 10.5], "id": ["fish", "roach", "ruffe"]},
	{"name": "Lippa", "face": {"fur": Color("8f96a6"), "face": Color("fffbe2"), "mark": Color("666c80")}, "cushion": Pal.RED, "bucket": Pal.DENIM, "size": 1.2, "rod": "rod_good",
			"cm": [24.0, 58.0], "every": [12.0, 19.0], "id": ["bream", "pike", "fish"]},
]

var world
var stage := Stage.REST
## Seconds left.
var left := 0.0
## This time the longest fish counts, not all of them together.
var longest := false
## What each has: she is number 0.
var sums := [0, 0, 0]
var bests := [0, 0, 0]
var cats: Array[ShoreCat] = []
var judge: StoryCat
var strip: Strip

var _t := 0.0
var _podium: Node3D
var _cup: Node3D
var _seat: Node3D                 # she stands on this while she hops and on the podium
var _hops: Array[Dictionary] = []
var _her_hop := 0.0               # how far she is on hers, 0 to 1
var _aims := [1.0, 1.0]           # how the two cats will do against her
var _shown_at := [0.0, 0.0, 0.0]
var _late: Array = []             # [seconds, who]: numbers on their way to the strip
var _counted := -1
var _places: Array = []
var _party := {}
var _was_active := false
var _pending := false


func _ready() -> void:
	add_to_group("interactable")
	_podium = Node3D.new()
	_stand(_podium, PODIUM_AT, PODIUM_AT + Vector2(0.0, 4.0))
	_podium.position += spot(PODIUM_AT) * 0.055
	Clay.still(_podium, "fishing_podium")
	Decor.solid_box(_podium, Vector3(0.66, 0.92, 0.6), Vector3(0.0, 0.0, 0.0))
	Decor.solid_box(_podium, Vector3(0.66, 0.62, 0.56), Vector3(0.66, 0.0, 0.0))
	Decor.solid_box(_podium, Vector3(0.66, 0.38, 0.56), Vector3(-0.66, 0.0, 0.0))
	Clay.still(_podium, "fishing_banner", {}, Vector3(0.0, 0.0, 0.62))
	var word := Label3D.new()
	word.text = "KALAKISA"
	word.font = load("res://fonts/names.tres")
	word.font_size = 128
	word.pixel_size = 0.0031
	word.modulate = Pal.SCARLET
	word.outline_size = 0
	word.double_sided = false
	word.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	word.position = Vector3(0.0, 0.0, 0.62) + Clay.mark("fishing_banner", "word") + Vector3(0.0, 0.0, -0.012)
	word.rotation_degrees.y = 180.0
	_podium.add_child(word)
	for s: float in [-1.36, 1.36]:
		Decor.solid_box(_podium, Vector3(0.12, 3.0, 0.12), Vector3(s, 1.0, 0.62))
	world.note_thing(spot(PODIUM_AT), 1.6)
	for k in CATS.size():
		var one := ShoreCat.new()
		one.name = CATS[k]["name"]
		one.world = world
		one.cat_name = CATS[k]["name"]
		one.colors = {"cushion": CATS[k]["cushion"], "bucket": CATS[k]["bucket"]}
		one.size = CATS[k]["size"]
		one.rod = CATS[k]["rod"]
		one.catches = CATS[k]["id"]
		_stand(one, CATS_AT[k], CATS_AT[k] - Vector2(0.0, 5.0))
		one.landed.connect(_cat_caught.bind(k + 1))
		world.note_thing(spot(CATS_AT[k]))
		cats.append(one)
	_seat = Node3D.new()
	_seat.process_physics_priority = -10
	add_child(_seat)
	if ResourceLoader.exists(CLOTH):
		_hang_flags()
	if world.get("horizon") != null:
		world.horizon.watch(_podium, spot(PODIUM_AT), 1.6, 2.6)
		for k in cats.size():
			world.horizon.watch(cats[k], spot(CATS_AT[k]), 0.8, 1.3, true)
	strip = Strip.new()
	strip.custom_viewport = get_tree().root
	strip.heard = _strip_heard
	add_child(strip)
	world.fishing.caught.connect(_she_caught)
	Game.changed.connect(_judge_comes)
	_judge_comes()


## The place `at` metres along the shore (toward the beach) and from the water.
func spot(at: Vector2) -> Vector3:
	var round_: float = world.LAKE_SIZE
	var a := deg_to_rad(MIDDLE) + at.x / round_
	return world.around(world.LAKE_AT, Vector2.from_angle(a) * (round_ + at.y))


func _stand(node: Node3D, at: Vector2, toward: Vector2) -> void:
	node.transform = Transform3D(world.planet.upright_basis(spot(at), spot(toward)), world.planet.ground_point(spot(at)))
	add_child(node)


## Little flags from the banner to a pole on each side.
func _hang_flags() -> void:
	for s in 2:
		var pole := Clay.still(null, "fishing_pole")
		_stand(pole, POLES_AT[s], POLES_AT[s] + Vector2(0.0, 4.0))
		Decor.solid_cylinder(pole, 0.09, 3.0)
		var from: Vector3 = _podium.transform * Vector3([-1.34, 1.34][s], 2.2, 0.62)
		add_child(load(CLOTH).bunting(from, pole.transform * Clay.mark("fishing_pole", "top"), 0.42, [], spot(PODIUM_AT)))


## The referee is here once the rocket is mended (before that nobody talks of contests).
func _judge_comes() -> void:
	if judge != null or not Fisher.open() or not is_inside_tree():
		return
	var box := Node3D.new()
	_stand(box, JUDGE_AT, JUDGE_AT + Vector2(1.5, 4.0))
	Clay.still(box, "fishing_crate")
	Decor.solid_box(box, Vector3(0.56, 0.8, 0.46), Vector3.ZERO)
	world.note_thing(spot(JUDGE_AT))
	judge = Judge.new()
	judge.contest = self
	judge.cat_name = JUDGE
	judge.player = world.player
	judge.talk = _talk
	judge.position = Clay.mark("fishing_crate", "seat")
	judge.name_height = 0.78
	box.add_child(judge)
	Clay.still(judge._model.hang_on(load("res://scripts/cat_shape.gd").Bone.NECK), "fishing_whistle", {}, _on_neck())


## Where the ribbon of the whistle lies on his neck.
func _on_neck() -> Vector3:
	var neck: Dictionary = judge._model._made["neck"]
	return Vector3(neck["at"]) + (neck["frame"] as Basis) * Vector3(0.0, -0.012, -float((neck["wide"] as Vector3).z) * 1.02)


class Judge extends StoryCat:
	var contest: Node3D

	func prompt() -> String:
		return "[E]  Kalakisaan!"

	func reach_distance(from: Vector3) -> float:
		if contest.stage != Stage.REST or contest.world.fishing.is_active():
			return INF
		return super(from) - 0.35


# ------------------------------------------------------------ the talk before it

func _talk() -> void:
	if Game.best_rod() == "":
		_say(["Kalakisaan tarvitset ongen.", "Sen saa tavarakaupasta."], Callable())
		return
	var many := int(Fisher.book().get("contests", 0))
	longest = many % 2 == 1
	var lines := ["Tervetuloa kalakisaan!", "Kisa kestää kaksi minuuttia.", "Kaikki kalat mitataan ja lasketaan yhteen!"]
	if many > 0:
		lines = ["Uusi kisa! Nyt pisin kala voittaa."] if longest else ["Uusi kisa! Kaikki kalat lasketaan yhteen."]
	_say(lines, begin)


func _say(lines: Array, done: Callable) -> void:
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.say(JUDGE, lines, done)
	elif done.is_valid():
		done.call()


# ------------------------------------------------------------ how it goes

## She is in: she hops to her place between the cats.
func begin() -> void:
	if stage != Stage.REST:
		return
	sums = [0, 0, 0]
	bests = [0, 0, 0]
	_late.clear()
	_pending = false
	_counted = -1
	left = SECONDS
	_plan_aims()
	for one in cats:
		one.led = true
		one.next_one(0.0, INF)
		one.empty()
	var faces := [{"name": "Sinä"}]
	for one: Dictionary in CATS:
		faces.append({"name": one["name"], "face": one["face"]})
	strip.begin(faces)
	strip.time(SECONDS, SECONDS)
	world.fishing.sounds.prepare()
	_hop_her(world.planet.ground_point(spot(HER_PLACE)), spot(HER_PLACE - Vector2(0.0, 4.0)))
	_go(Stage.HOP)


func _go(next: Stage) -> void:
	stage = next
	_t = 0.0
	if judge != null:
		# No name over the referee while the results are read beside her.
		for child in judge.get_children():
			if child is Label3D and (child as Label3D).text == JUDGE:
				child.visible = next not in [Stage.UP, Stage.PARTY]


func is_on() -> bool:
	return stage != Stage.REST


## Whatever takes her away: it just ends.
func stop() -> void:
	if stage == Stage.REST:
		return
	var fishing: Node3D = world.fishing
	fishing.contest = false
	fishing.card.goes_to = Vector2.ZERO
	strip.close()
	if stage in [Stage.UP, Stage.PARTY, Stage.DOWN, Stage.HOP]:
		world.player.rig.stop_showing(0.5)
		_let_her_go()
	if _cup != null:
		_cup.queue_free()
		_cup = null
	for k in cats.size():
		cats[k].led = false
		cats[k].free_cat = false
		cats[k].cat.sitting = true
		cats[k].next_one(0.0, randf_range(6.0, 14.0))
	_hops.clear()
	_go(Stage.REST)


func _exit_tree() -> void:
	if stage != Stage.REST and is_instance_valid(world.fishing):
		world.fishing.contest = false
		world.fishing.card.goes_to = Vector2.ZERO


func _process(delta: float) -> void:
	if stage == Stage.REST:
		return
	delta = minf(delta, 0.1)
	var player: Node3D = world.player
	if _she_left(player):
		stop()
		return
	if Game.ui_open:
		return  # (the menu is open: everything waits)
	_t += delta
	_live_hops(delta)
	_live_numbers(delta)
	match stage:
		Stage.HOP:
			if _hops.is_empty():
				_let_her_go()
				_go(Stage.COUNT)
		Stage.COUNT:
			_count()
		Stage.ON:
			left = maxf(0.0, left - delta)
			strip.time(left, SECONDS)
			_plan()
			if left <= 0.0:
				_whistle(true)
				_go(Stage.LAST)
		Stage.LAST:
			var fishing: Node3D = world.fishing
			if not (fishing.state in [fishing.State.BITE, fishing.State.FIGHT, fishing.State.REEL, fishing.State.SHOW]) or _t > LAST_FISH:
				fishing.stop()
				_finish()
		Stage.WHISTLE:
			if _t > 1.0 and _late.is_empty():
				_to_the_podium()
		Stage.UP:
			if _hops.is_empty():
				_celebrate()
		Stage.PARTY:
			_live_party(delta)
		Stage.DOWN:
			if _hops.is_empty():
				_let_her_go()
				stop()


func _she_left(player: Node3D) -> bool:
	if world.fishing.planet != world.planet:
		return true
	if stage in [Stage.HOP, Stage.UP, Stage.PARTY, Stage.DOWN]:
		return not player.riding or player._seat != _seat
	return player.global_position.distance_to(_place(HER_PLACE)) > GONE or player.indoors or player.riding


func _place(at: Vector2) -> Vector3:
	return world.planet.ground_point(spot(at))


## 3, 2, 1, and the whistle.
func _count() -> void:
	const WORDS := ["", "3", "2", "1"]
	var beat := int(_t / 0.9)
	if beat != _counted:
		_counted = beat
		if beat == 0:
			strip.call_out("Pisin kala!" if longest else "Kaikki kalat!")
			world.fishing.sounds.play("tick", 0.0, 1.0)
		elif beat < WORDS.size():
			strip.call_out(WORDS[beat])
			world.fishing.sounds.play("tick", 2.0, 0.8 + 0.12 * beat)
		else:
			_whistle(false)
			strip.call_out("Nyt!")
			world.fishing.contest = true
			for k in cats.size():
				_next_fish(k)
			_go(Stage.ON)


func _whistle(twice: bool) -> void:
	world.fishing.sounds.play("whistle", 0.0, 1.0)
	if twice:
		get_tree().create_timer(0.42).timeout.connect(func() -> void:
			if is_instance_valid(world.fishing):
				world.fishing.sounds.play("whistle", 0.0, 0.94))
	if judge != null:
		judge._model.wiggle()


# ------------------------------------------------------------ what they catch

func score_of(who: int) -> int:
	return bests[who] if longest else sums[who]


func _she_caught(what: Dictionary) -> void:
	if not stage in [Stage.ON, Stage.LAST] or what.get("find", false):
		return
	_add(0, int(roundf(float(what["cm"]))))
	# The number goes up when the little card has flown to her tag.
	_pending = true
	world.fishing.card.goes_to = strip.place_of(0)


func _cat_caught(cm: float, who: int) -> void:
	if not stage in [Stage.ON, Stage.LAST]:
		return
	_add(who, int(roundf(cm)))
	_late.append([0.15, who])
	if stage == Stage.ON:
		_next_fish(who - 1)


func _add(who: int, cm: int) -> void:
	sums[who] += cm
	bests[who] = maxi(bests[who], cm)


func _live_numbers(delta: float) -> void:
	if _pending and not world.fishing.card.is_open():
		_pending = false
		_late.append([0.32, 0])
	for k in range(_late.size() - 1, -1, -1):
		_late[k][0] -= delta
		if _late[k][0] <= 0.0:
			var who: int = _late[k][1]
			strip.score(who, score_of(who))
			if who == 0:
				world.fishing.sounds.play("coins", -9.0, 1.2)
			_late.remove_at(k)


## How the two will do against her this time: 0.8 is a bit worse than she does, 1.1 better.
## The first time she wins for sure, if she catches something; later about two times out of three.
func _plan_aims() -> void:
	var first := int(Fisher.book().get("contests", 0)) == 0
	_aims = [randf_range(0.55, 0.85), randf_range(0.6, 0.9)]
	if longest:
		_aims = [randf_range(0.5, 0.8), randf_range(0.7, 0.95)]
	if first or randf() < 0.64:
		return
	# One of them has a good day: in one kind of contest the kitten with its many small ones, in the other the big one.
	_aims[1 if longest or randf() < 0.4 else 0] = randf_range(1.04, 1.2)


## What number `who` (1 or 2) should have by now: about as much as she has, times his luck today.
func _goal(who: int) -> float:
	var past := 1.0 - left / SECONDS
	var least: float = past * float([80.0, 95.0][who - 1])
	var hers := float(sums[0])
	# She who is very good gets away from them.
	const PAR := 330.0
	if hers > PAR * past:
		hers = PAR * past + (hers - PAR * past) * 0.35
	return maxf(least, hers * float(_aims[who - 1]))


func _next_fish(k: int) -> void:
	var how: Dictionary = CATS[k]
	var cm := randf_range(how["cm"][0], how["cm"][1])
	var wait := randf_range(how["every"][0], how["every"][1])
	if longest:
		# Mostly small ones; near the end one that comes close to her best, or passes it.
		cm = randf_range(how["cm"][0], lerpf(how["cm"][0], how["cm"][1], 0.5))
		var hers := maxf(float(bests[0]), 24.0)
		if left < 75.0 and bests[k + 1] < hers * float(_aims[k]):
			cm = maxf(hers * float(_aims[k]) + randf_range(-1.0, 1.0), cm)
	else:
		var missing := _goal(k + 1) - float(sums[k + 1])
		if missing <= 4.0:
			wait *= 1.5
			cm = how["cm"][0] + randf() * 4.0
		else:
			cm = clampf(missing * randf_range(0.7, 1.1), how["cm"][0], how["cm"][1])
			if missing > float(how["cm"][1]):
				wait *= 0.62
	var ids: Array = how["id"]
	var id: String = ids[0]
	for one: String in ids:
		var span: Array = Facts.of(one)["cm"]
		if cm >= float(span[0]) and cm <= float(span[1]) and randf() < 0.6:
			id = one
	cats[k].next_one(snappedf(cm, 1.0), wait, id)


## Asked every step: a cat that has fallen far behind bites sooner.
func _plan() -> void:
	pass


# ------------------------------------------------------------ the podium

func _finish() -> void:
	world.fishing.contest = false
	world.fishing.card.goes_to = Vector2.ZERO
	for one in cats:
		if one.is_waiting():
			one.next_one(0.0, INF)
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool:
		return score_of(a) > score_of(b) if score_of(a) != score_of(b) else a < b)
	_places = order
	_go(Stage.WHISTLE)


func _to_the_podium() -> void:
	const STEPS := ["first", "second", "third"]
	for place in 3:
		var who: int = _places[place]
		var step := _podium.global_transform * Clay.mark("fishing_podium", STEPS[place])
		if who == 0:
			_hop_her(step, (step - _podium.global_basis.z * 4.0).normalized(), 0.95, _places[0] == 0)
		else:
			var one := cats[who - 1]
			one.free_cat = true
			one.cat.sitting = false
			_hops.append({"node": one.cat, "from": one.cat.global_transform, "to": Transform3D(_podium.global_basis.orthonormalized().scaled(Vector3.ONE * one.size), step), "t": -0.12 * place, "long": 0.95, "high": 1.5, "then": func() -> void: one.cat.sitting = true})
	var player: Node3D = world.player
	player.rig.show_from(_portrait, 1.0)
	_go(Stage.UP)


## They are all on their steps: stars fly, the card comes, and she gets her prize.
func _celebrate() -> void:
	var place := _places.find(0)
	var it := Fisher.book()
	it["contests"] = int(it.get("contests", 0)) + 1
	var key := "best_long" if longest else "best_sum"
	var best: bool = score_of(0) > int(it.get(key, 0)) and int(it.get(key, 0)) > 0
	it[key] = maxi(int(it.get(key, 0)), score_of(0))
	var item := ""
	if place == 0:
		it["cups"] = int(it.get("cups", 0)) + 1
		if not Game.has("cup_fishing"):
			item = "cup_fishing"
		elif not Game.has("necklace_medal"):
			item = "necklace_medal"
		if item != "":
			Game.add(item)
	Game.coins += PRIZES[place]
	Fisher.add_points(Fisher.FOR_CONTEST + (4 if place == 0 else 0))
	Game.changed.emit()
	Game.save_game()
	var rows := []
	for who: int in _places:
		rows.append({"who": who, "cm": score_of(who), "best": who == 0 and best})
	strip.results({"place": place + 1, "rows": rows, "coins": PRIZES[place], "item": item})
	# The cup: in her hand, or before the cat that won.
	_cup = Things.cup()
	if place == 0:
		var holder := Node3D.new()
		_cup.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, -0.10, 0.0))
		holder.add_child(_cup)
		_cup = holder
		world.player.girl.hold_thing(holder)
	else:
		_podium.add_child(_cup)
		_cup.position = Clay.mark("fishing_podium", "first") + Vector3(0.2, 0.0, -0.12)
	_party = {"place": place, "stars": 0.35, "hop": 0.0}
	world.fishing.sounds.play("rank" if place == 0 else "found", 0.0, 1.0)
	_go(Stage.PARTY)


func _live_party(delta: float) -> void:
	var up := _podium.global_position.normalized()
	_party["stars"] = float(_party["stars"]) - delta
	if float(_party["stars"]) <= 0.0 and _t < 5.0:
		_party["stars"] = 0.34
		var side := _podium.global_basis.x.normalized()
		var at := _podium.global_position + side * randf_range(-1.1, 1.1) + up * randf_range(1.3, 1.9)
		world.fishing.marks.stars(at, 6, [Pal.SCARLET, Color("ffd84a"), Color("fffbe2"), Color("8fc9b4")], 1.7, 0.05, 1.1)
	# The cats are glad with her.
	for k in cats.size():
		var beat := fmod(_t + 0.7 * k, 2.6)
		if beat < delta:
			cats[k].cat.wiggle()


## The way she stands on her step.
func _on_step(t: float, _girl: Node3D) -> Dictionary:
	var place := _places.find(0)
	var bounce := absf(sin(t * 5.2)) * maxf(0.0, 1.0 - t * 0.16)
	var pose := [0.04 + bounce * 0.1, 0.0 + bounce * 0.1, 0.06 + bounce * 0.2, 0.06 + bounce * 0.2, 0.3, 0.3, 2.25 + 0.2 * sin(t * 9.0), 2.25 - 0.2 * sin(t * 9.0), 0.35, 0.35, 0.12, 0.05]
	if place == 0:
		# The cup high up in her right hand, the left on her hip.
		pose[4] = -0.35
		pose[6] = 0.75
		pose[8] = 1.35
		pose[5] = 2.86 + 0.08 * sin(t * 5.2)
		pose[7] = 0.16
		pose[9] = 0.05
	return {"pose": pose, "turn": Vector3(0.0, 0.0, 0.03 * sin(t * 2.6)), "up": 0.03 * bounce, "laugh": true, "head": Vector3(0.1 if place == 0 else 0.0, 0.0, 0.0)}


func _portrait() -> Transform3D:
	var up := _podium.global_position.normalized()
	var ahead := -_podium.global_basis.z.normalized()
	# (They are on the left of the picture; the card is on the right.)
	var right := up.cross(ahead)
	var look := _podium.global_position + up * 0.98 + right * 1.05
	return Transform3D(Basis.IDENTITY, look + ahead * 4.1 + up * 0.62).looking_at(look, up)


# ---- "Jatka", when all of it has been seen

func reach_distance(_from: Vector3) -> float:
	return -1.0 if stage == Stage.PARTY else INF


func prompt() -> String:
	return "[E]  Jatka" if stage == Stage.PARTY and _t > 2.6 else ""


func interact(_who: Node) -> void:
	if stage != Stage.PARTY or _t < 1.6:
		return
	strip.close()
	world.player.girl.hold_thing(null)
	if _cup != null and is_instance_valid(_cup) and _places.find(0) != 0:
		_cup.queue_free()
	_cup = null
	world.player.rig.stop_showing(0.8)
	var before := PODIUM_AT + Vector2(-0.4, 1.9)
	_hop_her(_place(before), spot(JUDGE_AT), 0.6)
	for one in cats:
		one.cat.sitting = false
		var home: Transform3D = one.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * one.size), one.seat)
		_hops.append({"node": one.cat, "from": one.cat.global_transform, "to": home, "t": 0.0, "long": 0.9, "high": 1.3, "then": func() -> void:
			one.cat.sitting = true
			one.free_cat = false})
	_go(Stage.DOWN)


# ------------------------------------------------------------ hopping

## She hops in an arc to `to` (a place in the world) and faces `toward`; with a somersault on the way?
func _hop_her(to: Vector3, toward: Vector3, seconds := 0.7, flip := false) -> void:
	var player: Node3D = world.player
	var from: Transform3D = player.girl.global_transform.orthonormalized()
	_seat.global_transform = from
	if player._seat != _seat:
		player.board(_seat)
	_her_hop = 0.0
	player.girl.pose_as(_in_air.bind(flip), 0.12)
	Sfx.play("jump", -6.0, 1.1)
	_hops.append({"node": _seat, "from": from, "to": Transform3D(world.planet.upright_basis(to.normalized(), toward), to), "t": 0.0, "long": seconds, "high": 0.75 + from.origin.distance_to(to) * 0.13, "then": func() -> void:
		world.player.girl.land(0.8)
		world.fishing.sounds.play("slap", -14.0, 0.8)
		if stage == Stage.UP:
			world.player.girl.pose_as(_on_step, 0.16)})


func _in_air(_t_of_pose: float, _girl: Node3D, flip: bool) -> Dictionary:
	var k := _her_hop
	var tuck := sin(k * PI)
	return {"pose": [0.2 + 1.0 * tuck, -0.1 + 0.8 * tuck, 0.2 + 1.3 * tuck, 0.2 + 1.0 * tuck, 0.5, 0.5, 0.3 + 1.7 * tuck, 0.3 + 1.7 * tuck, 0.3, 0.3, 0.1, -0.1 * tuck],
			"turn": Vector3(wrapf(-TAU * smoothstep(0.12, 0.8, k), -PI, PI) if flip else -0.12 * tuck, 0.0, 0.0), "up": 0.0, "laugh": true}


func _live_hops(delta: float) -> void:
	for i in range(_hops.size() - 1, -1, -1):
		var hop := _hops[i]
		hop["t"] = float(hop["t"]) + delta
		var k := clampf(float(hop["t"]) / float(hop["long"]), 0.0, 1.0)
		if hop["node"] == _seat:
			_her_hop = k
		var from: Transform3D = hop["from"]
		var to: Transform3D = hop["to"]
		var up := to.origin.normalized()
		var at := from.origin.lerp(to.origin, k) + up * sin(k * PI) * float(hop["high"])
		var turned := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), smoothstep(0.0, 0.8, k))
		(hop["node"] as Node3D).global_transform = Transform3D(Basis(turned).scaled(to.basis.get_scale()), at)
		if k >= 1.0:
			_hops.remove_at(i)
			(hop["then"] as Callable).call()


## She stands on the ground again and goes where she likes.
func _let_her_go() -> void:
	var player: Node3D = world.player
	player.girl.pose_as(Callable(), 0.2)
	player.girl.hold_thing(null)
	if player.riding and player._seat == _seat:
		var up: Vector3 = _seat.global_position.normalized()
		player.leave(up, (up - _seat.global_basis.z * 0.05).normalized())


func _strip_heard(what: String, pitch: float) -> void:
	var sounds: Node = world.fishing.sounds
	match what:
		"second":
			sounds.play("tick", 1.0, pitch)
		"lead":
			sounds.play("luck", -3.0, 1.26)
		"row":
			sounds.play("tick", 0.0, 0.7 * pitch)
			sounds.play("slap", -12.0, pitch)
		"coins":
			sounds.play("coins", -3.0, pitch)
		"gift":
			sounds.play("crown", -1.0, pitch)
