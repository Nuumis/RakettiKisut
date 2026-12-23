extends RefCounted
## Tests of the fish: their table and models, the fish book and the wall at home. And sheets of pictures:
##
##   gd.sh studio kalat NAME --make=res://scripts/tests/kalat.gd:sheet --with=perch+pike,90,3 --row --turn=0
##   gd.sh studio kalat NAME --make=res://scripts/tests/kalat.gd:strip --with=perch,90,70,1.0 --row --turn=0

const FishModels := preload("res://scripts/fish_models.gd")
const FishBook := preload("res://scripts/ui_fishbook.gd")
const Decor := preload("res://scripts/decor.gd")


func run(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var Fishes := FishModels.Fishes
	var Items: Dictionary = preload("res://scripts/items.gd").ITEMS
	# The table: all are whole, and every water has one legend and enough that bite often.
	var legends := {}
	for id: String in Fishes.FISHES:
		var fish: Dictionary = Fishes.FISHES[id]
		var whole := ["name", "desc", "sell", "home", "waters", "pull", "escape", "cm", "rare", "photo"].all(func(key: String) -> bool: return fish.has(key))
		dev._check(whole and Items.has(id) and Fishes.WATER_NAMES.has(fish["home"]) and fish["waters"].has(fish["home"]) and float(fish["cm"][0]) < float(fish["cm"][1]), "%s is whole in the table" % id)
		dev._check(not fish.has("cooks_into") or Items.has(fish["cooks_into"]), "%s can be cooked into something" % id)
		if int(fish["rare"]) == 3:
			legends[fish["home"]] = int(legends.get(fish["home"], 0)) + 1
			dev._check(fish["waters"].size() == 1 and Items.has(fish["keepsake"]) and fish["tale"] != "", "%s has a tale and a keepsake" % id)
	dev._check(legends.size() == Fishes.WATER_NAMES.size() and legends.values().max() == 1, "every water has one legend")
	for id: String in Decor.FISH_LOOKS:
		dev._check(Items.has(id), "the old %s is still there" % id)
	# The models: every one loads, has its size, a mouth and a place for the hands, and swims.
	for id: String in Fishes.FISHES:
		var cm: Array = Fishes.FISHES[id]["cm"]
		var small: Node3D = FishModels.make(id, cm[0])
		var big: Node3D = FishModels.make(id, cm[1], true)
		var hold: Dictionary = FishModels.grip(id, cm[1])
		dev._check(small.skin.mesh != null and small.long > 0.05 and small.long < big.long and big.long < 2.6, "%s: from %.2f to %.2f m" % [id, small.long, big.long])
		dev._check(hold["mouth"] is Vector3 and hold["girth"] > 0.0 and hold["long"] > 0.0, "%s can be held" % id)
		small.free()
		big.free()
	# Nonsense in an old save does no harm.
	var hud: Node = tree.root.find_child("Hud", true, false)
	Game.extra["caught"] = {"carp": 2, "no_such_fish": 3, "pike": "1"}
	Game.extra["records"] = {"carp": 61.5, "no_such_fish": 1.0}
	Game.extra["golden"] = [1]
	Game.extra["book_gifts"] = "x"
	Game.extra["finds"] = 5
	hud.open_book()
	await tree.create_timer(0.4).timeout
	var book: Control = hud._page
	dev._check(hud._window_kind == "book" and book != null, "the fish book opens")
	dev._check(tree.root.gui_get_focus_owner() is Button, "a fish is chosen in it")
	dev._check(FishBook.got("carp") and not FishBook.got("perch"), "it knows which she has caught")
	# She turns the leaves round to the first one again, and hurries.
	var leaves: int = book._leaves.size()
	var began: int = book._at
	for k in leaves:
		book.turn(1)
		book.turn(1)
		await tree.create_timer(0.55).timeout
		dev._check(tree.root.gui_get_focus_owner() in book._left.spots, "leaf %d has a chosen fish" % book._at)
	dev._check(book._at == began, "the leaves go round (%d)" % book._at)
	# Over the edge with the arrows.
	_press("ui_left")
	await tree.create_timer(0.7).timeout
	for k in 3:
		_press("ui_right")
		await tree.create_timer(0.12).timeout
	await tree.create_timer(0.6).timeout
	dev._check(book.is_inside_tree() and tree.root.gui_get_focus_owner() in book._left.spots, "the arrows turn the leaves too")
	# She shuts it in the middle of a turn.
	book.turn(1)
	await tree.create_timer(0.08).timeout
	hud.step_back()
	await tree.create_timer(0.5).timeout
	dev._check(hud._window == null and not tree.paused, "it can be shut while a leaf turns")
	# A water that is full gives its present once.
	for id: String in Fishes.page("pond"):
		if int(Fishes.FISHES[id]["rare"]) < 3:
			Game.caught()[id] = 1
	var coins: int = Game.coins
	hud.open_book()
	await tree.create_timer(2.6).timeout
	dev._check(hud._page._leaves[hud._page._at]["water"] == "pond", "it opens at the leaf that is full")
	dev._check(Game.coins == coins + int(Fishes.BOOK_GIFTS["pond"]["coins"]) and "pond" in FishBook.gifts(), "a full leaf gives a present (%d)" % (Game.coins - coins))
	for water: String in Fishes.BOOK_GIFTS:
		dev._check(FishBook.Items.ITEMS.has(Fishes.BOOK_GIFTS[water].get("item", "cup_fishing")), "the present of %s is a thing there is" % water)
	dev._check(Game.has(Fishes.BOOK_GIFTS["pond"]["item"]), "and something to wear")
	hud.step_back()
	await tree.create_timer(0.4).timeout
	coins = Game.coins
	hud.open_book()
	await tree.create_timer(1.6).timeout
	dev._check(Game.coins == coins, "but only once")
	hud.step_back()
	await tree.create_timer(0.4).timeout
	# The wall at home shows those she has caught.
	var home: Node = space.room
	home.go(true)
	await tree.create_timer(1.0).timeout
	while not home.rooms["kokoelmahuone"].done:
		await tree.process_frame
	Game._touch()
	await tree.create_timer(0.3).timeout
	var hangs := 0
	for thing in home.rooms["kokoelmahuone"].find_children("*", "Node3D", true, false):
		hangs += int(thing.has_meta("plaque"))
	var mine := Fishes.FISHES.keys().filter(FishBook.got).size()
	dev._check(hangs == mine, "%d fish hang on the wall at home (%d)" % [hangs, mine])


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


## Fish beside each other, all as long in the picture. turn: 90 = nose to the left, 180 = toward us, 150 =
## from the side in front; tip: how much their backs lean toward us; speed: how they swim.
static func sheet(ids: String, turn := "90", across := "3", tip := "0", speed := "0", names := "1", golden := "0") -> Node3D:
	var all := Node3D.new()
	var list := ids.split("+", false)
	var many := mini(int(across), list.size())
	var rows := ceili(float(list.size()) / many)
	for i in list.size():
		var fish: Node3D = FishModels.make(list[i], 0.0, golden == "1")
		var at := Vector3((i % many - (many - 1) * 0.5) * 1.12, (rows - 1 - floori(float(i) / many)) * 0.66 + 0.36, 0.0)
		var pose := Node3D.new()
		pose.position = at
		pose.scale = Vector3.ONE / fish.long
		pose.rotation_degrees.x = float(tip)
		fish.rotation_degrees.y = float(turn)
		pose.add_child(fish)
		all.add_child(pose)
		if float(speed) > 0.0:
			fish.wiggle(float(speed))
		if names == "1":
			_word(all, list[i], at + Vector3(0.0, -0.31, 0.3))
	return all


static func _word(to: Node3D, text: String, at: Vector3) -> void:
	var word := Label3D.new()
	word.text = text
	word.font_size = 36
	word.pixel_size = 0.0012
	word.modulate = Color("43291f")
	word.outline_size = 0
	word.position = at
	to.add_child(word)


## Eight moments of one beat of its tail beside each other.
static func strip(id: String, turn := "90", tip := "70", reach := "1.0", across := "4") -> Node3D:
	var all := Node3D.new()
	var many := int(across)
	for i in 8:
		var fish: Node3D = FishModels.make(id)
		var pose := Node3D.new()
		pose.position = Vector3((i % many - (many - 1) * 0.5) * 1.12, (1 - floori(float(i) / many)) * 0.66 + 0.36, 0.0)
		pose.scale = Vector3.ONE / fish.long
		pose.rotation_degrees.x = float(tip)
		fish.rotation_degrees.y = float(turn)
		pose.add_child(fish)
		all.add_child(pose)
		var skin: ShaderMaterial = fish.skin.material_override.duplicate()
		skin.set_shader_parameter(&"beat", Vector2(i, i) / 8.0 * TAU)
		skin.set_shader_parameter(&"swing", Vector2(float(reach), minf(float(reach) * 1.6, 1.2)))
		fish.skin.material_override = skin
	return all


## The keepsakes of the legends, and fish in other colours.
static func keeps() -> Node3D:
	var all := Node3D.new()
	var ids: Array = FishModels.Fishes.KEEPSAKES.keys()
	for k in ids.size():
		var one: Node3D = (FishModels as GDScript).call(ids[k])
		one.position = Vector3((k - 4) * 0.3, 0.75, 0.0)
		one.rotation_degrees.y = 180.0
		all.add_child(one)
	var looks := [["fish", "golden"], ["pike", "golden"], ["clownfish", "golden"], ["legend_pond", "golden"], ["fish", "fried"], ["salmon", "fried"], ["stickleback", "golden"], ["pike", "shape"]]
	for k in looks.size():
		var one: Node3D = FishModels.sized(looks[k][0], 0.55, looks[k][1])
		one.position = Vector3((k % 4 - 1.5) * 0.68, 0.46 - 0.3 * (k / 4), 0.0)
		one.rotation_degrees.y = 90.0
		all.add_child(one)
	return all


static func old() -> Dictionary:
	var all := {}
	for id: String in Decor.FISH_LOOKS:
		all[id] = Decor.fish(id)
	return all


## For pictures: "hold+pike+74" she holds it up in front of her, and we look at her from there.
func stage(dev: Node, space: Node, word: String) -> void:
	var parts := word.split("+")
	var player = space.player
	var girl = player.girl
	match parts[0]:
		"hold":
			var id := parts[1]
			var fish: Node3D = FishModels.make(id, float(parts[2]) if parts.size() > 2 else 0.0)
			var body: Node3D = girl.parts["body"]
			var old := body.get_node_or_null("Catch")
			if old != null:
				body.remove_child(old)
				old.free()
			fish.name = "Catch"
			body.add_child(fish)
			fish.position = Vector3(0.0, 0.46, -0.30)
			fish.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			var out := clampf(fish.long * 0.28, 0.05, 0.3)
			girl.pose_as(func(_t: float, _girl: Node3D) -> Dictionary: return {"pose": [0.0, 0.0, 0.0, 0.0, 0.95, 0.95, out, out, 0.55, 0.55, 0.06, 0.05], "laugh": true, "head": Vector3(-0.12, 0.0, 0.0)})
			fish.wiggle(float(parts[3]) if parts.size() > 3 else 0.0)
			var far := maxf(1.15, fish.long * 1.25)
			player.rig.show_from(func() -> Transform3D:
				var up: Vector3 = player.global_position.normalized()
				var ahead: Vector3 = -girl.global_basis.z.normalized()
				var middle: Vector3 = player.global_position + up * 0.56
				return Transform3D(Basis(), middle + ahead * far + up * 0.12 + girl.global_basis.x * 0.18).looking_at(middle, up), 0.05)
		"boy":
			Game.set_look({"kind": "boy"})
		"present":
			# The leaf of the pond has just become full.
			known("none")
			for id: String in FishModels.Fishes.page("pond"):
				if int(FishModels.Fishes.FISHES[id]["rare"]) < 3:
					Game.caught()[id] = 2
			dev.get_tree().root.find_child("Hud", true, false).open_book()
			await dev.get_tree().create_timer(1.0).timeout
		"many":
			# "many+shop" or "many+bag": she has a lot of different fish with her.
			for id: String in FishModels.Fishes.FISHES.keys().slice(0, 40):
				if not FishModels.Fishes.FISHES[id].get("keep", false):
					Game.bag_fish(id, FishModels.middle(id))
			var hud: Node = dev.get_tree().root.find_child("Hud", true, false)
			if parts[1] == "shop":
				Game.shop_requested.emit("fishing")
				await dev.get_tree().create_timer(0.5).timeout
				for k in 12:
					_press("ui_down" if k == 0 else "ui_right")
					await dev.get_tree().create_timer(0.1).timeout
			else:
				hud.open_pause("bag")
		"book":
			# "book+lake+half+pike": the leaf of a water, "none", "half" or "full" of fish, and the chosen one.
			var hud: Node = dev.get_tree().root.find_child("Hud", true, false)
			if hud._window != null:
				hud.close_window()
				await dev.get_tree().process_frame
			known(parts[2])
			FishBook.last_fish = parts[3] if parts.size() > 3 else ""
			for k in FishBook.leaves().size():
				if FishBook.leaves()[k]["water"] == parts[1] and (FishBook.last_fish == "" or FishBook.last_fish in FishBook.leaves()[k]["ids"]):
					FishBook.last_leaf = k
			hud.open_book()
			if parts.size() > 4:
				# (A leaf that turns, for a row of pictures.)
				await dev.get_tree().create_timer(0.6).timeout
				hud._page.turn(int(parts[4]))
				return
	await dev.get_tree().create_timer(0.5).timeout


## She has caught none, half or all of the fish.
static func known(much: String) -> void:
	var ids: Array = FishModels.Fishes.FISHES.keys()
	for list: String in ["caught", "records", "golden", "finds"]:
		Game.extra[list] = {}
	Game.extra["book_gifts"] = FishModels.Fishes.BOOK_GIFTS.keys() if much == "full" else []
	for k in ids.size():
		if much == "full" or (much == "half" and (k * 7) % 11 < 6):
			var cm: Array = FishModels.Fishes.FISHES[ids[k]]["cm"]
			Game.caught()[ids[k]] = 1 + (k * 5) % 13
			Game.fish_records()[ids[k]] = lerpf(cm[0], cm[1], 0.3 + 0.1 * (k % 6))
			if k % 9 == 0:
				Game.golden_fish()[ids[k]] = 1 + k % 2
			var keep: String = FishModels.Fishes.FISHES[ids[k]].get("keepsake", "")
			if keep != "":
				Game.owned[keep] = true
	if much != "none":
		for id: String in ["find_boot", "find_shell", "find_bottle", "find_star"]:
			Game.extra["finds"][id] = 2
