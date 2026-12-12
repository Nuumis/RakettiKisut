extends "res://scripts/planet_quest.gd"
## The story of the mushroom planet: Helmi the snail would love to bake a pie,
## but the glowing berries for it grow on top of the hugest mushrooms, and a
## snail is slow. The stall beside her sells a jetpack (jetpack.gd). When she
## has brought enough berries, Helmi gives bigger tanks for the jetpack.

const Critter := preload("res://scripts/critter.gd")
const Planet := preload("res://scripts/planet.gd")

enum STEP { START, BUY, COLLECT, DONE }

const HELMI_AT := Vector2(5.4, -4.6)
## How many berries Helmi wants, and how many mushrooms have one.
const WANTED := 6
const GROWING := 9
const COINS := 30
## A berry is picked by coming this near, in metres.
const TOUCH := 1.7

var _helmi: StoryCat
var _berries: Array[Dictionary] = []  # {node, at}
var _time := 0.0


func _init() -> void:
	key = "snail"


func _ready() -> void:
	var snail := Critter.new()
	snail.species = "snail"
	snail.variant = 1
	_helmi = add_friend("Helmi", snail, world.village(HELMI_AT), world.village(Vector2(0.0, 1.0)), _talk, 1.5)
	snail.scale = Vector3.ONE * 2.8
	_grow_berries()
	refresh.call_deferred()


## A glowing berry on top of each of the huge mushrooms nearest to the landing
## place, but no two on neighbours right beside each other.
func _grow_berries() -> void:
	var tops: Array = world.tops.duplicate()
	var start: Vector3 = world.planet.plaza_dir
	tops.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.angle_to(start) < b.angle_to(start))
	for top: Vector3 in tops:
		if _berries.size() >= GROWING:
			break
		var node := _berry()
		add_child(node)
		var up := top.normalized()
		node.transform = Transform3D(world.planet.upright_basis(up, start), top)
		_berries.append({"node": node, "at": top})


func _picked() -> Array:
	var list = Game.extra.get("snail_berries", [])
	return list.map(func(n: Variant) -> int: return int(n)) if typeof(list) == TYPE_ARRAY else []


func _talk() -> void:
	match step():
		STEP.START:
			say("Helmi", ["Hei! Minä olen Helmi.", "Haluaisin leipoa hohtomarjapiirakan.",
					"Mutta hohtomarjat kasvavat jättisienten päällä, enkä minä ylety sinne!",
					"Tuosta kioskista saa rakettirepun. Sillä pääsee ylös!"] if not Game.has("jetpack") else
					["Hei! Minä olen Helmi.", "Haluaisin leipoa hohtomarjapiirakan.",
					"Sinulla on rakettireppu! Haetko minulle %d hohtomarjaa jättisienten päältä?" % WANTED],
					func() -> void: go_to(STEP.COLLECT if Game.has("jetpack") else STEP.BUY))
		STEP.BUY:
			say("Helmi", ["Kioskista saa rakettirepun.", "Kioski ostaa kaloja ja sieniä, jos tarvitset kolikoita."])
		STEP.COLLECT:
			if _picked().size() >= WANTED:
				# The story moves on at once, so that it is saved together with the prize.
				Game.extra[key] = STEP.DONE
				Game.extra["big_tank"] = true
				Game.coins += COINS
				say("Helmi", ["Ihania hohtomarjoja! Kiitos!", "Saat minulta isommat tankit rakettireppuun.", "Nyt jaksat lentää pidempään!"],
						func() -> void:
							go_to(STEP.DONE)
							Sfx.play("catch")
							player().girl.celebrate()
							Game.toast.emit("Sait isommat tankit ja %d kolikkoa!" % COINS))
			else:
				var have := "1 hohtomarja" if _picked().size() == 1 else "%d hohtomarjaa" % _picked().size()
				say("Helmi", ["Sinulla on %s. Tarvitsen %d." % [have, WANTED],
						"Hyppää ja pidä hyppynappi pohjassa, niin lennät!"])
		_:
			say("Helmi", ["Mmm, piirakka tuoksuu hyvältä!", "Kiitos, että autoit minua!"])


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Sieniplaneetta", [["Juttele Helmin kanssa", false]]]
		STEP.BUY:
			return ["Helmin piirakka", [["Osta rakettireppu Sienikioskista", false]]]
		STEP.COLLECT:
			var have := _picked().size()
			return ["Helmin piirakka", [["Hohtomarjat %d/%d" % [mini(have, WANTED), WANTED], have >= WANTED], ["Vie marjat Helmille", false]]]
	return []


