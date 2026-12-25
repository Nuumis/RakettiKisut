extends RefCounted
## The fishing game: played well and badly with the real button (long/angler.gd), the easy fishing
## of the story, luck, the legends, what lies at the bottom, ranks, orders, the contest at the lake,
## prices by size and old saves. How long everything takes and how much it brings is measured by
## long/kalastus.gd.

const Angler := preload("res://scripts/tests/long/angler.gd")
const Fight := preload("res://scripts/fishing_fight.gd")
const Gear := preload("res://scripts/gear.gd")

var dev: Node
var space: Node
var tree: SceneTree
var fishing
var player
static var _somebody: Angler  # who plays while pictures are taken


func run(the_dev: Node, the_space: Node) -> void:
	dev = the_dev
	space = the_space
	tree = dev.get_tree()
	fishing = space.fishing
	player = space.player
	seed(3)
	# (--part=1 to --part=4 run a part of it, all four at the same time if one likes.)
	var part := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = int(arg.get_slice("=", 1))
	if part in [0, 1]:
		_rules()
		_fights()
		await _on_every_screen()
		await _story_fish()
	if part in [0, 2]:
		await _all_ways()
		await _interrupted()
	if part in [0, 3]:
		await _luck_and_legend()
		await _finds()
	if part in [0, 4]:
		_orders()
		await _contest()
		_old_saves()
	_afresh()


func _check(ok: bool, what: String) -> void:
	dev._check(ok, what)


## A new game in which the rocket flies already.
func _afresh(open := true) -> void:
	fishing.stop()
	Input.action_release("interact")
	Game.counts.clear()
	Game.extra.clear()
	Game.owned.clear()
	Game.wearing.clear()
	Game.extra["rocket_fixed"] = open
	Game.extra["story"] = 9 if open else 2
	Game.coins = 0
	Game.add("rod")
	fishing.row = 0.0
	fishing.luck = 0.0
	fishing._row_at = Vector3.ZERO
	fishing._again = Vector3.ZERO
	fishing._look_cache = {}


func _frames(many: int) -> void:
	for k in many:
		await tree.process_frame


# ------------------------------------------------------------ only numbers

func _rules() -> void:
	_afresh()
	var wrong := []
	for id: String in Facts.all():
		var it: Dictionary = Facts.of(id)
		if float(it["cm"][0]) >= float(it["cm"][1]) or (it["waters"] as Dictionary).is_empty() and not it["find"] or not Fight.WAYS.has(it["way"]):
			wrong.append(id)
	_check(wrong.is_empty(), "every fish has sizes, a water and a way to fight %s" % str(wrong))
	# Sizes: mostly middling, seldom huge.
	var many := [0, 0, 0]
	for k in 2000:
		var span: Array = Facts.of("pike")["cm"]
		var part := inverse_lerp(float(span[0]), float(span[1]), Facts.length("pike"))
		many[0 if part < 0.2 else (1 if part < 0.75 else 2)] += 1
	_check(many[1] > 1300 and many[2] > 60 and many[2] < 400, "fish are mostly middling and seldom huge %s of 2000" % str(many))
	# Ranks: each takes more than the one before, and each brings something.
	for k in range(1, Fisher.RANKS.size()):
		var gifts: Array = Fisher.RANKS[k]["gifts"]
		if int(Fisher.RANKS[k]["at"]) <= int(Fisher.RANKS[k - 1]["at"]) or gifts.is_empty() or gifts.any(func(id: String) -> bool: return not Game.Items.ITEMS.has(id)):
			wrong.append(Fisher.RANKS[k]["name"])
	_check(wrong.is_empty(), "every rank brings something %s" % str(wrong))
	var told: Dictionary = Fisher.earn(int(Fisher.RANKS[2]["at"]))
	_check(told["rank_up"] and Fisher.rank() == 2 and Game.has("float_paw") and Game.has("lure_feather") and Fisher.float_kind() == "paw", "points bring a rank with its gifts, and the new float is on her line")
	_check(is_equal_approx(Fisher.part(int(Fisher.RANKS[2]["at"])), 0.0) and Fisher.part(100000) == 1.0, "and the strip shows the way to the next one")
	# Lures and rods.
	var reach := Fisher.reach()
	Game.add("rod_good")
	Game.add("line_long")
	_check(Fisher.reach() > reach + 2.0, "a better rod and a longer line throw further")
	_check(Fisher.chance("pike", "lake", "lure_spoon") > Fisher.chance("pike", "lake") * 2.5 and Fisher.chance("pike", "lake", "", 5.0) > Fisher.chance("pike", "lake") * 1.5, "a lure and luck bring a pike more often")
	_check(Fisher.golden_chance("", 0.0) < 0.03 and Fisher.golden_chance("lure_gold", 5.0) < 0.1 and Fisher.golden_chance("", 5.0) > 0.035, "golden ones are a rare surprise")
	# What the shop pays.
	Game.bag_fish("pike", 45.0)
	var small := Game.worth("pike")
	Game.bag_fish("pike", 110.0)
	var big := Game.worth("pike")
	Game.bag_fish("pike", 60.0, true)
	_check(big > small * 1.8 and Game.worth("pike") > big and Game.longest_in_bag("pike") == 110.0, "a long fish is worth more than a short one, and a golden one the most (%d, %d, %d)" % [small, big, Game.worth("pike")])
	Game.take_fish("pike", 1, 100.0)
	_check(Game.count("pike") == 2 and Game.longest_in_bag("pike") == 60.0, "giving away a long one leaves the others")


