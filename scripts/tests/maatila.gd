extends RefCounted
## The farm and the mill hill: riding, milking, eggs, the garden, the barn. (For pictures: stage().)

var dev: Node
var space: Node
var world
var girl: CharacterBody3D
var farm: Node3D


func _find(the_dev: Node, the_space: Node) -> void:
	dev = the_dev
	space = the_space
	world = space.here
	girl = space.player
	farm = world.get_node("Farm")


func run(the_dev: Node, the_space: Node) -> void:
	_find(the_dev, the_space)
	await _hop()
	await _pony()
	await _milking()
	await _eggs()
	await _garden()
	await _sheep()
	await _hay()
	await _apples()
	await _hay_fork()
	await _news()
	await _brushing()
	await _mill()
	await _sky()


func _wait(seconds: float) -> void:
	await dev.get_tree().create_timer(seconds, true, true).timeout


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(0.06)
	Input.action_release(action)
	await _wait(0.05)


## Stands her at a place of the farm (metres from FARM_AT), looking at another.
func _put(at: Vector2, toward: Vector2) -> void:
	girl.leave(farm.at(at), farm.at(toward))
	world.rig.snap_to(girl)


## She runs at a fence and is over it, and walks up to it and is not.
func _hop() -> void:
	for fast: bool in [false, true]:
		_put(Vector2(-3.0, 18.0), Vector2(-3.6, 10.0))
		await _wait(0.4)
		Input.action_press("move_forward")
		if fast:
			Input.action_press("run")
		await _wait(1.6)
		Input.action_release("move_forward")
		Input.action_release("run")
		var in_it: float = world.planet.arc(girl.global_position.normalized(), farm.at(Vector2(-3.2, 15.1)))
		var beyond: bool = world.planet.arc(girl.global_position.normalized(), farm.at(Vector2(-3.6, 10.0))) < 5.0
		dev._check(beyond == fast, "running she hops over the fence, walking she stops at it (%s, %.1f m)" % [fast, in_it])


func _pony() -> void:
	var pony = farm.ponies[0]
	Game.extra.erase("pony_friends")
	pony.go_home()
	await _wait(0.4)
	var near: Vector3 = (pony.global_transform * Vector3(1.0, 0.0, -0.3)).normalized()
	girl.leave(near, pony.home)
	await _wait(0.3)
	dev._check(pony.prompt().contains("Anna omena"), "a pony she does not know wants an apple first")
	await _tap("interact")
	await _wait(4.6)
	dev._check(pony.is_friend() and not girl.riding, "it has eaten from her hand and is her friend")
	dev._check(pony.prompt().contains("Kanelin selkään"), "now she may ride it")
	await _tap("interact")
	await _wait(1.0)
	dev._check(girl.riding and pony.is_ridden(), "she sits on its back")
	# Out of the paddock, over the fence, at a canter.
	pony.ahead = (farm.at(Vector2(-2.0, 23.0)) - pony.global_position.normalized()).normalized()
	world.rig.look_toward(world.planet.ground_point(farm.at(Vector2(-2.0, 23.0))))
	var leaps := [0]
	pony.jumped.connect(func(_a: Vector3, _b: Vector3) -> void: leaps[0] += 1)
	Input.action_press("move_forward")
	var fastest := 0.0
	for i in 45:
		await _wait(0.1)
		fastest = maxf(fastest, pony.speed)
		if fastest > 5.0 and leaps[0] > 0 and i > 19:
			break
	Input.action_release("move_forward")
	dev._check(leaps[0] >= 1, "it jumps over the fence by itself (%d)" % leaps[0])
	dev._check(fastest > 5.0, "it canters (%.1f m/s)" % fastest)
	dev._check(farm.foal.beast != null and farm.foal.is_with_her(), "the foal runs with its mother")
	await _wait(0.6)
	var apart: float = world.planet.arc(farm.foal.beast.place, pony.global_position.normalized()) if farm.foal.beast != null else 99.0
	dev._check(apart < 4.0, "and is right beside her (%.1f m)" % apart)
	await _wait(1.0)
	await _tap("interact")
	await _wait(1.6)
	dev._check(not girl.riding and girl.is_on_floor(), "she has hopped off and stands on the ground")
	dev._check(pony.mode == pony.Mode.FREE, "it waits where she left it")
	# Through deep water, and taken away in the middle of a ride.
	pony.mount(girl)
	await _wait(0.9)
	pony.global_position = world.planet.ground_point(world.village(world.LAKE_AT + Vector2(-4.0, 0.0)))
	await _wait(1.5)
	dev._check(pony._wet and pony.global_position.length() > world.planet.water_level - 0.6, "it swims (%.2f under the water)" % (world.planet.water_level - pony.global_position.length()))
	girl.place(world.village(world.SPAWN), world.village(Vector2.ZERO))
	girl.leave(world.village(world.SPAWN), world.village(Vector2.ZERO))
	await _wait(0.8)
	dev._check(pony.mode == pony.Mode.FREE and world.planet.arc(pony.global_position.normalized(), pony.home) < 6.0, "she was taken away, and it went home")


