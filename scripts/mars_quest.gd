extends "res://scripts/planet_quest.gd"
## The two stories of Mars, one after the other.
##
## The wheels: Bipsu the mechanic has a rover whose four wheels have rolled
## away. One lies in the big crater, one under the rock arch and one on top of
## the rock tower, up where one gets by hopping, since on Mars she jumps high.
## The kitten Pikku-Piip has run off with the fourth, and plays hide and seek
## with her. When all are back she gets the remote control of the rover, which
## comes to her on any planet (rover.gd).
##
## The glowing stones: it is dark in Verso's greenhouse. Five glowing stones
## have fallen from the sky, each into its crater. With all of them the plants
## wake up (greenhouse.gd), and she gets a necklace with a Mars stone.

const Critter := preload("res://scripts/critter.gd")
const Planet := preload("res://scripts/planet.gd")
const Rover := preload("res://scripts/rover.gd")
const Greenhouse := preload("res://scripts/greenhouse.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")

enum STEP { START, WHEELS, VERSO, STONES, DONE }

## In metres from the landing place.
const ROVER_AT := Vector2(11.0, -6.8)
const BIPSU_AT := Vector2(9.1, -8.6)
const PIIP_AT := Vector2(12.2, -4.6)
const VERSO_AT := Vector2(2.9, -13.4)
## Where Pikku-Piip hides with the wheel, one place after the other. It sits
## behind a rock there, on the side away from the village.
const HIDING := [Vector2(-21.0, 23.0), Vector2(-31.0, 29.0), Vector2(-17.0, 35.0)]

const WHEELS := 4
const PIIPS_WHEEL := 3
const STONES := 5
const COINS := 30
## A wheel or a stone is picked up by coming this near, in metres.
const TOUCH := 1.9
const STONE_TOUCH := 2.8
## It is found by coming this near, which takes going round the rock.
const FOUND_PIIP := 2.4
## How fast the kitten runs to its next hiding place.
const RUN := 7.0

var _bipsu: StoryCat
var _verso: StoryCat
var _piip: WalkingCat
var _piip_dir := Vector3.UP
var _piip_facing := Vector3.FORWARD
var _running := false
var _piip_wheel: Node3D
var _rover: Node3D
var _blocks: Node3D
var _wheels: Array[Dictionary] = []  # {node, at}
var _stones: Array[Dictionary] = []
var _time := 0.0
var _giggle := 3.0
var _waking := false  # the show in the greenhouse is about to begin
var _handing_over := false  # Bipsu is telling about the rover she gets
var _in_the_way: Array = []  # what the kitten runs round: [where, how far from its middle]


func _init() -> void:
	key = "mars"


func _ready() -> void:
	var hub: Vector3 = world.village(Vector2.ZERO)
	_bipsu = add_friend("Bipsu", null, world.village(BIPSU_AT), hub, _talk_bipsu, 1.0, "meow", _coat(0))
	_bipsu.scale = Vector3.ONE * 1.4
	_verso = add_friend("Verso", null, world.village(VERSO_AT), hub, _talk_verso, 1.0, "meow", _coat(1))
	_verso.scale = Vector3.ONE * 1.4
	_build_rover()
	_hide_wheels()
	_hide_stones()
	_piip = WalkingCat.new()
	_piip.voice = "Pikku-Piip"
	_piip.build = "kitten"
	for part in _coat(3):
		_piip.set(part, _coat(3)[part])
	_piip.scale = Vector3.ONE * 1.1
	add_child(_piip)
	_piip_wheel = Rover.wheel()
	_piip_wheel.scale = Vector3.ONE * 0.8
	add_child(_piip_wheel)
	_put_piip(_piips_place())
	refresh.call_deferred()


func _coat(number: int) -> Dictionary:
	var look: Array = world.COATS[number]
	return {"fur": look[0], "belly": look[1], "feelers": true, "feeler_glow": look[2]}


# ------------------------------------------------------------ what is saved

func _list(what: String) -> Array:
	var list = Game.extra.get(what, [])
	return list.map(func(n: Variant) -> int: return int(n)) if typeof(list) == TYPE_ARRAY else []


func wheels() -> Array:
	return _list("mars_wheels")


func stones() -> Array:
	return _list("mars_stones")


