extends RefCounted
## The park, the meadow and the picnics.

const FOODS := {"honey": 1, "carrot_cake": 1, "strawberry_cake": 2, "blueberry_pie": 1, "bun": 2, "strawberry": 3, "cookie": 2, "carrot": 2, "pancake": 1}


func _press(tree: SceneTree, action: String) -> void:
	Input.action_press(action)
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release(action)
	await tree.physics_frame
	await tree.physics_frame


func _until(tree: SceneTree, what: Callable, seconds: float) -> bool:
	var left := int(seconds * 60.0)
	while left > 0 and not what.call():
		left -= 1
		await tree.physics_frame
	return what.call()


## Pictures: "picnic-SECONDS[-foods,foods]": spreads the blanket where she stands and waits. With foods: sets them out,
## and "eat" at the end of them begins the meal.
func stage(dev: Node, space: Node, word: String) -> void:
	var tree: SceneTree = dev.get_tree()
	var parts := word.split("-")
	var picnic = tree.get_first_node_in_group("picnic")
	match parts[0]:
		"album":
			await _album(tree, parts)
		"band":  # "band-STRIKES": she plays
			var band = space.here.get_node("TownPark").band
			band.interact(null)
			for k in int(parts[1]):
				await tree.create_timer(0.36).timeout
				band._strike()
		"bread":  # "bread-SECONDS"
			space.here.get_node("TownPark").pond._throw()
			await tree.create_timer(float(parts[1])).timeout
		"boat":
			space.here.get_node("TownPark").pond._send()
			await tree.create_timer(float(parts[1])).timeout
		"cone":  # "cone-SECONDS"
			load("res://scripts/park/cone.gd").start(space.player, "cone_strawberry")
			await tree.create_timer(float(parts[1])).timeout
		"pick":  # "pick-MANY"
			var picking = space.here.get_node("Meadow").picking
			for k in int(parts[1]):
				picking._near = k * 3 % picking.places.size()
				picking.interact(null)
			await tree.create_timer(0.7).timeout
		"peek":
			space.here.get_node("Meadow")._peek()
			await tree.create_timer(1.2).timeout
		"flowers":  # "flowers-SECONDS": to the nearest cat; when nobody is near she smells them
			Game.add("bouquet")
			space.player._use_item("bouquet")
			await tree.create_timer(float(parts[1])).timeout
		"kite":  # "kite-WHICH-SECONDS[-jump]": it flies
			var flight = space.here.get_node("KiteFlight")
			flight.give_back()
			flight._which = int(parts[1]) - 1
			flight.take()
			await tree.create_timer(float(parts[2])).timeout
			if parts.size() > 3:
				Input.action_press("jump")
				await tree.create_timer(0.12).timeout
				Input.action_release("jump")
		"give":
			Game.add("bouquet")
			Game.add("picnic_basket")
			space.here.get_node("Meadow")._give_flowers()
			await tree.create_timer(1.8).timeout
		"salute":
			space.here.get_node("TownPark")._salute()
			await tree.create_timer(0.8).timeout
		"ice":  # "ice-SECONDS": at the cart; "ice-0-SECONDS": with the cone in her hand
			var cart = space.here.get_node("TownPark").cart
			cart.interact(null)
			await tree.create_timer(maxf(float(parts[1]), 0.5)).timeout
			if parts.size() > 2:
				if cart._strip != null:
					cart._strip.chosen = 1
				Game.coins = 50
				cart._buy()
				await tree.create_timer(float(parts[2])).timeout
		"whole":  # "whole-FOODS-pack|photo|album": all of a picnic
			await stage(dev, space, "picnic-0.1-" + parts[1])
			var it = picnic.now
			if it == null:
				return
			it.show_off()
			await _until(tree, func() -> bool: return it.guests.size() >= 2 and it.guests.all(func(g: Node3D) -> bool: return g.state == "here"), 14.0)
			while not it.laid.is_empty():
				it._take()
				await _until(tree, func() -> bool: return it._bite_time < 0.0, 5.0)
			await _until(tree, func() -> bool: return it._taken, 14.0)
			await tree.create_timer(0.6).timeout
			if parts[2] == "photo":
				return
			it.pack()
			if parts[2] == "album":
				await tree.create_timer(6.0).timeout
		"sky":  # "sky-FOODS-SECONDS[-SHAPE]": the whole picnic, and then she lies down and looks up
			await stage(dev, space, "whole-" + parts[1] + "-photo")
			await tree.create_timer(0.6).timeout
			picnic.now._lie_down()
			if parts.size() > 3:
				picnic.now._sky.first = [parts[3]]
			await tree.create_timer(float(parts[2])).timeout
			if parts.size() > 4:
				picnic.now._blow()
		"weigh":  # What the view is made of: the parts of the planet with the most triangles before the camera
			var eye: Camera3D = space.player.rig.camera
			var planes := eye.get_frustum()
			var heavy := {}
			for it in space.here.find_children("*", "GeometryInstance3D", true, false):
				var shape: Mesh = it.multimesh.mesh if it is MultiMeshInstance3D and it.multimesh != null else it.mesh if it is MeshInstance3D else null
				if shape == null or not it.is_visible_in_tree():
					continue
				var box: AABB = it.global_transform * it.get_aabb()
				var far: float = box.get_center().distance_to(eye.global_position)
				if it.visibility_range_end > 0.0 and far > it.visibility_range_end:
					continue
				if planes.any(func(p: Plane) -> bool: return p.distance_to(box.get_support(-p.normal)) > 0.0):
					continue
				var many := 0
				for k in shape.get_surface_count():
					var parts_of := shape.surface_get_arrays(k)
					many += (parts_of[Mesh.ARRAY_INDEX].size() if parts_of[Mesh.ARRAY_INDEX] != null else parts_of[Mesh.ARRAY_VERTEX].size()) / 3
				if it is MultiMeshInstance3D:
					many *= it.multimesh.visible_instance_count if it.multimesh.visible_instance_count >= 0 else it.multimesh.instance_count
				var path := String(space.here.get_path_to(it)).split("/")
				var part := path[0] + ("/" + path[1] if path.size() > 2 else "") + " " + shape.resource_path.get_file()
				var sum: Array = heavy.get(part, [0, 0, 0.0])
				heavy[part] = [sum[0] + many, sum[1] + 1, maxf(sum[2], far)]
			var order := heavy.keys()
			order.sort_custom(func(a: String, b: String) -> bool: return heavy[a][0] > heavy[b][0])
			for part: String in order.slice(0, 32):
				print("shot: ", heavy[part][0] / 1000, " k  ", heavy[part][1], " x  ", part, "  (to ", int(heavy[part][2]), " m)")
		"map":  # "map-FOODS-SECONDS": the picnic, and then a guest gives her a treasure map
			await stage(dev, space, "whole-" + parts[1] + "-photo")
			await tree.create_timer(0.6).timeout
			picnic.now._give(picnic.now.guests[0].get_instance_id(), "bouquet", true)
			await tree.create_timer(float(parts[2])).timeout
		"shapes":  # "shapes-stars|clouds": all of them side by side, before the camera
			var cam: Camera3D = space.player.rig.camera
			var show := load("res://scripts/picnic/sky_show.gd")
			var list: Array = (show.STARS if parts[1] == "stars" else show.CLOUDS).keys()
			for k in list.size():
				var one: MeshInstance3D = show.new()
				one.stars = parts[1] == "stars"
				one.first = [list[k]]
				cam.add_child(one)
				one.position = Vector3((k % 4 - 1.5) * 3.3, 2.6 - 2.5 * (k / 4), -7.6)
				one.next()
				tree.create_timer(6.2).timeout.connect(one.queue_free)
			await tree.create_timer(5.5).timeout
		"picnic":
			for id: String in FOODS:
				if Game.count(id) == 0:
					Game.add(id, FOODS[id])
			if parts.size() > 3:
				Game.extra["picnics"] = {"cloths": ["stars", "daisies", "stripes", "paws", "clouds"], "cloth": parts[3]}
			if not Game.has("picnic_basket"):
				Game.add("picnic_basket")
			if picnic.now != null:
				picnic.now._break_off()
				await tree.process_frame
			await tree.create_timer(0.3).timeout
			picnic.call_here()
			if picnic.now == null:
				print("shot: NO ROOM for a blanket here")
				return
			if parts.size() > 2 and parts[2] != "":
				await _until(tree, func() -> bool: return picnic.now == null or picnic.now.state == "lay", 7.0)
				for id: String in parts[2].split(","):
					if id == "eat":
						await tree.create_timer(7.5).timeout
						picnic.now._begin()
						await tree.create_timer(0.4).timeout
						picnic.now._take()
						continue
					var strip = picnic.now._strip
					for k in strip.foods.size():
						if strip.foods[k][0] == id:
							strip.chosen = k
					picnic.now._lay()
					await tree.create_timer(0.55).timeout
			await tree.create_timer(maxf(float(parts[1]), 0.02)).timeout