## Thousands of fights without a picture: how long do they take, whoever plays?
func _fights() -> void:
	_afresh()
	var slow := []
	for how: String in ["good", "always", "taps"]:
		for id: String in Facts.all():
			var it: Dictionary = Facts.of(id)
			if it["find"]:
				continue
			for rod: String in ["rod", "rod_best"]:
				var sum := 0.0
				for k in 12:
					var fight := Fight.new()
					fight.begin(it, lerpf(float(it["cm"][0]), float(it["cm"][1]), k / 11.0), Game.Items.ITEMS[rod]["rod"])
					var time := 0.0
					var done := false
					while not done and time < 60.0:
						var down: bool = {"good": fight.mood == Fight.Mood.REST, "always": true, "taps": fmod(time, 0.3) < 0.12}[how]
						for word in fight.step(1.0 / 30.0, down):
							if word == "landed":
								done = true
							elif word == "slip":
								# It comes back tired.
								fight.slipped += 1
								fight.tired = 0.5
								fight.begin(it, 0.5 * (float(it["cm"][0]) + float(it["cm"][1])), Game.Items.ITEMS[rod]["rod"])
						time += 1.0 / 30.0
					sum += time
				var most := {"good": 13.0, "always": 26.0, "taps": 14.0}[how] as float
				if sum / 12.0 > (most if int(it["rare"]) < 3 else most * 2.2):
					slow.append("%s %s %s %.0f s" % [how, id, rod, sum / 12.0])
	_check(slow.is_empty(), "no fish takes long to reel in, whoever plays %s" % str(slow))


## What she sees of her catch is whole and in the middle, whatever the 3D picture behind it measures (it has as many
## pixels as the window, but the screen is drawn in units of its own).
func _on_every_screen() -> void:
	_afresh()
	var view := space.get_viewport() as SubViewport
	var was := view.size
	var screen := Rect2(Vector2.ZERO, tree.root.get_visible_rect().size)
	var strip: Node = space.find_child("FishingContest", true, false).strip
	var digging: CanvasLayer = load("res://scripts/treasure/card.gd").new()
	digging.custom_viewport = tree.root
	digging.treasure = "great"
	space.add_child(digging)
	for picture: Vector2i in [Vector2i(640, 360), Vector2i(1920, 1080), Vector2i(2580, 1080)]:
		view.size = picture
		var rank := {"got": 5, "before": 60, "now": 65, "from": 0.2, "to": 0.32, "rank_up": true, "rank": 3, "name": "Suomukaveri", "gifts": []}
		var fish := {"id": "bream", "name": "Lahna", "cm": 51.0, "rare": 1, "golden": false, "first": true, "record": true, "before": 38.0, "most": 70.0, "gifts": ["lure_spoon", "rod_good"], "ordered": -1, "earned": rank}
		fishing.card.show_catch(fish)
		await _frames(200)
		var card: Rect2 = fishing.card._card.get_global_rect()
		_check(screen.encloses(card) and card.position.x > screen.size.x * 0.5, "the card of a fish is whole on the screen when the picture is %s (%s in %s)" % [picture, card, screen.size])
		fishing.card.hide_all()
		fishing.card.show_catch(fish.merged({"short": true}, true))
		fishing.card.word("Täydellinen!", screen.size)
		strip._result.begin({"place": 1, "rows": [{"who": 0, "cm": 142}], "coins": 25, "item": "cup_fishing", "best": true}, [{"name": "Sinä"}])
		await _frames(40)
		var all := true
		for one: Control in [fishing.card._short, strip._result, digging._paper]:
			all = all and one.is_visible_in_tree() and screen.encloses(one.get_global_rect())
		_check(all and screen.has_point(fishing.card._word.position), "and so are the small card, the word, the card of the contest and the one of a treasure")
		fishing.card.hide_all()
		strip._result.visible = false
	digging.free()
	view.size = was


# ------------------------------------------------------------ the two fish for Mirri

func _story_fish() -> void:
	var places := [[Vector2(20.8, 9.0), Vector2(25.0, 9.0)], [Vector2(19.6, 9.0), Vector2(10.0, 9.0)], [Vector2(25.0, 3.6), Vector2(20.0, 0.0)]]
	var plays := ["child", "never", "masher", "always", "late"]
	var bites := []
	var fights := []
	var lost := 0
	var cards := 0
	for k in 5:
		_afresh(false)
		var place: Array = places[k % places.size()]
		player.place(space.here.village(place[0]), space.here.village(place[1]))
		await _frames(20)
		_check(fishing.is_easy() and fishing.reach_distance(player.global_position) < 2.0, "for the story she can fish from anywhere near the edge, whichever way she looks (%d)" % (k + 1))
		var one := Angler.new(tree, fishing, plays[k])
		var told: Dictionary = await one.fish(26.0)
		bites.append(snappedf(told["bite"], 0.1))
		fights.append(snappedf(told["fight"], 0.1))
		lost += int(told["missed"])
		var what: Dictionary = told["what"]
		cards += 1 if not what.is_empty() and what["earned"].get("rank_up", true) == false and not what.get("find", false) and not what["golden"] else 0
		fishing.stop()
		await _frames(4)
		_check(Game.fish_total() == 1, "played as \"%s\" the first fish of the story comes (%.1f s)" % [plays[k], told["seconds"]])
	_check(bites.all(func(b: float) -> bool: return b > 1.5 and b < 4.0), "it bites soon: %s s after the press" % str(bites))
	_check(lost == 0 and cards == 5, "it never gets away, and nobody talks of ranks and luck yet")
	_check(fights[0] < 4.2 and fights[3] < 3.4 and fights[1] < 7.5, "and it is reeled in soon, even by itself: %s s" % str(fights))
	_check(fishing.card._card._earned.is_empty() and fishing.luck == 0.0 and Game.extra.get("fisher", {}).get("rank", 0) == 0, "the card shows no rank before the rocket is mended")


