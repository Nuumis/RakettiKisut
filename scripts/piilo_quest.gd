extends "res://scripts/piilo_job.gd"
## The job in Piilo, the second-hand shop on the mushroom planet (shop_piilo.gd): what happens on this planet. The whole
## story, the clothes and what is saved are in piilo_job.gd.

const Shop := preload("res://scripts/shop_piilo.gd")

## Where the two bags lie, and the three boxes beside the landing place, in metres from its middle.
const BAGS := [Vector2(-6.5, 3.2), Vector2(4.6, 9.6)]
const BOXES_AT := [Vector2(5.4, -1.2), Vector2(6.3, -0.4), Vector2(5.2, 0.4)]
const TOUCH := 1.3
const COINS := 25
const COINS_ORDER := 8
const COINS_LAST := 40
const DAILY := 8
const PRIZE := "hat_piilo"
const PRIZE_LAST := "sweater_piilo"
## After so many tries in wrong places little stars show the right one.
const HELP_AFTER := 2
## So near to the shop (metres) she has the clothes of the shop in her hands.
const AT_SHOP := 12.0


## A row to hang clothes on or take them from: she may stand anywhere along it. Between two rows it is the one she looks at.
class Row extends Touchable:
	var shop: Node3D
	var girl: Node3D

	func reach_distance(from: Vector3) -> float:
		var at := shop.to_local(from)
		if absf(at.y - position.y) > 1.5:
			return INF
		var away := Vector2(at.x - clampf(at.x, Shop.ROW_X.x, Shop.ROW_X.y), at.z - position.z)
		var ahead: Vector3 = shop.global_basis.inverse() * girl.facing
		return maxf(0.0, away.length() + 0.35 * away.normalized().dot(Vector2(ahead.x, ahead.z))) * REACH / near


var shop: Shop
## The clothes she has hung, [size, hue, which] each, as they are shown now.
var shown: Array = []

var _bags: Array[Node3D] = []
var _boxes: Array[Node3D] = []
var _rows: Array[Row] = []
var _here: Node3D            # a golden ring round the sign of the place she would use now
var _picked := false         # she has taken the next garment of the order from its rail
var _wrong := 0
var _next := -1.0            # seconds until the next garment is in her hand
var _time := 0.0
var _open_box: Node3D
var _box_shows := ""
var _helmi: StoryCat
var _helmi_talks: Callable
var _dancer_word: Touchable
var _dancer_mark: Label3D


func _ready() -> void:
	_mend_old()
	for i in BAGS.size():
		var paint := Painted.new()
		Things.bag(paint, Transform3D.IDENTITY, BAG_COLORS[i], 1.25)
		_bags.append(_on_ground(paint, BAGS[i]))
	for i in BOXES.size():
		var paint := Painted.new()
		Things.parcel(paint, Transform3D(Basis(Vector3.UP, 0.5 * i), Vector3.ZERO), float(BOXES[i][0]) * 1.9, BOXES[i][1])
		_boxes.append(_on_ground(paint, BOXES_AT[i]))
	for i in Shop.ROWS.size():
		var word := Row.new()
		word.shop = shop
		word.girl = player()
		word.near = 1.55
		word.rest = 0.5
		word.done = _use_row.bind(i)
		word.position = Vector3(0.0, Shop.FLOOR_Y, Shop.ROWS[i][0])
		shop.add_child(word)
		word.remove_from_group("interactable")
		_rows.append(word)
	var gold := Painted.new()
	var round_it := []
	for k in 25:
		round_it.append(Vector3(sin(TAU * k / 24.0), cos(TAU * k / 24.0), 0.0) * 0.19)
	gold.add(Painted.tube(round_it, 0.022, 6, 1), Transform3D.IDENTITY, [Color("ffd84a"), Color("f0a92e")])
	_here = Node3D.new()
	_here.add_child(gold.shown(false))
	_here.visible = false
	shop.add_child(_here)
	shop.santtu_cat.talk = _talk
	_helmi = world.quest._helmi if world.quest != null else null
	if _helmi != null:
		_helmi_talks = _helmi.talk
		_helmi.talk = _talk_helmi
	refresh.call_deferred()


func _on_ground(paint: Painted, at: Vector2) -> Node3D:
	var it := Node3D.new()
	it.add_child(paint.shown(true))
	world.stand(it, world.village(at), world.planet.plaza_dir)
	it.visible = false
	return it


