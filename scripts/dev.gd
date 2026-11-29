extends Node
## Developer helpers. They do nothing unless the game is started with extra
## words after "--" on the command line, for example:
##
##   godot --path . -- --nosave --at=pond --give=rod --shot=C:/pictures/pond.png
##
##   --nosave        never read or write the save file
##   --at=NAME       start somewhere else: kiosk, goods, clothes, pond, rocket,
##                   dusk, night, hills, station, nighttown, nightstation,
##                   campfire, or two numbers: "x,y" in day-town metres or
##                   "n:x,y" in night-town metres
##   --look=X,Y      with --at=x,y: the spot to look toward (same two forms)
##   --walktest      walk about and report how steadily she stays on the ground
##   --give=LIST     start with things, e.g. rod,bow,fish:3,coins:50 (clothes are put on)
##   --eat=LIST      eat or drink these straight away, e.g. soda,lollipop
##   --pitch=DEG     tip the camera (negative looks down)
##   --turn=DEG      swing the camera round her (180 looks at her face)
##   --zoom=METRES   how far behind her the camera sits
##   --size=WxH      use a window of this size
##   --offscreen     keep the window off the screen (for taking pictures quietly);
##                   also start Godot itself with: --position 4000,3000
##   --shop=NAME     open a shop window: kiosk, goods or clothes
##   --pause         open the pause menu
##   --planet=2      start on the second planet
##   --story=N       jump to step N of the story (see STEP in quests.gd)
##   --inside        start inside her home
##   --meteor        wake the meteor; --crater: show its crater with the stone
##   --use=WORD      use the nearest-or-any thing whose prompt contains WORD
##   --times=N       ...this many times (e.g. to build a sandcastle)
##   --fish          start fishing straight away (use with --at=pond --give=rod)
##   --bite          ...and skip ahead to the moment a fish bites
##   --perf          print the frame rate and how much is being drawn
##   --save=FILE     keep progress in FILE instead of the normal save file
##   --wait=SECONDS  how long to wait before taking the picture (default 1.5)
##   --shot=FILE     save a picture of the screen to FILE and quit
##   --selftest      play through the game in code, print PASS or FAIL, and quit

var _args := {}
var _fails: Array[String] = []
var _checks := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var word: String = arg
		if word.begins_with("--"):
			var parts := word.substr(2).split("=", true, 1)
			_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	_args.erase("nosave")
	var own_save_file := _args.has("save")
	_args.erase("save")
	if not _args.is_empty():
		# Any developer flag means this is not a real play session, so never write
		# over the real save (unless a separate save file was asked for).
		if not own_save_file:
			Game.save_enabled = false
		if Game.slot < 0 and not _args.has("title"):
			Game.slot = 0  # tests skip the start screen (unless asked to show it)
		_run.call_deferred()