## How many times she has found the kitten.
func hides() -> int:
	return int(Game.extra.get("mars_hides", 0))


# ------------------------------------------------------------ talking

func _talk_bipsu() -> void:
	match step():
		STEP.START:
			say("Bipsu", ["Miau-piip! Minä olen Bipsu, Marsin mekaanikko.", "Voi ei! Mönkijästäni irtosi kaikki neljä rengasta.",
					"Ne vierivät ympäri Marsia! Löydätkö ne?", "Täällä hypätään tosi korkealle. Kokeile!"],
					_run_off)
		STEP.WHEELS:
			var have := wheels().size()
			if have >= WHEELS:
				# The story moves on at once, so that it is saved together with the prize.
				_handing_over = true
				Game.extra[key] = STEP.VERSO
				Game.add("rover_remote")
				say("Bipsu", ["Kaikki neljä rengasta! Miau-piip, kiitos!", "Nyt mönkijä kulkee taas. Saat sen kaukosäätimen!",
						"Valitse kaukosäädin L1- ja R1-napeilla ja paina kolmiota.", "Silloin mönkijä tulee luoksesi, joka planeetalla!"], _give_rover)
			elif have == 0:
				say("Bipsu", ["Yksi rengas vieri isoon kraateriin ja yksi kivikaaren alle.", "Yksi jäi korkean kivitornin päälle. Hypi kiveltä kivelle!",
						"Ja neljäs on Pikku-Piipillä. Se leikkii piilosta!"])
			else:
				say("Bipsu", ["Hienoa! Sinulla on %d %s." % [have, "rengas" if have == 1 else "rengasta"],
						"Yksi rengas on Pikku-Piipillä. Se leikkii piilosta!" if not wheels().has(PIIPS_WHEEL)
						else ("Seuraa nuolta, niin löydät loputkin!" if have < WHEELS - 1 else "Seuraa nuolta, niin löydät viimeisenkin!")],
						show_way if wheels().has(PIIPS_WHEEL) else Callable())
		STEP.VERSO, STEP.STONES:
			say("Bipsu", ["Miten mönkijä kulkee?", "Se osaa hypätä, ja se kelluu vedessä!"])
		_:
			say("Bipsu", ["Miau-piip! Mönkijä on sinun.", "Valitse kaukosäädin ja paina kolmiota, niin se tulee!"])


## Pikku-Piip was standing there listening. Now it runs off with a wheel.
func _run_off() -> void:
	_running = true
	go_to(STEP.WHEELS)


func _give_rover() -> void:
	_handing_over = false
	go_to(STEP.VERSO)
	Sfx.play("catch")
	player().girl.celebrate()
	var rover = world.space.rover
	var dir: Vector3 = world.village(ROVER_AT)
	rover.arrive(dir, world.village(Vector2.ZERO) - dir, 0.0)
	var at := Game.bar_items().find("rover_remote")
	if at >= 0:
		Game.bar_index = at
		Game.changed.emit()
	Game.toast.emit("Sait mönkijän! Hyppää kyytiin.")


func _talk_verso() -> void:
	match step():
		STEP.START, STEP.WHEELS:
			say("Verso", ["Miau-piip... Kasvihuoneessani on ihan pimeää.", "Auta ensin Bipsua, sitten kerron lisää!"])
		STEP.VERSO:
			say("Verso", ["Miau-piip! Minä olen Verso, Marsin puutarhuri.", "Kasvihuoneessani on pimeää, ja kasvit nukkuvat.",
					"Taivaalta putosi viisi hohtokiveä, jokainen omaan kraateriinsa.", "Haetko ne? Mönkijällä se käy nopeasti!"],
					func() -> void: go_to(STEP.STONES))
		STEP.STONES:
			var have := stones().size()
			if have >= STONES:
				_waking = true
				Game.extra[key] = STEP.DONE
				Game.coins += COINS
				Game.add("necklace_mars")
				say("Verso", ["Viisi hohtokiveä! Oi, miten ne loistavat!", "Katso, mitä nyt tapahtuu..."], _wake_plants)
			else:
				say("Verso", ["Sinulla on %s. Tarvitsen viisi." % ("1 hohtokivi" if have == 1 else "%d hohtokiveä" % have),
						"Katso kraaterien pohjalta! Osa on Marsin pimeällä puolella."])
		_:
			say("Verso", ["Kasvit heräsivät, ja Marsin mansikat kypsyvät!", "Kiitos sinulle. Tule katsomaan sisälle!"])


