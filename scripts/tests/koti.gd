extends RefCounted
## Tests of her home (scripts/home.gd and scripts/home/): she walks through all the rooms and
## uses what is in them.
##
## For pictures: stage=koti:WORDS in an album list, the words joined with commas:
##     at/ROOM/x/z/turn    she stands there (metres as on the plan) and faces that way (degrees: 0 is
##                         toward the front door, 180 away from it, 90 toward the left of the plan)
##     pitch/-20           how far the camera looks down,  zoom/3   how far behind her it is
##     look/170            the camera looks that way, and not the way she faces
##     day/0.2             another time of the day
##     have/furn_rug       she has bought it; have/clothes/40 forty garments, have/clothes all, have/furniture
##     wear/ID/ID          she puts these on
##     keep                two of the dress forms wear something
##     plan/ROOM/9         the whole room from nine metres above, as on the plan

const Samples := preload("res://scripts/home/samples.gd")
const Plan := preload("res://scripts/home/plan.gd")
const Treasures := preload("res://scripts/treasures.gd")


func run(dev, space) -> void:
	var tree: SceneTree = dev.get_tree()
	var home = space.room
	home.go(true)
	await tree.create_timer(1.2).timeout
	dev._check(space.player.indoors and space.player.is_on_floor(), "the door takes her inside her home")
	while home.rooms.values().any(func(r) -> bool: return not r.done):
		await tree.process_frame
	for id: String in home.rooms:
		dev._check(home.rooms[id].done, "%s is built" % id)
	var player = space.player
	# The vaatehuone shows all that she owns and is not wearing.
	own("clothes", 12)
	Game._touch()
	await tree.process_frame
	var mine: Array = Game.owned.keys().filter(func(id: String) -> bool:
		return Items.ITEMS.get(id, {}).has("wear") and not Game.is_wearing(id) and preload("res://scripts/look.gd").suits(id, Game.look()))
	var there: Array = home.rooms["vaatehuone"].hanging()
	dev._check(mine.size() > 5 and mine.all(func(id: String) -> bool: return id in there), "all her clothes are in the vaatehuone: %d of %d, not %s" % [there.size(), mine.size(), mine.filter(func(id: String) -> bool: return id not in there)])
	# Everything one can sit on lets go of her again, and she stands in the same room.
	for place: Array in [["tupa", -2.0, 2.4, "Istu"], ["tupa", 2.2, -0.4, "Istu"], ["makuuhuone", -8.3, 7.2, "Istu"], ["kylpyhuone", -10.2, 1.9, "Kylpyyn"], ["leikkihuone", 6.9, 4.6, "Keinu"],
			["leikkihuone", 10.9, 3.9, "Istu"], ["tornihuone", 6.9, -4.2, "Lepää"], ["kokoelmahuone", -9.95, -1.7, "Istu"]]:
		put(home, Vector3(place[1], Plan.FLOORS[place[0]] + 0.05, place[2]), 0.0)
		await tree.create_timer(0.5).timeout
		dev._check(use(space, place[3]), "%s: %s can be used" % [place[0], place[3]])
		await tree.create_timer(1.3).timeout
		dev._check(player.riding, "%s: she sits (%s)" % [place[0], place[3]])
		if place[3] == "Kylpyyn":
			use(space, "Läiskytä")
			await tree.create_timer(0.5).timeout
			dev._check(player.riding, "she splashes and stays in the tub")
		Input.action_press("jump")
		await tree.create_timer(0.1).timeout
		Input.action_release("jump")
		await tree.create_timer(1.3).timeout
		dev._check(not player.riding and home.now == place[0] and player.is_on_floor(), "%s: she stands on the floor again after %s (%s)" % [place[0], place[3], home.now])
	# Up the stairs of the tower on her own feet, and to the slide.
	put(home, Vector3(8.2, Plan.FLOORS["leikkihuone"] + 0.05, 0.4), 0.0)
	await tree.create_timer(0.5).timeout
	var way: Array[Vector3] = [Vector3(8.2, 0.0, -1.4), Vector3(8.2, 0.0, -2.75)]
	for k in 21:
		way.append(preload("res://scripts/home/portaat.gd").on_stairs(k / 20.0, 1.85))
	await _walk(dev, space, home, way)
	dev._check(home.now == "tornihuone", "she walks up to the tower room (%s)" % home.now)
	await _walk(dev, space, home, [Vector3(8.75, 0.0, -2.5), Vector3(8.75, 0.0, -1.4)] as Array[Vector3])
	await tree.create_timer(6.0).timeout
	dev._check(not player.riding and home.now == "leikkihuone", "she walks onto the slide and is down in the playroom (%s)" % home.now)
	# Down the slide.
	put(home, Vector3(8.75, Plan.FLOORS["tornihuone"] + 0.05, -2.6), PI)
	await tree.create_timer(0.5).timeout
	dev._check(use(space, "Liu'u"), "the slide can be used")
	await tree.create_timer(6.0).timeout
	dev._check(not player.riding and home.now == "leikkihuone", "the slide ends in the playroom (%s)" % home.now)
	# The tower of blocks falls after the seventh, and can be built again.
	put(home, Vector3(10.4, Plan.FLOORS["leikkihuone"] + 0.05, 2.7), -PI * 0.5)
	await tree.create_timer(0.5).timeout
	for k in 7:
		dev._check(use(space, "Pinoa"), "block %d goes on the tower" % (k + 1))
		await tree.create_timer(0.5).timeout
	await tree.create_timer(3.0).timeout
	dev._check(home.rooms["leikkihuone"]._stacked == 0 and use(space, "Pinoa"), "it falls, and one can begin again")
	# The telescope shows a planet and gives the view back.
	put(home, Vector3(7.25, Plan.FLOORS["tornihuone"] + 0.15, -5.6), PI * 0.25)
	await tree.create_timer(0.5).timeout
	dev._check(use(space, "Katso"), "the telescope can be used")
	await tree.create_timer(1.8).timeout
	dev._check(home.rooms["tornihuone"]._sky.visible, "it shows the sky")
	Input.action_press("jump")
	await tree.create_timer(0.1).timeout
	Input.action_release("jump")
	await tree.create_timer(1.5).timeout
	dev._check(not player.riding and not home.rooms["tornihuone"]._sky.visible, "and she is back in the tower")
	await _memories(dev, space)
	await _goods(dev, space)
	await _samples(dev, space)
	await _seen(dev, space)
	# A night's sleep.
	put(home, Vector3(-7.0, Plan.FLOORS["makuuhuone"] + 0.05, 8.9), deg_to_rad(180.0))
	await tree.create_timer(0.5).timeout
	dev._check(use(space, "Nuku"), "the bed can be used")
	await tree.create_timer(1.6).timeout
	dev._check(player.riding, "she lies in the bed")
	await tree.create_timer(11.0).timeout
	dev._check(not player.riding and not home._busy and home._fade.modulate.a < 0.01, "she wakes up and it is light")
	# One plaque for each kind of fish.
	Game.caught()[Items.FISH.keys()[0]] = 1
	Game.caught()[Items.FISH.keys()[3]] = 2
	Game._touch()
	await tree.process_frame
	var plaques: Array = home._fish_wall.get_children().filter(func(it: Node) -> bool: return it.has_meta("plaque") and not it.is_queued_for_deletion())
	dev._check(plaques.size() == Items.FISH.keys().filter(func(id: String) -> bool: return int(Game.caught().get(id, 0)) > 0).size(), "a plaque for each kind of fish")
	home.go(false)
	await tree.create_timer(1.5).timeout
	dev._check(not player.indoors, "she goes out again")


