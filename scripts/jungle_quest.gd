extends "res://scripts/planet_quest.gd"
## The story of the jungle planet, in three easy parts.
##
## Bananas: Kiki the monkey lends her a dirt bike, and on the track that never
## ends she picks up WANTED bananas. Then the race: LAPS times round against
## four monkeys (monkey_riders.gd). They ride a little slower after every race
## she does not win, and the prize is a helmet with cat's ears. Last the baby:
## Mamma Manka's little one has climbed to the top of the old temple and dares
## not come down. Pikku-Uu likes her so much that it comes along on her back.
##
## Afterwards she can race again as often as she likes, for coins.

const Monkey := preload("res://scripts/monkey.gd")

enum STEP { START, BANANAS, RACE, BABY, DONE }

const MAMMA_AT := Vector2(6.6, -8.4)
const WANTED := 10
const COINS := 30
## What a race for fun pays, for coming first, second, third and later.
const RACE_COINS := [8, 5, 3, 1]
## The baby hops onto her back when she comes this near, in metres.
const TOUCH := 1.7

var _kiki: StoryCat
var _mamma: StoryCat
var _baby: Monkey           # on top of the temple
var _carried: Monkey        # on her back, on the way home
var _call := 2.0


func _init() -> void:
	key = "jungle"


func _ready() -> void:
	var line: Vector3 = world.track.place(0.0, 0.0)
	var boss := Monkey.new()
	boss.coat = 2
	_kiki = add_friend("Kiki", boss, world.village(world.KIKI_AT), world.village(Vector2(1.0, 6.0)), _talk_kiki, 1.5, "monkey")
	boss.scale = Vector3.ONE * 1.35
	world.stand(_flag(), world.village(world.KIKI_AT + Vector2(1.1, -0.5)), line)
	var mother := Monkey.new()
	mother.coat = 1
	_mamma = add_friend("Mamma Manka", mother, world.village(MAMMA_AT), world.village(Vector2.ZERO), _talk_mamma, 1.75, "monkey")
	mother.scale = Vector3.ONE * 1.6
	# A flower behind her ear.
	# (elaimet1: on her head, so that it goes along when she looks round.)
	var flower := Node3D.new()
	for n in 5:
		var a := n * TAU / 5.0
		Build.sphere(flower, 0.028, Mat.pair(Pal.ROSE), Vector3(cos(a) * 0.03, sin(a) * 0.03, 0.0), Vector3(1.0, 1.0, 0.5), 6)
	Build.sphere(flower, 0.02, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.0, -0.015), Vector3.ONE, 6)
	mother.put_on_head.call_deferred(flower, Vector3(0.105, 0.540, -0.225))
	_baby = _little_one("sit")
	_baby.voice = "Pikku-Uu"
	add_child(_baby)
	_baby.transform = world.temple_top
	_baby.scale = Vector3.ONE * 0.78
	_carried = _little_one("hug")
	_carried.visible = false
	_carried.scale = Vector3.ONE * 0.62
	_carried.position = Vector3(0.0, 0.34, 0.2)
	player().girl.parts["body"].add_child(_carried)
	world.track.banana_taken.connect(_banana)
	refresh.call_deferred()


func _little_one(how: String) -> Monkey:
	var baby := Monkey.new()
	baby.coat = 4
	baby.pose = how
	return baby


## The chequered flag beside Kiki.
func _flag() -> Node3D:
	var f := Node3D.new()
	Build.cylinder(f, 0.035, 0.045, 2.2, Mat.pair(Pal.WOOD), Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 7)
	for x in 4:
		for y in 3:
			Build.box(f, Vector3(0.2, 0.2, 0.03), Mat.pair(Pal.DARK if (x + y) % 2 == 0 else Pal.WHITE), Vector3(0.13 + x * 0.2, 1.62 + y * 0.2, 0.0))
	return f


func bananas() -> int:
	return int(Game.extra.get("jungle_bananas", 0))


## True while the baby is on her back on the way to its mother.
func carrying() -> bool:
	return step() == STEP.BABY and bool(Game.extra.get("jungle_baby", false))


# ------------------------------------------------------------ talking