func refresh() -> void:
	if _helmi == null:
		return
	if step() == STEP.BUY and Game.has("jetpack"):
		Game.extra[key] = STEP.COLLECT
		Game.toast.emit("Hyppää ja pidä hyppynappi pohjassa, niin lennät!")
		Game.changed.emit.call_deferred()
	var picked := _picked()
	_helmi.set_mark("!" if step() == STEP.START or (step() == STEP.COLLECT and picked.size() >= WANTED) else ("?" if step() in [STEP.BUY, STEP.COLLECT] else ""))
	for i in _berries.size():
		(_berries[i]["node"] as Node3D).visible = step() < STEP.DONE and not picked.has(i)


func _process(delta: float) -> void:
	_time += delta
	var picked := _picked()
	for i in _berries.size():
		var node: Node3D = _berries[i]["node"]
		if not node.visible:
			continue
		var up := (_berries[i]["at"] as Vector3).normalized()
		node.position = _berries[i]["at"] + up * (0.42 + sin(_time * 2.2 + i) * 0.08)
		node.rotate(up, delta * 0.9)
		if step() == STEP.COLLECT and not picked.has(i) and away(node.global_position - up * 0.2) < TOUCH:
			_pick(i)
			return


func _pick(index: int) -> void:
	var list := _picked()
	list.append(index)
	Game.extra["snail_berries"] = list
	Sfx.play("sparkle")
	if list.size() == WANTED:
		Game.toast.emit("Nyt marjoja on tarpeeksi! Vie ne Helmille.")
	elif list.size() < WANTED:
		Game.toast.emit("Hohtomarja!  %d/%d" % [list.size(), WANTED])
	Game.save_game()
	Game.changed.emit()


## A glowing berry as big as her head, with two leaves.
func _berry() -> Node3D:
	var b := Node3D.new()
	var glow := Mat.glow(Color("fff1a8"))
	for k in 6:
		var a := k * TAU / 5.0
		var at := Vector3(cos(a) * 0.1, 0.0, sin(a) * 0.1) if k < 5 else Vector3(0.0, 0.1, 0.0)
		Build.sphere(b, 0.095, glow, at, Vector3.ONE, 9)
	Build.sphere(b, 0.09, glow, Vector3(0.0, -0.09, 0.0), Vector3.ONE, 8)
	for side: float in [-1.0, 1.0]:
		Build.sphere(b, 0.11, Mat.pair(Pal.LEAF), Vector3(0.1 * side, 0.2, 0.0), Vector3(1.2, 0.25, 0.6), 8).rotation_degrees = Vector3(0.0, 0.0, 24.0 * side)
	Build.bake(b)
	Build.no_shadows(b)
	Critter.halo(b, Color("ffe98a"), Vector3.ZERO, 2.2)
	return b


# ------------------------------------------------------------ the sign

func _enter_tree() -> void:
	super()
	add_to_group("pointed_at")


## Points at the nearest berry, and at Helmi when there are enough.
func pointer_info() -> Dictionary:
	if step() != STEP.COLLECT or not on_foot():
		return {}
	var picked := _picked()
	if picked.size() >= WANTED:
		if away(_helmi.global_position) < 7.0:
			return {}
		return {"point": _helmi.global_position + _helmi.global_position.normalized() * 1.6, "text": "Helmi", "color": world.PINK, "on_ground": true}
	var best := INF
	var point := Vector3.ZERO
	for i in _berries.size():
		var at: Vector3 = (_berries[i]["node"] as Node3D).global_position
		if not picked.has(i) and away(at) < best:
			best = away(at)
			point = at
	if best == INF or best < 2.5:
		return {}
	return {"point": point + point.normalized() * 0.6, "text": "Hohtomarja", "color": world.GOLD, "on_ground": true}
