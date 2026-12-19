extends "res://scripts/planet_quest.gd"
## The story of the water planet: fish have got caught inside big soap bubbles
## that drift about on the sea. Nelli the seal gives the girl a surfboard
## (surfboard.gd), and she pops the bubbles by riding into them. A boat or
## swimming does it too. Ten free fish later Nelli paints a star on the board.
##
## New bubbles keep coming for ever; later each one gives a coin.

const Critter := preload("res://scripts/critter.gd")
const Planet := preload("res://scripts/planet.gd")
const BUBBLE_SHADER := preload("res://shaders/bubble.gdshader")

enum STEP { START, POP, DONE }

const NELLI_AT := Vector2(-8.8, 12.0)
const WANTED := 10
const COINS := 30
## How many bubbles there are at a time, and how long until a new one comes.
const BUBBLES := 14
const WAIT := 9.0
const FISH := ["herring", "mackerel", "goldfish", "flounder", "salmon", "herring"]

var _nelli: StoryCat
var _bubbles: Array[Dictionary] = []  # {dir, radius, node, back, fish}
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	key = "seal"


func _ready() -> void:
	var seal := Critter.new()
	seal.species = "seal"
	_nelli = add_friend("Nelli", seal, world.village(NELLI_AT), world.village(NELLI_AT * 0.5), _talk, 1.25, "bark")
	seal.scale = Vector3.ONE * 1.25
	_rng.randomize()
	for i in BUBBLES:
		var node := Node3D.new()
		add_child(node)
		var bubble := {"node": node, "dir": Vector3.UP, "radius": 1.0, "back": -1.0, "fish": "herring"}
		_bubbles.append(bubble)
		_blow(bubble, false)
	refresh.call_deferred()


func popped() -> int:
	return int(Game.extra.get("seal_bubbles", 0))


func _talk() -> void:
	match step():
		STEP.START:
			# The board is saved at once, together with the step.
			Game.extra[key] = STEP.POP
			Game.add("surfboard")
			say("Nelli", ["Hei! Minä olen Nelli. Voitko auttaa?", "Kalat ovat jääneet kiinni isoihin kupliin merellä!",
					"Tässä on surffilauta. Aja sillä kupliin, niin ne puhkeavat.", "Aallot vievät sinua eteenpäin. Vapauta %d kalaa!" % WANTED],
					func() -> void:
						go_to(STEP.POP)
						Sfx.play("catch")
						Game.toast.emit("Sait surffilaudan! Se odottaa rannassa."))
		STEP.POP:
			if popped() >= WANTED:
				Game.extra[key] = STEP.DONE
				Game.extra["star_board"] = true
				Game.coins += COINS
				say("Nelli", ["Kaikki kalat uivat taas vapaina. Kiitos!", "Maalasin lautaasi tähden. Nyt se on vielä nopeampi!"],
						func() -> void:
							go_to(STEP.DONE)
							Sfx.play("catch")
							player().girl.celebrate()
							Game.toast.emit("Sait tähtilaudan ja %d kolikkoa!" % COINS))
			else:
				say("Nelli", ["Kuplia on vielä merellä. Olet vapauttanut %s." % ("yhden kalan" if popped() == 1 else "%d kalaa" % popped()),
						"Lauta tulee luoksesi, kun uit ja painat neliötä."])
		_:
			say("Nelli", ["Hienoa surffausta!", "Uusia kuplia tulee aina lisää. Jokaisesta saa kolikon."])


func tasks() -> Array:
	match step():
		STEP.START:
			return ["Vesiplaneetta", [["Juttele Nellin kanssa rannalla", false]]]
		STEP.POP:
			var have := mini(popped(), WANTED)
			return ["Nellin kalat", [["Puhkaise kuplia %d/%d" % [have, WANTED], have >= WANTED], ["Palaa Nellin luo", false]]]
	return []


func refresh() -> void:
	if _nelli == null:
		return
	_nelli.set_mark("!" if step() == STEP.START or (step() == STEP.POP and popped() >= WANTED) else ("?" if step() == STEP.POP else ""))


# ------------------------------------------------------------ the bubbles

## Makes a new bubble somewhere on the sea: not too far from her if she is out there.
func _blow(bubble: Dictionary, near_her: bool) -> void:
	var dir := Vector3.UP
	for attempt in 40:
		dir = world.at_sea(_rng.randf() * 360.0, _rng.randf_range(25.0, 52.0))
		if near_her:
			var away: float = world.planet.arc(dir, player().global_position.normalized())
			if away < 12.0 or away > 45.0:
				continue
		if _is_clear(dir, bubble):
			break
	var radius := _rng.randf_range(0.95, 1.4)
	bubble["dir"] = dir
	bubble["radius"] = radius
	bubble["back"] = -1.0
	bubble["fish"] = FISH[_rng.randi() % FISH.size()]
	var node: Node3D = bubble["node"]
	for child in node.get_children():
		node.remove_child(child)  # at once, so that the new fish can have the name "Fish"
		child.queue_free()
	var fish := Decor.fish(bubble["fish"])
	fish.name = "Fish"
	fish.scale *= 1.7
	node.add_child(fish)
	var skin := ShaderMaterial.new()
	skin.shader = BUBBLE_SHADER
	var ball := Build.sphere(node, radius, skin, Vector3.ZERO, Vector3.ONE, 22)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3.ONE
	node.visible = true


func _is_clear(dir: Vector3, bubble: Dictionary) -> bool:
	for thing in world.obstacles:
		if world.planet.arc(dir, thing[0]) < float(thing[1]) + 3.0:
			return false
	for other in _bubbles:
		if other != bubble and other["back"] < 0.0 and world.planet.arc(dir, other["dir"]) < 7.0:
			return false
	return true