## "album-PLACE[-new]": the album is open there.
func _album(tree: SceneTree, parts: PackedStringArray) -> void:
	var G = load("res://scripts/picnic/guests.gd")
	var met := {}
	for place: String in ["park", "meadow", "village"]:
		for id: String in G.of(place).slice(0, 3 if place == "park" else 2):
			met[id] = 1
	Game.extra["picnics"] = {"met": met, "last": {"park": {"who": [], "food": []}}}
	if parts[1] == "sky":  # "album-sky[-all]"
		var shows = load("res://scripts/picnic/sky_show.gd")
		var seen := {}
		for id: String in shows.CLOUDS.keys().slice(0, 10 if parts.size() > 2 else 7):
			seen[id] = 1
		for id: String in shows.STARS.keys().slice(0, 6 if parts.size() > 2 else 3):
			seen["star_" + id] = 1
		Game.extra["picnics"]["sky"] = seen
		parts = PackedStringArray(["album", "sky"])
	var info := {"place": parts[1]}
	if parts.size() > 2:
		info["news"] = G.of(parts[1]).slice(0, 2)
		info["prize"] = "cloth:daisies"
	Game.page_requested.emit("res://scripts/ui_picnics.gd", info)
	await tree.create_timer(float(parts[3]) if parts.size() > 3 else 4.5).timeout