func _talk_kiki() -> void:
	var riders = world.track.riders
	if riders.racing() or world.bike.is_ridden():
		return
	match step():
		STEP.START:
			say("Kiki", ["Uu-uu-aa! Minä olen Kiki. Tervetuloa viidakkoon!", "Tämä rata kiertää koko planeetan. Se ei lopu koskaan!",
					"Saat lainata crossipyörää. Kerää radalta %d banaania!" % WANTED, "Pyörä odottaa tuossa radan vieressä."],
					func() -> void: go_to(STEP.BANANAS))
		STEP.BANANAS:
			if bananas() >= WANTED:
				Game.extra[key] = STEP.RACE
				say("Kiki", ["%d banaania! Nam nam, sinä ajat hienosti!" % WANTED, "Nyt kisataan! Kaksi kierrosta minun ystäviäni vastaan.",
						"Paikoillanne..."], _start)
			else:
				say("Kiki", ["Hyppää pyörän kyytiin ja aja banaaneja päin!", "Sinulla on nyt %d. Tarvitsen %d banaania." % [bananas(), WANTED]])
		STEP.RACE:
			say("Kiki", ["Uusi kisa! Kaksi kierrosta.", "Paina eteenpäin, niin pääset kovempaa. Keltaiset nuolet antavat vauhtia!"], _start)
		STEP.BABY:
			say("Kiki", ["Apua! Pikku-Uu kiipesi vanhan temppelin huipulle.", "Haetko vauvan alas ja viet hänet Mamma Mankalle?"])
		_:
			say("Kiki", ["Uu-aa, uusi kisa! Kaksi kierrosta.", "Paikoillanne..."], _start)


func _start() -> void:
	go_to(step())
	world.track.riders.start_race()


func _talk_mamma() -> void:
	match step():
		STEP.START, STEP.BANANAS, STEP.RACE:
			say("Mamma Manka", ["Hei kultaseni! Minä olen Mamma Manka.", "Minun vauvani Pikku-Uu kiipeilee aina jossain.", "Kiki järjestää kisoja radan vieressä. Käy katsomassa!"])
		STEP.BABY:
			if carrying():
				# The story moves on at once, so that it is saved together with the prize.
				Game.extra[key] = STEP.DONE
				Game.extra.erase("jungle_baby")
				Game.coins += COINS
				var lines := ["Pikku-Uu! Siinähän sinä olet! Kiitos, kiitos!", "Voi, hän ei halua päästää sinusta irti.",
						"Pikku-Uu saa lähteä seikkailemaan sinun kanssasi. Pidä hänestä hyvää huolta!"]
				Game.add("monkey_pal")
				say("Mamma Manka", lines, _thanks)
			else:
				say("Mamma Manka", ["Voi voi! Pikku-Uu kiipesi vanhan temppelin huipulle.", "Nyt hän ei uskalla tulla alas. Haetko hänet?",
						"Kiipeä temppelin isoja portaita ylös!"])
		_:
			say("Mamma Manka", ["Miten Pikku-Uu voi? Onko hän ollut kiltti?", "Tulkaa käymään useasti, kultaseni!"])


func _thanks() -> void:
	go_to(STEP.DONE)
	Sfx.play("catch")
	player().girl.celebrate()
	Game.toast.emit("Pikku-Uu tuli mukaan! Sait myös %d kolikkoa." % COINS)


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Viidakko", [["Juttele Kikin kanssa radan luona", false]]]
		STEP.BANANAS:
			var have := mini(bananas(), WANTED)
			return ["Banaanijahti", [["Aja radalla ja kerää banaaneja %d/%d" % [have, WANTED], have >= WANTED], ["Juttele Kikin kanssa", false]]]
		STEP.RACE:
			return ["Apinakisa", [["Voita apinat crossikisassa", false]]]
		STEP.BABY:
			return ["Pikku-Uu", [["Hae Pikku-Uu temppelin huipulta", carrying()], ["Vie Pikku-Uu Mamma Mankalle", false]]]
	return []


func refresh() -> void:
	if _kiki == null:
		return
	var s := step()
	_kiki.set_mark("!" if s == STEP.START or (s == STEP.BANANAS and bananas() >= WANTED) else ("?" if s in [STEP.BANANAS, STEP.RACE] else ""))
	_mamma.set_mark("!" if s == STEP.BABY else "")
	_baby.visible = s < STEP.BABY or (s == STEP.BABY and not carrying())
	_carried.visible = carrying()
	# It sits behind whatever she has on her back already.
	_carried.position.z = 0.36 if Game.wearing.has("pack") else 0.2


# ------------------------------------------------------------ bananas