## Saves from when the job was short: a bag of another day was then told by a word of its own.
func _mend_old() -> void:
	if bool(Game.extra.get("piilo_again", false)):
		Game.extra.erase("piilo_again")
		if step() in [STEP.HANG, STEP.THANKS]:
			Game.extra[key] = STEP.MORE
			Game.extra.erase("piilo_hung")
	if step() < 0 or step() > STEP.EXTRA_THANKS:
		Game.extra[key] = STEP.MORE if Game.has(PRIZE) else STEP.START


# ------------------------------------------------------------ Santtu and Jenni

func _talk() -> void:
	match step():
		STEP.START:
			say("Santtu", ["Tervetuloa Piiloon! Minä olen Santtu, ja tuolla on Jenni.",
					"Kaksi isoa kassia vaatteita jäi matkalle.", "Toisitko ne tänne?"], func() -> void: go_to(STEP.BAGS))
		STEP.BAGS:
			if brought().size() >= BAGS.size():
				say("Santtu", ["Kiitos! Nyt ripustetaan vaatteet."] + _how_to_hang(), _begin.bind(STEP.HANG))
			else:
				say("Santtu", ["Kassit ovat laskeutumispaikan lähellä."])
		STEP.THANKS:
			# (The story moves on at once, so that it is saved together with the prize.)
			_pay(COINS)
			Game.add(PRIZE)
			Game.extra[key] = STEP.MORE
			say("Jenni", ["Voi miten hienosti ripustit!", "Saat Piilon korvat. Nyt olet meidän porukkaa!"], _cheer.bind(STEP.MORE))
		STEP.MORE:
			say("Santtu", ["Kolme laatikkoa tuli raketilla!", "Ne ovat laskeutumispaikalla. Haetko ne tänne?"], func() -> void: go_to(STEP.BOXES))
		STEP.BOXES:
			if boxes().size() >= BOXES.size():
				say("Santtu", ["Hienoa! Katsotaan, mitä laatikoissa on."] + _how_to_hang(), _begin.bind(STEP.SORT))
			else:
				say("Santtu", ["Laatikot ovat laskeutumispaikalla."])
		STEP.BACK:
			say("Santtu", ["Nöpön kassi! Kiitos!", "Ripustetaan nämäkin."], _begin.bind(STEP.SORT2))
		STEP.PRIZE:
			_pay(COINS_LAST)
			Game.add(PRIZE_LAST)
			Game.extra[key] = STEP.DONE
			say("Santtu", ["Kaikki on paikoillaan! Olet Piilon paras apulainen.", "Saat Piilon oman paidan."], _cheer.bind(STEP.DONE))
		STEP.EXTRA_THANKS:
			_pay(DAILY)
			say("Santtu", ["Kiitos avusta!"], func() -> void: go_to(STEP.DONE))
		STEP.DONE when _new_day():
			say("Santtu", ["Tuli uusi kassi vaatteita! Autatko ripustamaan?"], func() -> void:
				Game.extra["piilo_seed"] = randi() % 100000
				_begin(STEP.EXTRA))
		STEP.HANG, STEP.SORT, STEP.SORT2, STEP.EXTRA:
			say("Santtu", _how_to_hang())
		_:
			say("Santtu", ["Kiva kun kävit!", "Joskus lempipaita löytyy ihan piilosta."])


func _how_to_hang() -> Array:
	return ["Katso lapusta, onko se hiiri, pupu vai karhu.", "Ripusta se samanväristen vaatteiden viereen."]


## Jenni at the counter: somebody has ordered clothes.
func _talk_jenni() -> void:
	var line: String = ["Helmi tilasi vaatteita nukelleen.", "Do-Re-Mi tilasi tanssivaatteita.", "Nöpö tilasi vaatteita pennuille."][order_number()]
	say("Jenni", [line, "Hae vaatteet tangoilta ja laita ne laatikkoon."], func() -> void:
		Game.extra["piilo_box"] = 0
		go_to(STEP.PACK))


func _pay(coins: int) -> void:
	Game.extra["piilo_day"] = Time.get_date_string_from_system()
	Game.coins += coins


func _cheer(next: int) -> void:
	go_to(next)
	Sfx.play("catch")
	player().girl.celebrate()
	shop.jenni.rejoice()
	shop.santtu.rejoice()


## A new bag comes once a day, after the day of the story.
func _new_day() -> bool:
	return Game.extra.get("piilo_day", "") != Time.get_date_string_from_system()