## The cases of the treasures, the great crown, the album of the picnics and the vase.
## She walks along these places with the real stick.
func _walk(dev, space, home, way: Array[Vector3]) -> void:
	var tree: SceneTree = dev.get_tree()
	var p = space.player
	Input.action_press("move_forward")
	for goal in way:
		var n := 0
		while n < 150:
			var at: Vector3 = home._room.global_transform.affine_inverse() * p.global_position
			if Vector2(at.x - goal.x, at.z - goal.z).length() < 0.25: break
			p.rig.look_toward(home._room.global_transform * Vector3(goal.x, at.y, goal.z))
			await tree.physics_frame
			n += 1
	Input.action_release("move_forward")


func _memories(dev, space) -> void:
	var tree: SceneTree = dev.get_tree()
	var home = space.room
	var hud = tree.root.find_child("Hud", true, false)
	var gallery = home.rooms["kokoelmahuone"]
	var before_it: Dictionary = Game.extra.duplicate(true)
	put(home, Vector3(-9.2, 0.05, -3.25), 0.0)
	Game.extra["treasures"] = 5
	Game._touch()
	await tree.create_timer(0.4).timeout
	dev._check(use(space, "Katso aarteita"), "the cases can be looked at with nothing in them, and a broken save does no harm")
	await tree.create_timer(0.5).timeout
	if hud._page != null:
		hud._page.take()
		dev._check(not hud._page.near, "an empty place gives nothing")
		hud.close_window()
	await tree.create_timer(0.4).timeout
	Game.extra["treasures"] = {"king_bell": 1, "king_cup": 2, "space_star_jar": 1, "no_such_thing": 1}
	Game._touch()
	await tree.create_timer(0.3).timeout
	dev._check(gallery._found.size() == 3, "her treasures lie in the cases (%s)" % [gallery._found])
	dev._check(use(space, "Katso aarteita"), "she looks at them")
	await tree.create_timer(0.5).timeout
	var page = hud._page
	if page != null:
		page.choose("king_bell")
		page.take()
		dev._check(page.near and gallery._cases.held.size() == 2, "she takes the bell in her hand")
		await tree.create_timer(0.6).timeout
		hud.close_window()
		dev._check(hud._page == page and not page.near, "the round button lays it back first")
		page.choose("space_star_jar")
		dev._check(gallery._cases.held.keys() == ["space_star_jar"], "from one case to the next")
		hud.close_window()
	await tree.create_timer(0.4).timeout
	dev._check(hud._page == null and space.player.visible and gallery._cases.held.is_empty(), "then the cases are still again and she is there")
	Game.extra["statue"] = {}
	Game._touch()
	put(home, Vector3(-8.9, 0.05, -2.52), PI * 0.5)
	await tree.create_timer(0.4).timeout
	dev._check(use(space, "Katso kruunua"), "the great crown can be looked at")
	await tree.create_timer(0.4).timeout
	hud.close_window()
	await tree.create_timer(0.4).timeout
	dev._check(hud._page == null, "and left again")
	# The living room.
	_picnics(3)
	Game.add("bouquet", 1)
	put(home, Vector3(-2.2, 0.05, 1.8), PI)
	await tree.create_timer(0.8).timeout
	dev._check(home.rooms["tupa"]._memories._album != null, "the album lies open at her latest picnics")
	dev._check(use(space, "Retkikirja"), "the album can be read")
	await tree.create_timer(0.3).timeout
	dev._check(hud._page != null, "it opens")
	hud.close_window()
	await tree.create_timer(0.4).timeout
	var had := (home.rooms["tupa"]._memories.bunches() as Array).size()
	dev._check(use(space, "maljakkoon"), "her flowers go into the vase")
	await tree.create_timer(2.6).timeout
	dev._check(Game.count("bouquet") == 0 and home.rooms["tupa"]._memories.bunches().size() == had + 1 and not space.player.girl._posture.is_valid(), "they are there, and she is free again")
	Game.extra.clear()
	Game.extra.merge(before_it)
	Game._touch()
	await tree.create_timer(0.3).timeout