func _wake_plants() -> void:
	world.greenhouse.set_awake(true, false)
	_waking = false
	go_to(STEP.DONE)
	Sfx.play("sparkle")
	world.rig.look_toward(world.greenhouse.heart())
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree():
		return
	Sfx.play("catch")
	player().girl.celebrate()
	Game.toast.emit("Sait hohtavan Mars-korun ja %d kolikkoa!" % COINS)


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Mars", [["Juttele Bipsun kanssa", false]]]
		STEP.WHEELS:
			var have := wheels().size()
			return ["Mönkijän renkaat", [["Renkaat %d/%d" % [have, WHEELS], have >= WHEELS], ["Vie renkaat Bipsulle", false]]]
		STEP.VERSO:
			return ["Mars", [["Juttele Verson kanssa kasvihuoneella", false]]]
		STEP.STONES:
			var have := stones().size()
			return ["Verson kasvihuone", [["Hohtokivet %d/%d" % [have, STONES], have >= STONES], ["Vie hohtokivet Versolle", false]]]
	return []


func refresh() -> void:
	if _bipsu == null:
		return
	var s := step()
	if world.greenhouse.awake != (s >= STEP.DONE) and not _waking:
		world.greenhouse.set_awake(s >= STEP.DONE, true)
	var got := wheels()
	var have := stones()
	_bipsu.set_mark("!" if s == STEP.START or (s == STEP.WHEELS and got.size() >= WHEELS) else ("?" if s == STEP.WHEELS else ""))
	_verso.set_mark("!" if s == STEP.VERSO or (s == STEP.STONES and have.size() >= STONES) else ("?" if s == STEP.STONES else ""))
	# In the workshop: the rover on its blocks, until it is hers.
	var still_there := s <= STEP.WHEELS or _handing_over
	_rover.visible = still_there
	_blocks.visible = still_there
	for shape in _rover.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred("disabled", not still_there)
	for i in _wheels.size():
		(_wheels[i]["node"] as Node3D).visible = s == STEP.WHEELS and not got.has(i)
	for i in _stones.size():
		(_stones[i]["node"] as Node3D).visible = s == STEP.STONES and not have.has(i)
	if not _running:
		_put_piip(_piips_place())


# ------------------------------------------------------------ the wheels

func _build_rover() -> void:
	_rover = Rover.model()
	for k in WHEELS:
		(_rover.get_node("Wheel%d" % k) as Node3D).visible = false
	Decor.solid_box(_rover, Vector3(1.3, 1.0, 2.1), Vector3(0.0, 0.4, 0.0))
	world.stand(_rover, world.village(ROVER_AT), world.village(Vector2.ZERO))
	_blocks = Node3D.new()
	for z: float in [-0.55, 0.6]:
		Build.box(_blocks, Vector3(1.0, 0.36, 0.26), Mat.pair(Pal.WOOD), Vector3(0.0, 0.12, z))
	world.stand(_blocks, world.village(ROVER_AT), world.village(Vector2.ZERO))


func _hide_wheels() -> void:
	var planet: Planet = world.planet
	var arch: Vector3 = world.village(world.ARCH_AT)
	var crater: Vector3 = world.crater_places()[0]
	for at: Vector3 in [planet.ground_point(crater), planet.ground_point(arch), world.tower_top]:
		var node := Node3D.new()
		var wheel := Rover.wheel()
		node.add_child(wheel)
		Critter.halo(node, Color("fff0b0"), Vector3.ZERO, 2.4)
		add_child(node)
		_wheels.append({"node": node, "at": at})