## A forkful from the wagon over the fence to the ponies, and one to the cows.
func _hay_fork() -> void:
	var it = farm.hay_fork
	for to: Array in [[Vector2(-5.0, 5.4), Vector2(-5.2, 9.0)], [Vector2(-11.9, 3.4), Vector2(-16.0, 4.0)]]:
		_beside(it, Vector3(-0.3, 0.0, -1.1))
		await _wait(0.4)
		dev._check(it.reach_distance(girl.global_position) < 2.0 and it.prompt().contains("Ota"), "she can take hay from the wagon")
		await _tap("interact")
		await _until(func() -> bool: return it.carries_hay(), 4.0)
		dev._check(it.carries_hay() and not girl.riding, "she carries a forkful")
		dev._check(it.reach_distance(girl.global_position) == INF, "nobody to give it to here")
		_put(to[0], to[1])
		await _wait(0.5)
		dev._check(it.reach_distance(girl.global_position) < 1.0, "at the fence she may throw it")
		await _tap("interact")
		await _wait(1.6)
		dev._check(not it.carries_hay() and not girl.riding, "it is thrown")
	var eat := func() -> int:
		return world.wildlife.beasts.filter(func(b) -> bool: return b.kind in ["cow", "calf"] and b.hay > 0.0 and b.body.mood == "eat").size()
	await _wait(3.0)
	await _until(func() -> bool: return eat.call() == 2, 14.0)
	var cows: int = eat.call()
	dev._check(cows == 2, "the cow and the calf have come and eat (%d)" % cows)
	dev._check(farm.ponies.any(func(p) -> bool: return p._hay > 0.0 and p.critter.mood == "eat"), "a pony eats hay")


## What Hilla and Kaura tell is true just now, and a helper is thanked.
func _news() -> void:
	var news = farm.news
	Game.extra["farm_help"] = ["milk", "eggs"]
	Game.extra.erase("farm_thanks")
	Game.owned.erase("boots_cow")
	_put(Vector2(1.6, -3.4), Vector2(1.2, -2.6))
	farm.beds[0].set_grown(1.0)
	await _wait(1.3)
	dev._check(str(news.hilla.lines[0]).contains("kypsää"), "Hilla knows that something is ripe")
	dev._check(news._gives["Kaura"] == "", "no present yet")
	news.helped("hay")
	await _wait(1.3)
	dev._check(news._gives["Kaura"] == "boots_cow", "three kinds of work: Kaura has something for her")
	news.kaura._talk()
	await _wait(2.0)
	dev._check(Game.has("boots_cow"), "she has got the boots")
	await dev._finish_talk(dev.get_tree().root.find_child("Hud", true, false))
	await _wait(1.2)
	dev._check(news._gives["Kaura"] == "" and news.kaura.lines.size() > 3, "and only once")