func _banana() -> void:
	if step() != STEP.BANANAS or bananas() >= WANTED:
		return
	Game.extra["jungle_bananas"] = bananas() + 1
	if bananas() >= WANTED:
		# Picked from the rover they count as a ride too: Kiki gives her bike for that.
		Game.extra["bike_rides"] = maxi(1, int(Game.extra.get("bike_rides", 0)))
	Game.save_game()
	Game.changed.emit()
	if bananas() >= WANTED:
		Sfx.play("catch")
		hud().show_race("")
		hud().show_big("%d banaania!" % WANTED)
		Game.toast.emit("Hienoa! Aja lähtöportille ja juttele Kikin kanssa.")
	else:
		hud().show_race("Banaanit %d/%d" % [bananas(), WANTED])


# ------------------------------------------------------------ the race

## She has come home from a race (monkey_riders.gd tells). What she has won is
## hers at once; what Kiki says about it waits until she is off the bike.
func race_over(place: int) -> void:
	if step() == STEP.RACE and place == 1:
		Game.extra[key] = STEP.BABY
		Game.coins += COINS
		Game.add("bike_helmet")
	elif step() >= STEP.BABY:
		Game.coins += RACE_COINS[mini(place, RACE_COINS.size()) - 1]
	Game.save_game()
	Game.changed.emit()


func tell_result(place: int) -> void:
	if step() == STEP.RACE:
		say("Kiki", ["Hieno ajo! Sinä olit %d. maalissa." % place, "Ensi kerralla voitat! Juttele minulle, niin kisataan uudestaan."])
	elif step() == STEP.BABY and not Game.extra.get("jungle_told", false):
		Game.extra["jungle_told"] = true
		say("Kiki", ["Uu-uu-aa! Sinä voitit!", "Palkinto on kisakypärä, jossa on kissankorvat!", "Mutta voi ei! Pikku-Uu on kiivennyt vanhan temppelin huipulle.",
				"Haetko vauvan alas ja viet hänet Mamma Mankalle?"],
				func() -> void:
					Sfx.play("catch")
					player().girl.celebrate()
					Game.toast.emit("Sait kisakypärän ja %d kolikkoa!" % COINS)
					go_to(step()))
	else:
		var coins: int = RACE_COINS[mini(place, RACE_COINS.size()) - 1]
		Game.toast.emit("Voitit kisan! Sait %d kolikkoa." % coins if place == 1 else "Hieno kisa! Olit %d. ja sait %s." % [place, "1 kolikon" if coins == 1 else "%d kolikkoa" % coins])


# ------------------------------------------------------------ the baby

func _process(delta: float) -> void:
	if step() == STEP.BANANAS and bananas() < WANTED and not world.bike.is_ridden() and world.space.vehicle() == null and bananas() > 0 and not world.track.racing():
		hud().show_race("")
	if step() != STEP.BABY or carrying() or not on_foot():
		return
	var near := away(_baby.global_position)
	_baby.watching = near < 9.0
	_baby.watch_point = player().global_position + player().global_position.normalized() * 0.7
	_call -= delta
	if _call <= 0.0:
		_call = randf_range(3.0, 5.0)
		if near < 40.0:
			_baby.say("Uu-uu!" if near > 8.0 else "Uu! Auta!", 1.8)
			Sfx.play("monkey", -8.0 - near * 0.25, randf_range(1.5, 1.8))
	if near < TOUCH:
		Game.extra["jungle_baby"] = true
		Sfx.play("catch")
		Sfx.play("monkey", -4.0, 1.7)
		player().girl.celebrate()
		Game.save_game()
		Game.changed.emit()
		Game.toast.emit("Pikku-Uu hyppäsi selkääsi! Vie hänet Mamma Mankalle.")


# ------------------------------------------------------------ the signs

func _exit_tree() -> void:
	super()
	if is_instance_valid(_carried) and not is_ancestor_of(_carried):
		_carried.queue_free()


func way() -> Dictionary:
	if not on_foot() or world.bike.is_ridden():
		return {}
	match step():
		STEP.START, STEP.RACE:
			return _sign(_kiki.global_position, 2.4, "Kiki", 7.0)
		STEP.BANANAS:
			if bananas() >= WANTED:
				return _sign(_kiki.global_position, 2.4, "Kiki", 7.0)
			if world.space.vehicle() != null:
				return {}  # (she can pick them on her own bike too)
			return _sign(world.bike.global_position, 1.7, "Crossipyörä", 4.0)
		STEP.BABY:
			if carrying():
				return _sign(_mamma.global_position, 2.6, "Mamma Manka", 6.0)
			return _sign(_baby.global_position, 1.6, "Pikku-Uu", 3.0)
	return {}


func _sign(at: Vector3, high: float, text: String, until: float) -> Dictionary:
	if away(at) < until:
		return {}
	return {"point": at + at.normalized() * high, "text": text, "color": Color("ffe14d"), "on_ground": true}
