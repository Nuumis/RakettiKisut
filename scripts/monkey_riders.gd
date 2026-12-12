extends Node3D
## The monkeys on their dirt bikes. They ride round and round the jungle track
## just for fun, and race against her when she talks to Kiki (jungle_quest.gd).
##
## A race: everybody stands behind the line, 3 - 2 - 1, and then LAPS times
## round. The monkeys wait a little for her if they get far ahead, and after
## every race that she does not win they ride a little slower.
##
## bike_track.gd makes this and sets `world` and `track`. Where a monkey is, is
## written the same way as for her bike: metres along the track, metres aside,
## and metres above the smooth ball of the planet.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Monkey := preload("res://scripts/monkey.gd")

enum Race { OFF, COUNTING, ON, OVER }

## Each monkey: [its name, coat, the paint of its bike, how fast it rides just for fun, and in a race].
const MONKEYS := [
	["Kiki", 2, [Pal.LEAF, Pal.YELLOW], 12.5, 15.4],
	["Taavi", 0, [Pal.DENIM, Pal.WHITE], 11.0, 14.9],
	["Nasu", 4, [Pal.PLUM, Pal.PINK], 9.5, 14.4],
	["Pomppu", 3, [Pal.GINGER, Pal.CREAM], 10.2, 13.9],
]
const LAPS := 2
const COUNT := 3.2
## Where everybody stands before a race: [metres behind the line, aside]. She is in the middle in front.
const HER_PLACE := [4.0, 0.0]
const GRID := [[4.0, -2.7], [4.0, 2.7], [8.5, -1.5], [8.5, 1.5]]
## How much slower they ride after each race she has not won, and how many times.
const KINDER := 0.6
const KINDEST := 5
const GRAVITY := 15.0
const CHEERS := ["Uu-uu-aa!", "Juhuu!", "Viuuu!", "Banaani!", "Jee!"]
const BUMPS := ["Hei!", "Hups!", "Hihii!", "Uups!"]
const PASSED := ["Odota!", "Vau, olet nopea!", "Uu-aa, hieno ajo!", "Saan sinut kiinni!"]

var world
var track

## {name, node, monkey, model, at, aside, lift, rise, air, speed, lane, phase, push, rest, gone, done}
var riders: Array[Dictionary] = []
var state := Race.OFF
## Where she came in the last race: 1 for a win. 0 if she did not finish.
var her_place := 0

var _clock := 0.0
var _counted := 4
var _laps := 0
var _finished := 0   # how many monkeys are home already
var _tell := false   # the race is over, and she has not heard the result yet
var _time := 0.0
var _her_place := Vector2(-1.0, 0.0)
var _hud_node: Node


func _ready() -> void:
	# (Here, and not at the top, as each of the two scripts needs the other.)
	var bikes: GDScript = load("res://scripts/dirt_bike.gd")
	for i in MONKEYS.size():
		var look: Array = MONKEYS[i]
		var node := Node3D.new()
		add_child(node)
		var model: Node3D = bikes.model(look[2][0], look[2][1])
		node.add_child(model)
		var monkey := Monkey.new()
		monkey.coat = look[1]
		monkey.pose = "ride"
		monkey.position = Vector3(0.0, 0.64, 0.16)
		monkey.scale = Vector3.ONE * 1.12
		node.add_child(monkey)
		Build.no_shadows(monkey)
		var rider := {"name": look[0], "node": node, "model": model, "monkey": monkey, "at": track.length * (i + 0.6) / MONKEYS.size(),
				"aside": -2.4 + i * 1.6, "lift": 0.0, "rise": 0.0, "air": 0.0, "speed": look[3], "lane": -2.4 + i * 1.6,
				"phase": i * 1.7, "push": 0.0, "rest": 0.0, "gone": 0.0, "done": false, "rolled": 0.0}
		rider["lift"] = track.height(rider["at"], rider["aside"])
		riders.append(rider)
		_lay_down(rider, 1.0)