func _begin(at_step: int) -> void:
	Game.extra["piilo_hung"] = 0
	_wrong = 0
	_next = 0.35
	go_to(at_step)


# ------------------------------------------------------------ those who get a box

func _talk_helmi() -> void:
	if taking("Helmi"):
		_give_box("Helmi", ["Paketti Piilosta! Kiitos!", "Nyt nukkeni ei palele."])
	else:
		_helmi_talks.call()


func _talk_dancer() -> void:
	if taking("Do-Re-Mi"):
		_give_box("Do-Re-Mi", ["Tanssivaatteet! Kiitos!"])
		var dancer := _dancer()
		if dancer != null:
			dancer.work = "dance"
			world.get_node("Places")._dance_left = 9.0


func _give_box(who: String, lines: Array) -> void:
	# (At once, so that nothing can be given twice.)
	Game.extra["piilo_order"] = order_number() + 1
	Game.extra["piilo_box"] = 0
	Game.coins += COINS_ORDER
	Sfx.play("catch", -4.0)
	Puffs.stars(self, player().global_position + player().global_position.normalized() * 0.9, player().global_position.normalized())
	go_to(STEP.ASK)
	say(who, lines)


## Do-Re-Mi by the singing mushrooms (far/mushroom_places.gd), who comes to be a little after this.
func _dancer() -> Node3D:
	var places: Node = world.get_node_or_null("Places")
	return places.dancer if places != null else null


## While there is a box for them, they can be spoken to, and one sees it from far away.
func _offer_dancer() -> void:
	var yes := taking("Do-Re-Mi")
	if _dancer_word == null:
		if not yes or _dancer() == null:
			return
		_dancer_word = Touchable.new()
		_dancer_word.word = "Anna laatikko"
		_dancer_word.near = 2.6
		_dancer_word.done = _talk_dancer
		add_child(_dancer_word)
		_dancer_word.global_position = _dancer().global_position
		_dancer_mark = Label3D.new()
		_dancer_mark.text = "!"
		_dancer_mark.font_size = 120
		_dancer_mark.pixel_size = 0.008
		_dancer_mark.modulate = Pal.SCARLET
		_dancer_mark.outline_size = 28
		_dancer_mark.outline_modulate = Pal.LEMON
		_dancer_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_dancer_mark)
		_dancer_mark.global_position = _dancer().global_position + _dancer().global_position.normalized() * 1.6
	_offer(_dancer_word, yes)
	_dancer_mark.visible = yes


# ------------------------------------------------------------ what one sees of it

func tasks() -> Array:
	match step():
		STEP.BAGS:
			var have := brought().size()
			return ["Piilo", [["Kassit %d/%d" % [have, BAGS.size()], have >= BAGS.size()], ["Vie kassit Santtulle", false]]]
		STEP.BOXES:
			var have := boxes().size()
			return ["Piilo", [["Laatikot %d/%d" % [have, BOXES.size()], have >= BOXES.size()], ["Vie laatikot Santtulle", false]]]
		STEP.HANG, STEP.SORT, STEP.SORT2, STEP.EXTRA:
			return ["Piilo", [["Ripusta vaatteet %d/%d" % [hung(), load_now().size()], false]]]
		STEP.ASK:
			return ["Piilo", [["Juttele Jennin kanssa", false]]]
		STEP.PACK:
			return ["Piilo", [["%s laatikko %d/%d" % [order()["of"], packed(), order()["clothes"].size()], false]]]
		STEP.TAKE:
			var list := [["Vie laatikko %s" % order()["to"], false]]
			if order()["who"] == "Nöpö":
				list.push_front(["Lennä kotiplaneetalle", false])
			return ["Piilo", list]
		STEP.BACK:
			return ["Piilo", [["Vie kassi Santtulle", false]]]
	return []


func refresh() -> void:
	if shop == null or shop.santtu_cat == null or not is_inside_tree():
		return
	var s := step()
	var bring := s == STEP.BAGS and brought().size() >= BAGS.size() or s == STEP.BOXES and boxes().size() >= BOXES.size()
	shop.santtu_cat.set_mark("!" if s in [STEP.START, STEP.THANKS, STEP.MORE, STEP.BACK, STEP.PRIZE, STEP.EXTRA_THANKS] or bring or (s == STEP.DONE and _new_day()) else "")
	shop.jenni_cat.set_mark("!" if s == STEP.ASK else "")
	if _helmi != null and taking("Helmi"):
		_helmi.set_mark("!")
	for i in _bags.size():
		_bags[i].visible = s == STEP.START or s == STEP.BAGS and not i in brought()
	for i in _boxes.size():
		_boxes[i].visible = s == STEP.MORE or s == STEP.BOXES and not i in boxes()
	if s != STEP.PACK:
		_picked = false
	_hang_all()
	_show_box()
	_offer_all()