# ------------------------------------------------------------ all ways of playing

func _all_ways() -> void:
	var slowest := {"good": 16.0, "always": 24.0, "early": 16.0, "masher": 16.0, "late": 50.0}
	for how: String in slowest:
		_afresh()
		player.place(space.here.village(Vector2(20.8, 9.0)), space.here.village(Vector2(25.0, 9.0)))
		await _frames(6)
		var one := Angler.new(tree, fishing, how)
		one.fast = 2
		var told: Dictionary = await one.fish(60.0)
		_check(told["seconds"] > 3.0 and told["seconds"] < slowest[how] and fishing.state == fishing.State.IDLE, "played as \"%s\" a fish is in her arms after %.1f s, and she can throw again" % [how, told["seconds"]])
		# (And the very next press throws again.)
		if how == "good":
			told = await one.fish(60.0)
			_check(not (told["what"] as Dictionary).is_empty(), "one press more, and the next one is on its way")
	# Never pressing: the fish comes back again and again, and a push of the stick ends it.
	_afresh()
	await _frames(6)
	var none := Angler.new(tree, fishing, "never")
	none.fast = 2
	var told: Dictionary = await none.fish(16.0)
	_check((told["what"] as Dictionary).is_empty() and int(told["missed"]) >= 2 and fishing.is_active(), "she who only watches loses nothing: it comes back (%d times)" % told["missed"])
	# (A long push: while a fish bites, a short one only leans the rod.)
	Input.action_press("move_back")
	for k in 100:
		await tree.process_frame
		if not fishing.is_active():
			break
	Input.action_release("move_back")
	_check(not fishing.is_active(), "and walking away puts the rod away")


## Looks at the card until it may be put away, and presses.
func _done() -> void:
	for k in 60 * 5:
		if fishing.state != fishing.State.SHOW:
			break
		if k % 15 == 0:
			fishing.press()
		await tree.process_frame
	await _frames(4)


# ------------------------------------------------------------ cut short

func _to_the_fight() -> void:
	_afresh()
	player.place(space.here.village(Vector2(20.8, 9.0)), space.here.village(Vector2(25.0, 9.0)))
	await _frames(6)
	fishing.start()
	await _until(tree, fishing, fishing.State.WAIT)
	fishing._species = "pike"
	fishing._one.thing = false
	fishing._wait = 0.0
	await _until(tree, fishing, fishing.State.BITE)
	await _frames(30)
	fishing.press()
	await _frames(4)


func _interrupted() -> void:
	await _to_the_fight()
	# The menu is opened in the middle of a fight: time stands still.
	var left: float = fishing.fight.left
	Game.set_ui_open(true)
	await _frames(60)
	_check(fishing.state == fishing.State.FIGHT and is_equal_approx(fishing.fight.left, left), "a window in the middle of a fight stops time")
	Game.set_ui_open(false)
	Input.action_press("interact")
	await _frames(30)
	Input.action_release("interact")
	_check(fishing.state == fishing.State.FIGHT and fishing.fight.left < left, "and then it goes on")
	# Somebody carries her off.
	player.place(space.here.village(Vector2(4.0, 6.0)), space.here.village(Vector2(0.0, 0.0)))
	await _frames(20)
	_check(not fishing.is_active() and fishing._fish == null or not fishing.is_active() and not fishing._fish.visible, "when she is taken elsewhere it ends by itself")
	_check(player.girl._posture == Callable() or not player.girl._posture.is_valid(), "and she stands as always")
	# Walking off while the fish is on its way to her: it counts.
	await _to_the_fight()
	fishing.fight.left = 0.01
	fishing.fight.mood = 0
	Input.action_press("interact")
	await _until(tree, fishing, fishing.State.REEL)
	Input.action_release("interact")
	fishing.stop()
	_check(Game.count("pike") == 1 and int(Game.caught().get("pike", 0)) == 1 and Game.fish_records().has("pike"), "a fish that is already in the air is hers")


# ------------------------------------------------------------ luck, golden ones, the legend