func _hud() -> Node:
	if not is_instance_valid(_hud_node):
		_hud_node = get_tree().root.find_child("Hud", true, false)
	return _hud_node


# ------------------------------------------------------------ the race

func counting() -> bool:
	return state == Race.COUNTING


func racing() -> bool:
	return state == Race.COUNTING or state == Race.ON


## How many races she has not won, as far as it makes the monkeys slower.
func _kindness() -> float:
	return KINDER * mini(int(Game.extra.get("jungle_lost", 0)), KINDEST)


## Everybody to the starting line, her too.
func start_race() -> void:
	var bike = track.bike
	if state != Race.OFF or bike.is_ridden():
		return
	bike.go_home()
	state = Race.COUNTING
	_clock = 0.0
	_counted = 4
	_laps = 0
	_finished = 0
	_tell = false
	her_place = 0
	for i in riders.size():
		var rider := riders[i]
		rider["at"] = track.wrap_at(-float(GRID[i][0]))
		rider["aside"] = float(GRID[i][1])
		rider["lane"] = float(GRID[i][1])
		rider["gone"] = -float(GRID[i][0])
		rider["lift"] = track.height(rider["at"], rider["aside"])
		rider["rise"] = 0.0
		rider["air"] = 0.0
		rider["speed"] = 0.0
		rider["push"] = 0.0
		rider["done"] = false
		_lay_down(rider, 1.0)
	track.restore()
	bike.mount(world.player, track.wrap_at(-float(HER_PLACE[0])), float(HER_PLACE[1]))


func _count_down(delta: float) -> void:
	_clock += delta
	var left := ceili(COUNT - _clock)
	if left < _counted and left >= 1:
		_counted = left
		_hud().show_big(str(left))
		Sfx.play("blip", 2.0, 0.9)
	if _clock >= COUNT:
		state = Race.ON
		_hud().show_big("NYT!")
		Sfx.play("go", 2.0)


## How far she has come since the line, in metres.
func _her_way() -> float:
	return track.bike.travelled - float(HER_PLACE[0])


## Which place she holds just now.
func place_now() -> int:
	var place := 1
	for rider in riders:
		if rider["done"] or rider["gone"] > _her_way():
			place += 1
	return place


## She has come round once more (the bike tells).
func round_done() -> void:
	if state != Race.ON:
		return
	_laps += 1
	if _laps < LAPS:
		_hud().show_big("Viimeinen kierros!" if _laps == LAPS - 1 else "Kierros %d" % (_laps + 1))
		Sfx.play("chime")
		return
	her_place = _finished + 1
	state = Race.OVER
	_tell = true
	_hud().show_race("")
	_hud().show_big("VOITTO!" if her_place == 1 else "Maali! Sija %d" % her_place)
	Sfx.play("catch" if her_place == 1 else "chime", 2.0)
	if her_place > 1:
		Game.extra["jungle_lost"] = int(Game.extra.get("jungle_lost", 0)) + 1
	for rider in riders:
		rider["monkey"].cheer()
	if world.quest != null:
		# The prize is hers at once, even if the game is closed before she is off the bike.
		world.quest.race_over(her_place)
	track.bike.stop()


## She stopped in the middle of a race.
func _gave_up() -> void:
	state = Race.OFF
	_hud().show_race("")
	Game.toast.emit("Kisa jäi kesken. Juttele Kikille, niin pääset uudestaan!")


## She is off the bike again.
func got_off() -> void:
	if racing():
		# (Not before: rolling over the line while she brakes still counts.)
		_gave_up()
	if state == Race.OVER:
		state = Race.OFF
	if _tell:
		_tell = false
		if world.quest != null:
			world.quest.tell_result(her_place)


# ------------------------------------------------------------ riding