## Puts on the rows what she has hung there, and takes away what has been sold or sent.
func _hang_all(with_a_swing := false) -> void:
	var list := on_the_rows()
	if _picked:
		list.erase(order()["clothes"][packed()])
	if list == shown:
		return
	var new_one: bool = with_a_swing and list.size() == shown.size() + 1
	shown = list.duplicate(true)
	for place in shop.hung:
		for it in place.get_children():
			place.remove_child(it)
			it.queue_free()
	for k in list.size():
		var one: Array = list[k]
		var place: Node3D = shop.hung[one[0] * Shop.PLACES + one[1]]
		var it := Things.garment(one[0], one[1], one[2])
		it.position.x = -0.155 * place.get_child_count()
		it.rotation.y = 0.10 * (1.0 if place.get_child_count() % 2 else -1.0)
		it.position.z = 0.03 * (1.0 if place.get_child_count() % 2 else -1.0)
		place.add_child(it)
		if new_one and k == list.size() - 1:
			var tween := it.create_tween()
			for turn: float in [0.35, -0.25, 0.15, -0.07, 0.0]:
				tween.tween_property(it, "rotation:x", turn, 0.14).set_trans(Tween.TRANS_SINE)


## The open box on the counter, with what is in it already, and the paper of the order beside it.
func _show_box() -> void:
	var want := "%d %d" % [order_number(), packed()] if step() == STEP.PACK else ""
	if want == _box_shows:
		return
	_box_shows = want
	if _open_box != null:
		_open_box.queue_free()
		_open_box = null
	if want == "":
		return
	_open_box = Node3D.new()
	var paint := Painted.new()
	Things.parcel(paint, Transform3D.IDENTITY, 0.44, order()["ribbon"], true)
	var clothes: Array = order()["clothes"]
	for k in packed():
		paint.put(Painted.block(Vector3(0.36, 0.075, 0.28), 0.03), Vector3(0.0, 0.06 + 0.075 * k, 0.0), Things.HUES[clothes[k][1]][int(clothes[k][2]) % 3])
	_open_box.add_child(paint.shown(true))
	_open_box.position = Shop.PACK_AT
	_open_box.rotation.y = PI * 0.5
	shop.add_child(_open_box)


# ------------------------------------------------------------ what the button does

func _offer(word: Touchable, on: bool) -> void:
	if on != word.is_in_group("interactable"):
		if on:
			word.add_to_group("interactable")
		else:
			word.remove_from_group("interactable")


## While she has a garment in her hand the rows are what there is to use, and Santtu goes on working.
func _offer_all() -> void:
	var hanging := _carrying == "garment"
	var looking := _carrying == "order"
	for word in _rows:
		word.word = "Ripusta" if hanging else "Ota"
		_offer(word, hanging or looking)
	shop.santtu_cat.listening = not (hanging or looking or _carrying == "picked")
	if step() == STEP.ASK:
		shop.at_the_counter = ["Juttele (Jenni)", _talk_jenni]
	elif _carrying == "picked":
		shop.at_the_counter = ["Laita laatikkoon", _into_box]
	else:
		shop.at_the_counter = []


func _hands_changed() -> void:
	if shop != null and is_inside_tree():
		_offer_all()


func wanted() -> String:
	var s := step()
	match s:
		STEP.BAGS:
			return "bags %s" % [brought()] if not brought().is_empty() else ""
		STEP.BOXES:
			return "boxes %s" % [boxes()] if not boxes().is_empty() else ""
		STEP.BACK:
			return "back"
		STEP.TAKE:
			return "box"
	if shop.to_local(player().global_position).length() > AT_SHOP or _next >= 0.0:
		return ""
	if s in [STEP.HANG, STEP.SORT, STEP.SORT2, STEP.EXTRA] and hung() < load_now().size():
		return "garment"
	if s == STEP.PACK:
		return "picked" if _picked else "order"
	return ""


