extends "res://scripts/planet_quest.gd"
## The story of the ringed planet, in two parts.
##
## First the sled race: Lumi the cat starts the clock, and on the ring the girl
## jumps from ramps through hoops (they are in sled_hill.gd). She has to get
## through WANTED of them before the time is up, and may go round as often as
## she likes meanwhile. After every try that fails there is more time.
##
## The prize is the snow cannon. With it she cools the overheated machine of
## the sled factory (sled_factory.gd), where Viima the penguin is in charge.
## Afterwards she can race again for fun, against her own best time.

const Critter := preload("res://scripts/critter.gd")
const SledFactory := preload("res://scripts/sled_factory.gd")

enum STEP { START, RACE, FACTORY, DONE }

const VIIMA_LOCAL := Vector3(0.5, 0.0, -5.4)
## How many hoops she needs, in how many seconds, and how much longer she gets each new time.
const WANTED := 6
const SECONDS := 60.0
const EXTRA := 15.0
## How many snowballs the machine needs.
const SNOWBALLS := 8
const COINS := 30
const RACE_COINS := 5

var factory: SledFactory
## True while the clock is running.
var racing := false
var hoops := 0
var left := 0.0

var _lumi: StoryCat
var _viima: StoryCat
var _armed := false     # the next ride is a race, though the story is past it
var _was_mode := 0
var _counted := 0
var _won := false
var _lost := false
var _until_down := -1.0


func _init() -> void:
	key = "race"