func _physics_process(delta: float) -> void:
	_time += delta
	if state == Race.COUNTING:
		_count_down(delta)
	if state == Race.ON:
		_hud().show_race("Sija %d/%d   ·   Kierros %d/%d" % [place_now(), riders.size() + 1, mini(_laps + 1, LAPS), LAPS])
	_her_place = _find_her()
	for rider in riders:
		_ride(rider, delta)
		if state == Race.ON and not rider["done"] and rider["gone"] >= track.length * LAPS:
			rider["done"] = true
			_finished += 1


func _ride(rider: Dictionary, delta: float) -> void:
	var i := riders.find(rider)
	var look: Array = MONKEYS[i]
	rider["rest"] = maxf(0.0, rider["rest"] - delta)
	rider["push"] = move_toward(rider["push"], 0.0, 4.0 * delta)
	var want: float = look[3]
	if state == Race.COUNTING:
		want = 0.0
	elif state == Race.ON:
		want = look[4] - _kindness()
		# Far ahead of her it takes it easy; far behind it hurries a little.
		var lead: float = rider["gone"] - _her_way()
		want -= clampf((lead - 6.0) * 0.1, 0.0, 3.2)
		want += clampf((-lead - 12.0) * 0.08, 0.0, 1.6)
	var on_ground: bool = rider["air"] < 0.1
	if on_ground:
		rider["speed"] = move_toward(rider["speed"], want + rider["push"], (9.0 if state != Race.COUNTING else 60.0) * delta)
	var at_was: float = rider["at"]
	var ground_was: float = track.height(at_was, rider["aside"])
	rider["at"] = track.wrap_at(at_was + rider["speed"] * delta)
	rider["gone"] += rider["speed"] * delta
	var goal := _goal_for(rider)
	var aside_was: float = rider["aside"]
	if state != Race.COUNTING:
		rider["aside"] = clampf(move_toward(aside_was, lerpf(aside_was, goal, 1.0 - exp(-1.8 * delta)), 4.5 * delta), -track.HALF + 0.4, track.HALF - 0.4)
	var ground: float = track.height(rider["at"], rider["aside"])
	rider["rise"] -= GRAVITY * delta
	rider["lift"] += rider["rise"] * delta
	if rider["lift"] <= ground:
		if rider["air"] > 0.5 and _near_her(rider, 30.0):
			track.puff(rider["node"].global_position, 0.8)
		rider["lift"] = ground
		rider["rise"] = clampf((ground - ground_was) / maxf(delta, 0.0001), -12.0, 8.0)
		rider["air"] = 0.0
	else:
		if rider["air"] < 0.35 and rider["air"] + delta >= 0.35 and _near_her(rider, 30.0) and randf() < 0.5:
			rider["monkey"].say(CHEERS.pick_random())
			Sfx.play("monkey", -10.0, randf_range(0.9, 1.2))
		rider["air"] += delta
	rider["side"] = (rider["aside"] - aside_was) / maxf(delta, 0.0001)
	_lay_down(rider, 1.0 - exp(-12.0 * delta))


func _near_her(rider: Dictionary, metres: float) -> bool:
	return rider["node"].global_position.distance_to(world.player.global_position) < metres


## Where across the track it wants to be: in its own lane, round the mud, round the others and round her.
func _goal_for(rider: Dictionary) -> float:
	var goal: float = rider["lane"] + sin(_time * 0.5 + rider["phase"]) * 1.1
	for mud in track.MUDS:
		var away: float = track.ahead(rider["at"], mud[0])
		if away > -2.0 and away < 16.0 and absf(goal - mud[1]) < mud[2] + 0.6:
			goal = mud[1] + (mud[2] + 0.7) * (-1.0 if mud[1] > 0.0 else 1.0)
	for other in riders:
		if other != rider and absf(track.ahead(rider["at"], other["at"])) < 2.6 and absf(rider["aside"] - other["aside"]) < 1.1:
			goal += 1.6 if rider["aside"] > other["aside"] or (rider["aside"] == other["aside"] and rider["phase"] > other["phase"]) else -1.6
	if _her_place.x >= 0.0:
		var to_her: float = track.ahead(rider["at"], _her_place.x)
		# On her bike she keeps up; on her feet she is there in no time.
		if to_her > -1.0 and to_her < (6.0 if track.bike.is_ridden() else 16.0) and absf(rider["aside"] - _her_place.y) < 1.3:
			var edge := 1.6 if rider["aside"] >= _her_place.y else -1.6
			if absf(_her_place.y + edge) > track.HALF - 0.4:
				edge = -edge  # no room on that side
			goal = _her_place.y + edge
	return goal