## The brush out of its box, over Tuisku's side, and something new in its mane.
func _brushing() -> void:
	var pony = farm.ponies[1]
	var was := int(Game.extra.get("pony_finery", {}).get("Tuisku", -1))
	pony.go_home()
	_beside(farm.brushes, Vector3(0.0, 0.0, -0.8))
	await _wait(0.4)
	await _tap("interact")
	dev._check(farm.brushes.carries_brush(), "she has the brush")
	girl.leave((pony.global_transform * Vector3(1.0, 0.0, 0.0)).normalized(), pony.home)
	await _wait(0.4)
	dev._check(pony.prompt().contains("Harjaa"), "beside a pony she may brush it")
	await _tap("interact")
	await _until(func() -> bool: return pony.mode == pony.Mode.FREE, 9.0)
	dev._check(not girl.riding and not farm.brushes.carries_brush(), "the brush is in its box again")
	dev._check(int(Game.extra.get("pony_finery", {}).get("Tuisku", -1)) != was and not pony._finery.is_empty(), "it wears something new")


func _until(done: Callable, longest: float) -> void:
	var waited := 0.0
	while not done.call() and waited < longest:
		await _wait(0.1)
		waited += 0.1


## Puts her at a place given in the metres of a toy, on its ground.
func _beside(toy: Node3D, spot: Vector3) -> void:
	girl.leave((toy.global_transform * spot).normalized(), toy.global_position.normalized())
	world.rig.snap_to(girl)


func _milking() -> void:
	var it = farm.milking
	_beside(it, Vector3(-1.0, 0.0, 0.0))
	await _wait(0.4)
	var before: int = Game.count("milk")
	dev._check(it.prompt().contains("Lypsä"), "Mansikki can be milked")
	await _tap("interact")
	await _wait(1.3)
	dev._check(it.busy and girl.riding, "she sits on the stool")
	for i in it.ROUNDS:
		await _tap("interact")
		await _wait(0.2)
	await _until(func() -> bool: return not it.busy, 4.0)
	dev._check(Game.count("milk") > before, "milk in her bag")
	dev._check(not girl.riding and it.reach_distance(girl.global_position) == INF, "she is on her feet, and Mansikki rests")


func _eggs() -> void:
	var it = farm.nests[1]
	it.eggs = 2
	it._show()
	_beside(it, Vector3(0.0, 0.0, -1.0))
	await _wait(0.4)
	var before: int = Game.count("egg")
	await _tap("interact")
	await _until(func() -> bool: return it.eggs == 0 and not it.busy, 6.0)
	dev._check(Game.count("egg") == before + 2, "two eggs from under the hen")
	var with: Array = farm.nests.filter(func(nest) -> bool: return nest.hidden and nest.eggs > 0)
	dev._check(with.size() == 3, "three nests are hidden about the farm")


func _garden() -> void:
	Game.extra["farm_beds"] = []
	var bed = farm.beds[0]
	bed._refresh()
	_beside(bed, Vector3(0.3, 0.0, -0.8))
	await _wait(0.4)
	dev._check(bed.prompt().contains("Kylvä porkkanoita"), "an empty bed can be sown")
	await _tap("interact")
	await _until(func() -> bool: return not bed.busy, 6.0)
	dev._check(bed.grown() > 0.0 and bed.prompt().contains("Kastele"), "the seeds are in the earth and thirsty")
	await _tap("interact")
	await _until(func() -> bool: return not bed.busy, 6.0)
	await _wait(1.6)
	dev._check(bed.grown() > 0.3, "water makes it grow (%.2f)" % bed.grown())
	# Three hours later.
	Game.extra["farm_beds"][0][1] -= 10800.0
	await _wait(0.9)
	dev._check(bed.grown() >= 1.0 and bed.prompt().contains("porkkanat"), "it has grown while she was away")
	var before: int = Game.count("carrot")
	_beside(bed, Vector3(-0.3, 0.0, -0.8))
	await _wait(0.3)
	await _tap("interact")
	await _until(func() -> bool: return not bed.busy, 12.0)
	dev._check(Game.count("carrot") == before + 4 and bed.grown() == 0.0, "four carrots, and the bed is empty")