## What she can buy for her home: each thing can be used, goes on by itself, and lets her go when she walks off.
func _goods(dev, space) -> void:
	var tree: SceneTree = dev.get_tree()
	var home = space.room
	var player = space.player
	var all: Array = Items.ITEMS.keys().filter(func(id: String) -> bool: return id.begins_with("furn_"))
	dev._check(all.size() >= 42 and all.all(func(id: String) -> bool: return Items.ITEMS[id].has("bought") and Items.ITEMS[id]["price"] <= 60), "%d things for the home, none dearer than 60" % all.size())
	own("furniture", 0)
	await tree.create_timer(1.0).timeout
	var standing := []
	for id: String in home.rooms:
		standing.append_array(home.rooms[id].bought())
	dev._check(all.all(func(id: String) -> bool: return id in standing), "all of them stand in the rooms, not %s" % [all.filter(func(id: String) -> bool: return id not in standing)])
	for place: Array in GOODS:
		put(home, Vector3(place[1], Plan.FLOORS[place[0]] + 0.05, place[2]), 0.0)
		await tree.create_timer(0.4).timeout
		dev._check(use(space, place[3]), "%s: %s can be used" % [place[0], place[3]])
		await tree.create_timer(1.6).timeout
		if place.size() > 4:
			dev._check(player.riding, "%s: she sits (%s)" % [place[0], place[3]])
			dev._check(use(space, place[4]), "%s: then the button says %s" % [place[0], place[4]])
			await tree.create_timer(0.8).timeout
		# She walks off, wherever there is room.
		for way: String in ["move_back", "move_left", "move_forward", "move_right"]:
			Input.action_press(way)
			await tree.create_timer(0.25).timeout
			Input.action_release(way)
			await tree.create_timer(0.10).timeout
		await tree.create_timer(1.5).timeout
		dev._check(not player.riding and home.now == place[0] and player.is_on_floor() and not player.girl._posture.is_valid(), "%s: she is free again after %s (%s, rides %s, posed %s)" % [place[0], place[3], home.now, player.riding, player.girl._posture])
	# The robot goes round, and out of the door in the middle of a dance the music comes back.
	put(home, Vector3(2.45, 0.05, 1.75), 0.0)
	await tree.create_timer(0.4).timeout
	dev._check(use(space, "Disko"), "the mirror ball can be used")
	await tree.create_timer(1.5).timeout
	dev._check(home._dimmed > 0.3, "the room grows dim")
	put(home, Vector3(-9.0, Plan.FLOORS["kokoelmahuone"] + 0.05, -2.0), 0.0)
	await tree.create_timer(3.0).timeout
	dev._check(home._dimmed < 0.1 and not player.girl._posture.is_valid(), "in the next room it is light, and she does not dance (%.2f)" % home._dimmed)