func _run() -> void:
	if _args.has("size"):
		var parts: PackedStringArray = String(_args["size"]).split("x")
		var window := get_window()
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(int(parts[0]), int(parts[1]))

	if _args.has("title"):
		# A picture of the start screen (it only reads the save files).
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_args.get("shot", "user://title.png"))
		get_tree().quit()
		return

	# Wait until the main scene has built the world.
	var world: Node = null
	while world == null:
		await get_tree().process_frame
		world = get_tree().root.find_child("World", true, false)
	await get_tree().process_frame

	if _args.has("bounce-test"):
		var player: CharacterBody3D = world.player
		var tramp: Node3D = get_tree().get_nodes_in_group("trampoline")[0]
		print("first trampoline-group body: ", tramp.get_path(), " bounce meta ", tramp.get_meta("bounce", 1.0))
		for node in get_tree().get_nodes_in_group("trampoline"):
			if not node.has_meta("bounce"):
				tramp = node
		print("using: ", tramp.get_path())
		player.global_position = tramp.global_position + tramp.global_basis.y * 1.5
		player.velocity = Vector3.ZERO
		var was := 0.0
		for i in 60 * 4:
			await get_tree().physics_frame
			var up: Vector3 = player.global_position.normalized()
			var v: float = player.velocity.dot(up)
			if v > 1.0 and was <= 1.0:
				print("bounce at tick ", i, " speed ", v, " on floor ", player.is_on_floor(), " bounciness ", player._bounciness())
			was = v
		get_tree().quit()
		return
	if _args.has("flighttest"):
		# Flies the fixed rocket to planet 2 and back, and reports what it finds.
		Game.extra["story"] = 10
		Game.extra["rocket_fixed"] = true
		Game.extra["rocket_parts"] = {"engine": true, "window": true, "stone": true}
		var quests: Node = world.get_node("Quests")
		quests._refresh()
		quests.use_rocket()
		world = await _next_world(world)
		print("flighttest: arrived in ", world.get_script().resource_path.get_file(),
				", planet ", Game.extra.get("planet", 1))
		await _ticks(60)
		print("flighttest: standing on the ground: ", world.player.is_on_floor())
		var way_home: Node = null
		for thing in get_tree().get_nodes_in_group("interactable"):
			if thing.has_method("prompt") and String(thing.prompt()).contains("kotiin"):
				way_home = thing
		print("flighttest: a way home: ", way_home != null)
		if way_home != null:
			way_home.interact(world.player)
			world = await _next_world(world)
			await _ticks(60)
			var near: bool = world.planet.arc(world.player.global_position.normalized(),
					world.village(world.ROCKET_AT)) < 6.0
			print("flighttest: home again in ", world.get_script().resource_path.get_file(),
					", beside the rocket: ", near, ", planet ", Game.extra.get("planet", 1))
		get_tree().quit()
		return
	if _args.has("report-water"):
		var planet: Node3D = world.planet
		for pool in planet._pools:
			var dir: Vector3 = pool[0]
			print("water %-6s r=%.1f  track %.1f  day plaza %.1f  night plaza %.1f  park %.1f" % [
				pool[4], pool[1], planet.track_distance(dir) - pool[1], planet.arc(dir, planet.plaza_dir) - pool[1],
				planet.arc(dir, -planet.plaza_dir) - pool[1], planet.arc(dir, world.village(world.PARK_AT)) - pool[1]])
		var worst := 1000.0
		for piece in planet._river:
			for k in 11:
				var dir: Vector3 = (piece[0] as Vector3).slerp(piece[1], k / 10.0)
				worst = minf(worst, planet.arc(dir, -planet.plaza_dir))
		print("closest river point to the night plaza: %.1f m" % worst)
		get_tree().quit()
		return
	if _args.has("selftest"):
		await _selftest(world)
		return
	if _args.has("walktest"):
		await _walktest(world)
		return
	if _args.has("give"):
		_give(_args["give"])
	if _args.has("eat"):
		for snack in String(_args["eat"]).split(",", false):
			Game.add(snack)
			world.player._use_item(snack)
	if _args.has("at"):
		_go(world, _args["at"])
	if _args.has("pitch"):
		world.rig.pitch = deg_to_rad(float(_args["pitch"]))
	if _args.has("turn"):
		var up: Vector3 = world.player.global_position.normalized()
		world.rig.global_basis = world.rig.global_basis.rotated(up, deg_to_rad(float(_args["turn"])))
	if _args.has("zoom"):
		world.rig.set_distance(float(_args["zoom"]))
	if _args.has("story"):
		Game.extra["story"] = int(_args["story"])
		var quests: Node = world.get_node_or_null("Quests")
		if quests != null:
			quests._refresh()
	if _args.has("talk"):
		await get_tree().create_timer(0.3).timeout
		var who := _find_offer(_args["talk"])
		if who != null:
			who.interact(world.player)
	if _args.has("inside"):
		world.get_node("Home")._move(true)
	if _args.has("meteor"):
		var meteor: Node = world.get_node("Meteor")
		meteor.spawn()
		meteor._angle = 0.0
	if _args.has("crater"):
		world.get_node("Meteor").restore_crater()
	if _args.has("shop"):
		Game.shop_requested.emit(_args["shop"])
	if _args.has("pause"):
		get_tree().root.find_child("Hud", true, false).open_pause()
	if _args.has("book"):
		Game.note_catch("fish")
		Game.note_catch("trout")
		Game.note_catch("glowfish")
		get_tree().root.find_child("Hud", true, false).open_book()
	if _args.has("use"):
		# Use something in the park (or anything else with a prompt containing this word).
		await get_tree().create_timer(0.3).timeout
		var thing := _find_offer(_args["use"])
		if thing != null:
			for i in int(_args.get("times", "1")):
				thing.interact(world.player)
	if _args.has("fish"):
		await get_tree().create_timer(0.4).timeout
		world.fishing.start()
		if _args.has("bite"):
			await get_tree().create_timer(0.9).timeout
			world.fishing._wait = 0.0
			if _args.has("hook"):
				await get_tree().create_timer(0.3).timeout
				world.fishing._species = _args.get("species", "fish") if _args.get("species", "") != "" else "fish"
				world.fishing.press()
				Input.action_press("interact")
	if _args.has("perf"):
		await get_tree().create_timer(3.0).timeout
		print("perf: fps=%d  draw calls=%d  objects=%d  triangles=%d  nodes=%d" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		if not _args.has("shot"):
			get_tree().quit()
	if _args.has("shot"):
		await get_tree().create_timer(float(_args.get("wait", "1.5")), true).timeout
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var result := image.save_png(_args["shot"])
		print("shot: ", _args["shot"], " -> ", error_string(result), "  (window at ",
				DisplayServer.window_get_position(), ")")
		get_tree().quit()


func _give(list: String) -> void:
	for word in list.split(",", false):
		var parts := word.split(":")
		var amount := int(parts[1]) if parts.size() > 1 else 1
		if parts[0] == "coins":
			Game.coins = amount
			Game.changed.emit()
		elif Game.Items.ITEMS.has(parts[0]):
			Game.add(parts[0], amount)


func _spot(text: String) -> Vector2:
	var parts := text.split(",")
	return Vector2(float(parts[0]), float(parts[1])) if parts.size() > 1 else Vector2.ZERO


## Moves the girl to a named viewpoint and turns the camera to look at something.
func _go(world: Node, place: String) -> void:
	var stand: Vector3
	var look: Vector3
	match place:
		"kiosk", "goods", "clothes":
			var at: Vector2 = {"kiosk": world.KIOSK_AT, "goods": world.GOODS_AT, "clothes": world.CLOTHES_AT}[place]
			stand = world.village(at - at.normalized() * 5.0)
			look = world.village(at)
		"pond":
			var at: Vector2 = world.POND_AT
			stand = world.village(at - at.normalized() * (world.pond.water_radius + 0.9))
			look = world.pond.dir
		"rocket":
			var at: Vector2 = world.ROCKET_AT
			stand = world.village(at - at.normalized() * 7.0)
			look = world.village(at)
		"dusk":
			stand = world.village(Vector2(0.0, -32.0))
			look = world.village(Vector2(0.0, -60.0))
		"night":
			stand = -world.sun_dir
			look = world.village(Vector2.ZERO)
		"hills":
			stand = world.village(Vector2(32.0, -26.0))
			look = world.village(Vector2(60.0, -50.0))
		"station":
			stand = world.village(Vector2(4.0, 9.5))
			look = world.village(world.STATION_AT)
		"nighttown":
			stand = world.night(Vector2(3.0, 5.0))
			look = world.night(world.NIGHT_KIOSK_AT)
		"nightstation":
			stand = world.night(Vector2(4.0, 9.5))
			look = world.night(world.STATION_AT)
		"campfire":
			stand = world.night(Vector2(2.5, 3.5))
			look = world.night(world.CAMPFIRE_AT)
		"mushroom":
			var patch: Dictionary = world.get_node("Mushrooms")._patches[int(_args.get("which", "0"))]
			var spot: Vector3 = patch["dir"]
			stand = (spot + spot.cross(Vector3.RIGHT).normalized() * (1.3 / 40.0)).normalized()
			look = spot
		"park":
			stand = world.village(world.PARK_AT + Vector2(6.5, 0.0))
			look = world.village(world.PARK_AT)
		_:
			stand = _place(world, place)
			look = _place(world, _args.get("look", "0,0"))
	world.player.place(stand, look)


## A place written as "x,y" (day-town metres) or "n:x,y" (night-town metres).
func _place(world: Node, text: String) -> Vector3:
	if text.begins_with("n:"):
		return world.night(_spot(text.substr(2)))
	return world.village(_spot(text))


# ---------------------------------------------------------------- walking probe

## Walks and runs in a few places and reports how steadily she stays on the ground.
## A healthy result is zero "left the ground" events while only walking.
func _walktest(world: Node) -> void:
	var player: CharacterBody3D = world.player
	var routes := [
		["village, walking", "3,4.5", "-20,-6", false],
		["village, running", "3,4.5", "-20,-6", true],
		["hills, walking", "30,0", "30,-60", false],
		["hills, running", "30,0", "30,-60", true],
	]
	for route in routes:
		_args["look"] = route[2]
		_go(world, route[1])
		await _ticks(30)
		Input.action_press("move_forward")
		if route[3]:
			Input.action_press("run")
		var airborne := 0
		var lift_offs := 0
		var was_on_floor := true
		var slowest := 100.0
		var total := 60 * 6
		for i in total:
			await get_tree().physics_frame
			var on_floor := player.is_on_floor()
			if not on_floor:
				airborne += 1
				if was_on_floor:
					lift_offs += 1
			was_on_floor = on_floor
			if i > 30:
				slowest = minf(slowest, player.velocity.length())
		Input.action_release("move_forward")
		Input.action_release("run")
		print("walktest %-18s off the ground %3d of %d ticks, left the ground %2d times, slowest %.2f m/s" % [
			route[0], airborne, total, lift_offs, slowest])
		await _ticks(20)
	get_tree().quit()


# ---------------------------------------------------------------- self-test

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("  ok    ", what)
	else:
		print("  FAIL  ", what)
		_fails.append(what)


## Mushrooms, the action bar and its effects, the magic banana, and the park.
func _selftest_round_three(world: Node) -> void:
	var player: CharacterBody3D = world.player
	var planet: Node3D = world.planet
	Game.counts.clear()
	Game.effects.clear()
	Game.effects_changed.emit()

	# Picking a mushroom.
	var picker: Node = world.get_node("Mushrooms")
	var patch: Dictionary = picker._patches[0]
	var patch_node: Node3D = patch["node"]
	player.place(patch_node.global_position.normalized(), world.village(Vector2.ZERO))
	await _ticks(10)
	_check(String(picker.prompt()).contains("Poimi") and picker.reach_distance(player.global_position) < 2.0,
			"next to a mushroom she is offered to pick it")
	picker.interact(player)
	await _ticks(20)
	_check(Game.count(patch["id"]) == 1 and not patch_node.visible, "picking puts it in her bag and it is gone")
	var kinds := {}
	for p in picker._patches:
		kinds[p["id"]] = true
	_check(kinds.size() == 3, "all three kinds of mushroom grow on the planet")

	# The action bar: what is in it, moving along it, using the chosen thing.
	Game.counts.clear()
	Game.add("candy")
	Game.add("soda")
	Game.add("chanterelle", 2)
	_check(Game.bar_items() == ["candy", "chanterelle", "soda"], "the bar lists what she carries, in order")
	Game.bar_index = 0
	Game.bar_step(1)
	_check(Game.bar_selected() == "chanterelle", "R1 moves the choice right")
	Game.bar_step(-2)
	_check(Game.bar_selected() == "soda", "L1 from the first slot goes round to the last")
	Game.bar_index = 1
	Input.action_press("eat")
	await _ticks(2)
	Input.action_release("eat")
	await _ticks(2)
	_check(Game.count("chanterelle") == 1, "triangle eats the chosen thing")
	Game.add("false_chanterelle")
	_check(Game.consume("false_chanterelle") == "dizzy" and Game.has_effect("dizzy"), "a false chanterelle gives a tummy ache")
	Game.effects.erase("dizzy")
	Game.add("magic_mushroom")
	_check(Game.consume("magic_mushroom") == "glow_purple", "a magic mushroom makes her glow purple")
	await _ticks(2)
	_check(player._glow_light.visible and player._glow_light.light_color.b > player._glow_light.light_color.g,
			"with a purple light")
	Game.effects.clear()
	Game.effects_changed.emit()
	Game.add("chanterelle")
	_check(Game.first_cookable() == "chanterelle" and Game.cook("chanterelle") and Game.count("cooked_chanterelle") == 1,
			"a chanterelle can be cooked")
	_check(Game.sell("cooked_chanterelle") == 7, "and sold")

	# The magic banana makes copies of her that pop away again.
	_go(world, "3,4.5")
	await _ticks(10)
	Game.add("banana")
	player._use_item("banana")
	await _ticks(30)
	var copies := _count_copies(world)
	_check(copies == 3, "a magic banana makes three copies of her (%d)" % copies)
	for node in world.get_children():
		if node.get_script() == player.Clone:
			node.life = 0.1
	await _ticks(60)
	_check(_count_copies(world) == 0, "and they pop away again")
	# Given to a cat, the cat gets copies instead.
	var keeper: Node = world.get_node("WanderCats")
	var cat: Node3D = keeper.cats[0].cat
	player.place(cat.global_position.normalized(), world.village(Vector2.ZERO))
	await _ticks(2)
	Game.add("banana")
	Game.bar_index = Game.bar_items().find("banana")
	_check(String(keeper.prompt()) == "[E]  Syötä", "with the banana in her hand the cat button says 'Syötä'")
	keeper.interact(player)
	await _ticks(10)
	var cat_copies := 0
	for node in world.get_children():
		if node.get_script() == player.Clone and "pace" in node.model:
			cat_copies += 1
	_check(cat_copies == 3 and Game.count("banana") == 0, "fed to a cat, the cat gets three copies (%d)" % cat_copies)

	# Save slots, using throwaway files: each slot keeps its own game.
	Game.slot_prefix = "user://selftest_slot"
	Game.save_enabled = true
	for i in Game.SLOTS:
		Game.delete_slot(i)
	Game.choose_slot(1)
	Game.coins = 77
	Game.add("candy")
	Game.choose_slot(2)
	_check(Game.coins == Game.START_COINS and Game.count("candy") == 0, "an empty slot starts a new game")
	_check(int(Game.slot_summary(1).get("coins", 0)) == 77 and Game.slot_summary(2).is_empty(),
			"the start screen can see what is in each slot")
	Game.choose_slot(1)
	_check(Game.coins == 77 and Game.count("candy") == 1, "choosing a slot again brings its game back")
	Game.delete_slot(1)
	_check(Game.slot_summary(1).is_empty(), "a slot can be emptied")
	for i in Game.SLOTS:
		Game.delete_slot(i)
	Game.save_enabled = false
	Game.slot_prefix = "user://slot"
	Game._start_fresh()
	Game.slot = 0

	# Shops work with a controller alone: □ or ✕ buys, ○ closes, L1/R1 switch racks.
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	Game.counts.clear()
	Game.coins = 50
	Game.shop_requested.emit("kiosk")
	await _ticks(3)
	await _pad(JOY_BUTTON_X)
	_check(Game.count("candy") == 1, "□ buys in a shop window")
	await _pad(JOY_BUTTON_A)
	_check(Game.count("candy") == 2, "✕ buys in a shop window")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_X)
	_check(Game.count("soda") == 1, "the D-pad moves down to the next thing")
	await _pad(JOY_BUTTON_B)
	_check(not Game.ui_open, "○ closes the window")
	await _ticks(20)
	Game.shop_requested.emit("clothes")
	await _ticks(3)
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_check(hud._tab == 1, "R1 moves to the next clothes rack")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	_check(hud._tab == Game.Items.WARDROBE.size() - 1, "L1 goes round to the last rack")
	await _pad(JOY_BUTTON_B)
	await _ticks(20)
	Game.counts.clear()

	# The swing: sit, swing, jump off and fly.
	var swing := _find_offer("Keinu")
	_check(swing != null, "there is a swing")
	if swing != null:
		_go(world, "park")
		await _ticks(5)
		swing.interact(player)
		await _ticks(60 * 4)
		_check(player.riding, "she sits on the swing")
		var seat_spot := player.global_position
		Input.action_press("jump")
		await _ticks(2)
		Input.action_release("jump")
		var highest := 0.0
		for i in 120:
			await get_tree().physics_frame
			highest = maxf(highest, player.global_position.length() - planet.height(player.global_position.normalized()))
		_check(not player.riding and player.is_on_floor() and player.global_position.distance_to(seat_spot) > 1.0,
				"jumping off the swing she flies and lands (%.1f m away)" % player.global_position.distance_to(seat_spot))

	# The trampoline bounces her up again and again.
	var tramp: Node3D = null
	for node in get_tree().get_nodes_in_group("trampoline"):
		if not node.has_meta("bounce"):  # the park trampoline, not a lily leaf
			tramp = node
	_check(tramp != null, "there is a trampoline")
	if tramp != null:
		var top: Vector3 = tramp.global_position + tramp.global_basis.y * 1.5
		player.global_position = top
		player.velocity = Vector3.ZERO
		var bounces := 0
		var best := 0.0
		var was_rising := false
		for i in 60 * 5:
			await get_tree().physics_frame
			var up: Vector3 = player.global_position.normalized()
			var rising: bool = player.velocity.dot(up) > 1.0
			if rising and not was_rising:
				bounces += 1
			was_rising = rising
			best = maxf(best, player.global_position.length() - tramp.global_position.length())
		_check(bounces >= 3 and best > 2.0, "the trampoline keeps bouncing her (%d bounces, %.1f m high)" % [bounces, best])

	# Big lily leaves bounce her too, a little less than the trampoline.
	var pads: Node = world.get_node("LilyPads")
	_check(pads._leaves.size() >= 8, "there are big lily leaves on the water (%d)" % pads._leaves.size())
	if not pads._leaves.is_empty():
		var leaf: Node3D = pads._leaves[pads._leaves.size() - 1]["node"]
		player.global_position = leaf.global_position + leaf.global_basis.y * 1.2
		player.velocity = Vector3.ZERO
		var hops := 0
		var rising_now := false
		for i in 60 * 4:
			await get_tree().physics_frame
			var up: Vector3 = player.global_position.normalized()
			var rising: bool = player.velocity.dot(up) > 1.0
			if rising and not rising_now:
				hops += 1
			rising_now = rising
		_check(hops >= 2, "a lily leaf bounces her (%d bounces)" % hops)

	# The sandpit: three presses build a whole castle.
	var pit := _find_offer("hiekkalinna")
	_check(pit != null, "there is a sandpit")
	if pit != null:
		for i in 3:
			pit.interact(player)
		_check(pit._castles.size() == 1 and pit._stage == 0, "three presses build a whole sandcastle")

	# The play rocket: in at the door, out down the slide.
	var rocket := _find_offer("raketin")
	_check(rocket != null, "there is a play rocket")
	if rocket != null:
		player.place(rocket.to_global(rocket.DOOR).normalized(), rocket.global_position.normalized())
		await _ticks(5)
		rocket.interact(player)
		await _ticks(10)
		_check(player.riding, "she climbs into the rocket")
		await _ticks(int(60 * (rocket.CLIMB_TIME + rocket.SLIDE_TIME)) + 60)
		var end: Vector3 = rocket.to_global(rocket.SLIDE_END)
		_check(not player.riding and player.is_on_floor() and player.global_position.distance_to(end) < 4.0,
				"and comes out down the slide (%.1f m from its end)" % player.global_position.distance_to(end))