func _take(what: String) -> Callable:
	match what.get_slice(" ", 0):
		"bags":
			for i: int in brought():
				if i == 1:
					_in_right.add_child(_bag_in_hand(BAG_COLORS[i]))
				else:
					_in_left(_bag_in_hand(BAG_COLORS[i]))
			return Callable()
		"boxes":
			var list := BOXES.filter(func(it: Array) -> bool: return BOXES.find(it) in boxes())
			_in_arms(_pile(list))
			return _hold_box
		"box":
			_in_arms(_pile([[BOX, order()["ribbon"]]]))
			return _hold_box
		"back":
			_in_right.add_child(_bag_in_hand(Things.AQUA_DEEP))
			return Callable()
		"garment":
			var next: Array = load_now()[hung()]
			_in_right.add_child(Things.garment(next[0], next[1], next[2]))
			return _hold_up
		"order", "picked":
			var next: Array = order()["clothes"][packed()]
			var paper := Node3D.new()
			var card := Things.order(next[0], next[1], next[2], 0.5)
			card.rotation.y = PI   # (its picture is toward her, and toward the camera behind her)
			card.position = Vector3(-0.09, 0.02, 0.0)
			paper.add_child(card)
			_in_left(paper)
			if what == "picked":
				_in_right.add_child(Things.garment(next[0], next[1], next[2]))
				return _hold_both
			return _hold_paper
	return Callable()


## She holds the garment out beside her, by its hanger, also while she walks.
func _hold_up(_t: float, girl: Node3D) -> Dictionary:
	return {"pose": [null, null, null, null, null, 0.5, null, 1.55, null, 0.25, null, null], "laugh": girl.speed < 0.2}


func _hold_paper(_t: float, _girl: Node3D) -> Dictionary:
	return {"pose": [null, null, null, null, 0.5, null, 1.55, null, 0.35, null, null, null]}


func _hold_both(_t: float, _girl: Node3D) -> Dictionary:
	return {"pose": [null, null, null, null, 0.5, 0.5, 1.55, 1.55, 0.35, 0.25, null, null]}


# ------------------------------------------------------------ the rows and the box

func _use_row(row: int) -> void:
	var hue := Shop.hue_at(shop.to_local(player().global_position).x)
	if _carrying == "garment":
		_hang(row, hue)
	elif _carrying == "order":
		_pick(row, hue)


func _hang(row: int, hue: int) -> void:
	var next: Array = load_now()[hung()]
	if next[0] != row or next[1] != hue:
		_no(next, _in_right)
		return
	_wrong = 0
	_drop()
	_next = 0.45
	Game.extra["piilo_hung"] = hung() + 1
	_hang_all(true)
	Sfx.play("cat_rustle", 2.0)
	Sfx.play("sparkle", -8.0, 1.0 + 0.06 * hung())
	if hung() < load_now().size():
		save_it()
		return
	shop.santtu.rejoice()
	match step():
		STEP.HANG: go_to(STEP.THANKS)
		STEP.SORT:
			Game.extra["piilo_order"] = 0
			Game.extra["piilo_box"] = 0
			go_to(STEP.ASK)
		STEP.SORT2: go_to(STEP.PRIZE)
		STEP.EXTRA: go_to(STEP.EXTRA_THANKS)


## She takes a garment from the rail for the box, when it is the one in the picture.
func _pick(row: int, hue: int) -> void:
	var next: Array = order()["clothes"][packed()]
	if next[0] != row or next[1] != hue:
		_no(next, _others[0] if not _others.is_empty() else null)
		return
	_wrong = 0
	_picked = true
	_hang_all()
	Sfx.play("cat_rustle", 2.0)


## Not there: it wags in her hand, and nothing else happens. After a few tries stars show where.
func _no(next: Array, thing: Node3D) -> void:
	Sfx.play("nope", -8.0)
	_wrong += 1
	if is_instance_valid(thing) and thing.get_child_count() > 0:
		var cloth: Node3D = thing.get_child(0)
		var tween := cloth.create_tween()
		for turn: float in [0.5, -0.4, 0.25, 0.0]:
			tween.tween_property(cloth, "rotation:z", turn, 0.09)
	if _wrong >= HELP_AFTER:
		var up := shop.global_basis.y.normalized()
		var there := shop.to_global(Shop.place(next[0], next[1])) + up * 0.35
		for k in 3:
			get_tree().create_timer(0.35 * k).timeout.connect(func() -> void: Puffs.stars(self, there, up))
		Sfx.play("sparkle", -12.0, 1.2)