## Another wallpaper, floor and curtains, chosen with the buttons of the page; and who swims in the aquarium.
func _samples(dev, space) -> void:
	var tree: SceneTree = dev.get_tree()
	var home = space.room
	var hud = tree.root.find_child("Hud", true, false)
	for place: Array in [["tupa", -1.2, 3.2], ["vaatehuone", -2.2, 7.2], ["makuuhuone", -4.0, 7.2], ["kylpyhuone", -9.3, 3.4], ["leikkihuone", 6.3, 0.8], ["tornihuone", 7.0, -2.7], ["kokoelmahuone", -9.3, -3.5]]:
		var room = home.rooms[place[0]]
		put(home, Vector3(place[1], Plan.FLOORS[place[0]] + 0.05, place[2]), 0.0)
		await tree.create_timer(0.4).timeout
		dev._check(use(space, "Sisusta"), "%s: the samples can be used" % place[0])
		await tree.create_timer(0.3).timeout
		var page = hud._page
		if page == null:
			dev._check(false, "%s: the page of samples opens" % place[0])
			continue
		var before := [room._wall_paint, room._floor_paint, room._curtains[0]["on"].mesh if room.has_curtains() else null]
		for piece: String in Samples.PARTS:
			var own: Array = page.tiles.filter(func(tile) -> bool: return tile.piece == piece)
			if own.is_empty():
				continue
			own[-1].pressed.emit()
			dev._check(own[-1].mark == "on" and own[0].mark == "" and Samples.chosen(place[0], piece) == own[-1].id, "%s: another %s" % [place[0], piece])
		var after := [room._wall_paint, room._floor_paint, room._curtains[0]["on"].mesh if room.has_curtains() else null]
		dev._check(before[0] != after[0] and before[1] != after[1] and (after[2] == null or before[2] != after[2]), "%s: the room has changed" % place[0])
		page.tiles[0].pressed.emit()
		dev._check(Samples.chosen(place[0], "wall") == "" and room.walls_look["color"] == room._own["wall"]["color"], "%s: its own wallpaper again" % place[0])
		hud.close_window()
		await tree.create_timer(0.9).timeout
	# Something to remember each planet by, when its story is done.
	var kept = home.rooms["kokoelmahuone"]
	var before_it: Dictionary = Game.extra.duplicate()
	Game.extra["seal"] = 1
	Game.extra["fawn"] = 3
	Game._touch()
	dev._check(4 in kept._kept and 3 not in kept._kept and kept._keep.get_child_count() > 0, "the fawn stands on the shelf, the seal does not yet (%s)" % [kept._kept])
	for id: String in ["seal", "fawn"]:
		if before_it.has(id):
			Game.extra[id] = before_it[id]
		else:
			Game.extra.erase(id)
	Game._touch()
	var had := Game.caught().duplicate()
	for k in 11:
		Game.caught()[Items.FISH.keys()[k]] = 1
	Game._touch()
	put(home, Vector3(-12.6, 0.05, -3.6), 0.0)
	await tree.create_timer(1.2).timeout
	var gallery = home.rooms["kokoelmahuone"]
	dev._check(gallery._swimmers.size() == 8, "the first eight swim in the aquarium")
	dev._check(use(space, "Valitse"), "she can choose who swims")
	await tree.create_timer(0.3).timeout
	if hud._page != null:
		var swims: Array = hud._page.tiles.filter(func(tile) -> bool: return tile.mark == "on")
		var not_yet: Array = hud._page.tiles.filter(func(tile) -> bool: return tile.mark == "")
		dev._check(swims.size() == 8 and not_yet.size() > 1, "eight of the fish are marked on the page")
		swims[0].pressed.emit()
		dev._check(gallery._swimmers.size() == 7, "one goes away")
		var oldest: String = gallery.in_tank()[0]
		not_yet[0].pressed.emit()
		not_yet[1].pressed.emit()
		dev._check(gallery._swimmers.size() == 8 and not_yet[1].mark == "on" and oldest not in gallery.in_tank(), "a ninth takes the place of the first")
		hud.close_window()
	Game.caught().clear()
	Game.caught().merge(had)
	Game.extra.erase("tank")
	Game.extra.erase("decor")
	Game._touch()
	await tree.create_timer(0.9).timeout


## Room, x and z on the plan, what the button says, and what it says when she sits.
const GOODS := [["tupa", 3.35, 2.5, "Soita", "Soita"], ["tupa", 4.2, 3.4, "levy"], ["tupa", -0.6, 1.15, "Keinu", "Nouse"], ["tupa", -3.35, 3.2, "Kukkuu"], ["tupa", -1.5, -3.0, "Silit"], ["tupa", 2.1, -3.2, "tel"],
		["tupa", 3.35, 2.6, "Maalaa"], ["makuuhuone", -6.42, 5.5, "Halaa"], ["makuuhuone", -9.0, 8.6, "tähdet"], ["makuuhuone", -4.1, 9.75, "Lue"], ["makuuhuone", -8.95, 6.0, "Ravista"], ["makuuhuone", -8.85, 5.4, "Silit"],
		["kylpyhuone", -10.3, 0.75, "kuplia"], ["kylpyhuone", -10.0, 2.0, "ankk"], ["kylpyhuone", -7.4, 3.2, "keksi"], ["kylpyhuone", -10.8, 3.2, "kala"], ["leikkihuone", 7.2, 3.6, "Keinu", "Nouse"],
		["leikkihuone", 7.4, -0.3, "teelle", "Juo teetä"], ["leikkihuone", 11.9, 3.2, "väriä"], ["tornihuone", 7.2, -6.4, "Silit"], ["tornihuone", 9.3, -3.0, "Kastele"], ["kokoelmahuone", -7.5, -3.2, "Terve"],
		["kokoelmahuone", -10.7, -2.4, "Katsele", "Nouse"], ["vaatehuone", 2.75, 8.8, "Silit"], ["vaatehuone", -0.6, 5.9, "Tuoks"]]


