extends "res://scripts/planet_quest.gd"
## The story of the sakura planet: a little fawn, Momo, has run after the petals
## and got lost. She follows the girl along the path, from stone lantern to
## stone lantern (each lights up as they pass), right round to the big tree
## where her parents Yuki and Kaede wait. They give a pair of glowing antlers.

const Critter := preload("res://scripts/critter.gd")
const Planet := preload("res://scripts/planet.gd")

enum STEP { START, LOST, HOME, DONE }

const MOMO_AT := Vector2(4.6, 3.0)
## How near the girl has to be to the big tree, and the fawn to her, in metres.
const HOME_REACH := 8.5
## A lantern lights when she passes this near.
const LIGHT_REACH := 4.0
## The fawn follows her footsteps, a little behind.
const BEHIND := 1.7
const FASTEST := 8.0

var _momo: StoryCat
var _yuki: StoryCat
var _kaede: StoryCat
var _body: Critter
var _place := Vector3.UP
var _facing := Vector3.FORWARD
var _steps: Array[Vector3] = []  # where the girl has walked lately
var _lanterns: Array[Dictionary] = []  # {dir, lamp, node, lit}
var _bleat := 4.0


func _init() -> void:
	key = "fawn"


func _ready() -> void:
	_build_lanterns()
	_body = Critter.new()
	_body.species = "fawn"
	_body.variant = 1
	_momo = add_friend("Momo", _body, world.village(MOMO_AT), world.planet.plaza_dir, _talk_momo, 1.15, "bleat")
	var yuki := Critter.new()
	yuki.species = "doe"
	_yuki = add_friend("Yuki", yuki, world.night(Vector2(2.6, 5.0)), world.night(Vector2(3.0, 14.0)), _talk_parents, 1.9, "bleat")
	var kaede := Critter.new()
	kaede.species = "deer"
	kaede.variant = 1
	_kaede = add_friend("Kaede", kaede, world.night(Vector2(-1.4, 5.4)), world.night(Vector2(0.0, 14.0)), _talk_parents, 2.5, "bleat")
	_put_momo(world.village(MOMO_AT))
	if step() >= STEP.HOME:
		_put_momo(world.night(Vector2(0.7, 6.4)))
	if step() >= STEP.DONE:
		for lantern in _lanterns:
			_light(lantern, false)
	elif step() == STEP.LOST:
		# Which ones she has lit. Older saves only remember how many.
		var saved = Game.extra.get("fawn_lanterns", [])
		var numbers: Array = saved if typeof(saved) == TYPE_ARRAY else range(int(saved))
		for i in numbers:
			if int(i) < _lanterns.size():
				_light(_lanterns[int(i)], false)
	refresh.call_deferred()


func _put_momo(dir: Vector3) -> void:
	_place = dir
	_facing = -_momo.global_basis.z
	_show_momo()


func _show_momo() -> void:
	var planet: Planet = world.planet
	var flat := (_facing - _place * _facing.dot(_place))
	if flat.length() > 0.01:
		_facing = flat.normalized()
	var at := planet.ground_point(_place)
	if at.length() < Planet.WATER_LEVEL - 0.3:
		at = _place * (Planet.WATER_LEVEL - 0.3)  # she swims
	_momo.transform = Transform3D(Basis.looking_at(_facing, _place), at)


# ------------------------------------------------------------ talking

func _talk_momo() -> void:
	match step():
		STEP.START:
			say("Momo", ["Nyyh... En löydä äitiä ja isää.", "Juoksin terälehtien perään ja eksyin.",
					"Viethän minut kotiin? He odottavat suurimman puun luona.", "Kivilyhdyt näyttävät tien!"],
					func() -> void: go_to(STEP.LOST))
		STEP.LOST:
			say("Momo", ["Minä tulen ihan perässäsi!", "Seurataan kivilyhtyjä."])
		_:
			say("Momo", ["Kiitos, kun toit minut kotiin!", "Sinulla on yhtä hienot sarvet kuin isällä!" if Game.has("antlers") else "Äidillä on sinulle jotain!"])