func _ready() -> void:
	_lumi = add_friend("Lumi", null, world.village(world.LUMI_AT), world.village(Vector2.ZERO), _talk_to_lumi, 0.85, "meow",
			{"fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.ROSE})
	factory = SledFactory.new()
	factory.name = "SledFactory"
	factory.world = world
	world.stand(factory, world.village(world.FACTORY_AT), world.village(Vector2(-2.0, 1.0)))
	factory.add_workers()
	factory.machine.hit.connect(_snowball)
	var boss := Critter.new()
	boss.species = "penguin"
	var spot: Vector3 = (factory.transform * VIIMA_LOCAL).normalized()
	_viima = add_friend("Viima", boss, spot, world.village(Vector2(-2.0, 1.0)), _talk_to_viima, 1.45)
	boss.scale = Vector3.ONE * 1.8
	SledFactory.helmet(boss)
	refresh.call_deferred()


func time_allowed() -> float:
	return SECONDS + EXTRA * mini(int(Game.extra.get("race_tries", 0)), 4)


func snowballs() -> int:
	return int(Game.extra.get("race_snow", 0))


# ------------------------------------------------------------ talking

func _talk_to_lumi() -> void:
	match step():
		STEP.START, STEP.RACE:
			say("Lumi", ["Miau! Tämä on loputon kelkkamäki!", "Nyt on kisa! Aja hyppyreihin ja lennä renkaiden läpi.",
					"Kun olet mennyt %d renkaan läpi ennen kuin aika loppuu, voitat!" % WANTED, "Hyppää kelkkaan, niin kello alkaa käydä."]
					if step() == STEP.START else
					["Aja hyppyreihin ja lennä renkaiden läpi!", "Tähdet näyttävät tien hyppyreille. Aikaa on %d sekuntia." % int(time_allowed())],
					func() -> void: go_to(STEP.RACE))
		_:
			var best := float(Game.extra.get("race_best", 0.0))
			var lines := ["Haluatko kisata uudestaan? Hyppää kelkkaan!"]
			if best > 0.0:
				lines.append("Paras aikasi on %d sekuntia." % ceili(best))
			if step() == STEP.FACTORY:
				lines.push_front("Viima odottaa lumitykkiä kelkkatehtaalla!")
			say("Lumi", lines, func() -> void: _armed = true)


func _talk_to_viima() -> void:
	match step():
		STEP.START, STEP.RACE:
			say("Viima", ["Voi voi! Minä olen Viima, tehtaan johtaja.", "Kone on aivan liian kuuma, ja kelkkatehdas seisoo!",
					"Lumitykki auttaisi. Sellaisen saa palkinnoksi, kun voittaa Lumin kelkkakisan!"])
		STEP.FACTORY:
			if snowballs() >= SNOWBALLS:
				_thank()
			else:
				say("Viima", ["Sinulla on lumitykki! Hienoa!", "Ammu lumipalloja kuumaan koneeseen, niin se jäähtyy.",
						"Valitse lumitykki L1- ja R1-napeilla, tähtää koneeseen ja ammu kolmiolla!"], func() -> void: _take_cannon())
		_:
			say("Viima", ["Kone hyrisee ja kelkkoja syntyy!", "Sinun kelkkasi on tehtaan nopein. Kiitos avusta!"])


func _thank() -> void:
	Game.extra[key] = STEP.DONE
	Game.extra["gold_sled"] = true
	world.sled._gold.visible = true  # she can see them on the waiting sled at once
	Game.coins += COINS
	say("Viima", ["Kone on taas viileä, ja tehdas toimii!", "Laitoimme sinun kelkkaasi kultaiset jalakset. Nyt se on vielä nopeampi!"],
			func() -> void:
				go_to(STEP.DONE)
				Sfx.play("catch")
				player().girl.celebrate()
				Game.toast.emit("Sait kultaisen kelkan ja %d kolikkoa!" % COINS))


func _take_cannon() -> void:
	var at := Game.bar_items().find("snow_cannon")
	if at >= 0:
		Game.bar_index = at
		Game.changed.emit()


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Rengasplaneetta", [["Juttele Lumin kanssa kelkan luona", false]]]
		STEP.RACE:
			return ["Kelkkakisa", [["Hyppää kelkkaan ja lennä %d renkaan läpi" % WANTED, false]]]
		STEP.FACTORY:
			var have := mini(snowballs(), SNOWBALLS)
			return ["Kelkkatehdas", [["Jäähdytä kone lumitykillä %d/%d" % [have, SNOWBALLS], have >= SNOWBALLS], ["Juttele Viiman kanssa", false]]]
	return []


func refresh() -> void:
	if _viima == null:
		return
	_lumi.set_mark("!" if step() == STEP.START else ("?" if step() == STEP.RACE else ""))
	_viima.set_mark("" if step() in [STEP.START, STEP.RACE, STEP.DONE] else ("!" if snowballs() >= SNOWBALLS else "?"))
	factory.machine.ready_to_cool = step() == STEP.FACTORY and snowballs() < SNOWBALLS
	factory.heat = 0.0 if step() == STEP.DONE else 1.0 - float(mini(snowballs(), SNOWBALLS)) / SNOWBALLS


# ------------------------------------------------------------ the race

func _physics_process(delta: float) -> void:
	var sled = world.sled
	if sled.hill == null:
		return
	if sled.mode != _was_mode:
		_was_mode = sled.mode
		if sled.mode == sled.Mode.GOING_UP:
			_counted = 4
			_won = false
			_lost = false
			_until_down = -1.0
		elif sled.mode == sled.Mode.SLEDDING and _race_is_on():
			_go()
		elif sled.mode == sled.Mode.GOING_DOWN:
			_stop_clock()
		elif sled.mode == sled.Mode.WAITING:
			_back_on_the_ground()
	if sled.mode == sled.Mode.GOING_UP and _race_is_on():
		# 3, 2, 1 while the balloon comes down onto the ring.
		var count := ceili(sled.UP_TIME - sled._clock)
		if count < _counted and count >= 1:
			_counted = count
			hud().show_big(str(count))
			Sfx.play("blip", 2.0, 0.9)
	if racing:
		left = maxf(0.0, left - delta)
		hud().show_race("Aika %d   ·   Renkaat %d/%d" % [ceili(left), mini(hoops, WANTED), WANTED], left < 10.0)
		if left <= 0.0:
			_time_is_up()
	if _until_down > 0.0:
		_until_down -= delta
		if _until_down <= 0.0 and sled.mode == sled.Mode.SLEDDING:
			sled._call_balloon()


func _race_is_on() -> bool:
	return step() == STEP.RACE or _armed


func _go() -> void:
	racing = true
	hoops = 0
	left = time_allowed()
	hud().show_big("NYT!")
	Sfx.play("go", 2.0)


func _stop_clock() -> void:
	racing = false
	hud().show_race("")


## She has flown through a hoop (sled_hill.gd tells).
func through_hoop() -> void:
	if not racing:
		return
	hoops += 1
	if hoops >= WANTED:
		_win()
	else:
		hud().show_big("%d" % hoops)


func _win() -> void:
	var time := time_allowed() - left
	_stop_clock()
	_won = true
	_armed = false
	_until_down = 3.0
	hud().show_big("VOITTO!")
	Sfx.play("catch", 2.0)
	var best := float(Game.extra.get("race_best", 0.0))
	if best <= 0.0 or time < best:
		Game.extra["race_best"] = time
	if step() == STEP.RACE:
		# The prize is hers at once, even if the game is closed on the way down.
		Game.extra[key] = STEP.FACTORY
		Game.add("snow_cannon")
	else:
		Game.coins += RACE_COINS
	Game.save_game()
	Game.changed.emit()


func _time_is_up() -> void:
	_stop_clock()
	_lost = true
	_until_down = 2.0
	Game.extra["race_tries"] = int(Game.extra.get("race_tries", 0)) + 1
	Game.save_game()
	hud().show_big("Aika loppui")
	Sfx.play("close")


func _back_on_the_ground() -> void:
	if _won:
		_won = false
		if step() == STEP.FACTORY and not Game.extra.get("race_shown", false):
			Game.extra["race_shown"] = true
			say("Lumi", ["Miau! Sinä voitit!", "Tässä on palkinto: lumitykki! Se ampuu lumipalloja.",
					"Viima-pingviini tarvitsee sitä kelkkatehtaalla. Siellä on kone, joka on aivan liian kuuma!"],
					func() -> void:
						_take_cannon()
						player().girl.celebrate()
						Sfx.play("catch")
						Game.toast.emit("Sait lumitykin!")
						go_to(step()))
		else:
			Game.toast.emit("Hieno kisa! Sait %d kolikkoa." % RACE_COINS)
	elif _lost:
		_lost = false
		_armed = false
		var more := int(Game.extra.get("race_tries", 0)) <= 4  # after that time_allowed() does not grow
		say("Lumi", ["Melkein! Pääsit %d renkaan läpi." % hoops if hoops > 0 else "Aika loppui kesken!",
				("Ensi kerralla saat lisää aikaa." if more else "Seuraa tähtiä, ne vievät hyppyreille!") + " Hyppää kelkkaan ja yritä uudestaan!"]
				if step() == STEP.RACE else ["Melkein! Juttele minulle, jos haluat yrittää uudestaan."])


# ------------------------------------------------------------ the machine

func _snowball(_point: Vector3) -> void:
	if step() != STEP.FACTORY or snowballs() >= SNOWBALLS:
		return
	Game.extra["race_snow"] = snowballs() + 1
	factory.hiss()
	if snowballs() >= SNOWBALLS:
		Sfx.play("catch")
		Game.toast.emit("Kone jäähtyi! Tehdas käynnistyy taas!")
	else:
		Game.toast.emit("Tsssh! Kone viilenee.  %d/%d" % [snowballs(), SNOWBALLS])
	Game.save_game()
	Game.changed.emit()


# ------------------------------------------------------------ the sign

## To the sled and Lumi, and then to the factory, once she has the snow cannon.
func way() -> Dictionary:
	if not on_foot() or world.space.sled != null:
		return {}
	if step() in [STEP.START, STEP.RACE]:
		return world.sled.way()
	if step() != STEP.FACTORY:
		return {}
	if snowballs() >= SNOWBALLS:
		if away(_viima.global_position) < 5.0:
			return {}
		return {"point": _viima.global_position + _viima.global_position.normalized() * 1.9, "text": "Viima", "color": Pal.YELLOW[0], "on_ground": true}
	var at: Vector3 = factory.machine.global_position
	return {"point": at + at.normalized() * 2.6, "text": "Kuuma kone", "color": Color("ff6a3a"), "on_ground": true} if away(at) > 6.0 else {}