## Presses the button on the nearest thing whose words contain `word`. False when there is none within two metres.
func use(space, word: String) -> bool:
	var best: Node = null
	var near := 2.0
	for thing in space.get_tree().get_nodes_in_group("interactable"):
		if not (thing is Node3D and thing.is_visible_in_tree() and thing.has_method("prompt") and word in thing.prompt()):
			continue
		var far: float = thing.reach_distance(space.player.global_position) if thing.has_method("reach_distance") else thing.global_position.distance_to(space.player.global_position)
		if far < near:
			near = far
			best = thing
	if best != null:
		best.interact(space.player)
	return best != null


func stage(dev, space, word: String) -> void:
	var tree: SceneTree = dev.get_tree()
	var home = space.room
	var player = space.player
	if not player.indoors:
		home._move(true)
	while home.rooms.values().any(func(r) -> bool: return not r.done):
		await tree.process_frame
	var look := NAN
	var pitch := -15.0
	var zoom := 3.5
	var from_above := Callable()
	for part in word.split(","):
		var words := part.split("/")
		match words[0]:
			"at":
				var at := Vector3(float(words[2]), Plan.FLOORS[words[1]] + 0.05 + (float(words[5]) if words.size() > 5 else 0.0), float(words[3]))
				var turn := deg_to_rad(float(words[4]))
				put(home, at, turn)
				if is_nan(look):
					look = float(words[4])
			"look":
				look = float(words[1])
			"pitch":
				pitch = float(words[1])
			"zoom":
				zoom = float(words[1])
			"day":
				home.set_meta("day", float(words[1]))
			"plan":
				# The room from above, as on the plan: from so many metres over its floor.
				home.also_seen = home.rooms.keys()
				var over := Vector3.ZERO
				for corner: Vector2 in home.rooms[words[1]].corners:
					over += Vector3(corner.x, 0.0, corner.y) / home.rooms[words[1]].corners.size()
				over.y = Plan.FLOORS[words[1]] + float(words[2])
				from_above = func() -> Transform3D: return home._room.global_transform * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), over)
			"decor":
				# What she has chosen for a room: decor/ROOM/WALL/FLOOR/CLOTH ("-" is the room's own).
				for k in 3:
					Samples.choose(words[1], Samples.PARTS[k], "" if words[k + 2] == "-" else words[k + 2])
				home.rooms[words[1]]._dress()
			"have":
				if words[1] == "fish":
					# Some of all the kinds of fish, and three cups.
					for k in Items.FISH.size():
						if k % 3 != 1 or words.size() > 2:
							Game.caught()[Items.FISH.keys()[k]] = 1
				elif words[1] == "planets":
					for story: Array in preload("res://scripts/home/goods/keepsakes.gd").STORIES:
						Game.extra[story[0]] = story[1]
					Game._touch()
				elif words[1] == "treasures":
					# have/treasures all of them, /20 so many (some of every family), /king one family, /great the great one
					var count_ := 40 if words.size() < 3 or words[2] == "all" else int(words[2])
					var them := {}
					for k in 40:
						if words.size() > 2 and Treasures.FAMILIES.has(words[2]):
							if Treasures.LIST.values()[k][0] == words[2]:
								them[Treasures.LIST.keys()[k]] = 1
						elif (k * 17) % 40 < count_:
							them[Treasures.LIST.keys()[k]] = 1
					Game.extra["treasures"] = them
					if words[-1] == "great":
						Game.extra["statue"] = {"done": true}
					Game._touch()
				elif words[1] == "picnics":
					# have/picnics/5: she has been in five places; have/picnics all twelve, met everybody in two.
					# (The photographs are other pictures of the game, if there are any: kuvat/koti/photos/*.png.)
					_picnics(int(words[2]) if words.size() > 2 else 12)
				elif words[1] == "flowers":
					Game.extra["vase"] = range(int(words[2]) if words.size() > 2 else 1).map(func(k: int) -> int: return k * 7 + 3)
					home.rooms["tupa"]._memories._show_flowers()
				elif words[1] == "cups":
					Game.extra["fisher"] = {"cups": 9}
				else:
					own(words[1], int(words[2]) if words.size() > 2 else 0)
				Game._touch()
			"shapes":
				_bake_shapes()
			"case":
				# case/king_bell: the page of the cases with this one chosen, case/king_bell/near in her hand, case/great/near
				var gallery = home.rooms["kokoelmahuone"]
				if words[1] == "great":
					Game.page_requested.emit("res://scripts/ui_cases.gd", {"room": gallery, "crown": gallery._throne})
				else:
					Game.page_requested.emit("res://scripts/ui_cases.gd", {"room": gallery, "cases": gallery._cases, "family": Treasures.family_of(words[1])})
					var page = tree.root.find_child("Hud", true, false)._page
					page.choose(words[1])
					page._places[words[1]].grab_focus.call_deferred()
					if words.size() > 2:
						await tree.create_timer(0.8).timeout
						page.take()
				await tree.create_timer(1.6).timeout
				return
			"count":
				# What is drawn now, room by room, with the things that take the most draws.
				_count.call_deferred(dev, home)
			"times":
				Vaate.times = int(words[1])
			"wear":
				for k in range(1, words.size()):
					Game.put_in(Game.wearing, words[k])
					Game.owned[words[k]] = true
				Game._touch()
			"guests":
				preload("res://scripts/home/room.gd").every_perch = true
				for one in home.rooms.values():
					one.invite(true)
			"keep":
				# The dress forms wear something each.
				Game.extra["outfits"] = [
					{"dress": "dress_pinafore", "shirt": "shirt_stripes", "feet": "boots_red", "head": "hat_beret", "neck": "scarf_stripe"},
					{"jacket": "jacket_rain", "shirt": "shirt_cat", "legs": "legs_jeans", "feet": "boots_yellow", "head": "hat_bucket"},
					{}, {}].map(func(one: Dictionary) -> Dictionary:
						var out := {}
						for piece: String in one:
							if Items.ITEMS.has(one[piece]):
								Game.owned[one[piece]] = true
								out[piece] = one[piece]
						return out)
				Game._touch()
			"use":
				# She uses something first, and this many seconds go by: use/Kylpyyn/2.5
				await tree.create_timer(0.5).timeout
				use(space, words[1])
				await tree.create_timer(float(words[2])).timeout
			"forms":
				# Each dress form wears one of these: forms/ID/ID/ID/ID
				Game.extra["outfits"] = range(4).map(func(k: int) -> Dictionary:
					if k + 1 >= words.size() or not Items.ITEMS.has(words[k + 1]):
						return {}
					Game.owned[words[k + 1]] = true
					return {Items.ITEMS[words[k + 1]]["wear"]: words[k + 1]})
				Game._touch()
			"boy":
				Game.extra["look"] = preload("res://scripts/look.gd").of({"kind": "boy"})
				Game._touch()
			"views":
				await tree.create_timer(0.3).timeout
				for k in 4:
					home.outside._views[k].get_texture().get_image().save_png("E:/RakettiKisut/build/kehitys/kuvat/koti/view%d.png" % k)
	space.rig.pitch = deg_to_rad(pitch)
	space.rig.set_distance(zoom)
	space.rig.snap_to(player)
	var frame: Transform3D = home._room.global_transform
	space.rig.global_basis = frame.basis * Basis(Vector3.UP, deg_to_rad(look if not is_nan(look) else 180.0))
	if from_above.is_valid():
		space.rig.show_from(from_above, 0.05)
	await tree.create_timer(0.7).timeout