## Presses and lets go of one controller button, the way a real controller would.
func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _ticks(2)


func _count_copies(world: Node) -> int:
	var n := 0
	for node in world.get_children():
		if node.get_script() == world.player.Clone and not node._leaving:
			n += 1
	return n


## Holds □ to reel in a hooked fish, letting go whenever it thrashes, until it
## is out of the water. Returns how many seconds that took. With `stop_at_reel`
## it returns as soon as the fish starts flying out, instead of after it lands.
func _land_fish(fishing: Node, stop_at_reel := false) -> float:
	var ticks := 0
	while fishing.state == fishing.State.FIGHT and ticks < 60 * 40:
		if fishing._thrashing:
			Input.action_release("interact")
		else:
			Input.action_press("interact")
		await get_tree().physics_frame
		ticks += 1
	Input.action_release("interact")
	if not stop_at_reel:
		await _ticks(60)
	return ticks / 60.0


## The home, the foam blaster, and the whole story from the broken rocket to
## the moment the rocket is ready to fly.
func _selftest_story(world: Node) -> void:
	var player: CharacterBody3D = world.player
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	Game.counts.clear()
	Game.owned.clear()
	Game.extra.clear()
	Game.effects.clear()
	Game.coins = 200
	Game.changed.emit()

	# Home: in through the door, to bed, furniture appears once bought, and out again.
	var home: Node = world.get_node("Home")
	_go(world, "3,4.5")
	await _ticks(5)
	home.go(true)
	await _ticks(60)
	_check(player.indoors and player.is_on_floor(), "the door takes her inside her home")
	_check(not home._furniture["furn_chair"].visible, "furniture is not there before it is bought")
	_check(Game.buy("furn_chair"), "a chair can be bought at the goods shop")
	await _ticks(2)
	_check(home._furniture["furn_chair"].visible, "and then it is in her home")
	Game.add("trout")
	Game.note_catch("trout")
	Game.changed.emit()
	await _ticks(2)
	var plaques := 0
	for child in home._fish_wall.get_children():
		if child.has_meta("plaque") and not child.is_queued_for_deletion():
			plaques += 1
	_check(plaques == 1, "a caught fish hangs on the wall")
	Input.action_press("move_forward")
	await _ticks(60 * 3)
	Input.action_release("move_forward")
	_check(player.indoors and player.global_position.length() > 300.0, "she cannot walk out through the walls")
	home.go(false)
	await _ticks(60)
	_check(not player.indoors and player.is_on_floor() and player.global_position.length() < 45.0,
			"the door inside takes her back out")
	Game.counts.clear()

	# The foam blaster hits what she aims at.
	var blaster: Node = world.get_node("Blaster")
	_check(Game.buy("blaster") and Game.bar_items().has("blaster"), "the blaster can be bought and sits in the bar")
	Game.bar_index = Game.bar_items().find("blaster")
	var target := TestTarget.new()
	add_child(target)
	world.rig.pitch = deg_to_rad(15.0)  # looking a little up, as she would to aim
	await _ticks(60)
	var camera: Camera3D = world.rig.camera
	var head: Vector3 = player.global_position + player.global_position.normalized() * 1.0
	target.global_position = head - camera.global_basis.z * 9.0
	await _ticks(2)
	blaster.fire()
	await _ticks(60)
	_check(target.hits == 1, "a foam dart hits what she aims at")
	target.queue_free()

	# The story.
	var quests: Node = world.get_node("Quests")
	var steps = quests.STEP
	quests.use_rocket()
	await _finish_talk(hud)
	_check(quests.step() == steps.MEET_MIRRI, "looking at the rocket starts the story")
	quests._talk_mirri()
	await _finish_talk(hud)
	_check(quests.step() == steps.FISH, "Mirri asks for three fish")
	quests._talk_mirri()
	await _finish_talk(hud)
	_check(quests.step() == steps.FISH and not Game.has("rocket_engine"), "without the fish she only reminds")
	Game.add("trout")
	Game.add("fish")
	Game.add("roach")
	quests._talk_mirri()
	await _finish_talk(hud)
	_check(Game.has("rocket_engine") and Game.fish_total() == 0, "the three fish get her the engine")
	quests.use_rocket()
	await _finish_talk(hud)
	_check(quests._part_fitted("engine") and quests.step() == steps.MEET_NOPO, "the engine goes on the rocket")
	quests._talk_nopo()
	await _finish_talk(hud)
	Game.add("false_chanterelle")
	quests._talk_nopo()
	await _finish_talk(hud)
	_check(quests.step() == steps.MUSHROOMS and not Game.has("rocket_window"), "Nopo does not accept a valevahvero")
	Game.add("chanterelle", 3)
	Game.add("magic_mushroom")
	quests._talk_nopo()
	await _finish_talk(hud)
	_check(Game.has("rocket_window"), "the mushrooms get her the window")
	quests.use_rocket()
	await _finish_talk(hud)
	_check(quests._part_fitted("window") and quests.step() == steps.NIGHT_NEWS, "the window goes on the rocket")
	quests._talk_nopo()
	await _finish_talk(hud)
	_check(quests.step() == steps.MEET_UNIKKI, "Nopo sends her to the night town")
	var meteor: Node = world.get_node("Meteor")
	_check(meteor.state == meteor.State.HIDDEN, "there is no meteor yet")
	quests._talk_unikki()
	await _finish_talk(hud)
	_check(quests.step() == steps.METEOR and meteor.state == meteor.State.FLYING, "after Unikki talks the meteor appears")
	for i in meteor.HITS_NEEDED:
		meteor.hit_by_dart(meteor.global_position)
	await _ticks(int(60 * meteor.FALL_TIME) + 30)
	_check(meteor.state == meteor.State.CRASHED and Game.extra.get("stone_dropped", false), "five hits bring it down")
	meteor.interact(player)
	_check(Game.has("magic_stone"), "she picks up the magic stone from the crater")
	quests.use_rocket()
	await _finish_talk(hud)
	_check(Game.extra.get("rocket_fixed", false) and quests.step() == steps.FLY, "the stone fixes the rocket")
	_check(String(quests._rocket.prompt()) == "[E]  Lennä!", "and the rocket offers to fly")