func _talk_parents() -> void:
	match step():
		STEP.START, STEP.LOST:
			say("Yuki", ["Voi, pikku Momomme on kadonnut metsään...", "Oletko nähnyt häntä? Hän on pieni ja ruskea."])
		STEP.HOME:
			# The story moves on at once, so that it is saved together with the antlers.
			Game.extra[key] = STEP.DONE
			Game.add("antlers")
			say("Yuki", ["Momo! Sinä toit hänet kotiin. Kiitos!", "Tässä, saat meiltä hohtavat sarvet.", "Nyt olet yksi meistä!"],
					func() -> void:
						go_to(STEP.DONE)
						player().girl.celebrate()
						Sfx.play("catch")
						Game.toast.emit("Sait hohtavat sarvet! Voit vaihtaa ne naulakolla."))
		_:
			say("Kaede", ["Metsä hohtaa, kun sinä kuljet täällä.", "Tule käymään milloin vain!"])


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Sakurametsä", [["Juttele Momon kanssa", false]]]
		STEP.LOST:
			return ["Vie Momo kotiin", [["Seuraa kivilyhtyjä %d/%d" % [lit(), _lanterns.size()], lit() >= _lanterns.size()],
					["Etsi suurin puu", false]]]
		STEP.HOME:
			return ["Vie Momo kotiin", [["Momo on kotona", true], ["Juttele Yukin kanssa", false]]]
	return []


func refresh() -> void:
	if _momo == null:
		return
	_momo.set_mark("!" if step() == STEP.START else "")
	_yuki.set_mark("!" if step() == STEP.HOME else "")
	_kaede.set_mark("")


# ------------------------------------------------------------ on the way

func lit() -> int:
	var count := 0
	for lantern in _lanterns:
		if lantern["lit"]:
			count += 1
	return count


func _physics_process(delta: float) -> void:
	if step() != STEP.LOST:
		_body.pace = 0.0
		return
	var girl: Vector3 = player().global_position
	if not on_foot():
		_steps.clear()
		_body.pace = 0.0
		return
	var here := girl.normalized()
	if _steps.is_empty() or Planet.RADIUS * _steps[-1].angle_to(here) > 0.45:
		_steps.append(here)
	_follow(delta, here)
	_show_momo()
	for lantern in _lanterns:
		if not lantern["lit"] and Planet.RADIUS * here.angle_to(lantern["dir"]) < LIGHT_REACH:
			_light(lantern, true)
			Game.extra["fawn_lanterns"] = range(_lanterns.size()).filter(func(i: int) -> bool: return _lanterns[i]["lit"])
			Game.changed.emit()
	if Planet.RADIUS * here.angle_to(world.glade()) < HOME_REACH and Planet.RADIUS * _place.angle_to(here) < 6.0:
		Sfx.play("catch")
		Game.toast.emit("Momo löysi vanhempansa!")
		for spot in [_yuki, _kaede]:
			world.wildlife.heart(self, spot.global_position + here * 1.9, here)
		go_to(STEP.HOME)
		_put_momo(_place)


func _follow(delta: float, here: Vector3) -> void:
	var away := Planet.RADIUS * _place.angle_to(here)
	if away > 22.0 and not _steps.is_empty():
		# Left far behind: she catches up out of sight.
		if _steps.size() < 12:
			# Just out of the rocket, or a loaded game: there is no trail yet, so a little behind her.
			_place = (here - player().facing * 2.5 / Planet.RADIUS).normalized()
			_steps = [here]
		else:
			_place = _steps[_steps.size() - 12]
			_steps = _steps.slice(_steps.size() - 12)
		return
	var speed := clampf((away - BEHIND) * 3.0, 0.0, FASTEST)
	if away < BEHIND + 0.15:
		speed = 0.0
	var left := speed * delta
	while left > 0.0 and not _steps.is_empty():
		var goal := _steps[0]
		var gap := Planet.RADIUS * _place.angle_to(goal)
		if gap < 0.05:
			_steps.remove_at(0)
			continue
		var way := goal - _place * goal.dot(_place)
		if way.length() > 0.0001:
			var turn := _facing.signed_angle_to(way.normalized(), _place)
			_facing = _facing.rotated(_place, clampf(turn, -8.0 * delta, 8.0 * delta))
		var now := minf(left, gap)
		_place = _place.slerp(goal, now / gap).normalized()
		left -= now
	_body.pace = speed
	_bleat -= delta
	if _bleat < 0.0:
		_bleat = randf_range(9.0, 18.0)
		Sfx.play("bleat", -12.0, randf_range(1.2, 1.4))