func _sheep() -> void:
	var it = farm.shearing
	_beside(it, Vector3(-1.1, 0.0, 0.0))
	await _wait(0.4)
	var before: int = Game.count("wool")
	await _tap("interact")
	await _wait(1.2)
	for i in it.SNIPS:
		await _tap("interact")
		await _wait(0.25)
	await _until(func() -> bool: return not it.busy, 5.0)
	dev._check(it.is_bare() and Game.count("wool") == before + 1, "Pilvi is small and pink, and there is wool")


func _sky() -> void:
	var it: Node3D = farm.tractor
	_beside(it, Vector3(1.2, 0.0, 0.3))
	await _wait(0.4)
	await _tap("interact")
	await _wait(1.8)
	await _tap("interact")
	dev._check(it.busy and it._honk < 0.4, "the tractor honks")
	await _tap("jump")
	await _wait(1.2)
	dev._check(not girl.riding and girl.is_on_floor(), "and she is down again")
	it = world.get_node("MillHill").balloon
	_beside(it, Vector3(0.8, 0.0, -0.6))
	await _wait(0.4)
	await _tap("interact")
	await _until(func() -> bool: return it._high > 6.0, 12.0)
	dev._check(it._high > 6.0 and girl.riding, "the balloon carries her up")
	await _wait(0.5)
	await _tap("interact")
	await _until(func() -> bool: return not it.busy, 14.0)
	await _wait(1.2)
	dev._check(not girl.riding and girl.is_on_floor(), "and down again")


func _apples() -> void:
	var it = farm.trees[0]
	_beside(it, Vector3(0.6, 0.0, 0.9))
	await _wait(0.4)
	await _tap("interact")
	await _until(func() -> bool: return not it.busy, 6.0)
	dev._check(it._loose.size() >= 4, "%d apples have fallen" % it._loose.size())
	await _wait(1.6)
	var before: int = Game.count("apple")
	for one: Array in it._loose.duplicate():
		if not is_instance_valid(one[0]):
			continue
		girl.leave(one[0].global_position.normalized(), it.global_position.normalized())
		await _wait(0.2)
	dev._check(Game.count("apple") >= before + 4, "she has gathered them")


## Rolling down the hill, grinding, and baking a pie from the choosing to the bag.
func _mill() -> void:
	var hill: Node3D = world.get_node("MillHill")
	_beside(hill.rolling, Vector3(0.4, 0.0, 0.4))
	await _wait(0.4)
	await _tap("interact")
	await _until(func() -> bool: return not hill.rolling.busy, 12.0)
	dev._check(world.planet.arc(girl.global_position.normalized(), hill.at(hill.ROLL_TO)) < 1.0, "she has rolled down the hill")
	_into(hill.mill, Vector3(-1.0, 0.3, -1.0))
	await _wait(0.4)
	var before: int = Game.count("flour")
	dev._check(hill.grinding.prompt().contains("Jauha"), "one can grind")
	hill.grinding.interact(girl)
	await _until(func() -> bool: return not hill.grinding.busy, 16.0)
	dev._check(Game.count("flour") == before + 2, "two bags of flour")
	var bake = hill.baking
	_into(hill.mill, Vector3(1.8, 0.3, -1.6))
	await _wait(0.4)
	before = Game.count("blueberry_pie")
	bake.last = 1
	bake.interact(girl)
	await _until(func() -> bool: return bake.stage == "choose", 4.0)
	await _tap("move_right")
	await _wait(0.2)
	bake.interact(girl)
	await _until(func() -> bool:
		if bake.stage in ["stir", "roll", "lay"]:
			bake.interact(girl)
		return bake.stage == "oven", 30.0)
	dev._check(bake.stage == "oven" and bake._tray.get_child_count() >= 10, "the pie is in the oven with nine berries on it")
	await _until(func() -> bool: return not bake.busy, 12.0)
	dev._check(Game.count("blueberry_pie") == before + 2 and not girl.riding, "two pieces for her bag")