func _into_box() -> void:
	if _carrying != "picked":
		return
	_picked = false
	Game.extra["piilo_box"] = packed() + 1
	_drop()
	_next = 0.4
	Sfx.play("cat_rustle", 2.0)
	Sfx.play("sparkle", -8.0, 1.0 + 0.1 * packed())
	if packed() < order()["clothes"].size():
		save_it()
		return
	# All is in it: the box is shut, and hers to take.
	Puffs.stars(shop, Shop.PACK_AT + Vector3(0.0, 0.3, 0.0), Vector3.UP)
	shop.jenni.rejoice()
	go_to(STEP.TAKE)
	match order()["who"]:
		"Helmi": say("Jenni", ["Vie laatikko Helmille."])
		"Do-Re-Mi": say("Jenni", ["Vie laatikko Do-Re-Mille laulavien sienten luo."], show_way)
		"Nöpö": say("Jenni", ["Lennä kotiplaneetalle ja vie laatikko Nöpölle."])


# ------------------------------------------------------------ every moment

func _process(delta: float) -> void:
	_time += delta
	if world.space.here != world:
		return
	if _next >= 0.0:
		_next -= delta
	_show_hands()
	_show_here()
	if Engine.get_process_frames() % 20 == 0:
		_offer_dancer()
	if not on_foot():
		return
	match step():
		STEP.START, STEP.BAGS: _gather(_bags, "piilo_bags", STEP.BAGS)
		STEP.MORE, STEP.BOXES: _gather(_boxes, "piilo_boxes", STEP.BOXES)


## A golden ring is round the sign of the place she would use now.
func _show_here() -> void:
	var best := -1
	if _carrying == "garment" or _carrying == "order":
		var least := Touchable.REACH
		for i in _rows.size():
			var away_it := _rows[i].reach_distance(player().global_position)
			if away_it < least:
				least = away_it
				best = i
	_here.visible = best >= 0
	if best < 0:
		return
	_here.position = Shop.place(best, Shop.hue_at(shop.to_local(player().global_position).x)) + Vector3(0.0, Shop.SIGN_UP, 0.0)
	_here.scale = Vector3.ONE * (1.04 + 0.05 * sin(_time * 5.0))


## The bags or the boxes on the ground wiggle a little, and she picks them up by walking to them.
func _gather(list: Array[Node3D], saved: String, when: int) -> void:
	for i in list.size():
		if not list[i].visible:
			continue
		var shape: Node3D = list[i].get_child(0)
		shape.rotation.z = 0.06 * sin(_time * 9.0) * maxf(0.0, sin(_time * 1.3 + i * 2.0))
		if step() == when and away(list[i].global_position) < TOUCH:
			var have := _numbers(saved, list.size())
			have.append(i)
			Game.extra[saved] = have
			var up := list[i].global_basis.y.normalized()
			Puffs.stars(self, list[i].global_position + up * 0.5, up)
			Sfx.play("catch", -4.0)
			save_it()
			return


# ------------------------------------------------------------ the sign that helps

func way() -> Dictionary:
	if not on_foot():
		return {}
	match step():
		STEP.BAGS:
			return _way_to(_bags, brought(), "Kassi")
		STEP.BOXES:
			return _way_to(_boxes, boxes(), "Laatikko")
		STEP.TAKE:
			if order()["who"] == "Helmi" and _helmi != null:
				return _sign(_helmi.global_position, 1.6, "Helmi", 7.0)
			if order()["who"] == "Do-Re-Mi" and _dancer() != null:
				return _sign(_dancer().global_position, 1.8, "Do-Re-Mi", 7.0)
		STEP.BACK, STEP.ASK:
			return _way_home()
	return {}


func _way_to(list: Array[Node3D], have: Array, word: String) -> Dictionary:
	for i in list.size():
		if not i in have:
			return _sign(list[i].global_position, 1.2, word, 4.0)
	return _way_home()


func _way_home() -> Dictionary:
	return {} if shop.inside else {"point": shop.to_global(Vector3(Shop.DOOR, 2.0, Shop.FRONT)), "text": "Piilo", "color": world.PINK, "on_ground": true}


func _sign(at: Vector3, high: float, word: String, near: float) -> Dictionary:
	return {} if away(at) < near else {"point": at + at.normalized() * high, "text": word, "color": world.PINK, "on_ground": true}