func _luck_and_legend() -> void:
	_afresh()
	player.place(space.here.village(Vector2(20.8, 9.0)), space.here.village(Vector2(25.0, 9.0)))
	await _frames(6)
	var stars := []
	for row: float in [0.0, 1.0, 3.0, 6.0, 10.0, 15.0]:
		fishing.row = row
		fishing._weigh_luck()
		stars.append(int(fishing.luck))
	_check(stars == [0, 1, 2, 3, 4, 5], "each catch in a row brings stars %s" % str(stars))
	fishing._row_at = player.global_position + player.global_basis.x * 40.0
	fishing._weigh_luck()
	_check(fishing.luck == 3.0, "at another water there are fewer of them, not none (%d)" % int(fishing.luck))
	teach_legends()
	_check(Fisher.legend_of("pond") != "" and not Fisher.legend_ready("pond"), "the pond has a legend, and it does not bite at once")
	for id: String in ["fish", "roach", "ruffe", "goldfish"]:
		Game.landed(id, 20.0)
	_check(Fisher.legend_ready("pond") and Fisher.legend_ready("lake", 4.0) and not Fisher.legend_ready("lake", 1.0), "but it does when she knows the water, or has good luck")
	# It comes and is caught.
	fishing.row = 0.0
	fishing.start()
	await _until(tree, fishing, fishing.State.CAST)
	fishing._casts_since_legend = 99
	seed(1)
	var big = fishing.shadows.send_legend(fishing._target.normalized())
	await _until(tree, fishing, fishing.State.WAIT)
	if fishing._one != big and fishing._one != null and not fishing._one.legend:
		fishing._one.id = Fisher.legend_of("pond")
	if fishing._one != null:
		fishing._one.thing = false  # (by chance something from the bottom may have been on its way)
	fishing._wait = 0.3
	await _until(tree, fishing, fishing.State.BITE)
	var bag := Game.fish_total()
	var ticks := 0
	fishing.press()
	while fishing.state != fishing.State.SHOW and ticks < 60 * 60:
		if fishing.state == fishing.State.BITE:
			fishing.press()
		if fishing._thrashing:
			Input.action_release("interact")
		else:
			Input.action_press("interact")
		await tree.process_frame
		ticks += 1
	Input.action_release("interact")
	var legend := Fisher.legend_of("pond")
	_check(int(Game.caught().get(legend, 0)) == 1 and Game.fish_total() == bag, "the legend is caught (%.0f s), and goes back to its pond" % (ticks / 60.0))
	await _done()
	# A golden one.
	fishing.start()
	await _until(tree, fishing, fishing.State.WAIT)
	fishing._species = "roach"
	fishing._one.thing = false
	fishing._one.golden = true
	fishing._wait = 0.0
	await _until(tree, fishing, fishing.State.BITE)
	fishing.press()
	fishing.fight.left = 0.01
	Input.action_press("interact")
	await _until(tree, fishing, fishing.State.SHOW)
	Input.action_release("interact")
	_check(int(Game.golden_fish().get("roach", 0)) == 1 and Game.worth("roach") >= 7, "a golden roach is written down, and is worth %d coins" % Game.worth("roach"))
	fishing.stop()
	for id: String in Facts.more.keys():
		if id.begins_with("legend_"):
			Facts.more.erase(id)


# ------------------------------------------------------------ what lies at the bottom

func _finds() -> void:
	_afresh()
	player.place(space.here.village(Vector2(20.8, 9.0)), space.here.village(Vector2(25.0, 9.0)))
	await _frames(6)
	var useless := []
	for id: String in Gear.FINDS:
		var had := Game.coins
		var told: Dictionary = Fisher.take_find(id)
		if told["bottle"]:
			told["item"] = Game.found_bottle()  # (aarteet: a treasure map)
		if Game.coins <= had and told["item"] == "" and float(told["luck"]) <= 0.0 or not told["first"]:
			useless.append(id)
	_check(useless.is_empty(), "nothing that comes up is useless %s" % str(useless))
	_check(Game.has("float_duck") and int(Game.extra.get("bottles", 0)) == 1, "a rubber duck becomes a float, and a bottle is one for the treasure hunt")
	var most := 0.0
	for good: float in [0.0, 1.0]:
		most = maxf(most, Fisher.find_chance(good))
	_check(Fisher.find_chance(0.0) < 1.0 / 12.0 and most < 0.2, "they are rare: %.0f %% of the throws, at the bubbles %.0f %%" % [Fisher.find_chance(0.0) * 100.0, most * 100.0])
	fishing.start()
	await _until(tree, fishing, fishing.State.CAST)
	fishing._one = fishing.shadows.sink(fishing._target.normalized(), "find_box")
	await _until(tree, fishing, fishing.State.WAIT)
	fishing._wait = 0.1
	await _until(tree, fishing, fishing.State.BITE)
	fishing.press()
	var had := Game.coins
	Input.action_press("interact")
	await _until(tree, fishing, fishing.State.SHOW)
	Input.action_release("interact")
	_check(Game.coins >= had + 20 and int(Fisher.finds()["find_box"]) == 2, "a box with coins comes up in her arms (+%d)" % (Game.coins - had))
	await _done()
	_check(not fishing.is_active(), "and she goes on fishing")


# ------------------------------------------------------------ what the cats ask for

func _orders() -> void:
	_afresh()
	var bad := []
	var things := 0
	var thanks := 0
	for k in 60:
		var list: Array = Fisher.orders()
		if list.size() != 3:
			bad.append("only %d" % list.size())
			break
		var home := Fisher.known_waters()
		for order: Dictionary in list:
			var it: Dictionary = Facts.of(order["fish"])
			var can := false
			for kind: String in it["waters"]:
				can = can or kind in home and Fisher.chance(order["fish"], kind) > 0.0
			if not can or int(it["rare"]) >= 3 or float(order["over"]) > float(it["cm"][1]) * 0.8 or (it["escape"] and Game.best_rod() == "rod") or int(order["coins"]) < 5:
				bad.append(order)
		var names := list.map(func(one: Dictionary) -> int: return one["who"])
		if names[0] == names[1] or names[1] == names[2] or names[0] == names[2]:
			bad.append(names)
		# She brings what one of them asks.
		var which := k % 3
		var order: Dictionary = list[which]
		for n in int(order["many"]):
			Game.bag_fish(order["fish"], maxf(float(order["over"]), float(Facts.of(order["fish"])["cm"][0]) + 3.0))
		if not Fisher.can_give(order):
			bad.append("cannot give %s" % str(order))
		var had := Game.coins
		var left := Game.fish_total()
		var told: Dictionary = Fisher.give(which)
		thanks += Game.coins - had
		things += 1 if told["item"] != "" else 0
		if Game.coins != had + int(order["coins"]) or Game.fish_total() != left - int(order["many"]):
			bad.append("not paid %s" % str(order))
		if k == 20:
			Game.add("rod_best")
	_check(bad.is_empty(), "sixty orders, none of them impossible %s" % str(bad.slice(0, 3)))
	_check(Fisher.given() == 60 and Fisher.stickers().size() == 60 and things >= 14, "each brings a sticker, about %d coins, and %d of them a thing as well" % [thanks / 60, things])
	_check(Fisher.ordered("fish", 20.0) == -1, "the card says nothing of orders before she has seen the board")