func _let_go_later() -> void:
	await _wait(0.6)
	Input.action_release("move_forward")


func _into(house: Node3D, spot: Vector3) -> void:
	girl.leave((house.global_transform * spot).normalized(), house.global_position.normalized())
	girl.global_position = house.to_global(spot)
	world.rig.snap_to(girl)


## Out through the hatch of the loft into the haystack, and up again; and the ladder up to the loft.
func _hay() -> void:
	var barn: Node3D = farm.barn
	girl.global_position = barn.to_global(Vector3(1.25, 2.9, -2.2))
	girl.velocity = Vector3.ZERO
	await _wait(0.5)
	dev._check(barn.to_local(girl.global_position).y > 2.5, "she stands in the loft")
	var stack: Node3D = world.get_node("HayUnderHatch")
	world.rig.look_toward(stack.global_position)
	Input.action_press("move_forward")
	await _until(func() -> bool: return barn.to_local(girl.global_position).z < -3.9, 3.0)
	Input.action_release("move_forward")
	await _until(func() -> bool: return stack.hen != null, 3.0)
	dev._check(stack.hen != null, "she has landed in the hay, and a hen complains")
	await _wait(1.5)


# ------------------------------------------------------------ pictures

## The other things she does here: [the toy, where she stands beside it, how many presses, from where it is seen].
func _toy(word: String) -> Array:
	match word:
		"milk": return [farm.milking, Vector3(-1.0, 0.0, 0.0), 12]
		"shear": return [farm.shearing, Vector3(-1.1, 0.0, 0.0), 7]
		"egg": return [farm.nests[1], Vector3(0.0, 0.0, -1.0), 0]
		"tractor":
			return [farm.tractor, Vector3(1.3, 0.0, 0.3), 3]
		"balloon":
			return [world.get_node("MillHill").balloon, Vector3(0.9, 0.0, -0.6), 0]
		"apple":
			return [farm.trees[0], Vector3(0.5, 0.0, 0.9), 0]
		"hidden":
			farm.nests[3].fill()
			return [farm.nests[3], Vector3(0.3, 0.0, -0.9), 0]
	var which := int(word.right(1))
	return [farm.beds[which], Vector3(0.3, 0.0, -0.8), 0]