func _physics_process(delta: float) -> void:
	_time += delta
	var girl := player()
	var here: Vector3 = girl.global_position.normalized()
	var on_water := _at_sea()
	for i in _bubbles.size():
		var bubble := _bubbles[i]
		if bubble["back"] >= 0.0:
			bubble["back"] += delta
			if bubble["back"] > WAIT:
				_blow(bubble, on_water)
			continue
		var dir: Vector3 = bubble["dir"]
		var radius: float = bubble["radius"]
		var node: Node3D = bubble["node"]
		var lift: float = world.planet.swell(dir) + radius * 0.62 + sin(_time * 1.1 + i * 1.9) * 0.14
		node.transform = Transform3D(world.planet.upright_basis(dir, world.planet.island_dir), dir * (Planet.WATER_LEVEL + lift))
		var fish := node.get_node_or_null("Fish") as Node3D
		if fish != null:
			# The fish swims round and round inside.
			var a := _time * 1.5 + i
			fish.position = Vector3(cos(a), sin(_time * 0.9 + i) * 0.25, sin(a)) * radius * 0.42
			fish.rotation.y = -a + PI
		if on_water and world.planet.arc(here, dir) < radius + 0.85:
			_pop(bubble)


func _pop(bubble: Dictionary) -> void:
	bubble["back"] = 0.0
	var node: Node3D = bubble["node"]
	var up: Vector3 = bubble["dir"]
	var at := node.global_position
	node.visible = false
	Sfx.play("pop", -1.0, randf_range(0.9, 1.15))
	_drops(at, up, bubble["radius"])
	_leap(bubble["fish"], at, up)
	if step() == STEP.POP and popped() < WANTED:
		Game.extra["seal_bubbles"] = popped() + 1
		if popped() >= WANTED:
			Sfx.play("catch")
			Game.toast.emit("Kaikki kalat ovat vapaina! Palaa Nellin luo.")
		else:
			Game.toast.emit("Poks! Kala on vapaa!  %d/%d" % [popped(), WANTED])
	else:
		Game.coins += 1
		Sfx.play("coin", -8.0)
	Game.save_game()
	Game.changed.emit()


func _drops(at: Vector3, up: Vector3, radius: float) -> void:
	for k in 12:
		var drop := Build.sphere(self, 0.07, Mat.glow([Color("ffffff"), Color("ffb7dc"), Color("a5e6ff")][k % 3]), Vector3.ZERO, Vector3.ONE, 6)
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()
		drop.global_position = at + out * radius
		var tween := drop.create_tween()
		tween.tween_property(drop, "global_position", at + out * (radius + 0.9) + up * 0.3, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(drop, "scale", Vector3.ONE * 0.05, 0.5)
		tween.tween_callback(drop.queue_free)


## The fish jumps out in a high arc and dives into the sea.
func _leap(kind: String, at: Vector3, up: Vector3) -> void:
	var fish := Decor.fish(kind)
	fish.scale *= 2.2
	var size := fish.scale  # its own shape; reading it back while it turns would spoil it
	add_child(fish)
	var way: Vector3 = up.cross(Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0))).normalized()
	var fly := func(t: float) -> void:
		var flat := (at + way * 3.4 * t).normalized()
		var high := lerpf(at.length(), Planet.WATER_LEVEL - 0.5, t) + sin(t * PI) * 2.2
		fish.global_position = flat * high
		var slope := way * 3.4 + flat * (cos(t * PI) * PI * 2.2 - 0.8)
		fish.global_basis = Basis.looking_at(slope.normalized(), flat) * Basis.from_scale(size)
	fly.call(0.0)
	var tween := fish.create_tween()
	tween.tween_method(fly, 0.0, 1.0, 1.0)
	tween.tween_callback(func() -> void:
		world.planet.splash(fish.global_position)
		Sfx.play("splash", -10.0)
		fish.queue_free())


# ------------------------------------------------------------ the sign

func _enter_tree() -> void:
	super()
	add_to_group("pointed_at")


## True while she is out on the water: in a boat, on the board, swimming or in the floating rover.
func _at_sea() -> bool:
	var girl := player()
	return girl.boat != null or girl.swimming \
			or (world.space.vehicle() != null and world.planet.water_depth(girl.global_position.normalized()) > 0.45)


## While there are still fish to free: the nearest bubble. Then Nelli.
func pointer_info() -> Dictionary:
	if step() != STEP.POP or not on_foot():
		return {}
	if popped() >= WANTED:
		if away(_nelli.global_position) < 7.0:
			return {}
		return {"point": _nelli.global_position + _nelli.global_position.normalized() * 1.5, "text": "Nelli", "color": world.SEA[0], "on_ground": true}
	var girl := player()
	if not _at_sea():
		# On the island: first to the board.
		var board: Node3D = world.surfboard
		return {} if away(board.global_position) < 4.0 else {"point": board.global_position + board.dir * 0.8, "text": "Surffilauta", "color": Pal.YELLOW[0], "on_ground": true}
	var best := INF
	var sign := {}
	for bubble in _bubbles:
		var at: Vector3 = (bubble["node"] as Node3D).global_position
		if bubble["back"] < 0.0 and away(at) < best:
			best = away(at)
			sign = {"point": at + bubble["dir"] * (float(bubble["radius"]) + 0.4), "text": "Kupla", "color": Color("ffb7dc"), "on_ground": true}
	return sign