func run(dev: Node, space: Node) -> void:
	_dev = dev
	dev._check(space.here.planet._paths.size() < space.here.planet.MAX_PATHS, "all roads have room (%d pieces)" % space.here.planet._paths.size())
	var Guests = load("res://scripts/picnic/guests.gd")
	var missing := []
	for id: String in Guests.GUESTS:
		if not Guests.is_here(id):
			missing.append(id)
	dev._check(missing.is_empty(), "every guest has a body %s" % [missing])
	await _test_park(dev, space)
	await _test_meadow(dev, space)
	await _test_picnic(dev, space)


## She walks from one place to another (both in metres from the middle of `area`), and gets there.
func _walk(tree: SceneTree, space: Node, area: Vector2, from: Vector2, to: Vector2, seconds: float) -> float:
	var world = space.here
	var dev = _dev
	space.player.leave(world.around(area, from), world.around(area, to))
	for i in 6:
		await tree.physics_frame
	var goal: Vector3 = world.around(area, to)
	space.rig.look_toward(goal)
	for i in int(seconds * 60.0):
		if world.planet.arc(space.player.global_position.normalized(), goal) < 0.4:
			break
		dev._steer(space, goal)
		await tree.physics_frame
	dev._let_go()
	await tree.physics_frame
	return world.planet.arc(space.player.global_position.normalized(), goal)


var _dev: Node