func _process(delta: float) -> void:
	_time += delta
	var s := step()
	for list in [[_wheels, 0.55, 1.6], [_stones, 0.25, 0.5]]:
		for i in (list[0] as Array).size():
			var node: Node3D = list[0][i]["node"]
			if node.visible:
				var up := (list[0][i]["at"] as Vector3).normalized()
				node.transform = Transform3D(world.planet.upright_basis(up, world.planet.plaza_dir).rotated(up, _time * float(list[2])),
						list[0][i]["at"] + up * (float(list[1]) + sin(_time * 2.1 + i) * 0.08))
	_play_hide_and_seek(delta)
	if s == STEP.WHEELS:
		for i in _wheels.size():
			if not wheels().has(i) and away(_wheels[i]["at"]) < TOUCH:
				_got_wheel(i)
				return
	elif s == STEP.STONES:
		for i in _stones.size():
			if not stones().has(i) and away(_stones[i]["at"]) < STONE_TOUCH:
				_got_stone(i)
				return


func _got_wheel(number: int) -> void:
	var list := wheels()
	list.append(number)
	Game.extra["mars_wheels"] = list
	Sfx.play("catch" if list.size() == WHEELS else "sparkle")
	if list.size() == WHEELS:
		Game.toast.emit("Kaikki renkaat löytyivät! Vie ne Bipsulle.")
	else:
		Game.toast.emit("Löysit renkaan!  %d/%d" % [list.size(), WHEELS])
	Game.save_game()
	Game.changed.emit()


# ------------------------------------------------------------ hide and seek

## Where the kitten is just now: behind a rock, or at home by the workshop.
func _piips_place() -> Vector3:
	if step() != STEP.WHEELS or hides() >= HIDING.size():
		return world.village(PIIP_AT)
	var at: Vector2 = HIDING[hides()]
	return world.village(at + at.normalized() * 1.5)


func _has_wheel() -> bool:
	return step() <= STEP.WHEELS and not wheels().has(PIIPS_WHEEL)


func _put_piip(dir: Vector3) -> void:
	_piip_dir = dir
	var toward: Vector3 = world.planet.plaza_dir
	_piip_facing = (toward - dir * toward.dot(dir)).normalized()
	_show_piip(0.0)


func _show_piip(high: float) -> void:
	var at: Vector3 = world.planet.ground_point(_piip_dir) + _piip_dir * high
	var frame := Basis.looking_at(_piip_facing, _piip_dir)
	_piip.transform = Transform3D(frame.scaled(Vector3.ONE * 0.85), at)
	_piip_wheel.visible = _has_wheel()
	# The wheel stands beside it, or rolls along in front.
	var side := frame * (Vector3(0.0, 0.0, -0.75) if _running else Vector3(0.5, 0.0, 0.1))
	var turn := frame.rotated(frame.x, -_time * RUN / 0.27) if _running else frame.rotated(_piip_dir, 0.5)
	_piip_wheel.transform = Transform3D(turn.orthonormalized().scaled(Vector3.ONE * 0.8), at + side + _piip_dir * 0.27)


func _play_hide_and_seek(delta: float) -> void:
	var girl: Vector3 = player().global_position
	_piip.watching = away(_piip.global_position) < 9.0
	_piip.watch_point = girl + girl.normalized() * 0.7
	if _running:
		var goal := _piips_place()
		var left: float = world.planet.arc(_piip_dir, goal)
		if left < 0.3:
			_running = false
			_piip.pace = 0.0
			_put_piip(goal)
			return
		var way := (goal - _piip_dir * goal.dot(_piip_dir)).normalized()
		_piip_facing = way
		_piip_dir = _go_round(_piip_dir.slerp(goal, minf(1.0, RUN * delta / left)).normalized())
		_piip.pace = RUN * 0.5
		_piip.sitting = false
		_show_piip(absf(sin(_time * 5.0)) * 0.7)
		return
	_piip.sitting = true
	if step() != STEP.WHEELS or hides() >= HIDING.size() or not on_foot():
		return
	# It cannot help giggling, so that she can hear where it is.
	_giggle -= delta
	var near := away(_piip.global_position)
	if _giggle <= 0.0:
		_giggle = randf_range(3.5, 6.0)
		if near < 26.0:
			_piip.say("Hihihi!" if randf() < 0.6 else "Piip!", 1.6)
			Sfx.play("meow", -9.0 - near * 0.3, randf_range(1.7, 2.0))
	if near < FOUND_PIIP:
		_found_piip()