## Gives her clothes ("clothes", how many; 0 is all of them), furniture ("furniture") or one thing by its id.
static func own(what: String, count: int) -> void:
	if Items.ITEMS.has(what):
		Game.owned[what] = true
	else:
		var ids: Array = Items.ITEMS.keys().filter(func(id: String) -> bool:
			var item: Dictionary = Items.ITEMS[id]
			return item.has("wear") and not item.has("gadget") if what == "clothes" else item.get("shop", "") == what or id.begins_with("furn_"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		if count > 0:
			for k in range(ids.size() - 1, 0, -1):
				var j := rng.randi_range(0, k)
				var other: String = ids[k]
				ids[k] = ids[j]
				ids[j] = other
			ids = ids.slice(0, count)
		for id: String in ids:
			Game.owned[id] = true
	Game._touch()


## Puts her somewhere in the rooms.
static func put(home, at: Vector3, turn: float) -> void:
	var player = home.space.player
	player.global_transform = home._room.global_transform * Transform3D(Basis(Vector3.UP, turn), at)
	player.facing = -player.global_basis.z
	player.velocity = Vector3.ZERO


# ------------------------------------------------------------ models by themselves, for the studio

const Hung := preload("res://scripts/home/hung.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Items := preload("res://scripts/items.gd")
const Pal := preload("res://scripts/pal.gd")
const Vaate := preload("res://scripts/home/vaatehuone.gd")


## Garments side by side, melted (above) and as they are (below): --make=res://scripts/tests/koti.gd:both --with=shirt_stripes,jacket_rain,...
static func both(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Node3D:
	var root := Node3D.new()
	var rail := Hung.new()
	var ids := [a, b, c, d, e, f, g, h].filter(func(id: String) -> bool: return id != "")
	for i in ids.size():
		var x: float = (i - (ids.size() - 1) * 0.5) * -0.42
		rail.add(Outfit.piece(ids[i]), Transform3D(Basis(), Vector3(x, 1.2, 0.0)), Vector3.INF, i % 2 == 1)
		var plain := Outfit.piece(ids[i])
		plain.position = Vector3(x, 0.5, 0.0)
		root.add_child(plain)
	rail.finish()
	root.add_child(rail)
	print("melted: %d triangles" % rail.triangles)
	return root


static func _picnics(count: int) -> void:
	const Picnic := preload("res://scripts/picnic.gd")
	const Guests := preload("res://scripts/picnic/guests.gd")
	Game.extra.erase("picnics")
	var all := Picnic.album()
	var order := ["meadow", "park", "lake", "farm", "spruces", "home", "night", "village", "playground", "birches", "magic", "mill"]
	for k in mini(count, 12):
		var one := {"at": order[k], "who": Guests.of(order[k]).slice(0, 2), "food": ["bread"], "got": []}
		all["last"][order[k]] = one
		all["log"].append(one)
		all["count"] += 1
		var file := "E:/RakettiKisut/build/kehitys/kuvat/koti/photos/%s.png" % order[k]
		if FileAccess.file_exists(file):
			var image := Image.load_from_file(file)
			image.resize(512, 320)
			Picnic._photos[Picnic._photo_file(order[k])] = ImageTexture.create_from_image(image)
		if k % 5 == 0:
			all["full"].append(order[k])


## Writes scripts/home/goods/treasure_shapes.gd: how each treasure lies in its place in the cases, and its outline
## there, for the hollow that waits for it. (Run again when treasures have got other models: stage=koti:shapes.)
static func _bake_shapes() -> void:
	const SIZE := 110
	var text := "extends RefCounted\n## (Made by a machine: stage=koti:shapes, see scripts/tests/koti.gd.) How each treasure lies in its place in the cases of the\n## kokoelmahuone: [scale, x of its middle, its lowest y, its middle z, how high it is there, outlines in metres].\n\nconst TURN := %.4f\nconst SHAPES := {\n" % CASE_TURN
	var turn := Basis(Vector3.UP, CASE_TURN)
	for id: String in Treasures.LIST:
		var model := Treasures.model(id)
		var faces := PackedVector3Array()
		var stack: Array = [[model, Transform3D(turn, Vector3.ZERO)]]
		while not stack.is_empty():
			var one: Array = stack.pop_back()
			var at: Transform3D = one[1] * (one[0] as Node3D).transform
			if one[0] is MeshInstance3D:
				faces.append_array(at * (one[0] as MeshInstance3D).mesh.get_faces())
			for child in one[0].get_children():
				stack.append([child, at])
		var box := AABB(faces[0], Vector3.ZERO)
		for p in faces:
			box = box.expand(p)
		var much := minf(minf(0.222 / box.size.x, 0.268 / box.size.y), 1.6)
		var middle := box.get_center()
		var bits := BitMap.new()
		bits.create(Vector2i(SIZE, SIZE))
		var dot := 0.30 / SIZE
		for i in range(0, faces.size(), 3):
			var t := []
			for j in 3:
				var p := faces[i + j]
				t.append(Vector2((p.x - middle.x) * much / dot + SIZE * 0.5, SIZE - 6.0 - (p.y - box.position.y) * much / dot))
			var low: Vector2 = (t[0] as Vector2).min(t[1]).min(t[2])
			var top: Vector2 = (t[0] as Vector2).max(t[1]).max(t[2])
			for y in range(maxi(int(low.y), 0), mini(int(top.y) + 2, SIZE)):
				for x in range(maxi(int(low.x), 0), mini(int(top.x) + 2, SIZE)):
					if Geometry2D.point_is_inside_triangle(Vector2(x, y), t[0], t[1], t[2]):
						bits.set_bit(x, y, true)
		bits.grow_mask(1, Rect2i(0, 0, SIZE, SIZE))
		var lines := []
		for raw: PackedVector2Array in bits.opaque_to_polygons(Rect2i(0, 0, SIZE, SIZE), 0.0):
			# (The steps of the squares are smoothed: points at even distances, each the middle of its neighbours.)
			var even := PackedVector2Array()
			for i in raw.size():
				var a := raw[i]
				var b := raw[(i + 1) % raw.size()]
				var many := maxi(int(a.distance_to(b)), 1)
				for j in many:
					even.append(a.lerp(b, float(j) / many))
			if even.size() < 24:
				continue
			var line := PackedVector2Array()
			for i in range(0, even.size(), 5):
				var sum := Vector2.ZERO
				for j in range(-3, 4):
					sum += even[posmod(i + j, even.size())]
				line.append(sum / 7.0)
			# What lies on a straight line is left out.
			var i_ := 0
			while i_ < line.size() and line.size() > 8:
				var before := line[posmod(i_ - 1, line.size())]
				var after := line[(i_ + 1) % line.size()]
				if Geometry2D.get_closest_point_to_segment(line[i_], before, after).distance_to(line[i_]) < 0.35:
					line.remove_at(i_)
				i_ += 1
			var out := []
			for p in line:
				out.append("%.3f, %.3f" % [(p.x - SIZE * 0.5) * dot, (SIZE - 6.0 - p.y) * dot])
			lines.append("[" + ", ".join(out) + "]")
		text += "\t\"%s\": [%.3f, %.4f, %.4f, %.4f, %.3f, [%s]],\n" % [id, much, middle.x, box.position.y, middle.z, box.size.y * much, ", ".join(lines)]
		print("shape %s %d triangles, %d outlines, scale %.2f" % [id, faces.size() / 3, lines.size(), much])
		model.free()
	var file := FileAccess.open("res://scripts/home/goods/treasure_shapes.gd", FileAccess.WRITE)
	file.store_string(text + "}\n")


const CASE_TURN := PI - 0.42


## Prints how many draws each room takes (its share of what the camera sees) and which things in it take most.
static func _count(dev, home) -> void:
	await dev.get_tree().create_timer(1.2).timeout
	var camera: Camera3D = home.get_viewport().get_camera_3d()
	var planes := camera.get_frustum()
	var by := {}
	for it: GeometryInstance3D in home.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not it.is_visible_in_tree() or it.get_viewport() != home.get_viewport():
			continue
		var box := it.global_transform * it.get_aabb()
		if planes.any(func(plane: Plane) -> bool:
				return range(8).all(func(k: int) -> bool: return plane.is_point_over(box.get_endpoint(k)))):
			continue
		var draws := 1
		if it is MeshInstance3D and it.mesh:
			draws = it.mesh.get_surface_count()
		if it.material_overlay:
			draws += 1
		var many := 0
		if it is MeshInstance3D and it.mesh is ArrayMesh:
			for k in it.mesh.get_surface_count():
				many += maxi(it.mesh.surface_get_array_index_len(k), 0) / 3
		if many > 9000:
			print("big ", many, "  ", str(it.get_path()).right(60))
		var room := "other"
		var name_ := str(it.name)
		var up: Node = it
		var below: Node = it
		while up:
			if up in home.rooms.values():
				room = home.rooms.find_key(up)
				break
			if up.get_script() and name_.begins_with(str(it.name)):
				name_ = str(up.get_script().resource_path.get_file(), ":", name_)
			below = up
			up = up.get_parent()
		if room == "other":
			name_ = str(it.get_path()).right(70)
		else:
			name_ = str(below.name, " ", name_)
		if not by.has(room):
			by[room] = {}
		by[room][name_] = int(by[room].get(name_, 0)) + draws
	for room: String in by:
		var names: Array = by[room].keys()
		names.sort_custom(func(a: String, b: String) -> bool: return by[room][a] > by[room][b])
		print("count ", room, " ", by[room].values().reduce(func(a: int, b: int) -> int: return a + b))
		for one: String in names.slice(0, 40):
			print("    ", by[room][one], "  ", one)


## She is seen behind the tent, and in the next rooms only what is behind the doorway is drawn.
func _seen(dev, space) -> void:
	var tree: SceneTree = dev.get_tree()
	var home = space.room
	var tent = home.rooms["leikkihuone"]
	put(home, Vector3(12.1, Plan.FLOORS["leikkihuone"] + 0.05, 3.9), 0.0)
	space.rig.global_basis = home._room.global_basis
	await tree.create_timer(0.6).timeout
	dev._check(tent.hides_her and tent._hole > 0.9, "the tent gets a hole while she is behind it (%.2f)" % tent._hole)
	put(home, Vector3(8.4, Plan.FLOORS["leikkihuone"] + 0.05, 2.2), 0.0)
	await tree.create_timer(0.8).timeout
	dev._check(not tent.hides_her and tent._hole == 0.0, "and it closes again")
	put(home, Vector3(-0.5, 0.05, -2.6), PI)
	space.rig.global_basis = home._room.global_basis * Basis(Vector3.UP, PI)
	await tree.create_timer(0.8).timeout
	dev._check(home.rooms["vaatehuone"].seen and not home.rooms["vaatehuone"]._unseen.is_empty() and home.rooms["tupa"]._unseen.is_empty(), "of the vaatehuone only what is behind the doorway is drawn")
	put(home, Vector3(1.0, Plan.FLOORS["vaatehuone"] + 0.05, 8.4), PI)
	await tree.create_timer(0.6).timeout
	dev._check(home.rooms["vaatehuone"]._unseen.is_empty(), "in there all of it is")