func _test_park(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var world = space.here
	var player = space.player
	var park = world.get_node("TownPark")
	dev._check(await _walk(tree, space, world.PARK_AT, Vector2(0.0, 12.0), Vector2(0.0, 3.6), 6.0) < 0.8, "she walks in through the gate")
	var left: float = await _walk(tree, space, world.PARK_AT, park.HILL + Vector2(0.0, 5.0), park.HILL + Vector2(0.0, 1.75), 5.0)
	dev._check(left < 0.8 and world.planet.over_ground(player.global_position) > 0.25, "and up the steps of the bandstand (%.2f m left, %.2f m up)" % [left, world.planet.over_ground(player.global_position)])
	left = await _walk(tree, space, world.PARK_AT, park.BRIDGE + Vector2(-4.0, 0.0), park.BRIDGE + Vector2(3.8, 0.0), 8.0)
	dev._check(left < 0.8, "over the red bridge without a bath (%.2f m left)" % left)
	# The band.
	var band = park.band
	player.leave(world.around(world.PARK_AT, park.HILL), world.around(world.PARK_AT, park.HILL + Vector2(0.0, 4.0)))
	await tree.physics_frame
	band.interact(player)
	for i in 4:
		await tree.physics_frame
	dev._check(band.is_ridden(), "she stands at the glockenspiel")
	for i in 16:
		await _press(tree, "interact")
	dev._check(band.strikes == 16 and band.playing == 3, "sixteen strikes, and the whole band plays (%d, %d)" % [band.strikes, band.playing])
	await _press(tree, "back")
	dev._check(not player.riding and tree.root.find_child("Hud", true, false)._bar.visible, "○ and she is free again")
	band._since = 99.0
	dev._check(await _until(tree, func() -> bool: return band.playing == 0, 12.0), "the band stops by itself")
	# Ice cream.
	Game.coins = 10
	park.cart.interact(player)
	await tree.create_timer(0.5).timeout
	await _press(tree, "interact")
	dev._check(Game.coins == 6 and player.get_node_or_null("Cone") != null and not player.riding, "an ice cream costs four coins, and she has it in her hand (%d left)" % Game.coins)
	player.get_node("Cone")._time = 2.3 * 8.0
	player.get_node("Cone")._licks = 8
	dev._check(await _until(tree, func() -> bool: return player.get_node_or_null("Cone") == null, 4.0), "and at last it is eaten")
	dev._check(not player.girl._posture.is_valid(), "her hands are free")
	Game.coins = 0
	park.cart.interact(player)
	await tree.create_timer(0.5).timeout
	await _press(tree, "interact")
	dev._check(Game.coins == 0 and player.get_node_or_null("Cone") != null, "who has no coins gets one for nothing")
	player.get_node("Cone")._end()
	# Bread for the ducks, and the boat.
	park.pond._throw()
	dev._check(await _until(tree, func() -> bool: return park.pond._crumbs.is_empty(), 25.0), "the ducks eat all the bread (%d left)" % park.pond._crumbs.size())
	park.pond._send()
	await tree.create_timer(3.0).timeout
	dev._check(park.pond._boat_pos.distance_to(park.pond._boat_dock) > 1.0, "the boat sails away")
	park.pond._send()
	dev._check(await _until(tree, func() -> bool: return park.pond._sail < 0.0, 20.0), "and comes when it is called")
	# The maze has a way in.
	var here: Vector2 = park.MAZE + Vector2(4.4, 0.0)
	left = 0.0
	var stuck := ""
	for step: Vector2 in [Vector2(3.0, 0.0), Vector2(2.72, 1.13), Vector2(2.08, 2.08), Vector2(1.13, 2.72), Vector2(0.0, 2.95), Vector2(-1.13, 2.72), Vector2(-2.08, 2.08), Vector2(-2.72, 1.13), Vector2(-2.95, 0.0), Vector2(-1.82, 0.0), Vector2(-1.68, -0.70), Vector2(-1.29, -1.29), Vector2(-0.70, -1.68), Vector2(0.0, -1.82), Vector2(0.70, -1.68), Vector2(1.29, -1.29), Vector2(1.68, -0.70), Vector2(1.82, 0.0), Vector2(0.75, 0.0)]:
		var far: float = await _walk(tree, space, world.PARK_AT, here, park.MAZE + step, 3.0)
		if far > 0.8:
			stuck += "%s: %.2f m left " % [step, far]
		left = maxf(left, far)
		here = park.MAZE + step
	dev._check(left < 0.8, "there is a way to the middle of the maze (%.2f m) %s" % [left, stuck])


func _test_meadow(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var world = space.here
	var player = space.player
	var meadow = world.get_node("Meadow")
	var picking = meadow.picking
	for k in 5:
		player.leave(picking._flowers[k][2], world.around(world.MEADOW_AT, Vector2.ZERO))
		await tree.physics_frame
		await tree.physics_frame
		var away: float = picking.reach_distance(player.global_position)
		dev._check(away < 1.3, "a flower to pick (%.2f m)" % away)
		picking.interact(player)
	dev._check(Game.count("bouquet") == 1 and picking.picked.is_empty(), "five flowers are a bouquet")
	dev._check(picking._flowers.filter(func(f: Array) -> bool: return f[3] > 0.0).size() == 5, "and are gone from the meadow for a while")
	Game.add("picnic_basket")
	await meadow._give_flowers()
	dev._check(Game.count("bouquet") == 0 and int(Game.extra["flowers_given"]) == 1, "Mummo Ruusu has them now")
	Game.owned.erase("picnic_basket")
	# △ gives a bunch to any cat.
	Game.add("bouquet", 2)
	Game.extra.erase("flowers")

	player.leave(world.around(world.MEADOW_AT, Vector2(-4.5, 7.6)), world.around(world.MEADOW_AT, Vector2(-4.5, 9.2)))
	await tree.physics_frame
	player._use_item("bouquet")
	dev._check(await _until(tree, func() -> bool: return not (Game.extra.get("flowers", {}) as Dictionary).is_empty(), 4.0) and Game.count("bouquet") == 1, "△ gives the flowers to the cat beside her: %s" % str(Game.extra.get("flowers")))
	player.leave(world.around(world.MEADOW_AT, Vector2(3.0, 12.0)), world.around(world.MEADOW_AT, Vector2(-4.5, 9.2)))
	await _until(tree, func() -> bool: return not world.get_node("Bouquet")._busy, 3.0)
	player._use_item("bouquet")
	dev._check(Game.count("bouquet") == 1 and world.get_node("Bouquet")._busy, "alone she smells them and keeps them")
	Game.add("bouquet", -1)
	await _until(tree, func() -> bool: return not world.get_node("Bouquet")._busy, 3.0)
	# Leija's kites.
	var flight = world.get_node("KiteFlight")
	player.leave(world.around(world.MEADOW_AT, Vector2(-5.4, 9.2)), world.around(world.MEADOW_AT, Vector2(-5.4, 12.0)))
	for i in 20:
		await tree.physics_frame
	dev._check(flight.reach_distance(player.global_position) < 1.0 and flight.prompt() == "[E]  Lennätä leijaa", "at the spool □ takes the kite")
	flight.interact(player)
	dev._check(flight.flying and not flight.pegged.visible, "she has it, and it is gone from the spool")
	player.leave(world.around(world.MEADOW_AT, Vector2(1.0, 6.0)), world.around(world.MEADOW_AT, Vector2(1.0, 0.0)))
	await tree.create_timer(2.0).timeout
	var still: float = flight._at.length() - player.global_position.length()
	Input.action_press("move_forward")
	Input.action_press("run")
	await tree.create_timer(2.4).timeout
	var ran: float = flight._at.length() - player.global_position.length()
	dev._check(still > 1.0 and ran > still + 1.0, "it flies higher when she runs (%.1f m, %.1f m)" % [still, ran])
	Input.action_release("run")
	Input.action_release("move_forward")
	await tree.create_timer(0.3).timeout
	await _press(tree, "jump")
	dev._check(await _until(tree, func() -> bool: return flight._turns > 0, 1.0), "and turns a loop when she jumps")
	await _until(tree, func() -> bool: return player.is_on_floor(), 2.0)
	flight.interact(player)
	dev._check(not flight.flying and flight.pegged.visible and not player.girl._posture.is_valid(), "□ winds it in, and her hands are free")
	flight.take()
	await tree.create_timer(0.3).timeout
	var seat := Node3D.new()
	world.add_child(seat)
	seat.global_transform = player.global_transform
	player.board(seat)
	await tree.create_timer(0.3).timeout
	dev._check(not flight.flying, "when she sits down on something it is wound in by itself")
	player.leave(player.global_position.normalized(), world.around(world.MEADOW_AT, Vector2.ZERO))
	seat.queue_free()
	meadow._peek()
	dev._check(await _until(tree, func() -> bool: return meadow._peeks < 0.0, 6.0), "who lives in the hollow has looked out and gone in")
	dev._check(await _until(tree, func() -> bool: return not picking._pose.is_valid() or player.girl._posture != picking._pose, 6.0), "her hands are free")


## A whole picnic as a child does it: the basket from the grandmother, the blanket, the food, the guests, the album.
func _test_picnic(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var world = space.here
	var player = space.player
	var hud = tree.root.find_child("Hud", true, false)
	var picnic = tree.get_first_node_in_group("picnic")
	var G = load("res://scripts/picnic/guests.gd")
	Game.extra.erase("picnics")
	dev._check(not Game.has("picnic_basket"), "a new child has no picnic basket")
	var by: Vector3 = picnic.ruusu.global_position.normalized()
	player.leave(world.around(world.MEADOW_AT, picnic.RUUSU + Vector2(0.5, -1.3)), by)
	await _until(tree, func() -> bool: return player.nearest == picnic.ruusu if "nearest" in player else true, 1.0)
	picnic.ruusu.interact(player)
	await tree.physics_frame
	dev._check(hud._talk_box.visible, "Mummo Ruusu talks to her")
	for i in 6:
		if hud._talk_box.visible:
			hud._next_line()
			await tree.create_timer(0.1).timeout
	await _until(tree, func() -> bool: return Game.has("picnic_basket"), 2.0)
	dev._check(Game.has("picnic_basket") and Game.bar_selected() == "picnic_basket", "and gives her the basket, which is at once in her hand")
	# In every place there is room somewhere near its middle, the guests are three, and each likes something.
	for place: String in G.PLACES:
		var who: Array = G.of(place)
		dev._check(who.size() >= 2 and who.all(func(id: String) -> bool: return not G.wants(id).is_empty()), "%s has its guests (%d)" % [place, who.size()])
		dev._check(who.slice(0, 2).any(func(id: String) -> bool: return G.wants(id).any(func(f: String) -> bool: return f in G.ALWAYS)), "%s: what is always in the basket brings somebody" % place)
		for id: String in who:
			dev._check(G.wants(id).all(func(f: String) -> bool: return Game.Items.ITEMS.has(f)), "%s wants things that exist" % id)
	# On most open ground there is room.
	var dice := RandomNumberGenerator.new()
	dice.seed = 6
	for place: Array in [["meadow", world.MEADOW_AT, 10.0], ["the park", world.PARK_AT, 11.0], ["the mill", world.MILL_AT, 8.0], ["the beach", world.BEACH_AT, 5.0], ["the birches", world.BIRCHES_AT, 9.0], ["the spruces", world.SPRUCES_AT, 11.0], ["the farm", world.FARM_AT, 11.0]]:
		var room := 0
		var tried := 0
		for i in 60:
			var dir: Vector3 = world.around(place[1], Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(1.0, place[2]))
			if tried >= 24 or world.planet.bank_distance(dir) < 0.6:
				continue
			tried += 1
			room += int(picnic.find_spot(world.planet.ground_point(dir), world.planet.upright_basis(dir, by).z) != null)
		dev._check(room >= tried * 0.75, "%s: room for a blanket at %d of %d places" % [place[0], room, tried])
	# On a road there is no room: she looks beside it, or says no.
	Game.add("carrot_cake")
	Game.add("strawberry", 2)
	player.leave(world.around(world.MEADOW_AT, Vector2(4.5, 1.0)), world.around(world.MEADOW_AT, Vector2(4.5, 6.0)))
	for i in 20:
		await tree.physics_frame
	await _press(tree, "eat")
	dev._check(picnic.now != null, "△ spreads the blanket")
	if picnic.now == null:
		return
	var it = picnic.now
	dev._check(world.planet.path_distance(it.global_position.normalized()) > 1.0, "not on a road")
	dev._check(await _until(tree, func() -> bool: return it.state == "lay", 6.0), "she sits down on it")
	var there := func() -> int: return it.guests.filter(func(g: Node3D) -> bool: return is_instance_valid(g) and g.state == "here").size()
	await _press(tree, "interact")   # bread
	dev._check(it.laid.size() == 1 and it.laid[0][0] == "bread", "□ puts the bread on the blanket")
	await _press(tree, "ui_right")
	await _press(tree, "ui_right")
	await _press(tree, "interact")   # apple
	dev._check(it.laid.size() == 2 and it.laid[1][0] == "apple", "the stick chooses, □ puts the apple there too (%s)" % str(it.laid.map(func(l: Array) -> String: return l[0])))
	it._strip.chosen = it._strip.foods.map(func(f: Array) -> String: return f[0]).find("strawberry")
	await _press(tree, "interact")
	dev._check(Game.count("strawberry") == 1, "her own strawberry is taken from her bag (%d left)" % Game.count("strawberry"))
	await _press(tree, "eat")
	dev._check(it.state == "eat", "△ begins the meal")
	dev._check(await _until(tree, func() -> bool: return there.call() >= 2, 14.0), "at least two guests have sat down (%d)" % there.call())
	for g: Node3D in it.guests:
		dev._check(g.global_position.distance_to(it.global_position) < 1.9, "%s sits at the blanket (%.2f m)" % [g.id, g.global_position.distance_to(it.global_position)])
	for k in 3:
		await _press(tree, "interact")
		await _until(tree, func() -> bool: return it._bite_time < 0.0, 5.0)
	dev._check(it.eaten.size() == 3 and it.state == "after", "everything has been eaten (%d)" % it.eaten.size())
	await _until(tree, func() -> bool: return it._taken, 12.0)
	dev._check(it._taken, "a photograph is taken")
	await _press(tree, "eat")
	await tree.process_frame
	dev._check(hud._page != null, "△ opens the album")
	hud.close_window()
	for i in 25:
		await tree.physics_frame
	# The clouds.
	await _press(tree, "interact")
	dev._check(it.state == "sky", "□ she leans back and looks at the clouds")
	dev._check(await _until(tree, func() -> bool: return it._sky.shown != "" and it._found_at > 0.0, 12.0), "a cloud turns into something (%s)" % it._sky.shown)
	var before: String = it._sky.shown
	await _press(tree, "interact")
	dev._check(await _until(tree, func() -> bool: return it._sky.shown != before and it._found_at > 0.0, 8.0), "she blows at it, and it turns into something else (%s)" % it._sky.shown)
	dev._check((picnic.album()["sky"] as Dictionary).size() == 2, "both are remembered")
	await _press(tree, "back")
	dev._check(it.state == "after" and it.is_ridden(), "○ she sits up again")
	for i in 20:
		await tree.physics_frame
	await _press(tree, "back")
	dev._check(it.state == "pack", "○ packs it all up")
	dev._check(await _until(tree, func() -> bool: return not player.riding, 5.0), "and she stands on her own feet")
	dev._check(player.global_position.length() > world.planet.ground_point(player.global_position.normalized()).length() - 0.1, "on the ground")
	await _until(tree, func() -> bool: return hud._page != null, 2.0)
	dev._check(hud._page != null, "new guests: the album opens by itself")
	hud.close_window()
	var all: Dictionary = picnic.album()
	dev._check(all["count"] == 1 and all["met"].size() >= 2 and all["log"][0]["at"] == "meadow", "it is remembered: %s" % str(all))
	dev._check(not player.girl._posture.is_valid() and hud._bar.visible, "her hands are free and the action bar is back")
	# She may be taken away in the middle of it.
	for i in 30:
		await tree.physics_frame
	await _press(tree, "eat")
	dev._check(await _until(tree, func() -> bool: return picnic.now != null and picnic.now.state == "lay", 6.0), "a second picnic")
	it = picnic.now
	it._strip.chosen = it._strip.foods.map(func(f: Array) -> String: return f[0]).find("carrot_cake")
	await _press(tree, "interact")
	dev._check(Game.count("carrot_cake") == 0, "the cake is on the blanket")
	player.leave(world.village(Vector2(0.0, 5.0)), world.village(Vector2.ZERO))
	for i in 10:
		await tree.physics_frame
	dev._check(picnic.now == null and Game.count("carrot_cake") == 1 and hud._bar.visible and not player.riding, "taken away, everything packs itself and the cake is in her bag again")
	# Ten different clouds and stars bring a blanket with the sky on it.
	var won := ""
	for id: String in load("res://scripts/picnic/sky_show.gd").CLOUDS:
		won += picnic.seen_in_sky(id)
	Game.page_requested.emit("res://scripts/ui_picnics.gd", {"place": "sky"})
	await tree.process_frame
	await tree.process_frame
	var pages := tree.root.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n.get_script() == load("res://scripts/picnic/sky_page.gd"))
	dev._check(pages.size() == 2 and pages[0].seen.size() >= 10, "the album has a page for the clouds and one for the stars (%d)" % pages.size())
	if not pages.is_empty():
		var book: Control = pages[0].get_parent().get_parent()
		book.turn(1)
		dev._check(book._at == 0, "and after them it begins again")
		book.hud.close_window()
	await tree.create_timer(0.3).timeout
	dev._check(won == "cloth:clouds" and "clouds" in picnic.cloths(), "all the clouds seen: a blanket with clouds on it, once")
	# A whole place brings a prize.
	for id: String in G.of("park"):
		Game.extra["picnics"]["met"].erase(id)
	var told: Array = picnic.remember("park", G.of("park"), ["bread"], [])
	dev._check(told[1] != "" and "park" in picnic.album()["full"], "a full page brings something: %s" % told[1])
	var again: Array = picnic.remember("park", G.of("park"), ["bread"], [])
	dev._check(again[1] == "", "but only once")