## Round the rocks and the houses, not through them.
func _go_round(dir: Vector3) -> Vector3:
	if _in_the_way.is_empty():
		for at: Vector2 in HIDING:
			_in_the_way.append([world.village(at), 1.35])
		for dome in world.DOMES:
			_in_the_way.append([world.village(dome[0]), 2.45 * float(dome[1]) + 0.45])
	for thing in _in_the_way:
		var out: Vector3 = dir - thing[0]
		if world.planet.arc(dir, thing[0]) < thing[1] and out.length() > 0.0001:
			return (thing[0] + out.normalized() * float(thing[1]) / Planet.RADIUS).normalized()
	return dir


func _found_piip() -> void:
	_running = true  # (first, so that it runs to its next place and is not just there)
	Game.extra["mars_hides"] = hides() + 1
	Sfx.play("meow", 0.0, 1.8)
	_piip.say("Löysit minut!" if hides() < HIDING.size() else "Sinä voitit!", 2.2)
	if hides() >= HIDING.size():
		_got_wheel(PIIPS_WHEEL)
		if wheels().size() < WHEELS:
			Game.toast.emit("Pikku-Piip antoi sinulle renkaan!  %d/%d" % [wheels().size(), WHEELS])
		else:
			Game.toast.emit("Pikku-Piip antoi viimeisen renkaan! Vie renkaat Bipsulle.")
	else:
		Game.toast.emit("Löysit Pikku-Piipin! Se juoksi uuteen piiloon.")
		Game.save_game()


# ------------------------------------------------------------ the glowing stones

func _hide_stones() -> void:
	# One in each crater but the biggest and the two smallest, by day and by night.
	var places: Array[Vector3] = world.crater_places()
	for number in [1, 2, 3, 5, 6]:
		var node := Node3D.new()
		for k in 3:
			var a := k * TAU / 3.0
			Greenhouse.stone(node, Vector3(cos(a) * 0.16, 0.0, sin(a) * 0.16), Vector3(sin(a) * 20.0, 0.0, -cos(a) * 20.0), 1.5 if k == 0 else 1.0)
		Build.no_shadows(node)
		Critter.halo(node, world.GLOW, Vector3(0.0, 0.5, 0.0), 4.0)
		add_child(node)
		_stones.append({"node": node, "at": world.planet.ground_point(places[number])})


func _got_stone(number: int) -> void:
	var list := stones()
	list.append(number)
	Game.extra["mars_stones"] = list
	Sfx.play("catch" if list.size() == STONES else "chime")
	if list.size() == STONES:
		Game.toast.emit("Kaikki hohtokivet löytyivät! Vie ne Versolle.")
	else:
		Game.toast.emit("Hohtokivi!  %d/%d" % [list.size(), STONES])
	Game.save_game()
	Game.changed.emit()


# ------------------------------------------------------------ the signs

## Points at the nearest thing still to find, and at whoever waits for them.
func way() -> Dictionary:
	if world.space.rocket.in_flight() or player().indoors:
		return {}
	match step():
		STEP.WHEELS:
			if wheels().size() >= WHEELS:
				return _sign(_bipsu.global_position, 1.9, "Bipsu", 6.0)
			var best := INF
			var info := {}
			for i in WHEELS:
				if wheels().has(i):
					continue
				var at: Vector3 = _piip.global_position if i == PIIPS_WHEEL else _wheels[i]["at"]
				if away(at) < best:
					best = away(at)
					# Near the kitten the sign goes away: it is hiding, after all.
					info = _sign(at, 1.2, "Pikku-Piip", 12.0) if i == PIIPS_WHEEL else _sign(at, 1.5, "Rengas", 3.0)
			return info
		STEP.STONES:
			if stones().size() >= STONES:
				return _sign(_verso.global_position, 1.9, "Verso", 6.0)
			var best := INF
			var info := {}
			for i in _stones.size():
				if not stones().has(i) and away(_stones[i]["at"]) < best:
					best = away(_stones[i]["at"])
					info = _sign(_stones[i]["at"], 1.7, "Hohtokivi", 3.0)
			return info
	return {}


func _sign(at: Vector3, high: float, text: String, until: float) -> Dictionary:
	if away(at) < until:
		return {}
	return {"point": at + at.normalized() * high, "text": text, "color": world.MINT[0], "on_ground": true}