## ride/SECONDS/ACTIONS/SIDE: she rides over open ground for so long with these actions held (a+b); SIDE: side, front, back or hers.
## fence/SECONDS: toward the paddock's fence.
func stage(the_dev: Node, the_space: Node, word: String) -> void:
	_find(the_dev, the_space)
	var bits := word.split("/")
	match bits[0]:
		"hay":
			girl.global_position = farm.barn.to_global(Vector3(1.25, 2.9, -2.4))
			girl.velocity = Vector3.ZERO
			var eye: Vector3 = farm.barn.to_global(Vector3(4.5, 1.6, -9.5))
			world.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), eye).looking_at(farm.barn.to_global(Vector3(1.0, 1.5, -4.2)), farm.barn.global_basis.y), 0.01)
			await _wait(0.4)
			world.rig.look_toward(world.get_node("HayUnderHatch").global_position)
			Input.action_press("move_forward")
			await _wait(float(bits[1]))
			_let_go_later()
		"fork":
			# fork/take/SECONDS, fork/carry, fork/ponies|cows|sheep/SECONDS: at the wagon, with the hay on her fork, throwing it in.
			var fork = farm.hay_fork
			var to: Array = {"ponies": [Vector2(-5.0, 5.4), Vector2(-5.2, 9.0)], "cows": [Vector2(-11.9, 3.4), Vector2(-16.0, 4.0)], "sheep": [Vector2(-7.9, -7.6), Vector2(-12.0, -9.0)]}.get(bits[1], [Vector2(-1.2, 1.0), Vector2(-0.6, 9.0)])
			_beside(fork, Vector3(-0.9, 0.0, -1.5))
			await _wait(0.4)
			fork.interact(girl)
			if bits[1] == "take":
				await _wait(float(bits[2]))
				return
			await _until(func() -> bool: return fork.carries_hay(), 4.0)
			_put(to[0], to[1])
			await _wait(0.6)
			if bits[1] != "carry":
				fork.interact(girl)
				await _wait(float(bits[2]))
		"brush":
			# brush/WHICH/SECONDS/LOOK: she brushes a pony.
			var pony = farm.ponies[int(bits[1])]
			Game.extra["pony_finery"] = {pony.called: int(bits[3]) - 1}
			Game.extra["pony_friends"] = ["Kaneli", "Tuisku"]
			_beside(farm.brushes, Vector3(0.0, 0.0, -0.8))
			await _wait(0.4)
			farm.brushes.interact(girl)
			girl.leave((pony.global_transform * Vector3(1.0, 0.0, 0.0)).normalized(), pony.home)
			await _wait(0.4)
			pony.interact(girl)
			await _wait(float(bits[2]))
		"feed":
			# feed/KIND/WHAT/SECONDS: she holds WHAT out to the first animal of that KIND.
			for b in world.wildlife.beasts:
				if b.kind == bits[1]:
					Game.add(bits[2], 2)
					world.wildlife._rouse(b)
					girl.leave((b.place + b.facing * 1.3 / world.planet.ground_radius).normalized(), b.place)
					await _wait(0.5)
					b.full = 0.0
					world.wildlife.feed(b, bits[2])
					await _wait(float(bits[3]))
					break
		"across":
			# across/SECONDS: the way of luonto's test, and where she is every half second (metres from the farm's middle).
			girl.place(world.village(Vector2(-40, 20)), world.village(Vector2(-70, 50)))
			await _wait(0.3)
			Input.action_press("move_forward")
			Input.action_press("run")
			var track := ""
			for i in int(float(bits[1]) * 2.0):
				await _wait(0.5)
				var o: Vector2 = farm.metres(girl.global_position.normalized())
				track += " (%.1f,%.1f)" % [o.x, o.y]
			Input.action_release("move_forward")
			Input.action_release("run")
			print("  note  her way:", track)
		"roll", "grind", "bake":
			# roll/SECONDS, grind/SECONDS, bake/WHICH/STAGE/SECONDS: from the picture she gets herself.
			var hill: Node3D = world.get_node("MillHill")
			await _until(func() -> bool: return hill.rolling != null, 4.0)
			if bits[0] == "roll":
				_beside(hill.rolling, Vector3(0.4, 0.0, 0.4))
				await _wait(0.4)
				hill.rolling.interact(girl)
				await _wait(float(bits[1]))
				return
			_into(hill.mill, Vector3(-1.0, 0.3, -1.0) if bits[0] == "grind" else Vector3(2.9, 0.3, -0.9))
			await _wait(0.6)
			if bits[0] == "grind":
				hill.grinding.interact(girl)
				await _wait(float(bits[1]))
				return
			hill.baking.last = int(bits[1])
			hill.baking.interact(girl)
			await _until(func() -> bool: return hill.baking.stage == "choose", 5.0)
			await _wait(0.8)
			await _until(func() -> bool:
				if hill.baking.stage == bits[2]:
					return true
				if hill.baking.stage in ["choose", "stir", "roll", "lay"]:
					hill.baking.interact(girl)
				return false, 40.0)
			for i in int(bits[3]):
				if hill.baking.stage == bits[2] and bits[2] != "choose":
					hill.baking.interact(girl)
				await _wait(0.3)
		"do":
			# do/TOY/SECONDS[/GROWN]: milk, shear, egg, hidden, bed0 to bed7 (GROWN: 0 to 1), from the picture she gets herself.
			var toy := _toy(bits[1])
			if bits.size() > 3:
				toy[0].set_grown(float(bits[3]))
				toy[0]._funny = true
				toy[0]._look_again = 0.0
			_beside(toy[0], toy[1])
			await _wait(0.5)
			toy[0].interact(girl)
			if bits.size() > 4:
				toy[0]._funny = true
			var left := float(bits[2])
			await _wait(minf(left, 1.2))
			left -= 1.2
			while left > 0.0:
				if toy[2] > 0:
					toy[0].interact(girl)
				await _wait(minf(0.32, left))
				left -= 0.32
		"ride", "fence":
			var pony = farm.ponies[int(bits[4]) if bits.size() > 4 else 0]
			Game.extra["pony_friends"] = ["Kaneli", "Tuisku"]
			var from := Vector2(-3.0, 13.4) if bits[0] == "fence" else Vector2(-10.0, 12.0)
			var to := Vector2(-4.0, 0.0) if bits[0] == "fence" else Vector2(3.0, 10.8)
			pony.global_position = world.planet.ground_point(farm.at(from)) + farm.at(from) * 0.05
			pony.ahead = (farm.at(to) - farm.at(from)).normalized()
			girl.leave((pony.global_position + pony.global_basis.x).normalized(), farm.at(to))
			pony.mount(girl)
			await _wait(1.0)
			pony.ahead = (farm.at(to) - pony.global_position.normalized()).normalized()
			world.rig.look_toward(world.planet.ground_point(farm.at(to)))
			for action in bits[2].split("+", false):
				Input.action_press(action)
			if bits[3] != "hers":
				var place: Vector3 = {"side": Vector3(3.6, 0.9, -0.2), "front": Vector3(1.6, 0.9, -3.2), "back": Vector3(-1.4, 1.3, 3.0)}[bits[3]]
				world.rig.show_from(func() -> Transform3D:
					var up: Vector3 = pony.global_position.normalized()
					var at: Vector3 = pony.global_transform * place
					return Transform3D(Basis(), at).looking_at(pony.global_position + up * 0.75, up), 0.01)
			await _wait(float(bits[1]))
		"course":
			# course/WHICH/SECONDS: over one of the jumps, seen from its side.
			var pony = farm.ponies[0]
			Game.extra["pony_friends"] = ["Kaneli", "Tuisku"]
			var jump: Node3D = farm.get_node("Course").get_child(int(bits[1])) if farm.get_node("Course").get_child_count() > 0 else world.get_node("Jump" + bits[1])
			pony.mount(girl)
			await _wait(0.9)
			pony.global_position = jump.to_global(Vector3(0.0, 0.3, 3.6))
			pony.ahead = -jump.global_basis.z
			pony.speed = 4.0
			world.rig.look_toward(jump.global_position)
			Input.action_press("move_forward")
			var eye: Vector3 = jump.to_global(Vector3(3.2, 1.0, -1.6))
			world.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), eye).looking_at(jump.to_global(Vector3(0.0, 0.6, 0.0)), jump.global_basis.y), 0.01)
			await _wait(float(bits[2]))
		"mount", "offer":
			var pony = farm.ponies[0]
			Game.extra["pony_friends"] = ["Kaneli", "Tuisku"] if bits[0] == "mount" else []
			pony.go_home()
			pony.global_position = world.planet.ground_point(farm.at(Vector2(-3.0, 9.0)))
			pony.critter.mood = ""
			await _wait(0.3)
			girl.leave((pony.global_transform * Vector3(-1.1, 0.0, 0.1)).normalized(), pony.global_position.normalized())
			await _wait(0.3)
			pony.interact(girl)
			if bits[0] == "mount":
				world.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), pony.global_transform * Vector3(-2.2, 1.0, -2.2)).looking_at(pony.global_position + pony.global_basis.y * 0.6, pony.global_basis.y), 0.01)
			await _wait(float(bits[1]))