# ------------------------------------------------------------ the lanterns

func _build_lanterns() -> void:
	var places: Array[Vector3] = world.trail()
	for i in range(1, places.size()):
		# One beside every bend of the path.
		var dir := places[i]
		var ahead := places[mini(i + 1, places.size() - 1)] - places[i - 1]
		var aside := dir.cross(ahead).normalized() * (1.0 if i % 2 == 0 else -1.0)
		var spot := (dir + aside * 1.5 / Planet.RADIUS).normalized()
		var node := _stone_lantern()
		world.stand(node, spot, dir)
		world._things.append(spot)
		var lamp: OmniLight3D = world._lamp(5.5)
		lamp.position = Vector3(0.0, 1.25, -0.35)
		lamp.visible = false
		node.add_child(lamp)
		var glow := Critter.halo(node, world.GLOW, Vector3(0.0, 1.02, 0.0), 1.7)
		glow.visible = false
		_lanterns.append({"dir": dir, "node": node, "lamp": lamp, "halo": glow, "lit": false})


## A stone lantern (tōrō): a foot, a post, a box with windows, and a wide roof.
func _stone_lantern() -> Node3D:
	var l := Node3D.new()
	var stone := Mat.pair(world.STONE)
	Build.cylinder(l, 0.26, 0.32, 0.2, stone, Vector3(0.0, 0.06, 0.0), Vector3.ZERO, 6)
	Build.cylinder(l, 0.11, 0.14, 0.62, stone, Vector3(0.0, 0.45, 0.0), Vector3.ZERO, 8)
	Build.cylinder(l, 0.27, 0.17, 0.13, stone, Vector3(0.0, 0.8, 0.0), Vector3.ZERO, 6)
	Build.box(l, Vector3(0.3, 0.3, 0.3), stone, Vector3(0.0, 1.01, 0.0))
	Build.cylinder(l, 0.08, 0.42, 0.26, stone, Vector3(0.0, 1.28, 0.0), Vector3.ZERO, 6)
	Build.sphere(l, 0.08, stone, Vector3(0.0, 1.46, 0.0), Vector3(1.0, 1.3, 1.0), 7)
	Build.bake(l)
	for turn in 4:
		var side := Build.pivot(l, Vector3(0.0, 1.01, 0.0), Vector3(0.0, 90.0 * turn, 0.0))
		var pane := Build.box(side, Vector3(0.17, 0.18, 0.02), Mat.pair(world.BARK), Vector3(0.0, 0.0, -0.15))
		pane.name = "Pane"
	Decor.solid_cylinder(l, 0.28, 1.5)
	return l


func _light(lantern: Dictionary, with_sound: bool) -> void:
	lantern["lit"] = true
	(lantern["lamp"] as Node3D).visible = true
	(lantern["halo"] as Node3D).visible = true
	for pane in (lantern["node"] as Node3D).find_children("Pane*", "MeshInstance3D", true, false):
		pane.material_override = Mat.glow(world.GLOW)
	if with_sound:
		Sfx.play("chime", -2.0, 0.8 + 0.06 * lit())


# ------------------------------------------------------------ the signs

func _enter_tree() -> void:
	super()
	add_to_group("pointed_at")


## Points at the next lantern on the way, and at last at the big tree.
func pointer_info() -> Dictionary:
	if step() != STEP.LOST or not on_foot():
		return {}
	var tree: Vector3 = world.glade()
	var left: float = tree.angle_to(player().global_position)
	for lantern in _lanterns:
		# Never back to one she has already passed.
		if not lantern["lit"] and tree.angle_to(lantern["dir"]) < left:
			var dir: Vector3 = lantern["dir"]
			if Planet.RADIUS * player().global_position.normalized().angle_to(dir) < 5.0:
				return {}
			return {"point": world.planet.ground_point(dir) + dir * 1.7, "text": "Kivilyhty", "color": world.PINK[0], "on_ground": true}
	return {"point": world.planet.ground_point(world.glade()) + world.glade() * 6.0, "text": "Suurin puu", "color": world.PINK[0], "on_ground": true}