## Where she is on the track, riding or on her feet. (-1, 0) when she is not on it.
func _find_her() -> Vector2:
	if track.bike.is_ridden():
		return track.bike.place()
	if not world.can_process() or world.player.riding:
		return Vector2(-1.0, 0.0)
	var dir: Vector3 = world.player.global_position.normalized()
	var place: Vector2 = track.nearest(dir) if track.roughly(dir) < track.HALF + 1.0 else Vector2(-1.0, 0.0)
	return place if absf(place.y) < track.HALF else Vector2(-1.0, 0.0)


## Stands its bike where its numbers say, and turns its wheels.
func _lay_down(rider: Dictionary, part: float) -> void:
	var at: float = rider["at"]
	var aside: float = rider["aside"]
	var here: Vector3 = track.place(at, aside)
	var in_air: bool = rider["air"] >= 0.1
	var up: Vector3 = here if in_air else track.normal(at, aside)
	var sideways := clampf(rider.get("side", 0.0), -4.0, 4.0)
	var way: Vector3 = track.forward(at) * maxf(rider["speed"], 4.0) + track.side(at) * sideways
	if in_air:
		way += here * clampf(rider["rise"], -6.0, 7.0) * 0.75
	var ahead := way.normalized() if in_air else (way - up * way.dot(up)).normalized()
	up = (up - ahead * up.dot(ahead)).normalized()
	var lean: float = clampf(sideways * 0.06 + track.bend(at) * rider["speed"] * rider["speed"] * 0.04, -0.5, 0.5)
	up = up.rotated(ahead, lean)
	var node: Node3D = rider["node"]
	node.transform = Transform3D(node.basis.orthonormalized().slerp(Basis.looking_at(ahead, up), part), here * (world.planet.ground_radius + rider["lift"]))
	rider["monkey"].lean = lean
	rider["rolled"] += rider["speed"] * get_physics_process_delta_time() / 0.27
	for k in 2:
		(rider["model"].get_node("Wheel%d" % k) as Node3D).rotation.x = -rider["rolled"]


## She rides here, `lift` metres above the track: a soft bump if a monkey is in the way.
func meet(at: float, aside: float, lift: float) -> void:
	if state == Race.COUNTING:
		return
	for rider in riders:
		var away: float = track.ahead(at, rider["at"])
		# Passing one of them.
		if state == Race.ON and rider.get("was", 0.0) > 0.0 and away <= 0.0 and away > -3.0 and rider["rest"] <= 0.0:
			rider["rest"] = 3.0
			rider["monkey"].say(PASSED.pick_random())
			Sfx.play("monkey", -8.0, randf_range(0.9, 1.15))
		rider["was"] = away
		if rider["rest"] > 2.0 or lift > 0.9 or rider["air"] > 0.25:
			continue
		if absf(away) < 1.5 and absf(aside - rider["aside"]) < 0.85:
			rider["rest"] = 3.0
			rider["push"] = 4.0 if away > 0.0 else 0.0
			rider["lane"] = clampf(rider["aside"] + (1.9 if rider["aside"] > aside else -1.9), -3.2, 3.2)
			rider["monkey"].say(BUMPS.pick_random())
			Sfx.play("monkey", -6.0, randf_range(1.0, 1.25))
			if away > 0.0:
				track.bike.bump(0.88)  # (one that comes from behind does not slow her down)