# ------------------------------------------------------------ the contest

func _contest() -> void:
	_afresh()
	var contest: Node = space.find_child("FishingContest", true, false)
	_check(contest != null and contest.judge != null and contest.cats.size() == 2, "at the lake a referee and two cats are waiting")
	var home: Node3D = space.here
	player.place(contest.spot(contest.JUDGE_AT + Vector2(0.8, 1.6)), contest.spot(contest.JUDGE_AT))
	await _frames(10)
	_check(contest.judge.reach_distance(player.global_position) < player.REACH, "she can talk to the referee")
	for time in 2:
		contest.longest = time == 1
		contest.begin()
		while contest.stage != contest.Stage.COUNT:
			await tree.process_frame
		_check(not player.riding and player.global_position.distance_to(contest._place(contest.HER_PLACE)) < 1.2, "she hops to her place at the water")
		contest._t = 3.4
		while contest.stage != contest.Stage.ON:
			await tree.process_frame
		# (Not all of the two minutes.)
		contest.left = 34.0
		for k in 3:
			contest.sums[k] = [120, 100, 110][k]
			contest.bests[k] = [45, 20, 40][k]
		var one := Angler.new(tree, fishing, "good")
		var fish := 0
		var quickest := 99.0
		while contest.stage in [contest.Stage.ON, contest.Stage.LAST]:
			var told: Dictionary = await one.fish(20.0)
			if not (told["what"] as Dictionary).is_empty():
				fish += 1
				quickest = minf(quickest, told["all"])
			await _frames(3)
		_check(fish >= 2 and contest.sums[0] > 120, "she catches %d fish in half a minute, the quickest in %.1f s" % [fish, quickest])
		_check(contest.sums[1] + contest.sums[2] > 210 or contest.longest, "and the cats catch some, too %s" % str(contest.sums))
		var had := Game.coins
		var ticks := 0
		while contest.stage != contest.Stage.PARTY and ticks < 60 * 20:
			await tree.process_frame
			ticks += 1
		_check(contest.stage == contest.Stage.PARTY and player.riding and Game.coins >= had + 10, "then all three are on the podium, and she gets %d coins (number %d)" % [Game.coins - had, contest._places.find(0) + 1])
		_check(contest._places.find(0) != 0 or Game.has("cup_fishing"), "the winner gets a cup")
		await _frames(130)
		player_uses(contest)
		ticks = 0
		while contest.stage != contest.Stage.REST and ticks < 60 * 6:
			await tree.process_frame
			ticks += 1
		_check(contest.stage == contest.Stage.REST and not player.riding and not fishing.contest and home.planet.water_depth(player.global_position.normalized()) < 0.2, "and she is on dry land again")
		await _frames(10)
	_check(int(Fisher.book()["contests"]) == 2 and int(Fisher.book()["best_sum"]) > 0 and int(Fisher.book()["best_long"]) > 0, "both kinds of contest are remembered")
	# She walks away in the middle.
	contest.begin()
	while contest.stage != contest.Stage.COUNT:
		await tree.process_frame
	player.place(home.village(Vector2(4.0, 6.0)), home.village(Vector2(0.0, 0.0)))
	await _frames(10)
	_check(contest.stage == contest.Stage.REST and not fishing.contest and not contest.cats[0].led, "if she goes away it just ends")
	# How often would she win?
	var wins := 0
	Fisher.book()["contests"] = 3
	for k in 400:
		contest._plan_aims()
		wins += 1 if contest._aims.max() < 1.0 else 0
	_check(wins > 200 and wins < 320, "she wins about two times out of three (%d of 400)" % wins)


func player_uses(what: Node) -> void:
	what.interact(player)


# ------------------------------------------------------------ old saves

func _old_saves() -> void:
	_afresh()
	Game.extra = {"rocket_fixed": true, "caught": {"fish": 12, "roach": 5, "goldfish": 1}, "lure": "lure_spoon"}
	Game.counts = {"fish": 3}
	Game.owned.clear()
	Game.owned["rod_good"] = true
	Game.owned["lure_spoon"] = true
	_check(Fisher.points() == 3 * Fisher.FOR_FIRST + 18 and Fisher.rank() == 0, "somebody who has fished before begins with points for it")
	_check(Fisher.orders().size() == 3 and Fisher.float_kind() == "" and Fisher.finds().is_empty() and Fisher.stickers().is_empty(), "and with a board, the usual float and nothing found")
	_check(Game.worth("fish", 3) == 3 * int(Game.Items.ITEMS["fish"]["sell"]), "fish without a size are sold as before")
	Game.extra["fisher"] = "?"
	Game.extra["finds"] = 3
	Game.extra["bag_cm"] = null
	_check(Fisher.points() > 0 and Fisher.finds().is_empty() and Game.bag_sizes("fish").is_empty(), "nonsense in a save does no harm")