## Waits until the game has been rebuilt (after a rocket flight) and returns the new world.
func _next_world(old: Node) -> Node:
	var old_id := old.get_instance_id()
	while true:
		await get_tree().process_frame
		var found := get_tree().root.find_child("World", true, false)
		if found != null and found.get_instance_id() != old_id and found.is_node_ready():
			return found
	return null


## Clicks through a conversation until its box closes.
func _finish_talk(hud: Node) -> void:
	await _ticks(2)
	var guard := 0
	while hud._talk_box.visible and guard < 30:
		hud._next_line()
		guard += 1
		await _ticks(1)
	await _ticks(2)


## A thing for foam darts to hit, for the self-test.
class TestTarget extends Node3D:
	var hits := 0
	var radius := 0.3

	func _ready() -> void:
		add_to_group("dart_target")

	func hit_by_dart(_point: Vector3) -> void:
		hits += 1


## Something usable whose prompt contains `words`, wherever it is (ignores reach).
func _find_offer(words: String) -> Node:
	for thing in get_tree().get_nodes_in_group("interactable"):
		if thing.has_method("prompt") and String(thing.prompt()).contains(words):
			return thing
	return null


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _selftest(world: Node) -> void:
	print("SELFTEST start")
	Game.save_enabled = false
	Game.coins = Game.START_COINS
	Game.counts.clear()
	Game.owned.clear()
	Game.wearing.clear()
	Game.changed.emit()
	var player: CharacterBody3D = world.player
	var planet: Node3D = world.planet
	var fishing: Node3D = world.fishing
	var radius: float = planet.RADIUS

	# Standing and walking.
	await _ticks(40)
	_check(player.is_on_floor(), "she stands on the ground at the start")
	_check(absf(player.global_position.length() - radius) < 0.4, "she is at ground height at the start")
	_check(world.day > 0.95, "it is day in the village (day = %.2f)" % world.day)
	var from := player.global_position
	Input.action_press("move_forward")
	await _ticks(60)
	var walked := from.distance_to(player.global_position)
	_check(walked > 3.2 and walked < 4.2, "walking for one second covers about 4 m (%.2f)" % walked)
	await _ticks(150)
	Input.action_release("move_forward")
	var to_counter: float = world.shops["goods"].reach_distance(player.global_position)
	_check(to_counter < player.REACH,
			"holding forward from the start leads to the goods shop counter (%.2f m)" % to_counter)
	await _ticks(30)
	_check(player.velocity.length() < 0.1, "she stops when the key is let go")

	# Jumping.
	var before := player.global_position.length()
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	await _ticks(12)
	_check(player.global_position.length() > before + 0.5, "jumping lifts her off the ground")
	await _ticks(90)
	_check(player.is_on_floor(), "she lands again")

	# A whole lap of the planet at a run, through the hills, well away from the shops.
	_args["look"] = "30,-60"
	_go(world, "30,0")
	await _ticks(20)
	var highest := -100.0
	var lowest := 100.0
	var travelled := 0.0
	var lost_footing := 0
	var last := player.global_position
	Input.action_press("move_forward")
	Input.action_press("run")
	for i in 60 * 42:
		await get_tree().physics_frame
		var here := player.global_position
		var above: float = here.length() - planet.height(here.normalized())
		# Over water she may swim or bounce on a lily leaf; only dry land counts.
		if planet.bank_distance(here.normalized()) > 1.5:
			highest = maxf(highest, above)
		lowest = minf(lowest, above)
		travelled += here.distance_to(last)
		last = here
		if not player.is_on_floor() and not player.swimming:
			lost_footing += 1
	Input.action_release("move_forward")
	Input.action_release("run")
	_check(travelled > 2.0 * PI * radius * 0.8, "she runs most of the way round the planet (%.0f m)" % travelled)
	# Losing contact with the ground on every little ridge is what once made
	# walking look and sound janky (a landing thump and squash many times a second).
	_check(lost_footing < 30, "her feet stay on the ground while she runs (%d ticks off it)" % lost_footing)
	_check(highest < 1.0, "she never leaves the ground on the way (highest %.2f m)" % highest)
	_check(lowest > -0.4, "she never sinks into the ground (lowest %.2f m)" % lowest)

	# The night side.
	_go(world, "night")
	await _ticks(10)
	_check(world.day < 0.05, "it is night on the far side (day = %.2f)" % world.day)
	_check(player.is_on_floor(), "she stands on the ground on the far side")

	# Fishing: at the edge of the pond, facing the water.
	_go(world, "pond")
	await _ticks(20)
	_check(fishing.reach_distance(player.global_position) < player.REACH, "at the water's edge fishing is offered")
	fishing.interact(player)
	_check(not fishing.is_active(), "no fishing without a rod")
	_check(Game.buy("rod") and Game.coins == 0, "the rod costs the 10 starting coins")
	_check(not Game.buy("rod"), "a second rod cannot be bought")
	fishing.interact(player)
	_check(fishing.is_active(), "with a rod she casts")
	await _ticks(60)
	_check(fishing.state == fishing.State.WAIT, "the float lands and she waits")
	fishing._wait = 0.0
	await _ticks(10)
	_check(fishing.state == fishing.State.BITE, "a fish bites")
	fishing._species = "fish"
	fishing.press()
	await _ticks(2)
	_check(fishing.state == fishing.State.FIGHT, "pressing in time hooks it and the reeling starts")
	var reel_time := await _land_fish(fishing)
	_check(not fishing.is_active() and Game.count("fish") == 1, "holding □ reels it in (%.1f s)" % reel_time)
	_check(int(Game.caught().get("fish", 0)) == 1, "the catch is written in the fish book")

	# A missed bite is not a failure: she simply waits for the next one.
	fishing.interact(player)
	await _ticks(60)
	fishing._wait = 0.0
	await _ticks(60 * 3)
	_check(fishing.state == fishing.State.WAIT, "a missed bite goes back to waiting")
	Input.action_press("move_back")
	await _ticks(10)
	Input.action_release("move_back")
	_check(not fishing.is_active(), "walking away reels the line in")

	# Casting with a walk key still held down must work (she often arrives holding it).
	_go(world, "pond")
	await _ticks(20)
	Input.action_press("move_forward")
	await _ticks(8)
	fishing.interact(player)
	await _ticks(30)
	_check(fishing.is_active(), "casting while still holding a walk key works")
	Input.action_release("move_forward")
	await _ticks(40)
	# Pressing too early must not end the fishing.
	fishing.press()
	await _ticks(5)
	_check(fishing.state == fishing.State.WAIT, "pressing before a bite does not reel the line in")
	# A walk key tapped while the fish flies in must not lose the fish.
	var fish_before: int = Game.fish_total()
	fishing._wait = 0.0
	await _ticks(10)
	fishing._species = "roach"
	fishing.press()
	await _land_fish(fishing, true)
	Input.action_press("move_right")
	await _ticks(5)
	Input.action_release("move_right")
	await _ticks(90)
	_check(Game.fish_total() == fish_before + 1, "moving while the fish flies in keeps the fish")
	# A pull just after the bite ended still counts.
	fishing.interact(player)
	await _ticks(60)
	fishing._wait = 0.0
	await _ticks(int(60 * fishing.BITE_WINDOW) + 15)
	fishing._species = "fish"
	fishing.press()
	await _ticks(2)
	_check(fishing.state == fishing.State.FIGHT, "a pull a moment too late still hooks the fish")
	await _land_fish(fishing)
	# A big rare fish wiggles free if she holds on through its thrashing...
	fishing.interact(player)
	await _ticks(60)
	fishing._wait = 0.0
	await _ticks(10)
	fishing._species = "pike"
	fishing.press()
	await _ticks(2)
	Input.action_press("interact")
	var escaped := false
	for i in 60 * 20:
		await get_tree().physics_frame
		if fishing.state == fishing.State.WAIT:
			escaped = true
			break
	Input.action_release("interact")
	_check(escaped, "a pike can wiggle free if she holds on while it thrashes")
	# ...but not if she waits while it thrashes.
	fishing._wait = 0.0
	await _ticks(10)
	fishing._species = "pike"
	fishing.press()
	await _ticks(2)
	await _land_fish(fishing)
	_check(Game.count("pike") == 1, "and is caught by letting go while it thrashes")
	if fishing.is_active():
		fishing.stop()
	Game.counts.clear()
	Game.counts["fish"] = 1

	# Fish depend on the water: taimen in the river, lahna in the lake, hohtokala at night.
	fishing._target = world.village(Vector2(24.5, -6.5)) * planet.WATER_LEVEL
	_check(planet.water_kind(fishing._target.normalized()) == "river", "the river is river water")
	var seen := {}
	for i in 300:
		seen[fishing._pick_fish()] = true
	_check(seen.has("trout") and not seen.has("bream") and not seen.has("glowfish"), "river fish bite in the river")
	fishing._target = world.village(world.DAY_WATERS[0][0]) * planet.WATER_LEVEL
	seen.clear()
	for i in 300:
		seen[fishing._pick_fish()] = true
	_check(planet.water_kind(fishing._target.normalized()) == "lake" and seen.has("bream"), "lahna bites in the lake")
	fishing._target = world.night(world.NIGHT_WATERS[0][0]) * planet.WATER_LEVEL
	seen.clear()
	for i in 300:
		seen[fishing._pick_fish()] = true
	_check(seen.has("glowfish") and not seen.has("roach"), "hohtokala bites in night water")
	# A lure brings its fish more often.
	fishing._target = world.village(world.DAY_WATERS[0][0]) * planet.WATER_LEVEL
	var pikes_plain := 0
	for i in 2000:
		pikes_plain += 1 if fishing._pick_fish() == "pike" else 0
	Game.owned["lure_spoon"] = true
	Game.set_lure("lure_spoon")
	var pikes_lure := 0
	for i in 2000:
		pikes_lure += 1 if fishing._pick_fish() == "pike" else 0
	_check(pikes_lure > pikes_plain * 1.5, "the spoon lure brings pike more often (%d against %d)" % [pikes_lure, pikes_plain])
	Game.owned.erase("lure_spoon")
	Game.extra.erase("lure")
	# Fishing works at other water too: the lake shore.
	var lake_dir: Vector3 = world.village(world.DAY_WATERS[0][0])
	var lake_edge := (lake_dir + lake_dir.cross(Vector3.RIGHT).normalized() * (8.8 / 40.0)).normalized()
	player.place(lake_edge, lake_dir)
	await _ticks(20)
	_check(fishing.reach_distance(player.global_position) < player.REACH, "she can fish at the lake as well")

	# Swimming: put in the middle of the pond she floats, and she can swim back to land.
	player.place(world.pond.dir, world.village(Vector2.ZERO))
	await _ticks(120)
	var float_feet: float = planet.WATER_LEVEL - player.FLOAT_DEPTH
	var off_level := absf(player.global_position.length() - float_feet)
	_check(player.swimming, "in the middle of the pond she swims")
	_check(off_level < 0.12, "she floats with her head above water (%.2f m off)" % off_level)
	_check(fishing.reach_distance(player.global_position) > 100.0, "there is no fishing while swimming")
	Input.action_press("move_forward")
	await _ticks(60 * 7)
	Input.action_release("move_forward")
	await _ticks(20)
	_check(not player.swimming and player.is_on_floor(), "she can swim to the bank and walk out")
	_check(planet.arc(player.global_position.normalized(), world.pond.dir) > world.pond.water_radius + 1.0,
			"and ends up on dry land")
	# The river can be crossed too.
	_args["look"] = "32,2"
	_go(world, "20.5,-7.5")
	await _ticks(20)
	var bank_before: float = planet.river_distance(player.global_position.normalized())
	Input.action_press("move_forward")
	await _ticks(60 * 6)
	Input.action_release("move_forward")
	await _ticks(20)
	var across: float = planet.river_distance(player.global_position.normalized())
	_check(bank_before > 2.9 and across > 2.9 and not player.swimming and player.is_on_floor(),
			"she can cross the river and climb out the other side (%.1f m from it)" % across)

	# Snacks: a soda makes her jump higher, a lollipop makes her glow, and both wear off.
	_go(world, "3,4.5")
	await _ticks(30)
	Game.add("soda")
	Game.add("lollipop")
	_check(Game.consume("soda") == "jump" and Game.has_effect("jump"), "a soda starts the high jump")
	var ground_level := player.global_position.length()
	var highest_jump := 0.0
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	for i in 90:
		await get_tree().physics_frame
		highest_jump = maxf(highest_jump, player.global_position.length() - ground_level)
	_check(highest_jump > 2.0, "with soda she jumps over 2 m high (%.2f m)" % highest_jump)
	_check(Game.consume("lollipop") == "glow" and Game.has_effect("glow"), "a lollipop starts the glow")
	await _ticks(3)
	_check(player._glow_light.visible, "and her own light comes on")
	Game.effects["jump"] = 0.05
	Game.effects["glow"] = 0.05
	await _ticks(12)
	_check(not Game.has_effect("jump") and not Game.has_effect("glow") and not player._glow_light.visible,
			"both wear off again")
	_check(Game.consume("soda") == "", "there is no soda left to drink")
	Game.add("fish")
	var raw: int = Game.count("fish")
	_check(Game.cook("fish") and Game.count("cooked_fish") == 1 and Game.count("fish") == raw - 1,
			"a fish cooks into a cooked fish")
	_check(Game.consume("cooked_fish") == "treat" and Game.count("cooked_fish") == 0, "which she can eat")
	# The campfire by the pond does the cooking when she presses E beside it.
	Game.counts["fish"] = 2
	_args["look"] = "8.3,8.6"
	_go(world, "6.6,7.6")
	await _ticks(10)
	var fire: Node = null
	for thing in get_tree().get_nodes_in_group("interactable"):
		if thing.has_method("prompt") and String(thing.prompt()).contains("Paista"):
			if fire == null or thing.reach_distance(player.global_position) < fire.reach_distance(player.global_position):
				fire = thing
	_check(fire != null and fire.reach_distance(player.global_position) < player.REACH,
			"the campfire by the pond offers to cook when she stands beside it with fish")
	if fire != null:
		fire.interact(player)
		fire.interact(player)  # a second press while it cooks must do nothing
		await _ticks(60 * 3)
		_check(Game.count("cooked_fish") == 1 and Game.count("fish") == 1, "pressing E there cooks exactly one fish")
	Game.counts.erase("cooked_fish")
	Game.counts["fish"] = 1

	# Clothes: buying puts a thing on, a second one replaces it, and every garment can be built.
	Game.coins = 100
	_check(Game.buy("jacket_rain") and Game.is_wearing("jacket_rain"), "a bought jacket is put on")
	await _ticks(2)
	_check(player.girl.outfit_pieces.size() > 0, "and it appears on her")
	_check(Game.buy("jacket_denim") and Game.is_wearing("jacket_denim") and not Game.is_wearing("jacket_rain"),
			"a second jacket takes the place of the first")
	Game.wear("jacket_rain")
	_check(Game.is_wearing("jacket_rain"), "she can change back to the first")
	Game.take_off("jacket_rain")
	_check(not Game.wearing.has("jacket"), "and take it off")
	var garments := 0
	for id in Game.Items.ITEMS:
		if Game.Items.ITEMS[id].has("wear"):
			Game.add(id)
			garments += 1
			await _ticks(1)
	_check(garments >= 20, "all %d garments can be put on without trouble" % garments)
	Game.owned.clear()
	Game.wearing.clear()
	Game.owned["rod"] = true
	Game.changed.emit()
	Game.coins = 0

	# Money and shops.
	_check(Game.sell("fish", 1) == 5 and Game.coins == 5, "the kiosk pays 5 for a fish")
	_check(Game.sell("fish", 1) == 0, "there is no second fish to sell")
	_check(Game.buy("candy") and Game.count("candy") == 1 and Game.coins == 2, "candy costs 3")
	_check(not Game.buy("bow"), "2 coins do not buy the bow")
	Game.coins = 15
	_check(Game.buy("bow") and Game.is_wearing("bow") and Game.coins == 0, "15 coins buy the bow and she wears it")
	_check(Game.use("candy") and Game.count("candy") == 0, "eating uses up the candy")
	_check(not Game.use("candy"), "no candy left to eat")

	# The game can never get stuck: with no rod, no fish and too few coins, the rod is a gift.
	Game.coins = Game.START_COINS
	Game.counts.clear()
	Game.owned.clear()
	Game.wearing.clear()
	_check(Game.price("rod") == 10, "the rod normally costs 10")
	_check(Game.buy("candy") and Game.buy("candy") and Game.buy("candy") and Game.coins == 1,
			"three candies leave 1 coin")
	_check(Game.price("rod") == 0, "with no rod, no fish and 1 coin, the rod is a gift")
	_check(Game.buy("rod") and Game.has("rod") and Game.coins == 1, "the gift rod costs nothing")
	Game.owned.clear()
	Game.add("fish", 1)
	_check(Game.price("rod") == 10, "with a fish to sell, the rod is not a gift")
	Game.counts.clear()
	Game.coins = 25
	_check(Game.buy("rod") and Game.buy("bow") and Game.coins == 0, "25 coins buy the rod and the bow")

	# Saving and loading, using a throwaway file.
	var test_file := "user://selftest_save.json"
	var leftovers := [test_file, test_file + ".bak", test_file + ".tmp", test_file + ".broken"]
	for path in leftovers:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Game.save_path = test_file
	Game.save_enabled = true
	Game.coins = 41
	Game.add("fish", 1)  # first save: 41 coins and 1 fish
	Game.coins = 42
	Game.add("fish", 2)  # second save: 42 coins and 3 fish; the first becomes the backup
	_check(FileAccess.file_exists(test_file) and FileAccess.file_exists(test_file + ".bak"),
			"progress is written to the save file, with a backup of the save before")
	Game.coins = 0
	Game.counts.clear()
	Game.owned.clear()
	Game.wearing.clear()
	Game.load_game()
	_check(Game.coins == 42 and Game.count("fish") == 3 and Game.has("rod") and Game.is_wearing("bow"),
			"loading the save file brings everything back")
	# A damaged save must fall back on the backup, not start a new game.
	var damaged := FileAccess.open(test_file, FileAccess.WRITE)
	damaged.store_string("{\"coins\": 4")
	damaged.close()
	Game.coins = 0
	Game.counts.clear()
	Game.load_game()
	_check(Game.coins == 41 and Game.count("fish") == 1, "a damaged save falls back on the backup")
	_check(FileAccess.file_exists(test_file + ".broken"), "the damaged file is kept aside, not overwritten")
	# Nonsense in a save can never make the game unwinnable.
	damaged = FileAccess.open(test_file, FileAccess.WRITE)
	damaged.store_string("{\"coins\": -5, \"counts\": {\"fish\": null}, \"owned\": [7, \"bow\"]}")
	damaged.close()
	Game.load_game()
	_check(Game.coins == 0 and Game.count("fish") == 0 and Game.has("bow") and not Game.has("rod"),
			"negative and nonsense values in a save are tidied up")
	_check(Game.price("rod") == 0 and Game.buy("rod"), "and the rod can still be had")
	Game.save_enabled = false
	for path in leftovers:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(not FileAccess.file_exists(test_file), "the throwaway save files are cleaned up")
	Game.coins = 0
	Game.counts.clear()
	Game.owned.clear()
	Game.wearing.clear()
	Game.add("rod")
	Game.add("bow")

	# Shop windows open and close.
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	for kind in ["kiosk", "goods", "clothes", "wardrobe", "night"]:
		Game.shop_requested.emit(kind)
		await _ticks(3)
		_check(Game.ui_open, "the %s window opens" % kind)
		hud.close_window()
		await _ticks(3)
		_check(not Game.ui_open, "the %s window closes" % kind)

	# Every shop counter can be reached on foot.
	for kind in ["kiosk", "goods", "clothes"]:
		_go(world, kind)
		await _ticks(20)
		Input.action_press("move_forward")
		await _ticks(60)
		Input.action_release("move_forward")
		await _ticks(10)
		var reach: float = world.shops[kind].reach_distance(player.global_position)
		_check(reach < player.REACH, "walking up to the %s reaches its counter (%.2f m)" % [kind, reach])

	# A cat can be talked to.
	var cat := _find_offer("Juttele")
	_check(cat != null, "there are cats to talk to")
	# The train never waits for her and never teleports her: standing on the
	# line ahead of it, she is pushed gently aside while it keeps going.
	var train: Node = world.get_node("Train")
	train.jump_to(0.6)
	train.speed = train.SPEED
	var wagon: Node3D = train.get_node("Wagon")
	var engine: Node3D = train.get_node("Engine")
	player.place(engine.global_transform * Vector3(0.0, 0.0, -5.0), planet.track_dir(0.0))
	await _ticks(2)
	var biggest_jump := 0.0
	var last_spot: Vector3 = player.global_position
	for i in 60 * 5:
		await get_tree().physics_frame
		biggest_jump = maxf(biggest_jump, player.global_position.distance_to(last_spot))
		last_spot = player.global_position
	var past: float = planet.track_distance(player.global_position.normalized())
	_check(train.speed > 0.5, "the train keeps going when she stands on the line")
	_check(past > 1.0 and player.is_on_floor(), "it pushes her off the line (%.1f m from it)" % past)
	_check(biggest_jump < 0.35, "pushed, never teleported (biggest step %.2f m)" % biggest_jump)
	# Standing in the moving wagon she is carried along, and E there sits her down.
	player.global_transform = Transform3D(wagon.global_basis, wagon.global_transform * Vector3(0.0, 0.66, 0.0))
	await _ticks(10)
	_check(String(train.prompt()) == "[E]  Istu", "inside the wagon the only button is 'Istu'")
	var start_dir: Vector3 = player.global_position.normalized()
	await _ticks(60 * 4)
	var carried: float = planet.arc(start_dir, player.global_position.normalized())
	_check(train._in_wagon() and carried > 5.0, "standing in the wagon she rides along (%.1f m)" % carried)
	train.interact(player)
	await _ticks(5)
	_check(player.riding and String(train.prompt()) == "[E]  Nouse", "E sits her on the bench")
	var arrived := false
	for i in 60 * 120:
		await get_tree().physics_frame
		if world.day < 0.1:
			arrived = true
			break
	_check(arrived, "the train carries her to the night side")
	train.interact(player)
	await _ticks(20)
	_check(not player.riding and train._in_wagon(), "E again stands her up, still in the wagon")
	Input.action_press("move_right")
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	await _ticks(60)
	Input.action_release("move_right")
	await _ticks(30)
	_check(not train._in_wagon() and player.is_on_floor(), "she can jump out of the wagon")
	# And jump in from beside it, through the doorway: first while it stands at
	# a station, then while it is rolling slowly away.
	for moving in [false, true]:
		train.jump_to(0.0)
		if moving:
			train.at_station = false
			train.station = 1
			train.speed = 1.0
		await _ticks(2)
		var door_side: Vector3 = wagon.global_transform * Vector3(1.6, 0.0, -0.3 if moving else 0.0)
		player.place(door_side.normalized(), wagon.global_position.normalized())
		await _ticks(3)
		Input.action_press("move_forward")
		await _ticks(6)
		Input.action_press("jump")
		await _ticks(2)
		Input.action_release("jump")
		await _ticks(14)
		Input.action_release("move_forward")
		await _ticks(30)
		_check(train._in_wagon(), "she can jump into the %s wagon from beside it (ended at %s)" % [
				"moving" if moving else "standing", str(wagon.to_local(player.global_position))])

	await _selftest_round_three(world)

	await _selftest_story(world)

	if _fails.is_empty():
		print("SELFTEST PASS  (%d checks)" % _checks)
	else:
		print("SELFTEST FAIL  (%d of %d checks failed)" % [_fails.size(), _checks])
	get_tree().quit(0 if _fails.is_empty() else 1)