## For the studio: --make=res://scripts/tests/kalastus.gd:rods --with=near
static func rods(near := "") -> Node3D:
	var Tackle := load("res://scripts/fishing_tackle.gd")
	var all := Node3D.new()
	var y := 0.0
	for kind: String in ["rod_best", "rod_good", "rod"]:
		var one: Node3D = Tackle.rod_model(kind)
		if near != "":
			one.position = Vector3(0.0, y + 0.1, 0.0)
			one.rotation_degrees = Vector3(0.0, 90.0, 90.0)
		else:
			one.position = Vector3(0.0, y + 0.1, 0.5)
			one.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			var ink: ShaderMaterial = (one.get_child(0) as MeshInstance3D).material_override
			ink.set_shader_parameter("bend", Vector2(0.0, -0.8 * y * 2.0))
		all.add_child(one)
		y += 0.22 if near != "" else 0.35
	return all


const Facts := preload("res://scripts/fishing_facts.gd")
const Fisher := preload("res://scripts/fisher.gd")


## Legends for the waters, as long as there are none in the table of the fish.
static func teach_legends() -> void:
	for kind: String in ["pond", "river", "lake", "forest", "magic", "night", "sea", "jungle", "mars"]:
		if Fisher.legend_of(kind) == "":
			Facts.more["legend_" + kind] = {"name": "Vanha Veikko", "desc": "", "sell": 90, "waters": {kind: 0.1}, "cm": [130, 210], "rare": 3, "way": "strong", "pull": 3.0, "keep": true}


## To a water of this kind, on whichever planet it is.
func _go_to(kind: String) -> void:
	var number: int = {"sea": 4, "boat": 4, "mars": 6, "jungle": 7}.get(kind, 1)
	if space.planet_number() != number:
		await dev._visit(space, number)
	var her: Node3D = space.player
	if her.boat != null:
		her.boat.interact(her)
	if kind == "boat":
		var boat: Node3D = space.here.boats[0]
		boat.dir = space.here.at_sea(150.0, 60.0)
		boat.interact(her)
	elif Angler.stand_by(space, kind, 4) == Vector3.ZERO:
		print("SCRIPT ERROR: no place to stand by the water ", kind)
	await _frames(20)
	space.rig.look_toward(her.global_position + (her.facing if kind != "boat" else -space.here.boats[0].heading) * 6.0)
	await _frames(70)


## Plays until something is to be seen: "bite", "green:pike:90" (a hauki of 90 cm on the line).
## Phases: water, film (she plays by herself), legend, aim, cast, wait, sniff, nudge, bite, perfect, green, red, jump, land, show, card.
## Words after them: easy (as in the story), side, front, gold, luck=3 (stars), points=54 (as a fisher),
## count (prints what the fishing costs in this picture), build (and how long its parts take to make), float=paw, lure=lure_moon, in=sea (at a water of this kind, on whichever planet; in=boat: out at sea in her boat).
func stage(the_dev: Node, the_space: Node, word: String) -> void:
	await _stage(the_dev, the_space, word)
	if "build" in word.split(":"):
		# How long does it take to make the parts that stand on the planet?
		for part: String in ["order_board", "fishing_contest"]:
			for time in 2:
				var began := Time.get_ticks_usec()
				var one: Node3D = load("res://scripts/%s.gd" % part).new()
				space.here.add_part(one, part + "_again")
				print("photo: %s: built in %.1f ms" % [part, (Time.get_ticks_usec() - began) / 1000.0])
				one.free()
	if "count" in word.split(":"):
		# What does the fishing cost in this picture?
		await _frames(3)
		var with_ := Vector2(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var parts := {"fishing": fishing, "shadows": fishing.shadows, "marks": fishing.marks, "tackle": fishing.tackle, "card": fishing.card, "contest": space.find_child("FishingContest", true, false), "board": space.find_child("OrderBoard", true, false)}
		for part: String in parts:
			if parts[part] == null:
				continue
			parts[part].visible = false
			await _frames(3)
			print("photo: %s: %d draws, %d triangles" % [part, with_.x - Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), with_.y - Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			parts[part].visible = true
			await _frames(3)


func _stage(the_dev: Node, the_space: Node, word: String) -> void:
	dev = the_dev
	space = the_space
	tree = dev.get_tree()
	var parts := word.split(":")
	var phase := parts[0]
	var id := parts[1] if parts.size() > 1 else ""
	var cm := float(parts[2]) if parts.size() > 2 else 0.0
	fishing = space.fishing
	var planet: Node3D = fishing.planet
	Input.action_release("interact")
	Game.extra["rocket_fixed"] = not "easy" in parts
	fishing.stop()
	fishing._again = Vector3.ZERO
	fishing.row = 0.0
	fishing._casts_since_find = -9  # (no surprises in the pictures but those that are asked for)
	var open: Node = tree.root.find_child("Hud", true, false)
	if open != null and open._page != null:
		open.close_window()
		await tree.create_timer(0.3).timeout
	for part in parts:
		var pair := part.split("=")
		match pair[0]:
			"luck":
				fishing.row = fishing.STARS_AT[int(pair[1]) - 1]
			"points":
				Game.extra["fisher"] = {"points": int(pair[1]), "rank": Fisher.rank_for(int(pair[1]))}
			"float":
				Game.add("float_" + pair[1])
				Game.extra["float"] = "float_" + pair[1]
			"in":
				await _go_to(pair[1])
				planet = fishing.planet
			"lure":
				Game.add(pair[1])
				Game.set_lure(pair[1])
	if phase == "orders":
		# orders, orders:give (she gives the first), orders:next (and the next one comes)
		Game.extra["rocket_fixed"] = true
		seed(5)
		Game.extra["caught"] = {"roach": 3, "bream": 1, "trout": 2, "fish": 2, "pike": 1}
		Game.extra["fisher"] = {"given": 23, "points": 60, "rank": 2, "stickers": range(23), "orders": [
			{"who": 0, "says": 0, "fish": "roach", "many": 3, "over": 0.0, "coins": 18, "item": "lure_spoon"},
			{"who": 6, "says": 1, "fish": "bream", "many": 1, "over": 40.0, "coins": 25, "item": ""},
			{"who": 7, "says": 0, "fish": "trout", "many": 2, "over": 0.0, "coins": 24, "item": ""}]}
		for long: float in [14.0, 22.0, 31.0 if id != "" else 0.0]:
			if long > 0.0:
				Game.bag_fish("roach", long)
		Game.bag_fish("trout", 33.0)
		if id == "board":
			Game.changed.emit()
			await tree.create_timer(0.5).timeout
			return
		Game.page_requested.emit("res://scripts/ui_orders.gd", {})
		await tree.create_timer(0.8).timeout
		if id != "":
			var hud: Node = tree.root.find_child("Hud", true, false)
			hud._buttons[0].pressed.emit()
			await tree.create_timer(1.15 if id == "give" else 3.4).timeout
		return
	if phase == "contest":
		# contest (the place), contest:count, contest:on, contest:fish (she has caught one), contest:end:1 (her place)
		seed(7)
		var contest: Node = space.find_child("FishingContest", true, false)
		Game.changed.emit()
		if id == "":
			await tree.create_timer(1.0).timeout
			return
		contest.stop()
		contest.begin()
		contest._aims = [0.8, 0.9]
		if id == "hop":
			await tree.create_timer(0.35).timeout
			return
		while contest.stage != contest.Stage.COUNT:
			await tree.process_frame
		if id == "count":
			await tree.create_timer(1.15).timeout
			return
		contest._t = 3.5
		while contest.stage != contest.Stage.ON:
			await tree.process_frame
		contest.left = 74.0
		for k in 3:
			contest.sums[k] = [143, 96, 118][k]
			contest.bests[k] = [48, 21, 44][k]
			contest.strip.score(k, contest.score_of(k))
		contest.cats[1].next_one(47.0, 2.0, "bream")
		if id == "on":
			await tree.create_timer(cm if cm > 0.0 else 3.0).timeout
			return
		if id == "cat":
			contest.cats[1].next_one(47.0, 0.4, "bream")
			await tree.create_timer(0.3).timeout
			return
		if id == "up":
			contest.left = 0.02
			while contest.stage != contest.Stage.UP:
				await tree.process_frame
			return
		if id == "end":
			if cm >= 2.0:
				contest.sums = [143, 176, 118 if cm < 2.5 else 181]
			contest.left = 0.02
			while contest.stage != contest.Stage.PARTY:
				await tree.process_frame
			await tree.create_timer(3.2).timeout
			return
		fishing.start()
		await _until(tree, fishing, fishing.State.BITE)
		fishing.press()
		await tree.process_frame
		fishing.fight.left = 0.02
		Input.action_press("interact")
		await _until(tree, fishing, fishing.State.SHOW)
		Input.action_release("interact")
		await tree.create_timer(0.7 if id == "fish" else 1.42).timeout
		return
	if phase in ["lures", "shop", "wear"]:
		# lures: her lures and floats; shop: the fishing shop with fish of many sizes to sell; wear: the prizes of a fisher
		Game.extra["rocket_fixed"] = true
		for one: String in ["lure_worm", "lure_spoon", "lure_moon", "lure_feather", "float_heart", "float_paw", "float_duck"]:
			Game.add(one)
		Game.set_lure("lure_moon")
		Game.coins = 64
		for long: float in [14.0, 22.0, 31.0]:
			Game.bag_fish("roach", long)
		Game.bag_fish("pike", 104.0)
		Game.bag_fish("bream", 44.0, true)
		var hud: Node = tree.root.find_child("Hud", true, false)
		if phase == "lures":
			hud.open_lures()
		elif phase == "shop":
			Game.shop_requested.emit("fishing")
		else:
			Game.add("hat_fisher")
			Game.add("vest_fisher")
		await tree.create_timer(0.8, true).timeout
		return
	if phase == "cards":
		# Only the card, with pictures that there are already: cards:rank, cards:gifts, cards:order, cards:thing.
		var what := {"id": "bream", "name": "Lahna", "cm": 51.0, "rare": 1, "golden": false, "first": false, "record": true, "before": 38.0, "most": 70.0, "gifts": [], "ordered": -1,
				"earned": {"got": 5, "before": 60, "now": 65, "from": 0.2, "to": 0.32, "rank_up": false, "rank": 2, "name": "Vavanviuhtoja", "gifts": []}}
		Game.extra["rocket_fixed"] = true
		if id in ["rank", "gifts"]:
			what["earned"].merge({"rank_up": true, "rank": 3, "name": "Suomukaveri"}, true)
			what["gifts"] = ["lure_spoon"] if id == "rank" else ["lure_spoon", "rod_good", "hat_straw"]
		if id == "order":
			what["ordered"] = 1
			print("photo: ", Fisher.orders())
		if id == "thing":
			what = {"id": "find_duck", "name": "Kylpyankka", "find": true, "line": "Se pääsi karkuun ammeesta.", "coins": 0, "item": "lure_spoon", "luck": 0.0, "first": true, "cm": 0.0, "gifts": [], "earned": what["earned"]}
		fishing.card.show_catch(what)
		await tree.create_timer(2.8).timeout
		return
	if phase == "legend":
		teach_legends()
		await tree.create_timer(1.0).timeout
		var one = fishing.shadows.send_legend(fishing._water_ahead())
		print("photo: legend ", one, " ", one.id if one != null else "", " ", one.cm if one != null else 0.0)
		await tree.create_timer(3.4).timeout
		if one != null:
			var camera: Camera3D = space.player.rig.camera
			print("photo: at screen ", camera.unproject_position(fishing.shadows.on_water(one.dir)), " fade ", one.fade, " deep ", one.deep, " long ", one.long, " from her ", fishing._metres(one.dir, space.player.global_position.normalized()), " free ", planet.water_depth(one.dir))
		return
	if "side" in parts or "front" in parts:
		# From beside her (or in front), to see how she stands.
		var player: Node3D = space.player
		var off := 1.0 if "side" in parts else 0.0
		player.rig.show_from(func() -> Transform3D:
			var up: Vector3 = player.global_position.normalized()
			var way: Vector3 = fishing._way if fishing.state > 0 and fishing.state != 6 else player.facing
			var from: Vector3 = way.cross(up) * off + way * (0.25 if off > 0.0 else 1.0)
			var look: Vector3 = player.global_position + up * 0.62 + way * 0.25 * off
			return Transform3D(Basis.IDENTITY, look + from * 2.3 + up * 0.25).looking_at(look, up), 0.05)
	if phase == "water":
		await tree.create_timer(1.2).timeout
		return
	await tree.create_timer(0.6).timeout
	if phase == "friend":
		# Another player who fishes beside her, as she sees her (friend.gd).
		var her: Node3D = space.player
		var other: Node3D = load("res://scripts/girl.gd").new()
		space.here.add_child(other)
		var up: Vector3 = her.global_position.normalized()
		var side: Vector3 = (her.facing as Vector3).cross(up).normalized()
		var there: Vector3 = planet.ground_point((her.global_position + side * 1.5).normalized())
		other.global_transform = Transform3D(Basis.looking_at((her.facing as Vector3).slide(up).normalized(), up), there)
		other.set_rod(true)
		other.hold_rod(true)
		other.cast()
		await _frames(50)
		return
	if phase == "film":
		# Somebody plays by herself while the pictures are taken: film:pike:90, film:roach:20:how=child
		var how := "good"
		for part in parts:
			if part.begins_with("how="):
				how = part.substr(4)
		_somebody = Angler.new(tree, fishing, how)
		_somebody.fish(60.0)
		await _until(tree, fishing, fishing.State.WAIT) if id != "" else tree.process_frame
		if id != "":
			fishing._species = id
			fishing.shadows.grow(fishing._one, cm)
			fishing._one.golden = "gold" in parts
		return
	if phase == "aim":
		Input.action_press("interact")
		fishing.interact(space.player)
		await tree.create_timer(1.0).timeout
		return
	fishing.start()
	if fishing.state != fishing.State.AIM:
		print("SCRIPT ERROR: she cannot fish here")
		return
	if phase == "wind":
		await tree.create_timer(0.16).timeout
		return
	await _until(tree, fishing, fishing.State.CAST)
	if phase == "cast":
		return
	if id.begins_with("find_"):
		fishing._one = fishing.shadows.sink(fishing._target.normalized(), id)
	elif id.begins_with("legend"):
		teach_legends()
	await _until(tree, fishing, fishing.State.WAIT)
	if id != "" and not id.begins_with("find_"):
		fishing._species = id
		if cm > 0.0:
			fishing.shadows.grow(fishing._one, cm)
		fishing._one.golden = "gold" in parts
	if phase in ["wait", "sniff", "nudge"]:
		await tree.create_timer(fishing._wait * {"wait": 0.12, "sniff": 0.45, "nudge": 0.76}[phase]).timeout
		return
	await _until(tree, fishing, fishing.State.BITE)
	if phase == "bite":
		return
	if phase != "perfect":
		await tree.create_timer(0.5).timeout
	fishing.press()
	if phase == "perfect":
		return
	await tree.process_frame
	if phase == "green":
		Input.action_press("interact")
		await tree.create_timer(0.7).timeout
		return
	if phase in ["red", "jump"]:
		if phase == "jump":
			fishing.fight.way = "jump"
		fishing.fight._next = 0.35
		while fishing.state == fishing.State.FIGHT and fishing.fight.mood != 2:
			await tree.process_frame
		return
	fishing.fight.left = 0.02
	fishing.fight._runs = []
	fishing.fight.asleep = false
	fishing.fight.mood = 0
	fishing._shown_left = 0.1
	Input.action_press("interact")
	await _until(tree, fishing, fishing.State.REEL)
	Input.action_release("interact")
	if phase == "land":
		return
	await _until(tree, fishing, fishing.State.SHOW)
	if phase == "card":
		await tree.create_timer(1.7).timeout
	elif phase == "all":
		await tree.create_timer(2.9).timeout


func _until(tree_: SceneTree, fishing_: Node, state: int) -> void:
	for k in 1200:
		if fishing_.state == state:
			return
		await tree_.process_frame
	print("SCRIPT ERROR: it never came to state ", state)
