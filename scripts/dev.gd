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
##   --light         draw as the browser version does, with less detail far away
##   --give=LIST     start with things, e.g. rod,bow,fish:3,coins:50 (clothes are put on)
##   --eat=LIST      eat or drink these straight away, e.g. soda,lollipop
##   --pitch=DEG     tip the camera (negative looks down)
##   --turn=DEG      swing the camera round her (180 looks at her face)
##   --zoom=METRES   how far behind her the camera sits
##   --size=WxH      use a window of this size
##   --offscreen     keep the window off the screen (for taking pictures quietly);
##                   also start Godot itself with: --position 4000,3000
##   --shop=NAME     open a shop window: kiosk, goods or clothes; --tab=N: its rack number N
##   --page=FILE     open a window that has a script of its own, e.g. ui_map.gd; --info={"map":3} is given to it
##   --pause         open the pause menu; --lures: the lures; --graphics: the graphics menu
##   --ui=WHAT       something on the screen to look at: talk, long (words), toast, big, race, hurry,
##                   counters, bar, keys (=keys:2: that page of them) or a row of buttons such as boat
##   --style=NAME    draw in this look (LOOKS in looks.gd); --pixels=big, middle, small or none
##   --clean         hide the texts and menus
##   --planet=N      start on the mushroom (2), ringed (3), water (4) or sakura planet (5),
##                   on Mars (6), on the jungle (7), maze (8), winter (9), cube (10), climbing (11), lake (12) or forest planet (13)
##                   (--at=x,y then means its metres; --at=r:x,y on the last one: along its path)
##   --height=M      start flying the rocket, this high above --at (or above its
##                   parking place); --aim=N looks at that planet, --aim=far at
##                   the mushroom planet, --aim=here at this one; --push holds
##                   "forward", --land lands; --first: her first flight, with the buttons shown
##   --sled=SECONDS  with --planet=3: sledding on the ring, after this long
##   --bike=SECONDS  with --planet=7: riding the dirt bike, after this long; --from=M:
##                   from M metres along the track; --race: in a race
##   --boat=N        with --planet=4: sitting in her boat 0, 1 or 2 (--at: where)
##   --surf          with --planet=4 --give=surfboard: on her surfboard (--at: where)
##   --title         the start screen (--title=slots: the save slots, --title=demo: the same with
##                   made-up saves, =name, =rename, =delete: what comes after pressing those buttons,
##                   --title=play: test going through it into a new game; --title=make --steps=...: where the
##                   hero is made, see title_steps() in tests/sankari.gd); --press=S presses a button
##                   after S seconds, and --wait=A,B,C takes a picture at each of those times
##   --flighttest    fly the rocket between the planets and land it in many places;
##                   =fly only the flying, =1 to =4 the landings on a quarter of the planets
##   --twintest      two copies of the game for two players (twin.gd); run it without --fixed-fps
##   --questtest     only the stories of the other planets and the hidden things; --questtest=NAME only one
##                   of them: aiming, berries, race, bubbles, fawn, mars, jungle, maze, winter, cube, climb, train, meteor, secrets, music...
##   --movetest      only her movements, her own bike and the jetpack
##   --landtest      only the coat rack, the houses, the sled and the boats
##   --story=N       jump to step N of the story (see STEP in quests.gd)
##   --extra=LIST    set numbers that are saved, e.g. snail:2 (the steps of the
##                   planets' stories: snail, race, seal and fawn)
##   --lights=N      with --planet=9: the first N buttons of the Christmas lights are pressed
##   --build=PIECE   with --planet=10: building, with this piece chosen (see blocks.gd); --house: a house she has built
##   --parade=WHAT   a row of girls in front of her, to look at: clothes, more or moves;
##                   --back=1: seen from behind
##   --hold=A:S      hold the button A (e.g. jump) down for S seconds
##   --holding=ID    have this thing from the action bar in her hand (e.g. blaster)
##   --aiming        take aim with it; --fire=S: shoot S seconds before the picture
##   --inside        start inside her home
##   --meteor        wake the meteor; --crater: show its crater with the stone
##   --rover=M       her rover, M metres up under its parachute (0: she sits in it)
##   --use=WORD      use the nearest-or-any thing whose prompt contains WORD
##   --times=N       ...this many times (e.g. to build a sandcastle)
##   --fish          start fishing straight away (use with --at=pond --give=rod)
##   --bite          ...and skip ahead to the moment a fish bites
##   --cats=FROM     a sheet of pictures (--shot) of every cat on this planet, where they live: front, side,
##                   back, far, talk or copies; cat_studio.gd has others, without the game round them
##   --perf          print the frame rate and how much is being drawn
##   --save=FILE     keep progress in FILE instead of the normal save file
##   --wait=SECONDS  how long to wait before taking the picture (default 1.5)
##   --shot=FILE     save a picture of the screen to FILE and quit
##   --mybike=M      her own dirt bike, like --rover
##   --only          build only the home planet: starts twice as fast (for pictures and tests of that planet)
##   --check         load every script and say which do not
##   --sums          a sum of everything on each planet (with --slowly: built piece by piece, as in a real game)
##   --lazy          the planets are built as in the real game: when the rocket takes off
##   --grounds       work out the shape of the ground of every planet and keep it in models/ground/ (after changing a planet)
##   --fars          make the shapes in which the planets are seen from other planets (models/far/, far_maker.gd), after
##                   changing anything big on one of them; =RingPlanet,World only these. It needs a window: gd.sh pic AREA fars --fars
##   --map=M         look straight down from M metres above --at, north up
##   --album=LIST    many pictures in one go: LIST is a text file, one picture on each line, first its name and
##                   then flags without dashes: "pond at=8,3 look=14,5 pitch=-20 zoom=6" (at, look, pitch, turn, zoom,
##                   map, wait); they go to the folder --into=FOLDER. Everything else on the command line holds for all.
##                   stage=NAME:WORD first calls stage(dev, space, "WORD") in scripts/tests/NAME.gd, to set up anything.
##                   use=WORD uses the nearest thing whose prompt has that word (_ for a space), press=jump,move_forward:1.5
##                   presses buttons, after=S waits after that, and frames=8 every=0.15 takes a row of pictures
##   --test=NAME     run the test in scripts/tests/NAME.gd (several: --test=A,B)
##   --stage=NAME:WORD  before a picture: call stage(dev, space, "WORD") in scripts/tests/NAME.gd
##   --selftest      play through the game in code, print PASS or FAIL, and quit (--selftest=first: only the
##                   first part of it; with --questtest=more, =story and the others above the rest can run beside it)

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
	for word in ["second", "full"]:
		_args.erase(word)  # (the second player's copy of the game, twin.gd: a real play session)
	if _args.get("title", "") in DEMOS:
		_make_demo_saves()
	if not _args.is_empty():
		# Any developer flag means this is not a real play session, so never write
		# over the real save (unless a separate save file was asked for).
		if not own_save_file:
			Game.save_enabled = false
		if Game.slot < 0 and not _args.has("title"):
			Game.slot = 0  # tests skip the start screen (unless asked to show it)
		_run.call_deferred()


## Made-up saves for pictures of the start screen, in files of their own.
const DEMOS := ["demo", "name", "rename", "delete", "make"]


func _make_demo_saves() -> void:
	Game.slot_prefix = "user://demo_slot_%d_" % OS.get_process_id()
	var demos := [
		{"name": "Tähti", "coins": 128, "wearing": {"head": "bow", "dress": "dress_yellow", "feet": "boots_red", "neck": "scarf_green"},
				"owned": ["bow", "dress_yellow", "boots_red", "scarf_green", "rod_good", "blaster"], "held": "blaster"},
		{"coins": 12, "wearing": {}, "owned": ["rod"]},
		{"name": "Ninja", "coins": 1540, "wearing": {"head": "ninja_band", "dress": "dress_ninja"},
				"owned": ["ninja_band", "dress_ninja", "grapple", "rod_best"], "held": "grapple"},
		{"name": "Lumihiutale", "coins": 342, "wearing": {"head": "hat_santa", "jacket": "jacket_winter", "feet": "boots_red"},
				"owned": ["hat_santa", "jacket_winter", "boots_red", "snow_cannon"], "held": "snow_cannon"},
		{"name": "Perhonen", "coins": 77, "wearing": {"pack": "butterfly_wings", "head": "hat_flowers", "dress": "dress_cream", "necklace": "necklace_heart"},
				"owned": ["butterfly_wings", "hat_flowers", "dress_cream", "necklace_heart"], "counts": {"lollipop": 2}, "held": "lollipop"},
	]
	# (area sankari) Each has a child of its own.
	var children := [{}, {"kind": "boy"}, {"kind": "boy", "hair": "afro_short", "hair_color": "black", "skin": "oak", "eyes": "gold", "tail": "slim"},
			{"hair": "braids", "hair_color": "honey", "skin": "dawn", "eyes": "lake", "ears": "lynx", "extra": "freckles"},
			{"hair": "long", "hair_color": "black", "skin": "copper", "eyes": "forest", "ears": "tipped", "tail": "striped"}]
	for i in demos.size():
		demos[i]["extra"] = {"look": children[i]}
		demos[i]["saved_at"] = "%d.12.2026 klo 16.%d" % [8 + i * 2, 12 + i * 7]
		var file := FileAccess.open(Game.slot_path(i), FileAccess.WRITE)
		file.store_string(JSON.stringify(demos[i]))
		file.close()


func _drop_slots() -> void:
	for i in Game.SLOTS:
		Game.delete_slot(i)


func _run() -> void:
	if _args.has("size"):
		var parts: PackedStringArray = String(_args["size"]).split("x")
		var window := get_window()
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(int(parts[0]), int(parts[1]))

	if _args.get("title", "") == "play":
		await _selftest_title()
		_report()
		return
	if _args.has("title"):
		# A picture of the start screen (it only reads the save files).
		if _args.has("twininvite") and Twin.role == Twin.Role.ALONE:
			Twin.invite()
			await _until(Twin.with_friend, 30.0)
		if _args["title"] == "make":
			# (area sankari) The page where the hero is made, step by step: see title_steps() in tests/sankari.gd.
			await get_tree().create_timer(0.8).timeout
			await load("res://scripts/tests/sankari.gd").new().title_steps(self, get_tree().root.find_child("Title", true, false), _args.get("steps", "shot"), _args.get("shot", "user://make.png"))
			_drop_slots()
			get_tree().quit()
			return
		if _args.has("press"):
			get_tree().create_timer(float(_args["press"])).timeout.connect(func() -> void: _pad(JOY_BUTTON_A))
		var waits: PackedStringArray = String(_args.get("wait", "1.0" if Twin.role != Twin.Role.SECOND else "3.0")).split(",")
		for i in waits.size():
			await get_tree().create_timer(float(waits[i]) - (float(waits[i - 1]) if i > 0 else 0.0)).timeout
			if i < waits.size() - 1:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(String(_args.get("shot", "user://title.png")).replace(".png", "_%d.png" % i))
		if _args["title"] in ["name", "rename", "delete"]:
			var title: Control = get_tree().root.find_child("Title", true, false)
			match _args["title"]:
				"name":
					title._choose(5)
				"rename":
					title._on_left(1)
				"delete":
					title.cards[0]["right"].grab_focus()
					title._on_right(0)
			await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_args.get("shot", "user://title.png"))
		if _args["title"] in DEMOS:
			_drop_slots()
		get_tree().quit()
		return

	if _args.has("check"):
		_check_scripts("res://scripts")
		get_tree().quit()
		return

	# Wait until the main scene has built the world.
	var world: Node = null
	while world == null:
		await get_tree().process_frame
		world = get_tree().root.find_child("World", true, false)
	await get_tree().process_frame

	if _args.has("sums"):
		for land in world.space.lands:
			while not land.built and land != world.space.home:
				await get_tree().process_frame
		for i in 90:
			await get_tree().process_frame  # (some things come out a little later)
		for land in world.space.lands:
			print("SUM ", load("res://scripts/tests/alku.gd").sum(land))
		get_tree().quit()
		return

	if _args.has("grounds"):
		for land in world.space.lands:
			print(land.planet.keep_ground(), "" if not land.planet.ground_was_kept else "  (it had not changed)")
		get_tree().quit()
		return

	if _args.has("fars"):
		await _make_fars(world.space, _args["fars"].split(",", false))
		get_tree().quit()
		return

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
		Game.extra["story"] = 10
		Game.extra["rocket_fixed"] = true
		Game.extra["rocket_parts"] = {"engine": true, "window": true, "stone": true}
		world.get_node("Quests")._refresh()
		if str(_args["flighttest"]).is_valid_int():
			for k in range(int(_args["flighttest"]) - 1, world.space.lands.size(), 4):
				await _land_everywhere(world.space, world.space.lands[k])
		else:
			await _selftest_flight(world)
		_report()
		return
	if _args.has("twinlook"):
		# The second copy does what the word says, and the first takes a picture of it.
		Game.extra["rocket_fixed"] = true
		if Twin.role == Twin.Role.SECOND:
			_twin_second(world.space)
			return
		Twin.invite()
		await _until(Twin.is_playing, 40.0)
		for word in String(_args["twinlook"]).split(",", false):
			Twin.tell("test", word)
			await _ticks(90)
		var friend: Node3D = world.space.get_node("Friend")
		var up: Vector3 = friend._girl.global_position.normalized()
		world.player.place((friend._girl.global_position + world.rig.forward(up) * -2.2).normalized(), friend._girl.global_position)
	if _args.has("twintest"):
		Game.extra["rocket_fixed"] = true
		if Twin.role == Twin.Role.SECOND:
			_twin_second(world.space)
		else:
			await _twin_first(world.space)
			_report()
		return
	if _args.has("questtest"):
		Game.extra["rocket_fixed"] = true
		if _args["questtest"] == "more":
			await _selftest_round_three(world)
		elif _args["questtest"] == "secrets":
			await _test_secrets(world.space)
		elif _args["questtest"] != "" and has_method("_quest_" + String(_args["questtest"])):
			await call("_quest_" + String(_args["questtest"]), world.space)
		else:
			await _selftest_quests(world.space)
		_report()
		return
	if _args.has("landtest"):
		Game.extra["rocket_fixed"] = true
		await _selftest_lands(world)
		_report()
		return
	if _args.has("report-water"):
		var planet: Node3D = world.planet
		for pool in planet._pools:
			var dir: Vector3 = pool[0]
			print("water %-6s r=%.1f  track %.1f  day plaza %.1f  night plaza %.1f  park %.1f" % [
				pool[4], pool[1], planet.track_distance(dir) - pool[1], planet.arc(dir, planet.plaza_dir) - pool[1],
				planet.arc(dir, -planet.plaza_dir) - pool[1], planet.arc(dir, world.village(world.PLAYGROUND_AT)) - pool[1]])
		var worst := 1000.0
		for piece in planet._river:
			for k in 11:
				var dir: Vector3 = (piece[0] as Vector3).slerp(piece[1], k / 10.0)
				worst = minf(worst, planet.arc(dir, -planet.plaza_dir))
		print("closest river point to the night plaza: %.1f m" % worst)
		get_tree().quit()
		return
	if _args.has("test"):
		for word in String(_args["test"]).split(",", false):
			var file := "res://scripts/tests/%s.gd" % word
			var script: GDScript = load(file) if ResourceLoader.exists(file) else null
			if script == null or not script.can_instantiate():
				_check(false, "the test %s cannot be run" % word)
				continue
			await script.new().run(self, world.space)
		_report()
		return
	if _args.has("selftest"):
		await _selftest(world)
		return
	if _args.has("movetest"):
		await _test_moves(world)
		await _test_calls(world.space)
		_report()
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
		_go(world.space.here, _args["at"])
	if _args.has("height"):
		_start_flying(world.space, float(_args["height"]))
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
	if _args.has("extra"):
		for entry in String(_args["extra"]).split(",", false):
			var pair := entry.split(":")
			Game.extra[pair[0]] = int(pair[1]) if pair.size() > 1 else true
		Game.changed.emit()
	if _args.has("lights"):
		Game.extra["winter"] = 1
		Game.extra["winter_lights"] = range(int(_args["lights"]))
		Game.changed.emit()
	if world.space.here.quest != null and world.space.here.quest.has_method("restore"):
		world.space.here.quest.restore()
	if _args.has("hold"):
		for entry in String(_args["hold"]).split(",", false):
			var held := entry.split(":")
			Input.action_press(held[0])
			get_tree().create_timer(float(held[1])).timeout.connect(Input.action_release.bind(held[0]))
	if _args.has("parade"):
		_parade(world, _args["parade"], _args.has("back"))
	if _args.has("talk"):
		await get_tree().create_timer(0.3).timeout
		var who := _find_offer(_args["talk"])
		if who != null:
			who.interact(world.player)
	if _args.has("inside"):
		world.space.room._move(true)
		if _args.has("turn"):
			var rig: Node3D = world.rig
			rig.global_basis = rig.global_basis.rotated(rig.global_position.normalized(), deg_to_rad(float(_args["turn"])))
	if _args.has("sled"):
		# On the ring of the ringed planet, after sledding this many seconds.
		await _start_sledding(world.space, float(_args["sled"]))
	if _args.has("bike"):
		await _start_riding(world.space, float(_args.get("from", "7")), float(_args["bike"]), _args.has("race"))
	if _args.has("boat"):
		# In her boat with this number (0, 1, 2) on the water planet, after this many seconds (--push).
		var boat: Node3D = world.space.here.boats[int(_args["boat"])]
		if _args.has("at"):
			boat.dir = world.space.player.global_position.normalized()
		boat.interact(world.space.player)
		world.space.rig._glide = Vector3.ZERO
		if _args.has("turn"):
			boat.heading = world.space.rig.forward(boat.dir)
	if _args.has("rover") or _args.has("mybike"):
		# Beside her, or with her in it (=0), driving on its own for a moment.
		var rover: CharacterBody3D = world.space.rover if _args.has("rover") else world.space.my_bike
		_args["rover"] = _args.get("rover", _args.get("mybike", "0"))
		world.space.player.facing = world.space.rig.forward(world.space.player.global_position.normalized())
		rover.arrive((world.space.player.global_position.normalized() + world.space.player.facing * 0.05).normalized(),
				world.space.player.facing, float(_args["rover"]))
		if _args["rover"] == "0":
			rover.interact(world.space.player)
	if _args.has("build"):
		# With --planet=10: building, with this piece chosen.
		Game.add("builder_hammer")
		var mode: Node = world.space.here.build_mode
		if _args.has("house"):
			Game.extra["cube"] = 1
			mode.start()
			await _build_house(world.space, Vector2i(6, 4))
			_go(world.space.here, _args.get("at", "0,0"))
		mode.start()
		mode.choice = maxi(0, mode.choices().find(_args["build"]))
	if _args.has("surf"):
		# On the surfboard of the water planet (--at: where), with --push after that many seconds.
		var board: Node3D = world.space.here.surfboard
		if _args.has("at"):
			board.dir = world.space.player.global_position.normalized()
		board._float(0.0)
		board.interact(world.space.player)
		world.space.rig._glide = Vector3.ZERO
		if _args.has("turn"):
			board.heading = world.space.rig.forward(board.dir)
	if _args.has("meteor"):
		var meteor: Node = world.get_node("Meteor")
		meteor.spawn()
		meteor._angle = 0.0
	if _args.has("crater"):
		world.get_node("Meteor").restore_crater()
	if _args.has("page"):
		# --page=ui_map.gd --info={"map":3}
		var info: Variant = JSON.parse_string(_args.get("info", "{}"))
		Game.page_requested.emit("res://scripts/" + String(_args["page"]), info if info is Dictionary else {})
	if _args.has("shop"):
		Game.shop_requested.emit(_args["shop"])
		if _args.has("tab"):
			get_tree().root.find_child("Hud", true, false)._show_rack(int(_args["tab"]))
	if _args.has("lures"):
		get_tree().root.find_child("Hud", true, false).open_lures()
	if _args.has("graphics"):
		get_tree().root.find_child("Hud", true, false).open_graphics()
	if _args.has("clean"):
		get_tree().root.find_child("Hud", true, false).visible = false
	if _args.has("pause"):
		get_tree().root.find_child("Hud", true, false).open_pause()
	if _args.has("book"):
		Game.note_catch("fish")
		Game.note_catch("trout")
		Game.note_catch("glowfish")
		get_tree().root.find_child("Hud", true, false).open_book()
	if _args.has("ui"):
		_show_ui(get_tree().root.find_child("Hud", true, false), _args["ui"])
	if _args.has("stage"):
		await get_tree().create_timer(0.3).timeout
		await _stage(world.space, _args["stage"])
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
		var view: RID = world.get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(view, true)
		await get_tree().create_timer(3.0).timeout
		print("time per frame: scripts %.1f ms, physics %.1f ms, drawing %.1f ms (setup %.1f), graphics card %.1f ms" % [
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(view), RenderingServer.get_frame_setup_time_cpu(),
			RenderingServer.viewport_get_measured_render_time_gpu(view)])
		print("perf: fps=%d  draw calls=%d  objects=%d  triangles=%d  nodes=%d" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		if not _args.has("shot"):
			get_tree().quit()
	if _args.has("holding"):
		if not Game.has(_args["holding"]):
			Game.add(_args["holding"])
		Game.bar_index = Game.bar_items().find(_args["holding"])
		Game.changed.emit()
	if _args.has("aiming"):
		Input.action_press("aim")
	if _args.has("raised"):  # (how she looks then, seen from outside)
		world.space.aiming._up_for = 100.0
	if _args.has("cats"):
		await get_tree().create_timer(float(_args.get("wait", "1.5")), true).timeout
		await load("res://scripts/cat_studio.gd").visit(world, _args["cats"], _args["shot"])
		get_tree().quit()
		return
	if _args.has("album"):
		await _album(world, _args["album"], _args.get("into", "user://album"))
		get_tree().quit()
		return
	if _args.has("map"):
		_look_down(world, _place(world.space.here, _args.get("at", "0,0")), float(_args["map"]))
	if _args.has("shot"):
		var wait := float(_args.get("wait", "1.5"))
		if _args.has("fire"):
			await get_tree().create_timer(maxf(0.1, wait - float(_args["fire"])), true).timeout
			get_tree().call_group("hook" if Game.bar_selected() == "grapple" else "blaster", "fire")
			wait = minf(wait, float(_args["fire"]))
		await get_tree().create_timer(wait, true).timeout
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var result := image.save_png(_args["shot"])
		print("shot: ", _args["shot"], " -> ", error_string(result), "  (window at ",
				DisplayServer.window_get_position(), ")")
		get_tree().quit()


## Loads every script in `folder` and those below it, and says which cannot be loaded.
func _check_scripts(folder: String) -> void:
	var bad := 0
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			var script := load(folder + "/" + file) as GDScript
			if script == null or not script.can_instantiate():
				bad += 1
				print(folder + "/" + file, " does not load")
	for inner in DirAccess.get_directories_at(folder):
		_check_scripts(folder + "/" + inner)
	if folder == "res://scripts" and bad == 0:
		print("all scripts load")


## The far shapes of the planets (--fars).
func _make_fars(space: Node, names: PackedStringArray) -> void:
	await get_tree().create_timer(1.0).timeout
	for land in space.lands:
		space.finish(land)
	for i in 3:
		await get_tree().process_frame
	get_tree().root.find_child("Looks", true, false).process_mode = Node.PROCESS_MODE_DISABLED
	space.process_mode = Node.PROCESS_MODE_DISABLED
	space.show_whole(space.home)
	space.visible = false
	var maker: Node = load("res://scripts/far_maker.gd").new()
	add_child(maker)
	for land: Node3D in space.lands:
		if names.is_empty() or String(land.name) in names:
			print("shot: ", await maker.make(land))


## Many pictures of the planet she is on, one after the other (--album).
func _album(world: Node, list: String, into: String) -> void:
	DirAccess.make_dir_recursive_absolute(into)
	var rig: Node3D = world.rig
	var usual := [rig.pitch, rig.distance]
	await get_tree().create_timer(0.8).timeout
	for line in FileAccess.get_file_as_string(list).split("\n", false):
		var words := line.strip_edges().split(" ", false)
		if words.is_empty() or words[0].begins_with("#"):
			continue
		var flags := {}
		for word in words.slice(1):
			var pair := word.split("=", true, 1)
			flags[pair[0]] = pair[1] if pair.size() > 1 else ""
		_args["look"] = flags.get("look", "0,0")
		var hud: Node = get_tree().root.find_child("Hud", true, false)
		if hud != null and hud._window != null:
			hud.close_window()
		world.space.player.girl.pose_as(Callable(), 0.01)
		world.space.player.girl.hold_thing(null)
		world.space.player.set_physics_process(true)
		rig.process_mode = Node.PROCESS_MODE_INHERIT
		world.space.player.visible = true
		rig.camera.top_level = false
		rig.camera.transform = Transform3D.IDENTITY
		_go(world.space.here, flags.get("at", "0,9"))
		rig.pitch = deg_to_rad(float(flags["pitch"])) if flags.has("pitch") else usual[0]
		rig.set_distance(float(flags["zoom"]) if flags.has("zoom") else usual[1])
		if flags.has("turn"):
			rig.global_basis = rig.global_basis.rotated(world.space.player.global_position.normalized(), deg_to_rad(float(flags["turn"])))
		if flags.has("map"):
			_look_down(world, _place(world.space.here, flags.get("at", "0,0")), float(flags["map"]))
		await get_tree().create_timer(float(flags.get("wait", "0.5")), true).timeout
		if flags.has("stage"):
			await _stage(world.space, flags["stage"])
		if flags.has("use"):
			_use_word(world.space, String(flags["use"]).replace("_", " "))
		for push: String in String(flags.get("press", "")).split(",", false):
			_push_for(push)
		if flags.has("after"):
			await get_tree().create_timer(float(flags["after"]), true).timeout
		var many := int(flags.get("frames", "1"))
		for k in many:
			await RenderingServer.frame_post_draw
			var file := into + "/" + words[0] + ("_%02d" % k if many > 1 else "") + ".png"
			var result := get_viewport().get_texture().get_image().save_png(file)
			if k == 0 or result != OK:
				print("shot: ", file, " -> ", error_string(result), "   %d draws, %d thousand triangles" % [
						Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
						Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			if k < many - 1:
				await get_tree().create_timer(float(flags.get("every", "0.15")), true).timeout


## Something set up just for a picture: "fishing:fight" calls stage(dev, space, "fight") in
## scripts/tests/fishing.gd, and waits for it.
func _stage(space: Node, what: String) -> void:
	var parts := what.split(":", true, 1)
	var file := "res://scripts/tests/%s.gd" % parts[0]
	if not ResourceLoader.exists(file):
		print("SCRIPT ERROR: there is no ", file)
		return
	await load(file).new().stage(self, space, parts[1] if parts.size() > 1 else "")


## Uses the nearest thing whose prompt has `word` in it, wherever it is.
func _use_word(space: Node, word: String) -> void:
	var best: Node = null
	var nearest := INF
	for thing in get_tree().get_nodes_in_group("interactable"):
		var away: float = thing.reach_distance(space.player.global_position)
		if String(thing.prompt()).contains(word) and away < nearest:
			best = thing
			nearest = away
	if best == null:
		print("nothing to use here says '%s'" % word)
	else:
		best.interact(space.player)


## "jump" is a tap, "move_forward:1.5" holds it for that many seconds, and "jump:0.1:2" does so after 2 seconds.
func _push_for(push: String) -> void:
	var parts := push.split(":")
	var hold := float(parts[1]) if parts.size() > 1 else 0.08
	if parts.size() > 2:
		await get_tree().create_timer(float(parts[2])).timeout
	Input.action_press(parts[0])
	await get_tree().create_timer(hold).timeout
	Input.action_release(parts[0])


## The camera looks straight down at `dir` from `high` metres above the ground, with north up.
func _look_down(world: Node, dir: Vector3, high: float) -> void:
	var planet: Node3D = world.space.here.planet
	var camera: Camera3D = world.rig.camera
	world.space.player.set_physics_process(false)
	world.space.player.visible = false
	world.rig.process_mode = Node.PROCESS_MODE_DISABLED
	camera.top_level = true
	camera.fov = 52.0
	var north: Vector3 = (planet.plaza_south * -1.0 + planet.plaza_dir * 0.0)
	north = (north - dir * north.dot(dir)).normalized()
	camera.global_transform = Transform3D(Basis.looking_at(-dir, north), dir * (planet.ground_radius + high))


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
			stand = world.village(Vector2(-34.0, -30.0))
			look = world.village(Vector2(-60.0, -58.0))
		"night":
			stand = -world.sun_dir
			look = world.village(Vector2.ZERO)
		"hills":
			stand = world.village(Vector2(62.0, 22.0))
			look = world.village(Vector2(90.0, 40.0))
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
			stand = (spot + spot.cross(Vector3.RIGHT).normalized() * (1.3 / world.planet.ground_radius)).normalized()
			look = spot
		_:
			stand = _place(world, place)
			look = _place(world, _args.get("look", "0,0"))
			if world.get("AREAS") != null and world.AREAS.has(place) and not _args.has("look"):
				# At the edge of that place, on the side of the village.
				var at: Vector2 = world.AREAS[place][0]
				look = world.village(at)
				stand = world.village(at - at.normalized() * float(world.AREAS[place][1]) * 0.85)
	world.player.place(stand, look)


## A place written as "x,y" (day-town metres) or "n:x,y" (night-town metres).
func _place(world: Node, text: String) -> Vector3:
	if text.begins_with("r:"):
		return world.round_dir(_spot(text.substr(2)))  # (the winter planet: metres along its path, and aside)
	if text.begins_with("n:"):
		return world.night(_spot(text.substr(2)))
	var name := text.get_slice(":", 0)
	if world.get("AREAS") != null and world.AREAS.has(name):  # "farm" or "farm:3,-4"
		return world.around(world.AREAS[name][0], _spot(text.substr(name.length() + 1)) if text.contains(":") else Vector2.ZERO)
	return world.village(_spot(text))


# ---------------------------------------------------------------- walking probe

## Walks and runs in a few places and reports how steadily she stays on the ground.
## A healthy result is zero "left the ground" events while only walking.
## Girls in a row, for pictures of her clothes and of her movements.
func _parade(world: Node, what: String, from_behind: bool) -> void:
	var rows := {
		"clothes": [{}, {"jacket": "jacket_denim", "head": "hat_cap", "dress": "dress_yellow"}, {"jacket": "jacket_puffer_green", "head": "hat_beanie", "feet": "boots_red"},
				{"jacket": "jacket_rain", "feet": "boots_yellow", "dress": "dress_green"}, {"jacket": "jacket_winter", "neck": "scarf_stripe", "dress": "dress_cream"},
				{"pack": "jetpack", "head": "hat_straw", "dress": "dress_green"}, {"head": "hat_flowers", "necklace": "necklace_heart", "dress": "dress_cream"}],
		"more": [{"jacket": "jacket_cardigan", "head": "bow"}, {"jacket": "jacket_hoodie", "necklace": "necklace_star"}, {"jacket": "jacket_wind", "pack": "jetpack", "head": "bike_helmet"},
				{"jacket": "jacket_leather", "neck": "scarf_red"}, {"head": "antlers", "dress": "dress_plum"}, {"head": "feelers", "back": "monkey_pal", "pack": "jetpack", "dress": "dress_yellow"}, {"jacket": "jacket_puffer_pink", "neck": "scarf_green"}],
		"moves": ["walk", "run", "jump", "flip", "dash", "twist", "wall", "glide"],
	}
	var player: CharacterBody3D = world.player
	var up := player.global_position.normalized()
	var ahead: Vector3 = world.rig.forward(up)
	var list: Array = rows[what]
	world.space.get_tree().create_timer(0.4).timeout.connect(func() -> void:
		player.set_physics_process(false)
		player.girl.visible = false
		world.rig.camera.fov = float(_args.get("fov", "44")))
	for i in list.size():
		var girl := preload("res://scripts/girl.gd").new()
		world.add_child(girl)
		var dir: Vector3 = (up + (ahead * 2.6 + ahead.cross(up) * (i - (list.size() - 1) * 0.5) * 0.82) / world.planet.ground_radius).normalized()
		girl.global_transform = Transform3D(Basis.looking_at((ahead if from_behind else -ahead).rotated(up, 0.35), dir), world.planet.ground_point(dir))
		girl.set_rod(i == 0 and what == "clothes")
		if what != "moves":
			girl.set_outfit(list[i])
			continue
		girl.set_outfit({"neck": "scarf_red"} if i % 2 == 0 else {})
		girl.global_basis = Basis.looking_at((ahead.cross(up) - ahead * 0.5).normalized(), dir)
		# Each is played for a moment, and then stands still in the middle of it.
		girl.speed = {"walk": 3.5, "run": 8.0}.get(list[i], 0.0)
		girl.on_floor = list[i] in ["walk", "run"]
		girl.on_wall = list[i] == "wall"
		if list[i] == "glide":
			girl.set_outfit({"back": "butterfly_wings"})
			girl.gliding = true
		var way: Vector3 = {"walk": Vector3(0, 0, -3.5), "run": Vector3(0, 0, -8), "jump": Vector3(0, 4, -3), "dash": Vector3(0, 0, -14), "wall": Vector3(0, -2, 0), "glide": Vector3(0, -1, -6)}.get(list[i], Vector3(0, 1, -2))
		girl.set_process(false)
		for k in 40:
			if k == 28 and list[i] in ["flip", "dash", "twist"]:
				girl.trick(list[i])
			girl._was_at = girl.global_position - girl.global_basis * way * 0.016
			girl._process(0.016)


## Her own bike and the jetpack, called from the action bar.
func _test_calls(space: Node) -> void:
	var player: CharacterBody3D = space.player
	var world: Node = space.here
	var bike = space.my_bike
	var planet: Node3D = world.planet
	player.place(_place(world, "meadow"), _place(world, "meadow:0,8"))
	await _ticks(20)
	Game.extra["bike_rides"] = 1
	space.give_bike()
	_check(Game.has("bike_remote") and Game.bar_selected() == "bike_remote", "she gets the remote control of her own bike")
	_check(not bike.out, "the bike is not there before she calls it")
	_press("eat")
	await _ticks(130)
	_check(bike.out and bike._high <= 0.0 and bike.reach_distance(player.global_position) < 4.0, "△ calls the bike, and it lands beside her (%.1f m)" % bike.reach_distance(player.global_position))
	bike.interact(player)
	await _ticks(50)
	_check(bike.is_ridden() and player.girl.on_bike and space.vehicle() == bike, "she gets on")
	var goal := _place(world, "meadow:-60,8")
	space.rig.look_toward(goal)
	Input.action_press("run")
	var fastest := 0.0
	var flew := 0.0
	var turned := false
	for i in 60 * 7:
		_steer(space, goal)
		if i % 90 == 60:
			_press("jump")
		if i % 90 == 66:
			_press("eat")
		await get_tree().physics_frame
		fastest = maxf(fastest, bike.speed)
		flew = maxf(flew, bike._air)
		turned = turned or bike._flip > 0.0
	_let_go()
	_lean(0.0, 0.0)
	_check(fastest > 12.0, "it goes fast (%.1f m/s)" % fastest)
	_check(flew > 0.5 and turned, "it jumps and turns over in the air (%.1f s)" % flew)
	await _ticks(90)
	_press("eat")
	await _ticks(5)
	_check(bike._wheelie > 0.0, "△ on the ground is a wheelie")
	await _ticks(60)
	bike.interact(player)
	await _ticks(60)
	_check(not player.riding and not player.girl.on_bike and not bike.is_ridden(), "she gets off")

	Game.add("jetpack")
	_check(player.jetpack.worn(), "a new jetpack is on her back at once")
	Game.add("monkey_pal")
	_check(player.jetpack.worn() and Game.is_wearing("monkey_pal"), "and the baby monkey fits there too")
	Game.bar_index = Game.bar_items().find("jetpack")
	Game.changed.emit()
	_press("eat")
	await _ticks(50)
	_check(not player.jetpack.worn() and player.jetpack._flying == null, "△ sends the jetpack away")
	_press("eat")
	await _ticks(50)
	_check(player.jetpack.worn() and player.jetpack._flying == null, "and △ again calls it back onto her back")
	var low := player.global_position.length()
	Input.action_press("jump")
	await _ticks(100)
	Input.action_release("jump")
	_check(player.global_position.length() > low + 3.0, "and it flies (%.1f m up)" % (player.global_position.length() - low))
	Game.take_off("jetpack")
	Game.take_off("monkey_pal")

	# Her clothes are made again only when she changes them, and new colours show at once even while she shines.
	Game.add("scarf_red")
	await _ticks(2)
	var pieces: Array = player.girl.outfit_sways.duplicate()
	Game.changed.emit()
	await _ticks(2)
	_check(not pieces.is_empty() and player.girl.outfit_sways == pieces, "what she wears is left alone when nothing has changed")
	player.girl.set_glow(1.0)
	var dress: GeometryInstance3D = player.girl.parts["dress"][0]
	var red: Material = dress.get_meta("plain")
	Game.add("dress_green")
	await _ticks(2)
	dress = player.girl.parts["dress"][0]  # (area sankari: a new dress is a new piece now)
	_check(dress.has_meta("plain") and dress.get_meta("plain") != red, "a new dress shows at once, also while she shines")
	player.girl.set_glow(0.0)
	Game.take_off("dress_green")
	Game.take_off("scarf_red")


## One tap of a button.
func _press(action: String) -> void:
	Input.action_press(action)
	get_tree().create_timer(0.06).timeout.connect(Input.action_release.bind(action))


func _walktest(world: Node) -> void:
	var player: CharacterBody3D = world.player
	var routes := [
		["village, walking", "3,4.5", "-20,-5", false],
		["village, running", "3,4.5", "-20,-5", true],
		["hills, walking", "-34,16", "-60,30", false],
		["hills, running", "-34,16", "-60,30", true],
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


## Her jumps and tricks, one by one, beside a block and a wall made for the test.
func _test_moves(world: Node) -> void:
	var player: CharacterBody3D = world.player
	var planet: Node3D = world.planet
	var start := _place(world, "meadow")
	var up := start.normalized()
	var to := _place(world, "meadow:0,8")
	var stand := func() -> void:
		_let_go()
		player.place(start, to)
		world.rig.look_toward(to)
		await _ticks(25)
	# How high she gets in one jump, with ✕ held for `held` ticks; `again` presses it once more at the top.
	var jump := func(held: int, again := false) -> float:
		await stand.call()
		var low := player.global_position.length()
		var high := low
		Input.action_press("jump")
		for i in 90:
			await get_tree().physics_frame
			if i == held:
				Input.action_release("jump")
			if again and i == 24:
				Input.action_press("jump")
			high = maxf(high, player.global_position.length())
		Input.action_release("jump")
		return high - low
	var hop: float = await jump.call(3)
	var full: float = await jump.call(40)
	var twice: float = await jump.call(20, true)
	_check(hop > 0.3 and hop < full * 0.75, "a tap makes a low hop (%.2f m) and holding ✕ a high jump (%.2f m)" % [hop, full])
	_check(twice > full + 0.6, "✕ again in the air is a somersault that takes her higher (%.2f m)" % twice)
	_check(player.girl.tricks > 0 and player.girl.trick_name == "flip", "and she turns over in the air")

	await stand.call()
	var from := player.global_position
	Input.action_press("jump")
	await _ticks(12)
	Input.action_press("run")
	await _ticks(14)
	var dashed := from.distance_to(player.global_position)
	Input.action_release("run")
	_check(player.girl.trick_name == "dash" and dashed > 1.4 and dashed < 3.4, "○ in the air is a short dash (%.1f m)" % dashed)
	for i in 60:
		if player.is_on_floor():
			break
		await get_tree().physics_frame
	# At once after landing she has to wait a moment for the next one.
	var dashes: int = player.girl.tricks
	_press("jump")
	await _ticks(8)
	_press("run")
	await _ticks(4)
	_check(player.girl.tricks == dashes, "and a moment must go by before the next one")
	await _ticks(90)
	_press("jump")
	await _ticks(8)
	_press("run")
	await _ticks(4)
	_check(player.girl.tricks == dashes + 1, "after which she can dash again")
	await _ticks(60)

	# Three jumps in a row while running.
	await stand.call()
	Input.action_press("run")
	Input.action_press("move_forward")
	await _ticks(20)
	var highest := [0.0, 0.0, 0.0]
	var spun := false
	for n in 3:
		Input.action_press("jump")
		await _ticks(2)
		spun = player.girl.trick_name == "twist"
		var floor_at := player.global_position.length()
		for i in 110:
			await get_tree().physics_frame
			highest[n] = maxf(highest[n], player.global_position.length() - floor_at)
			if i > 8 and player.is_on_floor():
				break
		Input.action_release("jump")
		await _ticks(1)
	_check(highest[1] > highest[0] + 0.1 and highest[2] > highest[1] + 0.3 and spun,
			"three jumps in a row get higher and higher (%.1f, %.1f and %.1f m)" % highest)

	# A block that is too high to step on, and a wall too high to climb.
	var ahead := (to - start).normalized()
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var block := func(high: float) -> StaticBody3D:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.0, high + 2.0, 1.6)
		shape.shape = box
		body.add_child(shape)
		world.add_child(body)
		body.global_transform = Transform3D(Basis.looking_at(ahead, up), planet.ground_point(up) + ahead * 2.4 + up * (high * 0.5 - 1.0))
		return body
	var low_block: StaticBody3D = block.call(1.75)
	await stand.call()
	Input.action_press("move_forward")
	await _ticks(24)
	Input.action_press("jump")
	var climbed := false
	for i in 80:
		await get_tree().physics_frame
		if player.girl.trick_name == "climb" and not climbed:
			climbed = true
			get_tree().create_timer(0.2).timeout.connect(_let_go)
	_let_go()
	var above: float = (player.global_position - planet.ground_point(up)).dot(up)
	_check(climbed and above > 1.5, "she pulls herself up onto an edge (%.1f m up)" % above)
	low_block.free()
	var wall: StaticBody3D = block.call(7.0)
	await stand.call()
	Input.action_press("move_forward")
	await _ticks(24)
	Input.action_press("jump")
	await _ticks(44)
	var slid: bool = player.girl.on_wall and player.velocity.dot(up) > -2.6
	_check(slid, "pressed against a wall she slides down slowly (%.1f m/s)" % player.velocity.dot(up))
	Input.action_release("jump")
	await _ticks(2)
	Input.action_press("jump")
	await _ticks(6)
	_check(player.girl.trick_name == "kick" and player.velocity.dot(up) > 4.0 and player.velocity.dot(ahead) < -4.0, "and ✕ kicks her off it")
	# Between two walls, to and fro: she may kick three times.
	var other: StaticBody3D = block.call(7.0)
	other.global_position -= ahead * 4.8
	Input.action_release("move_forward")
	var kicks := 1
	for i in 60 * 6:
		await get_tree().physics_frame
		if player.is_on_floor() and i > 10:
			break
		if player._wall_time > 0.0 and player._lock <= 0.0 and i % 4 == 0:
			var done: int = player.girl.tricks
			Input.action_release("jump")
			await get_tree().physics_frame
			Input.action_press("jump")
			await get_tree().physics_frame
			await get_tree().physics_frame
			if player.girl.tricks > done and player.girl.trick_name == "kick":
				kicks += 1
	Input.action_release("jump")
	other.free()
	_check(kicks == 3, "she can kick off walls three times before she lands (%d)" % kicks)
	wall.add_to_group("slippery")
	await _ticks(60)
	await stand.call()
	var before: int = player.girl.tricks
	Input.action_press("move_forward")
	await _ticks(24)
	Input.action_press("jump")
	await _ticks(44)
	_check(not player.girl.on_wall and player.girl.tricks == before, "but not off a hedge")
	wall.free()
	await stand.call()
	await _test_hook(world, block, stand)


## The grappling hook: onto an edge, under a platform, to a bare wall, and letting go.
func _test_hook(world: Node, block: Callable, stand: Callable) -> void:
	var player: CharacterBody3D = world.player
	var hook: Node3D = world.space.hook
	var up: Vector3 = player.up_direction
	Game.add("grapple")
	Game.bar_index = Game.bar_items().find("grapple")
	Game.changed.emit()
	await stand.call()
	await _ticks(30)
	var ahead: Vector3 = player.facing
	var low: Vector3 = player.global_position
	_check(hook.held() and not world.space.blaster.held(), "the grappling hook is in her hand")
	# Turns the camera until the middle of the picture is at `point`.
	var aim := func(point: Vector3) -> void:
		for k in 6:
			world.rig.look_toward(point)
			var to: Vector3 = point - world.rig.camera.global_position
			world.rig.pitch = clampf(asin(to.normalized().dot(up)), world.rig.MIN_PITCH, world.rig.AIM_PITCH)
			await _ticks(3)
	var fly := func() -> int:
		_press("eat")
		var steps := 0
		await _ticks(3)
		while (hook.pulling or hook._state == hook.OUT) and steps < 200:
			await get_tree().physics_frame
			steps += 1
		return steps
	world.rig.pitch = -0.1
	var tower: StaticBody3D = block.call(9.0)
	tower.global_position += ahead * 6.0
	await _ticks(3)
	await aim.call(low + ahead * 7.6 + up * 8.0)
	_check(hook._found.get("kind", "") == "edge", "pointing near the top of a wall finds its edge")
	var steps: int = await fly.call()
	await _ticks(60)
	var high := (player.global_position - low).dot(up)
	_check(high > 8.5 and player.is_on_floor(), "the hook takes her up there, and she stands on it (%.1f m up, %.1f s)" % [high, steps / 60.0])
	await stand.call()
	await aim.call(low + ahead * 7.6 + up * 4.0)
	_check(hook._found.get("kind", "") == "wall", "lower down it holds the bare wall")
	await fly.call()
	high = (player.global_position - low).dot(up)
	_check(high > 2.2 and player._wall_time > 0.0, "and she can kick off it when she is there (%.1f m up)" % high)
	_press("jump")
	await _ticks(5)
	_check(player.girl.trick_name == "kick", "and does")
	await _ticks(60)
	tower.add_to_group("slippery")
	await stand.call()
	await aim.call(low + ahead * 7.6 + up * 4.0)
	_check(hook._found.is_empty(), "it does not hold a hedge")
	tower.free()
	# A platform in the air, seen from below.
	var shelf: StaticBody3D = block.call(1.0)
	shelf.global_position = low + up * 7.0 + ahead * 5.0
	shelf.global_basis = shelf.global_basis.rotated(shelf.global_basis.x.normalized(), PI * 0.5)
	(shelf.get_child(0) as CollisionShape3D).shape.size = Vector3(4.0, 3.0, 0.4)
	await stand.call()
	await _ticks(3)
	await aim.call(low + up * 6.8 + ahead * 5.0)
	_check(hook._found.get("kind", "") == "edge", "pointing under a platform finds its edge")
	await fly.call()
	await _ticks(60)
	high = (player.global_position - low).dot(up)
	_check(high > 6.8 and player.is_on_floor(), "and takes her onto it (%.1f m up)" % high)
	await stand.call()
	await aim.call(low + up * 6.8 + ahead * 5.0)
	_press("eat")
	for i in 30:
		await get_tree().physics_frame
		if hook.pulling and (player.global_position - low).dot(up) > 2.5:
			break
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	_check(not hook.pulling and player.velocity.dot(up) > 3.0 and player.girl.trick_name == "flip", "✕ lets go on the way")
	shelf.free()
	await _ticks(90)
	await stand.call()
	world.rig.pitch = 1.0
	await _ticks(10)
	_check(hook._found.is_empty(), "there is nothing to hold in the sky")
	await fly.call()
	await _ticks(40)
	_check(not hook.pulling and hook._state == hook.IDLE and player.is_on_floor(), "and then the hook only comes back")
	player.begin_pull()
	hook.pulling = true
	hook._state = hook.PULLING
	player.velocity = player.up_direction * 23.0
	hook.fire()
	_check(not player.girl.roped and player.velocity.length() < 10.0, "shooting again in the air ends the first flight")
	hook.clear()
	var dry := 0
	var wet := 0
	for k in 400:
		# (Straight down at the ground and the rivers, from high above.)
		var under: Vector3 = Vector3(sin(k * 2.4), cos(k * 0.7), cos(k * 2.4)).normalized()
		var from_up: Vector3 = under * (world.planet.ground_radius + 12.0)
		var hit: Dictionary = hook._cast(from_up, under * (world.planet.ground_radius - 10.0))
		if hit.is_empty() or hit["collider"] != world.planet:
			continue
		if world.planet.water_depth(world.planet.beneath(hit["position"])) > 0.5:
			wet += 1 if hook._hold(hit, from_up, false).is_empty() else 1000
		elif not hook._hold(hit, from_up, false).is_empty():
			dry += 1
	_check(dry > 50 and wet > 0 and wet < 1000, "it holds the ground, but not under water (%d dry, %d wet)" % [dry, wet])
	world.rig.pitch = -0.25
	Game.owned.erase("grapple")
	Game.changed.emit()
	await stand.call()


# ---------------------------------------------------------------- self-test

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("  ok    ", what)
	else:
		print("  FAIL  ", what)
		_fails.append(what)


## The music: which piece comes when, the silences, and the volume in the pause menu.
func _quest_music(_space: Node) -> void:
	var music: Node = Sfx.music
	var player: AudioStreamPlayer = music._player
	# In the long test many pieces may have been played by now, or it may be quiet.
	music.turn(true)
	await _until(music.is_playing, 5.0)
	_check(music.AT_FIRST == 5 and music.volume == 5, "the volume of the music is 5 of 10 at first")
	var now: String = music.piece
	music.piece = ""
	var firsts := {}
	for i in 50:
		firsts[music.next_piece()] = true
	music.piece = now
	_check(firsts.keys() == ["home"] and music.is_playing(), "the first piece of music is always the same one (%s)" % [firsts.keys()])
	for which in music.NAMES:
		var stream: AudioStreamMP3 = music.pieces[which]
		_check(absf(stream.get_length() - 127.0) < 1.0 and not stream.loop, "the piece %s is whole and ends by itself (%.1f s)" % [which, stream.get_length()])
	var came := {}
	for i in 600:
		var next: String = music.next_piece()
		came[next] = came.get(next, 0) + 1
	_check(came.size() == 3 and came.values().min() > 120, "after that any of the three may come (%s)" % came)

	# When a piece ends there is a real silence, and then the next one.
	player.stop()
	for i in 19:
		music._process(1.0)
	_check(not music.is_playing(), "after a piece it is quiet for at least twenty seconds")
	for i in 12:
		music._process(1.0)
	_check(music.is_playing(), "and before long the next one begins (%s)" % music.piece)

	# Softer under somebody's words.
	music.words = false
	music._process(1.0)
	var loud := player.volume_db
	music.words = true
	music._process(1.0)
	_check(is_equal_approx(player.volume_db, loud - 8.0) and loud < -12.0, "the music is quiet (%.0f dB) and quieter still while somebody speaks" % loud)

	# The button in the pause menu: press it for on and off, arrows for the volume.
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	hud.open_pause()
	await _ticks(3)
	var button: Button = null
	for one in hud._list.get_children():
		if one.get_script() == hud.MusicButton:
			button = one
	button.grab_focus()
	var before: int = music.volume
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(music.volume == before + 1 and button.has_focus(), "the right arrow makes the music louder (%d)" % music.volume)
	music._process(1.0)
	for i in music.LOUDEST + 2:
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(music.volume == music.LOUDEST, "up to the loudest")
	for i in music.LOUDEST - 1:
		await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(music.volume == 1 and Sfx.music_on, "the left arrow makes it softer")
	var playing: String = music.piece
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(not Sfx.music_on and not music.is_playing() and button.text == "Musiikki: pois", "and below the softest it goes off")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _ticks(3)
	_check(Sfx.music_on and music.volume == 1 and button.text == "Musiikki: päällä", "the right arrow brings it back")
	await _until(music.is_playing, 2.0)
	_check(music.is_playing() and music.piece == playing, "and it goes on with the same piece")
	await _pad(JOY_BUTTON_A)
	_check(not Sfx.music_on, "pressing the button turns it off")
	await _pad(JOY_BUTTON_A)
	_check(Sfx.music_on and hud._window_kind == "pause", "and on")
	# With the mouse: the seventh bar, then the words.
	for at in [button._left_edge() + 6.5 * (button.BAR + button.GAP), 60.0]:
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = button.get_global_transform_with_canvas() * Vector2(at, 24.0)
			click.global_position = click.position
			button.get_viewport().push_input(click, true)
			await _ticks(2)
		if at > 60.0:
			_check(music.volume == 7 and Sfx.music_on, "a click on a bar is that volume (%d)" % music.volume)
	_check(not Sfx.music_on and music.volume == 7, "and a click on the words turns it off")
	Sfx.toggle_music()

	# Turned on in a silence, the music does not make her wait.
	player.stop()
	Sfx.set_music(false)
	_check(music.chosen_on, "the second player's copy is silent without changing what was chosen")
	Sfx.set_music(true)
	music._process(0.5)
	_check(music.is_playing(), "turned on in a silence, it begins at once")
	music.volume = music.AT_FIRST
	hud.close_window()
	await _ticks(3)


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
	for node in world.space.get_children():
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
	# A save that cannot be written must leave the old one alone.
	Game.coins = 78
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(Game.slot_path(1) + ".tmp"))
	_check(not Game.save_game() and int(Game.slot_summary(1).get("coins", 0)) == 77, "a save that fails leaves the old save alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.slot_path(1) + ".tmp"))
	_check(Game.save_game() and int(Game.slot_summary(1).get("coins", 0)) == 78, "and the next one works again")
	# The same slot is opened in a second window: this one must not save over it.
	var other := FileAccess.open(Game.slot_path(1), FileAccess.WRITE)
	other.store_string(JSON.stringify({"coins": 78}))
	other.close()
	Game.coins = 5
	_check(not Game.save_game() and int(Game.slot_summary(1).get("coins", 0)) == 78, "an older window does not save over a newer one")
	Game.choose_slot(1)
	_check(Game.coins == 78 and Game.save_game(), "choosing the slot again here takes it back")
	_selftest_names()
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
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_X)
	_check(Game.count("soda") == 1, "the D-pad moves to the next thing on the shelf")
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
		_check(highest > 1.2, "up into the air, not just down (%.1f m high)" % highest)

	# The trampoline bounces her up again and again.
	var tramp: Node3D = null
	for node in get_tree().get_nodes_in_group("trampoline"):
		if node.get_meta("bounce", 1.0) == 0.0:  # the one of the playground, not a lily leaf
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

	# The sandpit and the play rocket. (All that can be done with them: scripts/tests/leikkipuisto.gd.)
	var pit := _find_offer("hiekkalinna")
	_check(pit != null, "there is a sandpit")
	if pit != null:
		pit.interact(player)
		await _ticks(60 * 5)
		_check(player.riding and pit.left[1] == 1, "she begins a sandcastle")
		pit.interact(player)
		await _ticks(60 * 3)
		_check(pit.left[1] == 2, "and with every press it grows")
		player.place((pit as Node3D).global_position.normalized(), Vector3.UP)
		await _ticks(5)
		pit.set_script_state(0, 0)
	var playground: Node3D = get_tree().root.find_child("Playground", true, false)
	_check(playground != null, "there is a playground with a rocket")
	if playground != null:
		var rocket: Node3D = playground.tower
		player.place(rocket.to_global(rocket.ladder.foot() + rocket.way(rocket.LADDER) * 0.7).normalized(), rocket.global_position.normalized())
		await _ticks(5)
		rocket.ladder.interact(player)
		await _ticks(10)
		_check(player.riding, "she climbs up the rocket")
		await _ticks(60 * 6)
		_check(rocket.is_up(player.global_position), "and stands on its platform")
		rocket.slide.interact(player)
		await _ticks(60 * 8)
		var end: Vector3 = rocket.to_global(rocket.slide.chute.place(rocket.slide.chute.length))
		_check(not player.riding and player.is_on_floor() and player.global_position.distance_to(end) < 5.5,
				"and out down the slide (%.1f m from its end)" % player.global_position.distance_to(end))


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
	for node in world.space.get_children():
		if node.get_script() == world.player.Clone and not node._leaving:
			n += 1
	return n


## Holds □ to reel in a hooked fish, letting go whenever it thrashes, until it
## is out of the water, and then puts it in her bag. Returns how many seconds the
## reeling took. With `stop_at_reel` it returns as soon as the fish starts flying out.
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
		await _put_fish_away(fishing)
	return ticks / 60.0


## The fish flies into her arms and she shows it; then □ puts it in her bag.
func _put_fish_away(fishing: Node) -> void:
	for i in 60 * 6:
		if fishing.state == fishing.State.IDLE:
			break
		if fishing.state == fishing.State.SHOW and i % 12 == 0:
			fishing.press()
		await get_tree().physics_frame
	await _ticks(10)


## The home, the toy blaster, and the whole story from the broken rocket to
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
	var home: Node = world.space.room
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
	_check(player.indoors and player.global_position.length() > home.ROOM_HEIGHT - 1.0, "she cannot walk out through the walls")
	home.go(false)
	await _ticks(60)
	_check(not player.indoors and player.is_on_floor() and player.global_position.length() < world.planet.ground_radius + 5.0,
			"the door inside takes her back out")
	Game.counts.clear()

	# The toy blaster hits what she aims at.
	var blaster: Node = world.space.blaster
	Game.add("blaster")
	_check(Game.bar_items().has("blaster"), "the toy blaster sits in the bar")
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
	_check(target.hits == 1, "a soft dart hits what she aims at")
	target.queue_free()
	Game.owned.erase("blaster")

	# The story.
	var quests: Node = world.get_node("Quests")
	var steps = quests.STEP
	quests.use_rocket()
	await _finish_talk(hud)
	_check(quests.step() == steps.MEET_MIRRI, "looking at the rocket starts the story")
	# What somebody says is heard, one line at a time, and cut off when she goes on.
	var voices: GDScript = load("res://scripts/voices.gd")
	quests._talk_mirri()
	await _ticks(5)
	for which in ["Mirri says it aloud", "and the next line too"]:
		_check(Sfx.speaking() and Sfx._speaker.stream == voices.find("Mirri", hud._talk_text.text), which)
		hud._next_line()
		await _ticks(5)
	Game.toast.emit("Tervetuloa takaisin!")
	_check(Sfx._speaker.stream != voices.find(voices.NARRATOR, "Tervetuloa takaisin!"), "a message does not talk over her")
	await _finish_talk(hud)
	hud.say("Mirri", ["Testi."])
	await _ticks(3)
	_check(not Sfx.speaking(), "a line without a recording is only text")
	await _finish_talk(hud)
	Game.toast.emit("Tervetuloa takaisin!")
	await _ticks(3)
	Game.toast.emit("Jippii!")
	_check(Sfx._speaker.stream == voices.find(voices.NARRATOR, "Tervetuloa takaisin!"), "a message is read to its end")
	Sfx._speaker.stop()
	Sfx._speaker.finished.emit()
	_check(Sfx._speaker.stream == voices.find(voices.NARRATOR, "Jippii!"), "and then the next one")
	Sfx.hush()
	hud.open_shop("kiosk")
	await _ticks(3)
	_check(Sfx.speaking(), "a shopkeeper says hello")
	hud.close_window()
	_check(not Sfx.speaking(), "and stops when she leaves")
	voices.silent.clear()
	Game.toast.emit("Hohtokivi!  3/5")
	await _ticks(3)
	_check(Sfx.speaking() and voices.silent.is_empty(), "the narrator reads a message, without the count at its end")
	var narrator: float = Sfx._speaker.volume_db
	hud._narrate("Jippii!", true)
	var at_once: float = Sfx._speaker.volume_db
	Sfx.speak(voices.find(voices.NARRATOR, "Jippii!"))
	_check(narrator == Sfx.NARRATOR_DB and at_once == narrator and Sfx._speaker.volume_db == 0.0, "more softly than the characters speak (%.0f dB)" % narrator)
	Sfx.hush()
	Game.toast.emit("Sait kalan: ahven! Myy se kioskille.")
	Game.toast.emit("Lähtö!")
	_check(not Sfx.speaking(), "some messages are not read aloud")
	var signs := 0
	for sign in "△□○✕✔↑":
		signs += 1 if ThemeDB.fallback_font.has_char(sign.unicode_at(0)) else 0
	_check(signs == 6, "the signs of the buttons are in the game's own fonts (%d of 6)" % signs)
	_check(voices.find("Lumi", "Paras aikasi on 47 sekuntia.") != null, "one recording for any number")
	voices.silent.clear()
	_check(quests.step() == steps.FISH, "Mirri asks for two fish")
	Game.add("ruffe")
	quests._talk_mirri()
	await _finish_talk(hud)
	_check(quests.step() == steps.FISH and not Game.has("rocket_engine") and Game.count("ruffe") == 1, "with one fish she only reminds")
	Game.add("goldfish")
	Game.add("fish")
	quests._talk_mirri()
	await _finish_talk(hud)
	_check(Game.has("rocket_engine") and Game.has("rocket_window") and quests.step() == steps.ENGINE, "any two fish get her the engine and the window")
	_check(Game.fish_total() == 1 and Game.count("goldfish") == 1, "and Mirri takes the cheapest ones")
	quests.use_rocket()
	await _finish_talk(hud)
	_check(quests._part_fitted("engine") and quests._part_fitted("window") and quests.step() == steps.MEET_UNIKKI,
			"both go on the rocket at once, and then she looks for Unikki")
	# Saves from the older, longer story.
	for old in [[steps.FISH, {"rocket_engine": true}, {}, steps.ENGINE], [steps.ENGINE, {"rocket_engine": true}, {}, steps.ENGINE],
			[steps.MEET_NOPO, {}, {"engine": true}, steps.ENGINE], [steps.MUSHROOMS, {}, {"engine": true}, steps.ENGINE],
			[steps.WINDOW, {"rocket_window": true}, {"engine": true}, steps.ENGINE],
			[steps.NIGHT_NEWS, {}, {"engine": true, "window": true}, steps.MEET_UNIKKI]]:
		Game.owned = (old[1] as Dictionary).duplicate()
		Game.extra["rocket_parts"] = (old[2] as Dictionary).duplicate()
		Game.extra["story"] = old[0]
		quests._mend_old()
		var now: int = quests.step()
		if now == steps.ENGINE:
			quests.use_rocket()
			await _finish_talk(hud)
		_check(now == old[3] and quests._part_fitted("engine") and quests._part_fitted("window") and quests.step() == steps.MEET_UNIKKI,
				"a save from step %d of the older story goes on" % old[0])
	var meteor: Node = world.get_node("Meteor")
	_check(meteor.state == meteor.State.HIDDEN, "there is no meteor yet")
	# She takes the train first, with the engine and the window still in her bag.
	Game.owned = {"rocket_engine": true, "rocket_window": true}
	Game.extra["rocket_parts"] = {}
	Game.extra["story"] = steps.ENGINE
	quests._talk_unikki()
	await _finish_talk(hud)
	_check(quests.step() == steps.METEOR and meteor.state == meteor.State.FLYING, "after Unikki talks the meteor appears")
	quests.use_rocket()
	await _finish_talk(hud)
	_check(quests.step() == steps.METEOR and quests._part_fitted("engine") and quests._part_fitted("window"), "and the parts can go on the rocket later")
	_check(Game.has("blaster") and Game.bar_selected() == "blaster", "and she has the toy blaster in her hand")
	Game.owned.erase("blaster")
	quests._talk_unikki()
	await _finish_talk(hud)
	_check(Game.has("blaster"), "a save without the toy blaster gets it from Unikki too")
	await _selftest_meteor(world, meteor)
	quests.use_rocket()
	await _finish_talk(hud)
	_check(Game.extra.get("rocket_fixed", false) and quests.step() == steps.FLY, "the stone fixes the rocket")
	_check(String(quests._rocket.prompt()) == "[E]  Lennä!", "and the rocket offers to fly")


## The meteor: it never leaves the night town, one real shot from the plaza
## brings it down, and the stone can be reached on foot from where it fell.
func _selftest_meteor(world: Node, meteor: Node) -> void:
	var player: CharacterBody3D = world.player
	var planet: Node3D = world.planet
	var furthest := 0.0
	var lowest := 100.0
	for i in 72:
		var over: Vector3 = meteor._over(i * TAU / 72.0)
		furthest = maxf(furthest, planet.arc(over, world.night(Vector2.ZERO)))
		lowest = minf(lowest, _room_above(world, over))
	_check(furthest < 12.0, "the meteor never leaves the night town (%.1f m from its middle)" % furthest)
	_check(lowest > 1.0, "it clears every roof and tree by %.1f m" % lowest)
	_check(meteor.pointer_info().is_empty(), "on the day side no sign points to it")
	player.place(world.night(Vector2(3.0, 3.0)), world.night(Vector2.ZERO))
	await _ticks(30)
	_check(not meteor.pointer_info().is_empty(), "in the night town a sign points to it")
	# With the meteor behind her, the arrow says "turn round", never "look up".
	var signs: Node = null
	for node in world.space.get_children():
		if node.get_script() == load("res://scripts/pointer.gd"):
			signs = node.get_child(0).get_child(0)
	var wrong_way := 0
	var behind := 0
	for k in 24:
		world.rig.global_basis = world.rig.global_basis.rotated(player.global_position.normalized(), TAU / 24.0)
		world.rig.pitch = deg_to_rad(70.0) if k % 2 == 0 else deg_to_rad(15.0)
		await _ticks(1)
		signs._process(0.0)
		for entry in signs._shown:
			if entry["text"] == "Meteori" and not entry["in_view"]:
				var up: Vector3 = player.global_position.normalized()
				var over: Vector3 = meteor.pointer_info()["point"] - world.rig.camera.global_position
				var turned: float = world.rig.forward(up).angle_to(over - up * over.dot(up))
				if turned > 2.2:
					behind += 1
					if absf(entry["way"].y) > 0.1:
						wrong_way += 1
	_check(behind > 3 and wrong_way == 0, "with the meteor behind her the sign says to turn round")
	_check(meteor._rumble.volume_db > -45.0 and meteor._rumble.volume_db <= -24.0, "it only murmurs there (%.0f dB)" % meteor._rumble.volume_db)
	Game.bar_index = Game.bar_items().find("blaster")
	# Look roughly at it, fifteen degrees off, and shoot once: that must be enough.
	var tries := 0
	for spot in [Vector2(3.0, 3.0), Vector2(-5.0, 2.0), Vector2(0.0, -4.5)]:
		if meteor.state != meteor.State.FLYING:
			meteor.state = meteor.State.HIDDEN
			Game.extra.erase("stone_dropped")
			meteor.spawn()
		player.place(world.night(spot), world.night(Vector2.ZERO))
		await _ticks(10)
		await _aim_near(world.space, meteor)
		world.space.blaster.fire()
		await _ticks(60)
		if meteor.state != meteor.State.FLYING:
			tries += 1
	_check(tries == 3, "one shot brings it down from every side of the plaza (%d of 3)" % tries)
	tries = 0
	for i in 24:
		meteor.state = meteor.State.HIDDEN
		meteor.spawn()
		meteor._angle = i * TAU / 24.0
		player.place(world.night([Vector2(3.0, 3.0), Vector2(-5.0, 2.0), Vector2(0.0, 8.5)][i % 3]), world.night(Vector2.ZERO))
		await _ticks(4)
		var up: Vector3 = player.global_position.normalized()
		world.rig.look_toward(meteor.global_position)
		world.rig.pitch = minf(asin((meteor.global_position - world.rig.camera.global_position).normalized().dot(up)), world.rig.AIM_PITCH)
		await _ticks(20)
		world.space.blaster.fire()
		await _ticks(75)
		if meteor.state != meteor.State.FLYING:
			tries += 1
	_check(tries == 24, "and wherever it is in its circle (%d of 24)" % tries)
	await _ticks(int(60 * meteor.FALL_TIME) + 30)
	_check(meteor.state == meteor.State.CRASHED and Game.extra.get("stone_dropped", false), "it falls to the ground")
	# Wherever in its circle it is hit, the stone must lie within reach of her feet.
	var unreachable := 0
	var far_fall := 0.0
	for i in 24:
		var over: Vector3 = meteor._over(i * TAU / 24.0)
		var lies: Vector3 = world.space.open_ground(over, meteor.CRATER, 14.0)
		if lies == Vector3.ZERO:
			unreachable += 1
			continue
		far_fall = maxf(far_fall, planet.arc(over, lies))
	var under: Vector3 = world.space.open_ground(world.night(Vector2(4.5, 6.3)), meteor.CRATER, 14.0)
	var rocket: Node3D = world.space.rocket
	var rocket_was: Transform3D = rocket.global_transform
	rocket.stand_at(under)
	await _ticks(2)
	var beside: Vector3 = world.space.open_ground(under, meteor.CRATER, 14.0, false)
	_check(beside != Vector3.ZERO and planet.arc(beside, under) > 2.4, "the meteor never falls on the parked rocket")
	rocket.global_transform = rocket_was
	await _ticks(2)
	_check(unreachable == 0, "there is open ground under every part of its circle")
	_check(far_fall < 12.0, "it falls close to where it was hit (at most %.1f m aside)" % far_fall)
	var dir: Vector3 = meteor._lies_at
	player.place((dir + dir.cross(world.night(Vector2.ZERO).cross(dir)).normalized() * (2.6 / 40.0)).normalized(), dir)
	await _ticks(20)
	Input.action_press("move_forward")
	await _ticks(25)
	Input.action_release("move_forward")
	await _ticks(10)
	_check(meteor.reach_distance(player.global_position) < player.REACH, "she can walk up to the stone where it fell")
	_check(Game._prompt == "[E]  Poimi taikakivi", "and is offered to pick it up (%s)" % Game._prompt)
	# The crater survives saving and loading.
	var lay: Vector3 = meteor._lies_at
	meteor.restore_crater()
	_check(meteor._lies_at.distance_to(lay) < 0.001, "after loading a game the stone still lies in the same place")
	meteor.interact(player)
	_check(Game.has("magic_stone") and not Game.extra.has("stone_at"), "she picks up the magic stone from the crater")


## How much empty air there is under the meteor's path at `dir`, in metres.
func _room_above(world: Node, dir: Vector3) -> float:
	var ball := SphereShape3D.new()
	ball.radius = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, dir * 60.0)
	query.motion = dir * -22.0
	query.collision_mask = 1
	var found: PackedFloat32Array = world.get_world_3d().direct_space_state.cast_motion(query)
	var top: float = 60.0 - 22.0 * found[0]
	var meteor: Node = world.get_node("Meteor")
	return world.planet.ground_radius + meteor.HEIGHT - 0.4 - top


# ---------------------------------------------------------------- flying

## The point to fly at to get to another planet. If the planet she is at is in
## the way, that is up and along the ground first, round the edge of it.
func _way_to(space: Node, land: Node) -> Vector3:
	var from: Vector3 = space.player.global_position
	var to: Vector3 = land.position
	var line := (to - from).normalized()
	var nearest := from + line * maxf(0.0, (-from).dot(line))
	if nearest.length() > space.here.planet.ground_radius + 18.0 or from.dot(line) > 0.0:
		return to
	var up := from.normalized()
	var along := line - up * line.dot(up)
	along = space.rig.forward(up) if along.length() < 0.05 else along.normalized()
	return from + (along + up * 0.75).normalized() * 120.0


## What is written on the screen about the planets and the tasks.
func _signs_shown(space: Node) -> int:
	for node in space.get_children():
		if node.get_script() == load("res://scripts/pointer.gd"):
			var signs: Node = node.get_child(0).get_child(0)
			signs._process(0.0)
			return signs._shown.size()
	return -1


## Puts her in the rocket already in the air, for pictures.
func _start_flying(space: Node, height: float) -> void:
	Game.extra["story"] = 10
	Game.extra["rocket_fixed"] = true
	Game.extra["rocket_parts"] = {"engine": true, "window": true, "stone": true}
	if not _args.has("first"):
		Game.extra["visited"] = [2]
	space.home.get_node("Quests")._refresh()
	var rocket: Node3D = space.rocket
	rocket.show_parts(true, true, true)
	if _args.has("at"):
		rocket.stand_at(space.player.global_position.normalized())
	rocket.climb_in(space.player)
	rocket.mode = rocket.Mode.FLYING
	rocket._counted = 4
	rocket.global_position += rocket.global_position.normalized() * height
	space.rig._glide = Vector3.ZERO
	space.rig._arm.spring_length = space.rig.rocket_distance
	match String(_args.get("aim", "")):
		"far":
			_aim_camera(space, _way_to(space, space.lands[1]))
		"2", "3", "4", "5", "6", "7":
			_aim_camera(space, _way_to(space, space.lands[int(_args["aim"]) - 1]))
		"here":
			_aim_camera(space, Vector3.ZERO)
	if _args.has("land"):
		rocket.start_landing()
	if _args.has("push"):
		Input.action_press("move_forward")


## Puts her on the sled, up on the ring already, for pictures and tests.
func _start_sledding(space: Node, seconds: float) -> void:
	var land: Node = space.lands[2]
	if space.here != land:
		space._change_planet(land)
		space.rocket.put_back()
	var sled: Node3D = land.sled
	sled.interact(space.player)
	sled._clock = sled._ride_time
	await _ticks(2)
	space.rig._glide = Vector3.ZERO
	await _ticks(int(seconds * 60.0))


## Puts her on the dirt bike of the jungle planet, for pictures. It steers itself.
func _start_riding(space: Node, from: float, seconds: float, race: bool) -> void:
	var land: Node = space.lands[6]
	if space.here != land:
		space._change_planet(land)
		space.rocket.put_back()
	if race:
		land.track.riders.start_race()
		while land.track.riders.counting():
			await _ticks(1)
	else:
		land.bike._at = from
		land.bike._aside = 0.0
		land.bike._stand_still()
		land.bike.interact(space.player)
	var left := int(seconds * 60.0)
	while left > 0 and land.bike.is_ridden():
		left -= 1
		_steer_bike(land, 0.0)
		await _ticks(1)
	_let_go()


## Holds the stick so that the dirt bike goes to `aside`, or round the mud if that is in the way.
func _steer_bike(land: Node, aside: float) -> void:
	var at: Vector2 = land.bike.place()
	for mud in land.track.MUDS:
		var away: float = land.track.ahead(at.x, mud[0])
		if away > -2.0 and away < 18.0 and absf(aside - mud[1]) < mud[2] + 0.5:
			aside = mud[1] + (mud[2] + 0.8) * (-1.0 if mud[1] > 0.0 else 1.0)
	var turn := clampf((aside - at.y) * 0.7, -1.0, 1.0)
	for entry: Array in [["move_right", turn], ["move_left", -turn]]:
		if entry[1] > 0.02:
			Input.action_press(entry[0], entry[1])
		else:
			Input.action_release(entry[0])


func _let_go() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back", "run", "jump", "eat", "interact"]:
		Input.action_release(action)


func _aim_camera(space: Node, at: Vector3) -> void:
	var rig: Node3D = space.rig
	var way := (at - rig.global_position).normalized()
	var top := rig.global_basis.y
	if absf(way.dot(top)) > 0.95:
		top = rig.global_basis.z
	rig.global_basis = Basis.looking_at(way, top)


## Lets go of everything and waits until the rocket has landed. Gives what went on.
func _ride_down(space: Node, seconds: float) -> Dictionary:
	var rocket: Node3D = space.rocket
	var seen := {"landed": false, "touch_speed": 0.0, "upright": 0.0, "seconds": 0.0}
	for i in int(60 * seconds):
		seen["touch_speed"] = rocket.velocity.length()
		if rocket.in_flight():
			seen["upright"] = rocket.global_basis.y.dot(space.here.planet.up_at(rocket.global_position))
		await get_tree().physics_frame
		seen["seconds"] += 1.0 / 60.0
		if not rocket.in_flight():
			seen["landed"] = true
			break
	return seen


## True when no part of the gun is seen in the middle of its ring, from as far behind it as her eye is.
func _sight_is_open(gun: Node3D) -> bool:
	var sight: Vector3 = (gun.get_node(^"Sight") as Node3D).position
	for piece: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		var place := piece.transform
		var above := piece.get_parent()
		while above != gun:
			place = (above as Node3D).transform * place
			above = above.get_parent()
		for corner in piece.mesh.get_faces():
			var at := place * corner - sight
			if at.z < -0.03 and Vector2(at.x, at.y).length() / (0.3 - at.z) < 0.012 / 0.3:
				return false
	return true


## Landing from all over one planet, at every angle and speed.
func _land_everywhere(space: Node, land: Node) -> void:
	var rocket: Node3D = space.rocket
	var player: CharacterBody3D = space.player
	var home: Node = space.lands[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 99 + space.lands.find(land)
	space._change_planet(land)
	var rough := 0
	var bad_place := 0
	var stuck := 0
	var not_down := 0
	var longest := 0.0
	for i in 14:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if i < 5 and land == home:
			# Some right over the hardest places: water, towns, the park, the railway.
			var hard := [Vector2(14.5, 5.5), Vector2(0.0, 14.0), Vector2(-19.0, -2.0), Vector2(0.0, -7.5), Vector2(38.0, -16.0)]
			dir = land.village(hard[i])
		rocket.stand_at(dir)
		rocket.climb_in(player)
		rocket.mode = rocket.Mode.FLYING
		var from := dir * (maxf(land.planet.ground_radius, 40.0) + rng.randf_range(18.0, 56.0))
		if land.neighbour != null and from.distance_to(land.neighbour.position) < from.length() + 1.0:
			from = dir * (land.planet.ground_radius + 3.0)  # (there the other planet is; in between is where one can be)
		rocket.global_position = from
		rocket.global_basis = Basis(Quaternion(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf() * PI))
		rocket.velocity = Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 18.0
		await _ticks(3)
		rocket.start_landing()
		var ride: Dictionary = await _ride_down(space, 30.0)
		longest = maxf(longest, ride["seconds"])
		if not ride["landed"]:
			not_down += 1
			rocket._touch_down()
			continue
		if ride["touch_speed"] > 2.5 or ride["upright"] < 0.99:
			rough += 1
		var here: Vector3 = rocket.global_position.normalized()
		if space.here != land or land.planet.bank_distance(here) < 1.0 or land.planet.track_distance(here) < 4.0:
			print("      bad place: %s, on %s, %.1f m from the water" % [here, space.here.title, land.planet.bank_distance(here)])
			bad_place += 1
		await _ticks(40)
		var start: Vector3 = player.global_position
		var moved := 0.0
		for way in ["move_forward", "move_right"]:
			Input.action_press(way)
			await _ticks(40)
			Input.action_release(way)
			moved = maxf(moved, player.global_position.distance_to(start))
		if moved < 1.0 or not player.riding and land.planet.over_ground(player.global_position) < -2.0:
			stuck += 1
	_check(not_down == 0, "%s: every one of 14 landings gets down (longest %.0f s)" % [land.title, longest])
	_check(rough == 0, "%s: all of them softly and bottom down" % land.title)
	_check(bad_place == 0, "%s: never in water or on the railway" % land.title)
	_check(stuck == 0, "%s: she can always walk away" % land.title)


## The rocket: taking off, flying with the stick to the mushroom planet and
## back, and landing it safely from all kinds of places.
func _selftest_flight(world: Node) -> void:
	var space: Node = world.space
	var player: CharacterBody3D = space.player
	var rocket: Node3D = space.rocket
	var home: Node = space.home
	var far: Node = space.lands[1]
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	Game.effects.clear()
	Game.extra.erase("visited")
	player.place(rocket.beside(), rocket.global_position.normalized())
	await _ticks(20)
	_check(Game._prompt == "[E]  Lennä!", "beside the fixed rocket she is offered to fly")
	_check(not far.can_process() and home.can_process(), "the other planets stand still until she gets there")
	var stood_at: Vector3 = rocket.global_position
	Input.action_press("interact")
	await _ticks(2)
	Input.action_release("interact")
	_check(player.riding and rocket.in_flight(), "□ takes her into the rocket")
	for i in 60 * 12:
		await get_tree().physics_frame
		if rocket.mode == rocket.Mode.FLYING:
			break
	_check(rocket.mode == rocket.Mode.FLYING and rocket._height() > 16.0, "it counts down and takes off by itself")
	await _ticks(60 * 4)
	_check(rocket.velocity.length() < 0.2 and rocket.mode == rocket.Mode.FLYING, "left alone it stops and floats")
	Game.changed.emit()
	_check(hud._guides["rocket"].visible and not hud._task_box.visible, "the first time the buttons for flying are shown, but no tasks")

	# Low flying: pushing forward with the camera as it is must not land her.
	Input.action_press("move_forward")
	await _ticks(60 * 5)
	_check(rocket.mode == rocket.Mode.FLYING and rocket._height() > rocket.LOWEST,
			"flying forward low over the ground does not land her (%.0f m up)" % rocket._height())
	_check(rocket.global_position.distance_to(stood_at) > 20.0, "and takes her somewhere")
	_check(rocket.global_basis.y.angle_to(rocket.global_position.normalized()) < 0.6, "the nose stays up near the ground")

	# Straight to the other planet, steering only by looking at it.
	Input.action_press("run")
	var seconds := 0.0
	var biggest_step := 0.0
	var last_seen: Vector3 = far.position - rocket.global_position
	var nose_first := false
	var flipped_at := 0.0
	var most_space := 0.0
	var names := 0
	var slow_frame := 0.0
	for i in 60 * 60:
		_aim_camera(space, far.global_position)
		var started := Time.get_ticks_usec()
		await get_tree().physics_frame
		if i > 5:
			slow_frame = maxf(slow_frame, (Time.get_ticks_usec() - started) / 1000.0)
		seconds += 1.0 / 60.0
		var seen: Vector3 = far.global_position - rocket.global_position
		biggest_step = maxf(biggest_step, seen.distance_to(last_seen))
		last_seen = seen
		most_space = maxf(most_space, space.spaceness)
		if i % 20 == 0:
			names = maxi(names, absi(_signs_shown(space)))
		var up: Vector3 = rocket.global_position.normalized()
		if space.here == far and rocket._height() > 70.0 and rocket.global_basis.y.dot(up) < -0.8:
			nose_first = true
		if nose_first and flipped_at == 0.0 and rocket.global_basis.y.dot(up) > 0.97:
			flipped_at = rocket._height()
		if rocket.mode == rocket.Mode.LANDING or not rocket.in_flight():
			break
	Input.action_release("run")
	Input.action_release("move_forward")
	_check(names == 0, "there are no names or arrows in the sky")
	_check(space.here == far and far.global_position.is_zero_approx(), "flying at the mushroom planet gets her there (%.0f s)" % seconds)
	_check(home.global_position.length() > 300.0 and not home.can_process(), "home is now the planet in the sky, standing still")
	_check(biggest_step < 2.0, "nothing jumps when the planets change places (biggest step %.2f m)" % biggest_step)
	_check(most_space > 0.99, "there is dark, starry space between them")
	_check(nose_first and flipped_at > 8.0, "it comes nose first and turns bottom down %.0f m above the ground" % flipped_at)
	print("        slowest step while flying: %.0f ms" % slow_frame)
	var down: Dictionary = await _ride_down(space, 25.0)
	_check(down["landed"], "it lands by itself (%.0f s)" % down["seconds"])
	_check(down["touch_speed"] < 2.5 and down["upright"] > 0.99,
			"softly and bottom down (%.1f m/s)" % down["touch_speed"])
	await _ticks(60)
	_check(not player.riding and player.is_on_floor() and player.girl.visible, "she climbs out onto the ground")
	_check(player.planet == far.planet, "and walks on the mushroom planet")
	_check(int(Game.extra.get("planet", 0)) == 2 and Game.extra.has("rocket_at"), "the game remembers that she is here")
	_check(world.get_node("Quests").step() == world.get_node("Quests").STEP.LANDED, "the story knows she has arrived")
	_check(hud._task_box.visible and not hud._guides["rocket"].visible, "and the tasks are in the corner again")
	var from: Vector3 = player.global_position
	Input.action_press("move_forward")
	await _ticks(60)
	Input.action_release("move_forward")
	_check(player.global_position.distance_to(from) > 1.5, "she can walk away from the rocket")
	_check(absf(world.rig._arm.spring_length - world.rig.distance) < 1.5, "the camera has come back to her")

	# Life on the mushroom planet: bouncy caps, and fishing in its ponds.
	var cap: Node3D = null
	for node in get_tree().get_nodes_in_group("trampoline"):
		if far.is_ancestor_of(node) and node.name != "SolidTent":  # (one can bounce on the tent, too)
			cap = node
			break
	_check(cap != null, "there are bouncy mushrooms")
	if cap != null:
		player.global_position = cap.global_position + cap.global_basis.y.normalized() * 6.0
		player.velocity = Vector3.ZERO
		var hops := 0
		var rising := false
		for i in 60 * 5:
			await get_tree().physics_frame
			var now: bool = player.velocity.dot(player.global_position.normalized()) > 3.0
			if now and not rising:
				hops += 1
			rising = now
		_check(hops >= 1, "a mushroom cap bounces her (%d bounces)" % hops)
	Game.add("rod")
	var shore: Vector3 = far.planet.pond_dir
	var side := shore.cross(Vector3.RIGHT).normalized()
	player.place((shore + side * ((far.planet.pond_radius + 0.4) / 40.0)).normalized(), shore)
	await _ticks(20)
	_check(world.fishing.reach_distance(player.global_position) < 2.0, "she can fish in its ponds")
	world.fishing.start()
	await _ticks(60)
	_check(world.fishing.state == world.fishing.State.WAIT, "the float lands on the water there")
	world.fishing.stop()

	# Back home, landing with □ this time.
	player.place(rocket.beside(), rocket.global_position.normalized())
	await _ticks(10)
	_check(Game._prompt == "[E]  Lennä!", "the rocket waits for her there")
	rocket.interact(player)
	for i in 60 * 12:
		await get_tree().physics_frame
		if rocket.mode == rocket.Mode.FLYING:
			break
	Input.action_press("move_forward")
	for i in 60 * 60:
		_aim_camera(space, home.global_position)
		await get_tree().physics_frame
		if space.here == home and rocket._height() < 45.0:
			break
	Input.action_release("move_forward")
	_check(space.here == home and home.can_process() and not far.can_process(), "she flies home again")
	_check(not hud._guides["rocket"].visible and not hud._task_box.visible and _signs_shown(space) == 0, "and this time there is nothing to read on the way")
	await _ticks(60)
	_check(Game._prompt == "[E]  Laskeudu" and rocket._ring.visible, "near the ground she is offered to land, and sees where")
	var spot: Vector3 = rocket._spot
	Input.action_press("interact")
	await _ticks(2)
	Input.action_release("interact")
	down = await _ride_down(space, 25.0)
	_check(down["landed"] and world.planet.arc(spot, rocket.global_position.normalized()) < 1.0, "□ lands her on the marked spot")
	_check(down["touch_speed"] < 2.5 and down["upright"] > 0.99, "softly and bottom down again")

	# A child taps □ all the way down and after it: she must still get out.
	await _ticks(30)
	rocket.climb_in(player)
	rocket.mode = rocket.Mode.FLYING
	rocket.global_position += rocket.global_position.normalized() * 22.0
	rocket.start_landing()
	for i in 60 * 12:
		if i % 12 == 0:
			Input.action_press("interact")
		elif i % 12 == 6:
			Input.action_release("interact")
		await get_tree().physics_frame
		if not rocket.in_flight() and rocket._landed_at < Engine.get_physics_frames() - 60:
			break
	Input.action_release("interact")
	_check(not rocket.in_flight() and not player.riding, "tapping □ all the way down does not start the rocket again")
	await _ticks(60)

	# She gets to the other planet from everywhere, also from behind this one.
	var led := 0
	var from_places := [-far.position.normalized()]
	for k in 5:
		from_places.append(Vector3(sin(k * 2.1), cos(k * 1.3), sin(k * 3.7 + 1.0)).normalized())
	for dir in from_places:
		space._change_planet(home)
		rocket.stand_at(dir)
		rocket.climb_in(player)
		rocket.mode = rocket.Mode.FLYING
		rocket.global_position = dir * (home.planet.ground_radius + 17.5)
		Input.action_press("move_forward")
		for i in 60 * 40:
			_aim_camera(space, _way_to(space, far) if space.here == home else Vector3.ZERO)
			await get_tree().physics_frame
			if space.here == far or rocket.mode == rocket.Mode.LANDING:
				break
		Input.action_release("move_forward")
		if space.here == far:
			led += 1
		rocket.mode = rocket.Mode.FLYING
		rocket._touch_down()
		await _ticks(5)
	_check(led == from_places.size(), "she gets to the other planet from everywhere (%d of %d)" % [led, from_places.size()])
	var dressed := true
	for land in space.lands:
		for part in land.sky:
			dressed = dressed and home.sky.has(part)
		dressed = dressed and land.sky.size() == home.sky.size()
	_check(dressed, "every planet has all the sky colours")
	var lost_smoke := 0
	for smoke in get_tree().get_nodes_in_group("loose_smoke"):
		if home.is_ancestor_of(smoke) and smoke.visible:
			lost_smoke += 1
	_check(space.here == far and lost_smoke == 0, "no smoke from home hangs in the air on the mushroom planet")
	space._change_planet(home)
	_check(world.get_node("Meteor")._trail.visible, "and it is back when she is home")

	if str(_args.get("flighttest", "")) != "fly":
		for land in space.lands:
			await _land_everywhere(space, land)

	# Too far out, the rocket turns back by itself.
	space._change_planet(home)
	rocket.stand_at(home.rocket_home())
	rocket.climb_in(player)
	rocket.mode = rocket.Mode.FLYING
	rocket.global_position = Vector3(0.2, -0.55, 0.8).normalized() * 320.0  # no planet lies that way
	rocket.velocity = rocket.global_position.normalized() * 50.0
	Input.action_press("move_forward")
	var furthest := 0.0
	for i in 60 * 6:
		_aim_camera(space, rocket.global_position * 3.0)
		await get_tree().physics_frame
		furthest = maxf(furthest, rocket.global_position.length())
	Input.action_release("move_forward")
	_check(furthest < 420.0 and rocket.global_position.length() < 345.0, "too far out it turns back by itself (%.0f m)" % furthest)
	rocket.velocity = Vector3.ZERO
	rocket.global_position = home.rocket_home() * 70.0
	await _ticks(3)
	rocket.start_landing()
	await _ride_down(space, 30.0)

	# A saved game puts the rocket back where it was left.
	var left: Vector3 = rocket.global_position
	rocket.stand_at(home.village(Vector2(30.0, 30.0)))
	rocket.put_back()
	_check(rocket.global_position.distance_to(left) < 0.1, "after loading a game the rocket stands where she left it")


## The start screen with a controller: from the intro to the slots, emptying
## one, and into a new game. It uses slot files of its own, never the real ones.
func _selftest_title() -> void:
	Game.slot_prefix = "user://titletest%d_" % OS.get_process_id()
	Game.save_enabled = true  # (in files of its own)
	_drop_slots()
	var old := {"coins": 77, "saved_at": "tänään", "owned": ["rod_good", "hat_beanie", "blaster"], "wearing": {"head": "hat_beanie"},
			"extra": {"story": 4.0, "something_new": [1.5, {"a": "ä"}]}}
	_write_json(Game.slot_path(1), old)
	var title: Control = get_tree().root.find_child("Title", true, false)
	await _ticks(60)
	_check(not title._choosing and not title._slots_box.visible, "the intro plays first")
	for i in 8:
		await _pad(JOY_BUTTON_A)
		await _ticks(6)
	_check(title._choosing and title._slots_box.visible and Game.slot < 0 and title._board == null and not title._loading.visible,
			"tapping a button again and again leads to the save slots, and chooses none yet")
	await _ticks(60)
	var cards: Array = title.cards
	var marked := func() -> Control: return get_viewport().gui_get_focus_owner()
	_check(marked.call() == cards[0]["play"], "the first slot is marked")
	_check(cards[0]["right"].disabled and not cards[1]["right"].disabled, "only a slot with a game in it can be emptied or get another name")
	_check(cards[1]["name"].text == "Tallennus 2" and cards[0]["name"].text == "Uusi peli", "a save from before there were names has a name too")
	var picture: Node = cards[1]["portrait"]
	_check(cards[0]["portrait"] == null and picture != null and picture.girl._dressed == {"head": "hat_beanie"} and picture.girl._rod_kind == "rod_good"
			and picture.girl._held_id == "blaster", "its picture has her hat, her rod and her blaster")
	_check(picture.girl.process_mode == Node.PROCESS_MODE_DISABLED, "the pictures that are not marked stand still")

	# Emptying a slot.
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(marked.call() == cards[1]["play"] and picture._alive and cards[1]["under"].modulate.a == 1.0 and cards[0]["under"].modulate.a == 0.0,
			"the controller goes on to the next slot, where she moves and the buttons come out")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	if marked.call() == cards[1]["left"]:
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(marked.call() == cards[1]["right"], "the controller gets to the delete button")
	for i in 7:
		await _pad(JOY_BUTTON_A)
	_check(not Game.slot_summary(1).is_empty() and title._sure == 1 and Game.slot < 0, "tapping it many times only asks, and deletes nothing")
	await _pad(JOY_BUTTON_B)
	_check(title._sure < 0 and not Game.slot_summary(1).is_empty(), "○ means no")

	# Another name, with nothing but the controller.
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(marked.call() == cards[1]["left"], "the controller gets to the button for the name")
	await _pad(JOY_BUTTON_A)
	var board: Node = title._board
	_check(board != null and marked.call() == board.keys["Valmis"] and board.written == "", "it opens the board of letters")
	for i in 3:
		await _pad(JOY_BUTTON_A)
	_check(title._board == board, "tapping on does not close it at once")
	await _ticks(60)
	for wanted in "KÄÅ":
		await _steer_to(board, wanted)
		await _pad(JOY_BUTTON_A)
	_check(board.written == "Käå", "with the arrows and ✕ she writes a name, the first letter a capital (%s)" % board.written)
	await _pad(JOY_BUTTON_Y)
	_check(board.written == "Kä", "△ takes the last letter away")
	await _pad(JOY_BUTTON_B)
	_check(title._board == null and marked.call() == cards[1]["play"] and Game.slot_name(1, Game.slot_summary(1)) == "Tallennus 2", "○ goes back and leaves the name as it was")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	if marked.call() == cards[1]["right"]:
		await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_A)
	await _ticks(60)
	board = title._board
	await _steer_to(board, "Keiju")
	await _pad(JOY_BUTTON_A)
	_check(board.written == "Keiju" and marked.call() == board.keys["Valmis"], "one press on a ready-made name is enough")
	await _pad(JOY_BUTTON_A)
	var now := Game.slot_summary(1)
	_check(title._board == null and now.get("name") == "Keiju" and cards[1]["name"].text == "Keiju", "and the card has the new name")
	now.erase("name")
	_check(now == JSON.parse_string(JSON.stringify(old)), "nothing else in the save has changed")

	# The same with the keyboard.
	var playing: bool = Sfx.music_on
	title._name_it(1)
	await _ticks(60)
	board = title._board
	_check(board.written == "Keiju", "the name it has is there to be changed")
	for i in 6:
		await _type_key(KEY_BACKSPACE, 0)
	for letter in "ömmi  möm!":
		await _type_key(KEY_M if letter == "m" else (KEY_SPACE if letter == " " else KEY_NONE), letter.unicode_at(0))
	_check(board.written == "Ömmi Möm", "she can type the name too (%s)" % board.written)
	_check(Sfx.music_on == playing, "and M does not turn the music off there")
	for i in 9:
		await _type_key(KEY_NONE, "i".unicode_at(0))
	_check(board.written.length() == Game.LONGEST_NAME, "it does not get too long for the card")
	await _type_key(KEY_ENTER, 0)
	_check(title._board == null and cards[1]["name"].text == "Ömmi Mömiiii", "Enter means ready (%s)" % cards[1]["name"].text)

	# Nearly emptying it, and thinking better of it.
	var dark: Color = cards[1]["left"].get_theme_color("font_color")
	title._on_right(1)
	var light: Color = cards[1]["left"].get_theme_color("font_color")
	title._on_right(1)
	_check(light != dark and cards[1]["left"].get_theme_color("font_color") == dark and not Game.slot_summary(1).is_empty(),
			"after 'Ei' the button can be read again")

	# Emptying it at last.
	title._on_right(1)
	cards[1]["right"].grab_focus()
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_A)
	_check(Game.slot_summary(1).is_empty() and cards[1]["right"].disabled and cards[1]["portrait"] == null and marked.call() == cards[1]["play"],
			"only going to the other button and pressing that empties the slot")

	# A new game.
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(marked.call() == cards[2]["play"], "the controller goes on to the third slot")
	for i in 3:
		await _pad(JOY_BUTTON_A)  # pressed again and again, as children do
	# (area sankari) First the child is made, then it gets a name.
	var maker: Control = title._maker
	_check(maker != null and maker.page == "kind" and Game.slot < 0 and not title._slots_box.visible, "a new game begins with making a child")
	await _ticks(60)
	_check(maker.page == "kind", "and tapping on chooses nothing yet")
	await _pad(JOY_BUTTON_B)
	_check(title._maker == null and title._slots_box.visible and marked.call() == cards[2]["play"], "○ goes back to the cards")
	await _pad(JOY_BUTTON_A)
	await _ticks(60)
	maker = title._maker
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(maker.look["kind"] == "boy", "→ comes to the boy")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	var chosen: Dictionary = maker.look.duplicate()
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	_check(maker._over and chosen["kind"] == "boy", "a ready-made child: one press takes it, the next one means ready")
	await _ticks(60)
	board = title._board
	_check(board != null and Game.slot < 0 and board.child == maker.stage.hero(), "then it gets a name")
	await _pad(JOY_BUTTON_B)
	await _ticks(10)
	_check(title._board == null and title._maker == maker and not maker._over and maker.look == chosen, "○ goes back to the child")
	await _pad(JOY_BUTTON_X)
	await _ticks(60)
	board = title._board
	var offered: String = board.offered
	await _ticks(60)
	for i in 3:
		_pad(JOY_BUTTON_A)
	var world: Node = null
	for i in 120:
		await get_tree().process_frame
		world = get_tree().root.find_child("World", true, false)
		if world != null:
			break
	_check(world != null and Game.slot == 2, "one press and the third slot starts a new game there")
	_check(offered != "" and Game.save_name == offered and Game.slot_summary(2).get("name") == offered, "called what was offered, and saved at once (%s)" % offered)
	_check(Game.look() == chosen and Game.slot_look(Game.slot_summary(2))["look"] == chosen, "with the child that was made, and that is saved too")
	await _ticks(60)
	_check(get_tree().root.find_child("Title", true, false) == null, "the start screen is gone")
	_check(get_tree().root.find_children("Space", "", true, false).size() == 1, "and there is one world, not two")
	_check(world.space.player.is_on_floor() and Game.coins == Game.START_COINS, "she stands on the ground with a new player's coins")
	_check_first_view(world)
	_drop_slots()
	Game.save_enabled = false


## The names of the saves, on files of their own (slot 1 has a game in it).
func _selftest_names() -> void:
	_check(Game.clean_name("  Åke--\n ö\t7 ") == "Åke-- ö7", "a name keeps its letters and numbers (%s)" % Game.clean_name("  Åke--\n ö\t7 "))
	_check(Game.clean_name("♥♥♥") == "" and Game.clean_name(5.0) == "" and Game.clean_name("A".repeat(50)).length() == Game.LONGEST_NAME, "and nothing else gets in")
	Game.add("rod")
	Game.add("blaster")
	Game.add("snow_cannon")
	Game.bar_index = Game.bar_items().find("snow_cannon")
	Game.save_game()
	_check(Game.rename_slot(1, "Pilvi") and Game.slot_name(1, Game.slot_summary(1)) == "Pilvi", "a save can get another name")
	Game.choose_slot(1)
	_check(Game.save_name == "Pilvi" and Game.coins == 78 and Game.bar_selected() == "snow_cannon", "and what she had in her hand is there again")
	Game.coins = 79
	_check(Game.save_game() and Game.slot_summary(1).get("name") == "Pilvi", "the name stays when the game is saved again")
	# A damaged file: the backup gets the name, and nothing good is written over.
	var broken := FileAccess.open(Game.slot_path(1), FileAccess.WRITE)
	broken.store_string("{\"coins\": 7")
	broken.close()
	_check(Game.rename_slot(1, "Muru") and int(Game.slot_summary(1).get("coins", 0)) == 78 and FileAccess.file_exists(Game.slot_path(1) + ".bak")
			and FileAccess.file_exists(Game.slot_path(1) + ".broken"), "a damaged save gets its name from the backup, which stays")
	_check(not Game.rename_slot(4, "Muru") and Game.slot_summary(4).is_empty(), "an empty slot gets no name on its own")
	_check(Game.slot_look({"owned": 5, "wearing": ["a"], "counts": "x", "held": {}}) == {"look": Game.Look.of(), "wearing": {}, "rod": "", "held": ""}, "a strange save does no harm to its picture")
	_check(Game.slot_look({"owned": ["jetpack", "bow"], "wearing": {"head": "bow", "feet": "boots_red"}, "held": "jetpack"}) == {"look": Game.Look.of(), "wearing": {"head": "bow"}, "rod": "", "held": ""},
			"in the picture she has only what is hers, and a jetpack is not in her hand")
	Game.choose_slot(3, "Taika")
	_check(Game.slot_summary(3).get("name") == "Taika" and Game.coins == Game.START_COINS, "a new game is saved with its name at once")
	Game.choose_slot(1)


## Presses the arrows of the controller until the button that says `wanted` is marked.
func _steer_to(board: Node, wanted: String) -> void:
	var goal: Button = board.keys[wanted]
	for i in 24:
		var at := get_viewport().gui_get_focus_owner()
		if at == goal:
			return
		var way := goal.global_position + goal.size * 0.5 - at.global_position - at.size * 0.5
		if absf(way.y) > 8.0:
			await _pad(JOY_BUTTON_DPAD_DOWN if way.y > 0.0 else JOY_BUTTON_DPAD_UP)
		else:
			await _pad(JOY_BUTTON_DPAD_RIGHT if way.x > 0.0 else JOY_BUTTON_DPAD_LEFT)


func _type_key(key: Key, unicode: int) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.unicode = unicode if down else 0
		event.pressed = down
		Input.parse_input_event(event)
		await _ticks(1)


func _write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


## The first moment of a new game: the old rocket is what she sees, all of it.
func _check_first_view(world: Node) -> void:
	var camera: Camera3D = world.rig.camera
	var rocket: Node3D = world.space.rocket
	var up := rocket.global_position.normalized()
	var screen := camera.get_viewport().get_visible_rect().size
	var seen := true
	var space_state := camera.get_world_3d().direct_space_state
	for high: float in [0.4, 1.5, 3.0, 4.0]:
		var at := rocket.global_position + up * high
		var on_screen := camera.unproject_position(at) / screen
		seen = seen and not camera.is_position_behind(at) and on_screen.x > 0.35 and on_screen.x < 0.75 and on_screen.y > 0.1 and on_screen.y < 0.75
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position, at)
		ray.exclude = [world.player.get_rid()]
		var hit := space_state.intersect_ray(ray)
		seen = seen and (hit.is_empty() or rocket.is_ancestor_of(hit["collider"]) or at.distance_to(hit["position"]) < 2.0)
	_check(seen, "a new game begins with the whole old rocket in sight, nothing in front of it")
	var to: Vector3 = (rocket.global_position - world.player.global_position)
	_check(to.length() > 5.0 and to.length() < 10.0 and (-world.player.girl.global_basis.z).angle_to(to) < 0.4, "she stands near it and looks at it (%.1f m)" % to.length())
	_check(world.hello() == "Tervetuloa! Mennään katsomaan vanhaa rakettia.", "and the first words are about the rocket")


## Moves her to another planet as if she had flown there, rocket and all.
func _visit(space: Node, number: int) -> void:
	var land: Node = space.lands[number - 1]
	space._change_planet(land)
	space.rocket.stand_at(land.rocket_home())
	space.player.place(space.rocket.beside(), space.rocket.global_position.normalized())
	await _ticks(20)


## The stories of the other planets, each played from beginning to end by code.
## Turns the view to about fifteen degrees beside `target`. (More than once,
## because the camera moves when the view turns.)
func _aim_near(space: Node, target: Node3D) -> void:
	for k in 4:
		var up: Vector3 = space.player.global_position.normalized()
		space.rig.look_toward(target.global_position)
		var to: Vector3 = target.global_position - space.rig.camera.global_position
		space.rig.pitch = minf(asin(to.normalized().dot(up)) - 0.2, space.rig.AIM_PITCH)
		space.rig.global_basis = space.rig.global_basis.rotated(up, 0.12)
		await _ticks(3)


## Just the first story, with its spoken lines (--questtest=story).
func _quest_story(space: Node) -> void:
	await _selftest_story(space.home)
	await _selftest_guide(space)


## Many single shots at the meteor, wherever in its circle it happens to be.
func _quest_meteor(space: Node) -> void:
	var world: Node = space.home
	var meteor: Node = world.get_node("Meteor")
	Game.add("blaster")
	Game.bar_index = Game.bar_items().find("blaster")
	var spots := [Vector2(3.0, 3.0), Vector2(-5.0, 2.0), Vector2(0.0, -4.5)]
	var hits := 0
	for k in 24:
		var spot: Vector2 = spots[k % 3]
		meteor.state = meteor.State.HIDDEN
		Game.extra.erase("stone_dropped")
		meteor.spawn()
		meteor._angle = TAU * k / 24.0
		space.player.place(world.night(spot), world.night(Vector2.ZERO))
		await _ticks(10)
		await _aim_near(space, meteor)
		space.blaster.fire()
		await _ticks(60)
		if meteor.state != meteor.State.FLYING:
			hits += 1
	_check(hits == 24, "one shot brings the meteor down, wherever it is in its circle (%d of 24)" % hits)
	meteor.state = meteor.State.HIDDEN


## The first story shows the way all the time. The other planets let her look
## around, and help only when she has searched for a good while.
func _selftest_guide(space: Node) -> void:
	var world: Node = space.home
	var quests: Node = space.rocket.quests
	var steps = quests.STEP
	var kept := [Game.extra.duplicate(true), Game.owned.duplicate(), Game.counts.duplicate()]
	var plaza: Vector3 = world.village(Vector2(0.0, 3.0))
	var night: Vector3 = world.night(Vector2(3.0, 3.0))
	space.rocket.stand_at(world.rocket_home())
	var wrong := []
	for row in [[steps.START, {}, 0, plaza, "Raketti"], [steps.MEET_MIRRI, {}, 0, plaza, "Mirri"], [steps.FISH, {}, 0, plaza, "Tavarakauppa"],
			[steps.FISH, {"rod": true}, 0, plaza, "Lampi"], [steps.FISH, {"rod": true}, 2, plaza, "Mirri"],
			[steps.ENGINE, {"rocket_engine": true}, 0, plaza, "Raketti"], [steps.MEET_UNIKKI, {}, 0, plaza, "Juna"],
			[steps.MEET_UNIKKI, {}, 0, world.village(world.STATION_AT + Vector2(3.0, 0.0)), ""], [steps.MEET_UNIKKI, {}, 0, world.night(Vector2(8.0, 6.0)), "Unikki"],
			[steps.METEOR, {"blaster": true, "magic_stone": true}, 0, night, "Juna"], [steps.METEOR, {"blaster": true, "magic_stone": true}, 0, plaza, "Raketti"],
			[steps.FLY, {}, 0, plaza, "Raketti"], [steps.LANDED, {}, 0, plaza, ""]]:
		Game.extra["story"] = row[0]
		Game.extra["rocket_fixed"] = row[0] >= steps.FLY
		Game.extra["rocket_parts"] = {}
		Game.owned = (row[1] as Dictionary).duplicate()
		Game.counts = {"fish": row[2]}
		world.player.place(row[3], world.village(Vector2.ZERO))
		await _ticks(3)
		var said: String = quests.pointer_info().get("text", "")
		if said != row[4]:
			wrong.append("step %d: '%s', not '%s'" % [row[0], said, row[4]])
	_check(wrong.is_empty(), "on the first planet a sign shows every step of the story %s" % str(wrong))
	Game.extra = kept[0]
	Game.owned = kept[1]
	Game.counts = kept[2]
	var hasty := []
	var helped := 0
	for number in range(2, space.lands.size() + 1):
		await _visit(space, number)
		var quest: Node = space.here.quest
		quest._searched = 0.0
		for k in 8:
			if not quest.pointer_info().is_empty():
				hasty.append(space.here.title)
				break
		if not quest.way().is_empty():
			quest._searched = quest.PATIENCE
			helped += 1 if not quest.pointer_info().is_empty() else 0
			quest._searched = 0.0
			quest.show_way()
			helped -= 1 if quest.pointer_info().is_empty() else 0
			Game.extra[quest.key] = int(Game.extra.get(quest.key, 0)) + 1
			quest._notice()
			helped -= 1 if quest._searched > 0.0 else 0
			Game.extra[quest.key] = int(Game.extra.get(quest.key, 0)) - 1
	_check(hasty.is_empty(), "on the other planets no sign comes at once %s" % str(hasty))
	_check(helped >= 4, "but one comes to help after a long search, and goes when she gets on (%d planets)" % helped)


## The guns: shooting from the hip and taking aim with L2 (--questtest=aiming).
func _quest_aiming(space: Node) -> void:
	var world: Node = space.home
	var player: CharacterBody3D = space.player
	var rig: Node3D = space.rig
	var blaster: Node = space.blaster
	var aiming: Node = space.aiming
	for id in ["blaster", "snow_cannon", "star_cannon", "grapple"]:
		var gun: Node3D = load("res://scripts/guns.gd").model(id)
		_check(["Muzzle", "Sight", "Fore", "Drum", "Slide"].all(func(part: String) -> bool: return gun.has_node(part)), "the %s has all its parts" % id)
		_check(_sight_is_open(gun), "nothing on the %s stands in front of the ring she looks through" % id)
		gun.free()
	# Without a gun L2 does nothing.
	Game.bar_index = 0
	Input.action_press("aim")
	await _ticks(20)
	_check(not aiming.is_on() and rig.aim == 0.0, "with nothing to shoot with L2 does nothing")
	Input.action_release("aim")
	Game.add("blaster")
	Game.bar_index = Game.bar_items().find("blaster")
	Game.changed.emit()
	player.place(world.village(Vector2(0.0, -5.5)), world.village(Vector2(0.0, -13.0)))  # (kyla: the fountain is in the middle now)
	await _ticks(60)
	_check(player.girl.gun != null, "the blaster is in her hand")

	# From the hip a dart goes to what the dot is on.
	var worst := 0.0
	for look: Vector2 in [Vector2(0.0, -0.1), Vector2(0.5, -0.35), Vector2(-0.9, -0.2), Vector2(2.2, -0.5)]:
		worst = maxf(worst, await _shoot_at_dot(space, look))
	_check(worst < 2.0, "from the hip a dart lands where the dot is (%.1f degrees off at most)" % worst)

	# L2: the camera comes to her eye, and looks at the same place.
	player.place(world.village(Vector2(0.0, -5.5)), world.village(Vector2(0.0, -13.0)))  # (kyla: the fountain is in the middle now)
	rig.pitch = -0.12
	await _ticks(60)
	var up: Vector3 = player.global_position.normalized()
	var before: Vector3 = aiming._seen()
	Input.action_press("aim")
	await _ticks(25)
	var camera: Camera3D = rig.camera
	var eye: Vector3 = player.global_position + up * rig.EYE
	_check(aiming.is_on() and aiming.sure() and camera.global_position.distance_to(eye) < 0.15, "with L2 the camera is at her eye (%.2f m off)" % camera.global_position.distance_to(eye))
	var apart := (-camera.global_basis.z).angle_to(before - camera.global_position)
	_check(apart < 0.04, "and looks at what she pointed at before (%.1f degrees off)" % rad_to_deg(apart))
	_check(not player.girl.visible and aiming._gun != null and camera.fov < rig.AIM_FOV + 1.0, "she looks over the gun, and a little closer")
	var sight: Vector3 = (aiming._gun.get_node("Sight") as Node3D).global_position
	_check((-camera.global_basis.z).angle_to(sight - camera.global_position) < 0.02, "the ring of the gun is in the middle")
	worst = 0.0
	for look: Vector2 in [Vector2(0.1, -0.15), Vector2(0.5, -0.4), Vector2(-0.8, -0.25)]:
		worst = maxf(worst, await _shoot_at_dot(space, look))
	_check(worst < 1.2, "a dart goes just where the dot is (%.1f degrees off at most)" % worst)

	# She walks slowly, also when she would run, and faces what she aims at.
	Input.action_press("move_right")
	Input.action_press("run")
	await _ticks(40)
	var pace: float = player.velocity.length()
	_check(pace > 1.0 and pace < player.WALK_SPEED * 0.7, "she walks slowly while she takes aim (%.1f m/s)" % pace)
	up = player.global_position.normalized()
	_check(player.facing.angle_to(rig.forward(up)) < 0.15, "and faces what she aims at, also when she walks sideways")
	Input.action_release("move_right")
	Input.action_release("run")

	# The view turns more slowly, and aiming high works.
	var turned := []
	for on in [true, false]:
		if not on:
			Input.action_release("aim")
		await _ticks(40)
		var was: Vector3 = rig.forward(up)
		Controls._look = Vector2(0.3, 0.0)
		await _ticks(3)
		turned.append(was.angle_to(rig.forward(up)))
	_check(turned[0] < turned[1] * 0.7, "the view turns more slowly while she takes aim")
	_check(player.girl.visible and aiming._gun == null and absf(rig.reach() - rig.distance) < 0.6 and absf(camera.fov - rig.FOV) < 2.0, "when L2 is let go of, the camera is behind her again")
	_check(rig.aim == 0.0 and absf(rig._tilt.position.x - rig.SHOULDER) < 0.01, "and over her shoulder")

	# Help: a target near the dot is hit; from her eye one further off is not.
	var target := TestTarget.new()
	add_child(target)
	for case: Array in [[true, 3.0, 1, "taking aim, a dart near the dot still hits"], [true, 14.0, 0, "but nothing far from the dot"], [false, 14.0, 1, "from the hip pointing roughly at it is enough"]]:
		if case[0]:
			Input.action_press("aim")
		rig.pitch = 0.15
		await _ticks(30)
		target.hits = 0
		up = player.global_position.normalized()
		target.global_position = camera.global_position + (-camera.global_basis.z).rotated(up, deg_to_rad(case[1])) * 14.0
		await _ticks(2)
		_check(aiming.on_target == (case[2] == 1), "the dot %s" % ("is golden" if case[2] == 1 else "is not golden"))
		blaster.fire()
		await _ticks(60)
		_check(target.hits == case[2], case[3])
		Input.action_release("aim")
		await _ticks(30)
	target.queue_free()
	_check(player.girl.visible and rig.pitch <= rig.AIM_PITCH, "and she can be seen again")

	# The hook too; while it pulls her the camera is behind her.
	Game.add("grapple")
	Game.bar_index = Game.bar_items().find("grapple")
	Game.changed.emit()
	player.place(world.village(Vector2(0.0, -5.5)), world.village(Vector2(0.0, -13.0)))  # (kyla: the fountain is in the middle now)
	await _ticks(30)
	Input.action_press("aim")
	rig.pitch = 0.1
	await _ticks(25)
	_check(aiming.sure() and space.hook.held(), "she takes aim with the hook too")
	_check(not space.hook._found.is_empty(), "and it finds something to hold (%s)" % space.hook._found.get("kind", "nothing"))
	space.hook.fire()
	var seen_flying := false
	for i in 40:
		await _ticks(1)
		if space.hook.pulling:
			seen_flying = seen_flying or not aiming.is_on()
	_check(seen_flying, "while it pulls her she is not taking aim")
	await _ticks(60)
	# Off to another planet in the middle of it all.
	space._change_planet(space.lands[1])
	_check(rig.aim == 0.0 and aiming._gun == null, "on the way to another planet it ends")
	space._change_planet(world)
	Input.action_release("aim")
	await _ticks(30)
	for id in ["blaster", "snow_cannon", "grapple"]:
		Game.owned.erase(id)
	Game.changed.emit()
	await _ticks(5)


## Looks this far to the side and up from the way to the shops, shoots, and tells
## how many degrees from the dot the dart has stuck, as she sees it.
func _shoot_at_dot(space: Node, look: Vector2) -> float:
	var up: Vector3 = space.player.global_position.normalized()
	space.rig.look_toward(space.home.village(Vector2(0.0, -7.0)) * space.player.global_position.length())
	space.rig.global_basis = space.rig.global_basis.rotated(up, look.x)
	space.rig.pitch = look.y
	await _ticks(25)
	space.blaster.clear()
	var at: Vector3 = space.blaster.pointed_at()
	var eye: Vector3 = space.rig.camera.global_position
	space.blaster.fire()
	for i in 70:
		await _ticks(1)
		for dart in space.blaster._darts:
			if dart["stuck"] >= 0.0:
				# (Its nose is what sticks.)
				return rad_to_deg((at - eye).angle_to((dart["node"] as Node3D).global_transform * Vector3(0.0, 0.0, -0.11) - eye))
	return 99.0


func _selftest_quests(space: Node) -> void:
	Game.effects.clear()
	await _quest_berries(space)
	await _quest_race(space)
	await _quest_bubbles(space)
	await _quest_fawn(space)
	await _quest_mars(space)
	await _quest_jungle(space)
	await _quest_maze(space)
	await _quest_winter(space)
	await _quest_cube(space)
	await _quest_climb(space)
	await _quest_train(space)
	await _quest_meteor(space)
	await _test_secrets(space)
	await _visit(space, 1)


## She talks to somebody and reads all they have to say.
func _hear(space: Node, friend: Node3D) -> void:
	var up := friend.global_position.normalized()
	var front := -friend.global_basis.z
	if not space.player.riding:
		space.player.place((friend.global_position + front * 1.5).normalized(), up)
	await _ticks(20)
	_check(friend.reach_distance(space.player.global_position) < space.player.REACH, "she can reach %s" % friend.cat_name)
	friend.interact(space.player)
	await _skip_talk()


func _skip_talk() -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	await _ticks(4)
	for i in 14:
		if not hud._talk_box.visible:
			break
		hud._next_line()
		await _ticks(3)
	await _ticks(4)


## Pushes the stick toward a place on the planet, whichever way the camera looks.
func _steer(space: Node, goal: Vector3, how_hard := 1.0) -> void:
	var here: Vector3 = space.player.global_position.normalized()
	var way := goal - here * goal.dot(here)
	if way.length() > 0.0001:
		way = way.normalized() * how_hard
	var ahead: Vector3 = space.rig.forward(here)
	var right := ahead.cross(here)
	_lean(way.dot(right), -way.dot(ahead))


## Does the straight way from one place to another come within `angle` of `thing`?
func _passes(from: Vector3, to: Vector3, thing: Vector3, angle: float) -> bool:
	for k in range(1, 25):
		var at := from.slerp(to, k / 24.0)
		if at.angle_to(thing) < angle and at.angle_to(thing) < from.angle_to(thing):
			return true
	return false


## The stick: x is right, y is back.
func _lean(x: float, y: float) -> void:
	for pair in [["move_right", x], ["move_left", -x], ["move_back", y], ["move_forward", -y]]:
		if pair[1] > 0.02:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _quest_berries(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 2)
	var land: Node = space.here
	var quest: Node = land.quest
	Game.extra.erase("snail")
	Game.owned.erase("jetpack")
	Game.coins = 12
	Game.changed.emit()
	await _hear(space, quest._helmi)
	_check(quest.step() == quest.STEP.BUY, "Helmi asks for berries and tells where the jetpack is")
	_check(Game.buy("jetpack") and player.jetpack.worn(), "she buys the jetpack and wears it")
	await _ticks(4)
	_check(quest.step() == quest.STEP.COLLECT, "and the story goes on")
	_check(quest._berries.size() >= quest.WANTED, "there are enough berries (%d)" % quest._berries.size())
	var reached := 0
	var highest := 0.0
	var tallest := 0.0
	for berry in quest._berries:
		var top: Vector3 = berry["at"]
		var up := top.normalized()
		var tall: float = top.length() - land.planet.height(up)
		tallest = maxf(tallest, tall)
		# From the ground outside the cap: up beside it, then over the top and down.
		var start := Vector3.ZERO
		for turn in 12:
			var side: Vector3 = land.planet.upright_basis(up, land.planet.plaza_dir).x.rotated(up, turn * TAU / 12.0)
			var spot: Vector3 = (up + side * 7.5 / land.planet.ground_radius).normalized()
			if land.is_free(spot, 0.0, 0.0):
				start = spot
				break
		if start == Vector3.ZERO:
			print("  note  no free place to take off beside a cap")
			continue
		player.place(start, up)
		await _ticks(90)
		var before: int = quest._picked().size()
		Input.action_press("jump")
		for i in 60 * 9:
			var high: float = player.global_position.length() - land.planet.height(player.global_position.normalized())
			highest = maxf(highest, high)
			if high > tall + 0.4 or i > 60 * 4:
				_steer(space, up)
			if land.planet.arc(player.global_position.normalized(), up) < 0.8:
				Input.action_release("jump")
			await get_tree().physics_frame
			if quest._picked().size() > before:
				break
		Input.action_release("jump")
		_lean(0.0, 0.0)
		if quest._picked().size() > before:
			reached += 1
		else:
			print("  note  berry on a cap %.1f m high not reached" % tall)
	_check(reached >= quest.WANTED, "she flies up to the berries with the jetpack (%d of %d, caps up to %.1f m)" % [reached, quest._berries.size(), tallest])
	_check(highest < 16.5, "and never higher than about the limit (%.1f m)" % highest)
	var had := Game.coins
	await _hear(space, quest._helmi)
	_check(quest.step() == quest.STEP.DONE and Game.extra.get("big_tank", false) and Game.coins > had, "Helmi gives bigger tanks and coins")


func _quest_race(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 3)
	var land: Node = space.here
	var quest: Node = land.quest
	var sled: Node3D = land.sled
	for word in ["race", "race_tries", "race_best", "race_shown", "race_snow", "gold_sled"]:
		Game.extra.erase(word)
	Game.owned.erase("snow_cannon")
	Game.changed.emit()
	await _hear(space, quest._viima)
	_check(quest.step() == quest.STEP.START, "Viima tells about the hot machine")
	await _hear(space, quest._lumi)
	_check(quest.step() == quest.STEP.RACE, "Lumi starts the race")
	# The first time she does nothing at all, and the time runs out.
	sled.interact(player)
	sled._clock = sled._ride_time - 0.1
	await _ticks(30)
	_check(quest.racing and sled.mode == sled.Mode.SLEDDING, "the clock starts on the ring")
	quest.left = 0.4
	await _ticks(60)
	_check(not quest.racing and quest.step() == quest.STEP.RACE, "the time can run out")
	for i in 60 * 14:
		await get_tree().physics_frame
		if sled.mode == sled.Mode.WAITING:
			break
	await _skip_talk()
	_check(not player.riding and quest.time_allowed() > quest.SECONDS, "she comes down, and gets more time for the next try")
	# Now she steers at the ramps.
	await _ticks(90)
	Game.extra["race_tries"] = 0
	sled.interact(player)
	_check(player.riding, "she gets into the sled again")
	sled._clock = sled._ride_time - 0.1
	await _ticks(20)
	var passed := 0
	var lips := 0
	var was := 0.0
	var longest := 0.0
	for i in 60 * 75:
		var goal := {}
		var best := 1000.0
		for hoop in sled.hill.hoops:
			var away: float = sled.hill._ahead(sled._angle, hoop["lip"])
			if away > 0.0 and away < best:
				best = away
				goal = hoop
		if best > was + 5.0 and was < 3.0:
			lips += 1
		was = best
		var side: float = goal["aside"] - sled._aside
		_lean(clampf(side * 0.6, -1.0, 1.0) if best < 40.0 and sled._air < 0.1 else 0.0, 0.0)
		await get_tree().physics_frame
		longest = maxf(longest, sled._air)
		passed = maxi(passed, quest.hoops)
		if quest.step() == quest.STEP.FACTORY:
			break
	_lean(0.0, 0.0)
	_check(passed >= quest.WANTED, "steering at the ramps takes her through the hoops (%d of %d ramps)" % [passed, lips])
	_check(quest.step() == quest.STEP.FACTORY and Game.has("snow_cannon"), "she wins the snow cannon with %.0f s to spare" % quest.left)
	_check(longest < 2.6, "no jump goes on for too long (%.1f s)" % longest)
	for i in 60 * 14:
		await get_tree().physics_frame
		if sled.mode == sled.Mode.WAITING:
			break
	await _skip_talk()
	_check(not player.riding and player.is_on_floor(), "the balloon brings her down by itself")
	_check(Game.bar_selected() == "snow_cannon", "the snow cannon is in her hand")
	# The machine.
	await _hear(space, quest._viima)
	var machine: Node3D = quest.factory.machine
	player.place((machine.global_position - machine.global_basis.z * 5.0).normalized(), machine.global_position.normalized())
	await _ticks(30)
	_aim_camera(space, machine.global_position)
	await _ticks(10)
	_check(player.is_on_floor(), "she can stand in the yard of the factory")
	var shots := 0
	while quest.snowballs() < quest.SNOWBALLS and shots < 40:
		Input.action_press("fire")
		await _ticks(6)
		Input.action_release("fire")
		await _ticks(24)
		shots += 1
	await _ticks(90)
	_check(quest.snowballs() >= quest.SNOWBALLS and quest.factory.works(), "snowballs cool the machine (%d shots)" % shots)
	await _hear(space, quest._viima)
	_check(quest.step() == quest.STEP.DONE and Game.extra.get("gold_sled", false), "Viima gives her sled golden runners")
	_check(quest.tasks().is_empty(), "and the story is over")


func _quest_bubbles(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 4)
	var land: Node = space.here
	var quest: Node = land.quest
	var board: Node3D = land.surfboard
	for word in ["seal", "seal_bubbles", "star_board"]:
		Game.extra.erase(word)
	Game.owned.erase("surfboard")
	Game.changed.emit()
	await _ticks(4)
	_check(not board.visible and board.reach_distance(player.global_position) == INF, "there is no surfboard before the story")
	await _hear(space, quest._nelli)
	_check(quest.step() == quest.STEP.POP and Game.has("surfboard") and board.visible, "Nelli gives her a surfboard")
	# From the beach onto the board.
	var out: Vector3 = board.dir
	var inland: Vector3 = land.planet.island_dir
	player.place(inland.slerp(out, (land.ISLAND - 0.8) / land.planet.arc(inland, out)), out)
	await _ticks(30)
	_check(board.reach_distance(player.global_position) < player.REACH, "she can reach the board from the beach (%.1f m)" % board.reach_distance(player.global_position))
	board.interact(player)
	await _ticks(10)
	_check(player.boat == board, "she stands on the board")
	var ticks := 0
	var fastest := 0.0
	var dry := 100.0
	var lifted := 0.0
	var hopped := 0
	while quest.popped() < quest.WANTED and ticks < 60 * 300:
		var best := 1000.0
		var goal := Vector3.ZERO
		var solid: Array = board._in_the_way().filter(func(thing: Array) -> bool: return not thing[2])
		for bubble in quest._bubbles:
			var away: float = land.planet.arc(board.dir, bubble["dir"])
			# (Not straight at the island or the jetty: there the board stops.)
			if solid.any(func(thing: Array) -> bool: return _passes(board.dir, bubble["dir"], thing[0], (thing[1] + 0.8) / 40.0)):
				away += 200.0
			if bubble["back"] < 0.0 and away < best:
				best = away
				goal = bubble["dir"]
		if best > 200.0:
			# All of them are behind it: round the island, well outside the jetty.
			var ring: float = (land.ISLAND + 14.0) / land.planet.ground_radius
			var bearing: Vector3 = (board.dir - inland * board.dir.dot(inland)).normalized()
			goal = inland * cos(ring) + bearing.rotated(inland, 0.3 if land.planet.arc(board.dir, inland) > land.ISLAND + 9.0 else 0.0) * sin(ring)
		_steer(space, goal)
		if ticks % 400 == 399:
			Input.action_press("jump")
			hopped += 1
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
		ticks += 1
		fastest = maxf(fastest, board.speed)
		lifted = maxf(lifted, land.planet.swell(board.dir))
		dry = minf(dry, -land.planet.bank_distance(board.dir))
	_lean(0.0, 0.0)
	_check(quest.popped() >= quest.WANTED, "surfing into bubbles pops them (%d in %.0f s)" % [quest.popped(), ticks / 60.0])
	_check(player.boat == board, "she is still on the board after %d hops" % hopped)
	print("  note  fastest %.1f m/s, highest wave under her %.2f m, nearest to the beach %.1f m" % [fastest, lifted, dry])
	_check(fastest < 18.0 and dry > 1.5, "the board never goes wild or ashore")
	# A wave carries a board that lies still toward the island.
	var wave: Dictionary = land.waves._waves[4]
	wave["away"] = 52.0
	wave["bearing"] = 200.0
	board.dir = land.at_sea(200.0, 47.0)
	board.speed = 0.0
	var carried := 0.0
	var rode := false
	for i in 60 * 25:
		var was: float = land.planet.arc(board.dir, land.planet.island_dir)
		await get_tree().physics_frame
		var now: float = land.planet.arc(board.dir, land.planet.island_dir)
		if now < was - 0.02:
			carried += was - now
			rode = true
	_check(rode and carried > 4.0, "waves carry the board along (%.0f m)" % carried)
	# Off into the water and on again.
	board.dir = land.at_sea(200.0, 45.0)
	await _ticks(90)
	_check(Game._prompt == "[E]  Hyppää veteen", "□ would put her into the water (%s)" % Game._prompt)
	board.interact(player)
	await _ticks(90)
	_check(player.boat == null and player.swimming, "she swims")
	player.place(land.at_sea(150.0, 40.0), land.planet.island_dir)
	await _ticks(60)
	_check(Game._prompt == "[E]  Surffaa", "the board can be called while she swims (%s)" % Game._prompt)
	board.interact(player)
	await _ticks(10)
	_check(player.boat == board and land.planet.arc(board.dir, land.at_sea(150.0, 40.0)) < 4.0, "and it comes to her")
	board.dir = land.at_sea(125.0, land.SHORE + 1.0)
	await _ticks(90)
	board.interact(player)
	await _ticks(50)
	_check(player.boat == null and player.is_on_floor() and not player.swimming, "by the beach she steps ashore")
	await _hear(space, quest._nelli)
	_check(quest.step() == quest.STEP.DONE and Game.extra.get("star_board", false), "Nelli paints a star on the board")


func _quest_fawn(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 5)
	var land: Node = space.here
	var quest: Node = land.quest
	for word in ["fawn", "fawn_lanterns"]:
		Game.extra.erase(word)
	Game.owned.erase("antlers")
	for lantern in quest._lanterns:
		lantern["lit"] = false
	Game.changed.emit()
	await _hear(space, quest._momo)
	_check(quest.step() == quest.STEP.LOST, "Momo is lost and comes along")
	var ticks := 0
	var furthest := 0.0
	Input.action_press("run")
	var stuck := 0
	for place: Vector3 in land.trail() + [land.glade()]:
		var began := ticks
		while land.planet.arc(player.global_position.normalized(), place) > 1.3 and ticks - began < 60 * 25 and quest.step() == quest.STEP.LOST:
			_steer(space, place)
			await get_tree().physics_frame
			ticks += 1
			furthest = maxf(furthest, land.planet.arc(player.global_position.normalized(), quest._place))
		if ticks - began >= 60 * 25:
			stuck += 1
	Input.action_release("run")
	_lean(0.0, 0.0)
	_check(stuck == 0, "she can run along the whole trail without getting stuck (%d)" % stuck)
	_check(quest.step() == quest.STEP.HOME, "Momo finds home (%.0f s)" % (ticks / 60.0))
	_check(quest.lit() == quest._lanterns.size(), "the stone lanterns light up on the way (%d of %d)" % [quest.lit(), quest._lanterns.size()])
	_check(furthest < 24.0, "Momo keeps up with her (%.1f m)" % furthest)
	await _hear(space, quest._yuki)
	_check(quest.step() == quest.STEP.DONE and Game.is_wearing("antlers"), "and she gets the glowing antlers")


## The rover's wheels, hide and seek, the greenhouse, and a drive in the rover.
func _quest_mars(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 6)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var quest: Node = land.quest
	var rover: CharacterBody3D = space.rover
	for word in ["mars", "mars_wheels", "mars_stones", "mars_hides", "whirled"]:
		Game.extra.erase(word)
	for item in ["rover_remote", "necklace_mars"]:
		Game.owned.erase(item)
	Game.changed.emit()
	land.greenhouse.set_awake(false, true)
	await _ticks(30)
	_check(player.is_on_floor(), "she stands on Mars")
	# How high one jumps here.
	Game.take_off("jetpack")  # (left on from the mushroom planet)
	Game.take_off("butterfly_wings")
	await _ticks(5)
	var top := 0.0
	var began := 0
	Input.action_press("jump")
	for i in 400:
		await get_tree().physics_frame
		if i == 40:
			Input.action_release("jump")
		top = maxf(top, player.global_position.length() - planet.height(player.global_position.normalized()))
		began += 1
		if i > 10 and player.is_on_floor():
			break
	_check(top > 2.2 and top < 5.0, "on Mars she jumps high (%.1f m, %.1f s)" % [top, began / 60.0])

	await _hear(space, quest._bipsu)
	_check(quest.step() == quest.STEP.WHEELS, "Bipsu asks her to find the wheels")
	var at_tower: Vector3 = land.village(land.TOWER_AT + Vector2(4.6, 4.6))
	player.place(at_tower, land.tower_top)
	await _ticks(30)
	for k in land.TOWER_STEPS.size():
		var stone: Array = land.TOWER_STEPS[k]
		var goal: Vector3 = land.village(land.TOWER_AT + stone[0])
		for attempt in 4:
			Input.action_press("jump")
			await _ticks(24)
			Input.action_release("jump")
			for i in 300:
				var left: float = planet.arc(player.global_position.normalized(), goal)
				# Over the edge only once she is high enough.
				var high: float = player.global_position.length() - 40.0
				if high > float(stone[2]) or left > float(stone[1]) + 0.9:
					_steer(space, goal, clampf(left, 0.0, 1.0) if left < 1.0 else 1.0)
				else:
					_lean(0.0, 0.0)
				await get_tree().physics_frame
				if i > 8 and player.is_on_floor():
					break
			_lean(0.0, 0.0)
			await _ticks(6)
			if absf(player.global_position.length() - 40.0 - float(stone[2])) < 0.5:
				break
		_check(absf(player.global_position.length() - 40.0 - float(stone[2])) < 0.5, "she hops onto rock %d of the tower (%.1f m)" % [k + 1, player.global_position.length() - 40.0])
	await _ticks(10)
	_check(quest.wheels().has(2), "the wheel on top of the tower")
	for k in 2:
		player.place(quest._wheels[k]["at"].normalized(), Vector3.UP)
		await _ticks(10)
	_check(quest.wheels().size() == 3, "the wheels in the crater and under the arch (%d)" % quest.wheels().size())
	for k in quest.HIDING.size():
		player.place(quest._piip.global_position.normalized(), Vector3.UP)
		await _ticks(8)
		_check(quest.hides() == k + 1, "she finds Pikku-Piip, time %d" % (k + 1))
		for i in 60 * 14:
			await get_tree().physics_frame
			if not quest._running:
				break
		_check(not quest._running, "and it gets to where it is going")
	_check(quest.wheels().size() == 4, "Pikku-Piip gives the last wheel back")
	await _hear(space, quest._bipsu)
	_check(quest.step() == quest.STEP.VERSO and Game.has("rover_remote"), "she gets the remote control of the rover")
	_check(rover.out and Game.bar_selected() == "rover_remote", "the rover stands ready and the remote is in her hand")

	# Driving.
	player.place((rover.global_position + rover.global_basis.x * 2.2).normalized(), rover.global_position)
	await _ticks(50)
	_check(rover.reach_distance(player.global_position) < 2.0, "she can reach the rover (%.1f m)" % rover.reach_distance(player.global_position))
	rover.interact(player)
	await _ticks(50)
	_check(rover.is_ridden() and player.riding, "she sits in the rover")
	var fastest := 0.0
	var ticks := 0
	var pool: Vector3 = land.village(land.SPRING_AT)
	for goal: Vector3 in [land.village(Vector2(9.0, -1.5)), land.village(Vector2(19.5, -3.0)), pool]:  # (round the workshop)
		for i in 60 * 20:
			_steer(space, goal)
			await get_tree().physics_frame
			fastest = maxf(fastest, rover.speed)
			ticks += 1
			if planet.arc(rover.global_position.normalized(), goal) < 2.5:
				break
	_lean(0.0, 0.0)
	_check(planet.arc(rover.global_position.normalized(), pool) < 3.0, "she drives to the spring (%.1f s, %.1f m/s)" % [ticks / 60.0, fastest])
	await _ticks(60)
	var sunk: float = planet.water_level - rover.global_position.length()
	_check(sunk > 0.2 and sunk < 0.8, "and the rover floats (%.2f m deep)" % sunk)
	rover.interact(player)
	await _ticks(60)
	_check(not player.riding and not rover.is_ridden(), "she gets out again")

	await _hear(space, quest._verso)
	_check(quest.step() == quest.STEP.STONES, "Verso asks her for glowing stones")
	_check(not land.greenhouse.awake, "the greenhouse is still dark")
	for k in quest.STONES:
		# Called up on the spot, then driven down into the crater.
		var crater: Vector3 = quest._stones[k]["at"].normalized()
		var side: Vector3 = planet.upright_basis(crater, planet.plaza_dir).x
		var start := Vector3.ZERO
		for turn in 12:
			var spot: Vector3 = (crater + side.rotated(crater, turn * TAU / 12.0) * 13.0 / planet.ground_radius).normalized()
			if land.is_free(spot, 10.0, 2.0) and planet.water_depth(spot) <= 0.0:
				start = spot
				break
		player.place(start, crater)
		await _ticks(40)
		rover.call_here()
		await _ticks(150)
		_check(rover.out and rover.global_position.distance_to(player.global_position) < 16.0, "the rover comes when called (%.1f m)" % rover.global_position.distance_to(player.global_position))
		if not player.riding:
			rover.interact(player)
		await _ticks(50)
		Input.action_press("run")
		for i in 60 * 12:
			_steer(space, crater)
			await get_tree().physics_frame
			if quest.stones().has(k):
				break
		Input.action_release("run")
		_lean(0.0, 0.0)
		_check(quest.stones().has(k), "stone %d is picked up by driving past" % (k + 1))
		await _ticks(50)
		if player.riding:
			rover.interact(player)
		await _ticks(60)
	var coins := Game.coins
	await _hear(space, quest._verso)
	_check(quest.step() == quest.STEP.DONE and Game.has("necklace_mars") and Game.coins == coins + quest.COINS, "she gets the necklace and the coins")
	await _ticks(150)
	_check(land.greenhouse.awake, "and the greenhouse wakes up")

	# The whirlwind throws her up, and she comes down again by herself.
	var devils: Node = land.get_node("DustDevils")
	player.place(devils._devils[0]["dir"], Vector3.UP)
	top = 0.0
	for i in 60 * 8:
		await get_tree().physics_frame
		top = maxf(top, player.global_position.length() - 40.0)
	_check(top > 4.0 and player.is_on_floor(), "the whirlwind lifts her (%.1f m) and she lands" % top)

	# The rover on another planet, in the sea and indoors.
	await _visit(space, 1)
	_check(not rover.visible, "the rover stays behind when she flies away")
	rover.call_here()
	await _ticks(160)
	_check(rover.out and rover.is_on_floor(), "and comes when she calls it on the home planet")
	rover.put_away()


## The dirt bike track, bananas, a race that is lost, one that is won, and the baby monkey.
func _quest_jungle(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 7)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var quest: Node = land.quest
	var track: Node3D = land.track
	var bike: Node3D = land.bike
	for word in ["jungle", "jungle_bananas", "jungle_lost", "jungle_baby", "jungle_told", "bike_rides"]:
		Game.extra.erase(word)
	for item in ["bike_helmet", "monkey_pal", "bike_remote"]:
		Game.owned.erase(item)
	space._greeted = true
	for place in ["back", "pack", "head"]:
		Game.wearing.erase(place)
	Game.changed.emit()
	await _ticks(30)
	_check(player.is_on_floor(), "she stands on the jungle planet")
	_check(planet.ground_radius > 55.0, "which is bigger than the others (%.0f m)" % planet.ground_radius)
	_check_track(land)

	await _hear(space, quest._kiki)
	_check(quest.step() == quest.STEP.BANANAS, "Kiki asks her for bananas")
	# On a bike of her own she can pick them as well.
	var first: Dictionary = track._bananas[0]
	var mine: CharacterBody3D = space.my_bike
	mine.arrive(track.place(first["at"] - 6.0, first["aside"]), track.forward(first["at"]), 0.0)
	mine.global_position = track.point(first["at"] - 6.0, first["aside"], 0.4)
	await _ticks(5)
	mine.interact(player)
	for i in 90:
		_steer(space, track.place(first["at"] + 10.0, first["aside"]).normalized())
		await get_tree().physics_frame
	_lean(0.0, 0.0)
	_check(player.riding and quest.bananas() > 0, "on her own bike she gets bananas too (%d)" % quest.bananas())
	await _ticks(40)
	mine.interact(player)
	await _ticks(60)
	mine.put_away()
	Game.extra.erase("jungle_bananas")
	track.restore()
	player.place(track.place(bike.place().x, bike.place().y - 1.4), bike.global_position)
	await _ticks(30)
	_check(Game._prompt == bike.prompt(), "she can reach the bike (%s)" % Game._prompt)
	bike.interact(player)
	var ticks := 0
	var fastest := 0.0
	var longest := 0.0
	var off := 0
	var blind := 0
	while ticks < 60 * 60 and bike.rounds < 1:
		_steer_bike(land, 0.0)
		await get_tree().physics_frame
		ticks += 1
		fastest = maxf(fastest, bike.speed())
		longest = maxf(longest, bike._air)
		if absf(bike.place().y) > track.HALF + 0.01 or bike.global_position.length() < planet.ground_radius:
			off += 1
		var eye: Vector3 = space.rig.camera.global_position
		if eye.length() < planet.height(eye.normalized()) + 0.3:
			blind += 1
	_check(bike.rounds == 1, "once round takes %.0f s without touching the gas (up to %.1f m/s)" % [ticks / 60.0, fastest])
	_check(longest > 0.7 and longest < 2.2, "she flies over the jumps (up to %.1f s in the air)" % longest)
	_check(off == 0 and blind == 0, "she stays on the track and the camera above the ground (%d, %d)" % [off, blind])
	_check(quest.bananas() >= quest.WANTED, "and that is enough bananas (%d)" % quest.bananas())
	_check(not Game.has("bike_remote"), "nothing is given to her while she is riding")
	# Straight through the mud: slower, but never stuck.
	bike._at = 40.0
	bike._aside = 2.6
	bike._boost = 0.0
	bike._speed = bike.CRUISE
	await _ticks(2)
	var slowest := 100.0
	for i in 60 * 3:
		var lean := clampf((2.6 - bike.place().y) * 0.7, -1.0, 1.0)
		_lean(lean, 0.0)
		await get_tree().physics_frame
		if bike._muddy:
			slowest = minf(slowest, bike.speed())
	_lean(0.0, 0.0)
	_check(slowest > 8.0 and slowest < 14.4, "mud slows her down only a little (%.1f m/s)" % slowest)
	# A child taps □ on and on: she gets off once.
	for i in 60 * 4:
		if i % 12 == 0:
			Input.action_press("interact")
		elif i % 12 == 6:
			Input.action_release("interact")
		await get_tree().physics_frame
		if not bike.is_ridden():
			break
	Input.action_release("interact")
	_check(not player.riding and not bike.is_ridden(), "□ stops the bike and she gets off")
	await _ticks(40)
	_check(player.is_on_floor() and not player.girl.on_bike, "and stands beside the track")
	_check(Game.bar_selected() == "bike_remote", "now she gets the remote control of a bike of her own")

	# A race she loses: she only rolls along, braking.
	await _hear(space, quest._kiki)
	_check(quest.step() == quest.STEP.RACE and track.racing() and player.riding, "Kiki starts a race")
	var place: int = await _race(land, 0.6, false)
	_check(place > 1 and quest.step() == quest.STEP.RACE, "braking she comes in as number %d and may try again" % place)
	await _skip_talk()
	_check(int(Game.extra.get("jungle_lost", 0)) == 1, "the monkeys will be a little slower")
	await _hear(space, quest._kiki)
	var coins := Game.coins
	place = await _race(land, -1.0, false)
	_check(place == 1, "pushing the stick forward she wins (number %d, %.1f s)" % [place, _race_seconds])
	_check(quest.step() == quest.STEP.BABY and Game.is_wearing("bike_helmet") and Game.coins >= coins + quest.COINS, "and gets the helmet and the coins")
	await _skip_talk()

	# Up the stairs of the temple on her own feet.
	await _hear(space, quest._mamma)
	_check(quest.step() == quest.STEP.BABY, "Mamma Manka tells where the baby is")
	player.place(land.temple_foot, land.temple_top.origin)
	await _ticks(20)
	ticks = 0
	while ticks < 60 * 20 and not quest.carrying():
		_steer(space, land.temple_top.origin.normalized())
		await get_tree().physics_frame
		ticks += 1
	_lean(0.0, 0.0)
	_check(quest.carrying(), "she walks up the temple to the baby (%.0f s)" % (ticks / 60.0))
	await _ticks(60)
	_check(quest._carried.visible and not quest._baby.visible, "and it rides on her back")
	_check(player.global_position.length() - planet.ground_radius > 5.5, "up on the temple (%.1f m)" % (player.global_position.length() - planet.ground_radius))
	ticks = 0
	while ticks < 60 * 20 and planet.arc(player.global_position.normalized(), land.temple_foot) > 1.5:
		_steer(space, land.temple_foot)
		await get_tree().physics_frame
		ticks += 1
	_lean(0.0, 0.0)
	_check(ticks < 60 * 20, "and down again (%.0f s)" % (ticks / 60.0))
	coins = Game.coins
	await _hear(space, quest._mamma)
	_check(quest.step() == quest.STEP.DONE and Game.is_wearing("monkey_pal") and Game.coins == coins + quest.COINS, "the baby comes along on her back")
	_check(not quest._carried.visible, "only one of it")
	_check(not player.jetpack.worn(), "(and is no jetpack)")

	# Once more just for fun, and giving up in the middle.
	await _hear(space, quest._kiki)
	_check(track.racing(), "she can race again")
	# A child who taps □ all the time still gets to race.
	for i in 60 * 7:
		if i % 20 == 0:
			Input.action_press("interact")
		elif i % 20 == 8:
			Input.action_release("interact")
		await get_tree().physics_frame
	Input.action_release("interact")
	_check(track.racing() and bike.mode == bike.Mode.RIDING and bike.travelled > 20.0, "tapping □ does not end the race (%.0f m)" % bike.travelled)
	Input.action_press("interact")
	await _ticks(45)
	Input.action_release("interact")
	for i in 240:
		await get_tree().physics_frame
		if not bike.is_ridden():
			break
	_check(not track.racing() and not player.riding, "and stop in the middle")
	# Braking just before the finish, she rolls over the line: that counts.
	await _ticks(60)
	await _hear(space, quest._kiki)
	while track.riders.counting():
		await _ticks(1)
	track.riders._laps = track.riders.LAPS - 1
	bike._gone = track.length * 0.9
	bike._at = track.wrap_at(-2.0)
	bike._speed = 16.0
	bike.stop()
	await _until(func() -> bool: return not bike.is_ridden(), 5.0)
	_check(track.riders.her_place == 1 and not track.racing(), "rolling over the line while braking is a finish too (number %d)" % track.riders.her_place)
	await _skip_talk()
	# Standing on the track, the monkeys ride round her.
	player.place(track.place(170.0, 0.5), Vector3.UP)
	var closest := 100.0
	var passed := 0
	for rider in track.riders.riders:
		rider["at"] = 130.0 - 12.0 * passed
		rider["lane"] = 0.5
		rider["aside"] = 0.5
		passed += 1
	for i in 60 * 8:
		await get_tree().physics_frame
		for rider in track.riders.riders:
			if absf(track.ahead(rider["at"], 170.0)) < 0.6:
				closest = minf(closest, absf(rider["aside"] - track.nearest(player.global_position.normalized()).y))
	_check(closest > 0.7 and closest < 50.0, "the monkeys ride round her when she stands on the track (nearest %.1f m)" % closest)
	# The wall in the temple is a wall.
	var top: Vector3 = land.temple_top.origin
	var start_high := top.length()
	player.place(top.normalized(), Vector3.UP)
	player.global_position = top + top.normalized() * 0.3
	await _ticks(20)
	var back: Vector3 = (top.normalized() - land.temple_foot * 0.05).normalized()
	for i in 60 * 3:
		_steer(space, back)
		await get_tree().physics_frame
	_lean(0.0, 0.0)
	_check(player.global_position.length() > start_high - 0.6, "the wall on top of the temple holds her (%.1f m lower)" % (start_high - player.global_position.length()))
	# The other animals and things of the planet.
	await _ticks(60)
	player.place(land.village(Vector2(0.0, 40.0)), Vector3.UP)
	await _ticks(40)
	_check(player.is_on_floor(), "she can walk to the other side of the track")
	# Left far from its place, the bike goes home by itself.
	bike._at = 150.0
	bike._stand_still()
	await _until(func() -> bool: return absf(bike.place().x - track.STATION) < 0.1, 4.0)
	_check(absf(bike.place().x - track.STATION) < 0.1, "the bike finds its way back")


var _race_seconds := 0.0


## Rides a race to the end: `push` is the stick back (+) or forward (-). Gives her place.
func _race(land: Node, push: float, run: bool) -> int:
	var bike: Node3D = land.bike
	var riders: Node3D = land.track.riders
	while riders.counting():
		await _ticks(1)
	var ticks := 0
	if run:
		Input.action_press("run")
	while ticks < 60 * 200 and riders.racing():
		_steer_bike(land, 0.0)
		for entry: Array in [["move_back", push], ["move_forward", -push]]:
			if entry[1] > 0.0:
				Input.action_press(entry[0], entry[1])
			else:
				Input.action_release(entry[0])
		await get_tree().physics_frame
		ticks += 1
	_let_go()
	_race_seconds = ticks / 60.0
	for i in 60 * 6:
		await get_tree().physics_frame
		if not bike.is_ridden():
			break
	return riders.her_place


## The track is as high as it says everywhere, nothing stands on it, and there
## is always room beside the mud.
func _check_track(land: Node) -> void:
	var track: Node3D = land.track
	var radius: float = land.planet.ground_radius
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.exclude = [land.space.player.get_rid()]
	var wrong := 0
	var worst := 0.0
	var count := 0
	var at := 0.3
	while at < track.length:
		for aside: float in [-4.2, -2.0, 0.0, 2.0, 4.2]:
			var dir: Vector3 = track.place(at, aside)
			ray.from = dir * (radius + 4.6)
			ray.to = dir * (radius - 3.0)
			var hit: Dictionary = land.get_world_3d().direct_space_state.intersect_ray(ray)
			var off := 9.0 if hit.is_empty() else absf((hit["position"] as Vector3).length() - radius - track.height(at, aside))
			count += 1
			# (Right at the edge of a jump the two may differ.)
			var edge := false
			for jump in track.JUMPS:
				if jump[0] == "kicker" and absf(track.ahead(at, float(jump[1]) + float(jump[2]))) < 0.6:
					edge = true
			if not edge:
				worst = maxf(worst, off)
				if off > 0.12:
					wrong += 1
		at += 0.9
	_check(wrong == 0, "the track is solid and free all the way round (%d of %d wrong, worst %.2f m)" % [wrong, count, worst])
	_check(track.length > 300.0, "the track is %.0f m long" % track.length)
	var narrow := 0
	for mud in track.MUDS:
		var room := maxf(track.HALF - (float(mud[1]) + float(mud[2])), track.HALF + (float(mud[1]) - float(mud[2])))
		if room < 3.0:
			narrow += 1
	_check(narrow == 0, "there is room to ride past every mud pit (%d)" % narrow)
	_check(track.ahead(track.length - 2.0, 2.0) > 3.9, "it joins up with itself")


# ------------------------------------------------------------ two players

## Waits until `done` gives true, for `seconds` at most. Gives whether it did.
func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


## The first player's copy: it starts the second one, asks it to do things one
## after the other, and looks at what can be seen of them here.
func _twin_first(space: Node) -> void:
	var friend: Node3D = space.get_node("Friend")
	var player: CharacterBody3D = space.player
	await _ticks(30)
	_check(not friend.visible, "alone, there is nobody else")
	_check(Twin.invite(), "the second copy of the game is started")
	_check(await _until(Twin.with_friend, 30.0), "it answers")
	_check(await _until(func() -> bool: return friend.here, 40.0), "the other girl is there, on the same planet")
	_check(Twin.has_taken(0) and not Twin.has_taken(1), "this copy knows which save slot she plays")
	await _ticks(40)
	var place: Vector3 = space.home.planet.ground_point(space.home.village(Vector2(6.0, 9.0)))
	_check(friend._girl.global_position.distance_to(place) < 0.6, "she stands in the right place (%.2f m off)" % friend._girl.global_position.distance_to(place))
	Twin.tell("test", "dress")
	_check(await _until(func() -> bool: return friend._wear.values().has("feelers") and friend._girl._held_id == "rover_remote", 3.0), "she is dressed as in her own game")
	Twin.tell("test", "walk")
	var longest := 0.0
	var way := 0.0
	var before: Vector3 = friend._girl.global_position
	var fastest := 0.0
	for i in 150:
		await get_tree().process_frame
		await get_tree().physics_frame
		var step := before.distance_to(friend._girl.global_position)
		before = friend._girl.global_position
		longest = maxf(longest, step)
		way += step
		fastest = maxf(fastest, friend._girl.speed)
	_check(way > 3.0 and fastest > 3.0, "she is seen walking (%.1f m, %.1f m/s)" % [way, fastest])
	_check(longest < 0.6, "and does not jerk (at most %.2f m at a time)" % longest)

	# The controllers: one for each.
	Twin._my_pad = 2
	Twin._their_pad = 3
	Controls.use_pad(2)
	await _ticks(30)
	var low: float = friend._girl.global_position.length()
	var press := InputEventJoypadButton.new()
	press.device = 3
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	Input.parse_input_event(press)
	var mine_high := 0.0
	var hers_high := 0.0
	var mine: float = player.global_position.length()
	for i in 60:
		await get_tree().physics_frame
		hers_high = maxf(hers_high, friend._girl.global_position.length() - low)
		mine_high = maxf(mine_high, player.global_position.length() - mine)
		if i == 5:
			press = press.duplicate()
			press.pressed = false
			Input.parse_input_event(press)
	_check(hers_high > 0.5 and mine_high < 0.2, "the second controller makes only the other girl jump (%.1f m and %.1f m)" % [hers_high, mine_high])

	# Changing controllers with the stick pushed: she must not walk on by herself.
	_push_stick(2, -1.0)
	await _ticks(3)
	var pushed := Input.is_action_pressed("move_forward")
	Twin.swap_pads()
	await _ticks(3)
	_check(pushed and not Input.is_action_pressed("move_forward"), "when the controllers are swapped the held stick is let go of")
	_push_stick(2, 0.0)
	_push_stick(3, -1.0)
	await _ticks(3)
	pushed = Input.is_action_pressed("move_forward")
	_push_stick(3, 0.0)
	await _ticks(3)
	_check(pushed and not Input.is_action_pressed("move_forward"), "and the other one steers this girl now")
	Twin.swap_pads()
	await _ticks(40)

	Twin.tell("test", "rover")
	_check(await _until(func() -> bool: return friend._craft_kind == "rover" and friend._girl._sitting, 8.0), "she is seen sitting in her rover")
	Twin.tell("test", "out")
	_check(await _until(func() -> bool: return friend._craft_kind == "", 5.0), "and getting out of it")
	await _ticks(90)

	# A hug, and a snowball.
	var up: Vector3 = friend._girl.global_position.normalized()
	player.place((friend._girl.global_position + friend._girl.global_basis.x * 1.1).normalized(), friend._girl.global_position)
	await _ticks(30)
	_check(friend.reach_distance(player.global_position) < 2.0, "she can be reached for a hug")
	friend.interact(player)
	_check(await _until(func() -> bool: return Twin.their.get("cheer", false), 3.0), "the hug is seen on the other screen too")
	await _ticks(70)
	var start := player.global_position + up * 0.9
	var aim: Vector3 = (friend._girl.global_position + up * 0.7 - start).normalized()
	space.blaster._send_off(start, aim * 20.0, null, "snow_cannon", false)
	Twin.tell("shot", [start, aim * 20.0, "snow_cannon"])
	_twin_heard = ""
	Twin.told.connect(func(what: String, data: Variant) -> void:
		if what == "test":
			_twin_heard = String(data))
	_check(await _until(func() -> bool: return _twin_heard == "hit", 4.0), "a snowball hits her on both screens (%s)" % _twin_heard)

	# Flying away, and going after her.
	Twin.tell("test", "fly")
	_check(await _until(func() -> bool: return friend._rocket != null and friend._rocket.visible and friend._flame.visible, 8.0), "her rocket is seen flying")
	Twin.tell("test", "mars")
	_check(await _until(func() -> bool: return Twin.is_playing() and int(Twin.their["planet"]) == 6, 8.0), "she has gone to Mars")
	await _ticks(20)
	_check(not friend.visible, "and is not seen here any more")
	Twin.go_to_friend()
	_check(space.planet_number() == 1, "before this girl has flown she cannot follow")
	Game.extra["visited"] = [2]
	Game.extra["story"] = 11
	Twin.go_to_friend()
	await _ticks(40)
	_check(space.planet_number() == 6 and friend.visible, "after that she can")
	_check(player.global_position.distance_to(friend._girl.global_position) < 16.0, "and comes near her (%.1f m)" % player.global_position.distance_to(friend._girl.global_position))
	# She rides the dirt bike on the jungle planet, and can be seen on it.
	Twin.tell("test", "jungle")
	_check(await _until(func() -> bool: return int(Twin.their["planet"]) == 7, 8.0), "she has gone to the jungle")
	Twin.go_to_friend()
	_check(space.planet_number() == 7, "and this girl goes after her")
	_check(await _until(func() -> bool: return friend._craft_kind == "bike" and friend._girl.on_bike and friend.visible, 8.0), "she is seen riding the dirt bike")
	var set_off: Vector3 = space.here.track.place(space.here.track.STATION, 0.0) * 60.0
	_check(await _until(func() -> bool: return friend._girl.global_position.distance_to(friend._craft.global_position) < 2.0 and friend._girl.global_position.distance_to(set_off) > 15.0, 12.0), "with the bike under her, along the track")
	Twin.tell("test", "off")
	_check(await _until(func() -> bool: return friend._craft_kind == "" and not friend._girl.on_bike, 12.0), "and getting off it")
	Twin.tell("test", "quit")
	_check(await _until(func() -> bool: return Twin.role == Twin.Role.ALONE, 6.0), "when the other copy closes, this one goes on alone")
	await _ticks(10)
	_check(not friend.visible and Controls._pad == Controls.ANY_PAD, "and everything is as before")
	for pad in [0, 3]:
		_push_stick(pad, -1.0)
		await _ticks(3)
		var works := Input.is_action_pressed("move_forward")
		_push_stick(pad, 0.0)
		await _ticks(3)
		_check(works and not Input.is_action_pressed("move_forward"), "controller %d works again" % pad)


## Pushes the left stick of controller `pad` up (-1) or lets it go (0).
func _push_stick(pad: int, how_far: float) -> void:
	var move := InputEventJoypadMotion.new()
	move.device = pad
	move.axis = JOY_AXIS_LEFT_Y
	move.axis_value = how_far
	Input.parse_input_event(move)


var _twin_heard := ""


## The second player's copy does what the first one asks for.
func _twin_second(space: Node) -> void:
	var player: CharacterBody3D = space.player
	player.place(space.home.village(Vector2(6.0, 9.0)), Vector3.UP)
	Game.toast.connect(func(text: String) -> void:
		if text.begins_with("Osuma"):
			Twin.tell("test", "hit"))
	Twin.told.connect(_twin_do.bind(space))
	Twin.changed.connect(func() -> void:
		if Twin.role == Twin.Role.ALONE:
			get_tree().quit())  # (a test must not leave a game running)


func _twin_do(what: String, data: Variant, space: Node) -> void:
	var player: CharacterBody3D = space.player
	if what != "test":
		return
	match data:
		"dress":
			Game.add("feelers")
			Game.add("rover_remote")
		"walk":
			Input.action_press("move_forward")
			await _ticks(110)
			Input.action_release("move_forward")
		"rover":
			space.rover.arrive((player.global_position + player.facing * 2.5).normalized(), player.facing, 0.0)
			await _ticks(10)
			space.rover.interact(player)
		"out":
			await _ticks(60)  # (she has only just got in)
			space.rover.interact(player)
		"fly":
			space.rocket.climb_in(player)
		"mars":
			space.rocket.mode = space.rocket.Mode.PARKED
			space._change_planet(space.lands[5])
			space.rocket.stand_at(space.here.rocket_home())
			player.step_out(space.rocket.beside(), Vector3.UP)
		"jungle":
			space._change_planet(space.lands[6])
			space.rocket.stand_at(space.here.rocket_home())
			player.step_out(space.rocket.beside(), Vector3.UP)
			await _ticks(30)
			space.here.bike.interact(player)
		"off":
			space.here.bike.stop()
		"slide", "swing":  # (leikkipuisto)
			var place: Node3D = get_tree().root.find_child("Playground", true, false)
			if data == "slide":
				var tower: Node3D = place.tower
				player.step_out(tower.to_global(Vector3(0.0, 3.62, 0.0)), tower.global_basis * tower.way(100.0))
				await _ticks(20)
				tower.slide.interact(player)
			else:
				player.step_out(place.swing.to_global(Vector3(-0.3, 0.05, -1.7)), place.swing.global_basis.z)
				await _ticks(20)
				place.swing.seat.interact(player)
		"quit":
			get_tree().quit()


## Builds a small house on the cube planet, really pressing the buttons.
## `site` is its north-west cell, on side 0.
func _build_house(space: Node, site: Vector2i) -> void:
	var land: Node = space.here
	var player: CharacterBody3D = space.player
	var mode: Node = land.build_mode
	var put := func(kind: String, from: Vector2, to: Vector2) -> void:
		player.place(land.on_side(0, from), land.on_side(0, to))
		mode.choice = mode.choices().find(kind)
		await _ticks(2)
		_press("interact")
		await _ticks(3)
	var middle := func(c: Vector2i) -> Vector2:
		return Vector2(c.x + 0.5, c.y + 0.5) * 2.5 - Vector2.ONE * 20.0
	for x in 2:
		for z in 2:
			var c: Vector2 = middle.call(site + Vector2i(x, z))
			await put.call("floor", c + Vector2(0.0, 1.9), c)
	for x in 2:
		for z in 2:
			var c: Vector2 = middle.call(site + Vector2i(x, z))
			await put.call("wall", c, c + Vector2(2.0 * x - 1.0, 0.0))
			await put.call("wall", c, c + Vector2(0.0, 2.0 * z - 1.0))
	var last: Vector2 = middle.call(site + Vector2i(0, 1))
	await put.call("door", last, last + Vector2(0.0, 1.0))
	await put.call("window", last, last - Vector2(1.0, 0.0))
	await put.call("roof", last, last - Vector2(0.0, 1.0))


## The cube planet: walking round its edges, building a house with the magic
## hammer, and Palikka moving in.
func _quest_cube(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 10)
	var land: Node = space.here
	var quest: Node = land.quest
	var blocks: Node = land.blocks
	var mode: Node = land.build_mode
	for word in ["cube", "blocks", "blocks_cleared"]:
		Game.extra.erase(word)
	for id in blocks.pieces.keys():
		if not blocks.pieces[id]["wild"]:
			blocks.take(id)
	Game.owned.erase("builder_hammer")
	Game.changed.emit()

	# Right round the planet, over four edges.
	player.place(land.on_side(0, Vector2(-3.0, -6.0)), land.on_side(0, Vector2(-3.0, -16.0)))
	space.rig.snap_to(player)
	await _ticks(10)
	var sides := {}
	var steepest := 0.0
	var highest := 0.0
	var was: Vector3 = player.up_direction
	Input.action_press("move_forward")
	Input.action_press("run")
	for i in 60 * 30:
		await get_tree().physics_frame
		sides[blocks.side_at(player.global_position)] = true
		steepest = maxf(steepest, was.angle_to(player.up_direction))
		was = player.up_direction
		highest = maxf(highest, land.planet.high(player.global_position))
		if i % 45 == 20:
			_press("jump")  # over bushes and the like
		if i > 600 and blocks.side_at(player.global_position) == 0:
			break
	_let_go()
	sides.erase(-1)
	_check(sides.size() >= 4 and blocks.side_at(player.global_position) == 0, "she runs right round the cube, over its edges (%d sides)" % sides.size())
	_check(steepest < 0.2 and highest < 9.0, "and up turns softly with her (%.2f at most in a step, %.1f m up)" % [steepest, highest])

	_press("eat")
	await _hear(space, quest._palikka)
	_check(quest.step() == quest.STEP.BUILD and Game.bar_selected() == "builder_hammer", "Palikka gives her the magic hammer, and it is in her hand")
	_press("eat")
	await _ticks(20)
	_check(mode.on and Game.building and quest.kinds().size() == 9, "△ begins the building")
	await _build_house(space, Vector2i(7, 4))
	await _ticks(10)
	_check(blocks.built() == 4 + 8 + 4, "floor, walls, door, window and roof are where she put them (%d pieces)" % blocks.built())
	var house: Dictionary = blocks.best_house()
	_check(house["ready"] and quest.step() == quest.STEP.READY and not mode.on, "the house is ready, and the building ends by itself")
	_check(blocks.is_inside(land.planet.ground_point(land.on_side(0, Vector2(-1.2, -6.2))) + Vector3.UP * 0.1), "there is a roof over her head")

	# In and out by the door, not through a wall.
	player.place(land.on_side(0, Vector2(-1.25, -1.5)), land.on_side(0, Vector2(-1.25, -9.0)))
	Input.action_press("move_forward")
	await _ticks(80)
	_let_go()
	var at: Vector3 = blocks.frame(0).affine_inverse() * player.global_position
	_check(at.z < -5.6 and at.z > -10.0, "she walks in through the door (%.1f)" % at.z)
	player.place(land.on_side(0, Vector2(1.25, -1.5)), land.on_side(0, Vector2(1.25, -9.0)))
	Input.action_press("move_forward")
	await _ticks(80)
	_let_go()
	at = blocks.frame(0).affine_inverse() * player.global_position
	_check(at.z > -5.0, "but not through the wall (%.1f)" % at.z)

	await _hear(space, quest._palikka)
	_check(quest.step() == quest.STEP.FURNISH and Game.has("builder_helmet") and quest.kinds().has("bed"), "Palikka moves in, and she gets a helmet and the furniture")
	_check(blocks.side_at(quest._palikka.global_position) == 0 and quest._palikka.global_position.distance_to(blocks.frame(0) * Vector3(0.0, 0.0, -7.5)) < 2.5, "Palikka is in the house")
	var spots := [Vector2i(7, 4), Vector2i(8, 4), Vector2i(8, 5)]
	for k in 3:
		blocks.put(quest.WISHES[k], 0, 0, spots[k].x, spots[k].y, "t")
	await _ticks(10)
	_check(quest.step() == quest.STEP.COZY, "with a bed, a table and a lamp it is a home")
	await _hear(space, quest._palikka)
	_check(quest.step() == quest.STEP.DONE and quest.kinds().size() == blocks.PIECES.size(), "and then all the pieces are hers")

	# Another floor on top, taking away, and what is saved.
	mode.start()
	await _ticks(20)
	var many: int = blocks.built()
	player.place(land.on_side(0, Vector2(-1.25, -6.25)), land.on_side(0, Vector2(-1.25, -9.0)))
	mode.choice = mode.choices().find("floor")
	await _ticks(2)
	_press("interact")
	await _ticks(3)
	_check(blocks.pieces.has("0 1 7 4 f") and not blocks.pieces.has("0 1 7 4 r"), "a floor over a floor becomes the next storey")
	mode.choice = 1
	await _ticks(2)
	_press("interact")
	await _ticks(3)
	_check(blocks.built() == many - 1, "and Pois takes pieces away (%d of %d)" % [blocks.built(), many])
	_press("lures")
	await _ticks(3)
	_check(not mode.on and not Game.building, "up ends the building")
	mode.start()
	land.left()
	_check(not mode.on and not Game.building, "and so does going to another planet")
	_check_houses(land)
	blocks.keep()
	_check((Game.extra["blocks"] as Array).size() == blocks.built(), "what she has built is saved")
	var again: Node3D = blocks.get_script().new()
	again.world = land
	again.visible = false
	land.add_child(again)
	again.restore([])
	_check(again.built() == blocks.built() and again.best_house()["ready"] == blocks.best_house()["ready"], "and is there again the next time (%d pieces)" % again.built())
	again.free()
	_check(land.may_land(land.rocket_home()) and land.may_land(land.nearest_land(Vector3(1.0, 1.0, 1.0).normalized())), "the rocket lands on the flat sides")
	var open: Vector3 = space.open_ground(land.on_side(0, Vector2(0.0, -7.5)), 1.5, 34.0)
	_check(open != Vector3.ZERO and land.planet.arc(open, land.on_side(0, Vector2(0.0, -7.5))) > 3.0, "but not on the house")
	space.rover.call_here()
	await _ticks(150)
	_check(space.rover.out and space.rover.global_basis.y.normalized().dot(Vector3.UP) > 0.95, "the rover comes here too, and stands straight")
	space.rover.put_away()


## Which pieces make a house, on an empty side of the cube.
func _check_houses(land: Node) -> void:
	var blocks: Node = land.blocks
	var f := 1
	for id in blocks.pieces.keys():
		if id.begins_with("%d " % f):
			blocks.take(id)
	var main: Dictionary = blocks.best_house()
	# (Five by two, so that it is the best house there is.)
	var build := func(i: int, j: int, wide: int, deep: int, l: int) -> void:
		for x in wide:
			for z in deep:
				blocks.put("floor", f, l, i + x, j + z, "f")
		for x in wide:
			blocks.put("wall", f, l, i + x, j, "z")
			blocks.put("wall", f, l, i + x, j + deep, "z")
		for z in deep:
			blocks.put("wall", f, l, i, j + z, "x")
			blocks.put("wall", f, l, i + wide, j + z, "x")
	build.call(4, 4, 5, 2, 0)
	blocks.put("door", f, 0, 5, 6, "z")
	blocks.put("window", f, 0, 7, 6, "z")
	_check((Game.extra["blocks"] as Array).size() == blocks.built(), "every piece is in the saved game at once")
	var plan: Array = blocks.roof_plan(f, 0, 4, 4)
	_check(plan.size() == 10 and plan.all(func(c: Array) -> bool: return c[0] == 1), "a low house gets a low roof")
	blocks.put_roof(f, plan, 0)
	var house: Dictionary = blocks.best_house()
	_check(main["f"] == 0 and house["f"] == f and house["ready"] and house["cells"].size() == 10, "ten cells with walls and a roof are a better house")
	blocks.put("floor", f, 0, 5, 6, "f")
	blocks.put("floor", f, 0, 5, 7, "f")
	house = blocks.best_house()
	_check(house["f"] == f and house["ready"] and house["cells"].size() == 10, "a path to the door does not break it")
	blocks.put_roof(f, [[1, 5, 6], [1, 5, 7]], 0)
	_check(blocks.best_house()["ready"] and blocks.best_house()["f"] == f, "nor does a porch with a roof")
	blocks.put("wall", f, 0, 6, 4, "x")
	blocks.put("wall", f, 0, 6, 5, "x")
	_check(blocks.best_house()["ready"] and blocks.best_house()["cells"].size() == 10, "walls between the rooms are fine")
	blocks.put("stairs", f, 0, 6, 4, "t")
	_check(blocks.pieces.has("%d 1 6 4 r" % f), "stairs that lead nowhere keep the roof over them")
	blocks.put("floor", f, 1, 5, 4, "f")
	_check(not blocks.pieces.has("%d 1 6 4 r" % f), "with a room up there the way is open")
	build.call(4, 4, 2, 2, 1)
	blocks.take("%d 1 6 4 x" % f)
	blocks.put("bed", f, 1, 4, 4, "t")
	plan = blocks.roof_plan(f, 0, 4, 4)
	var low := plan.filter(func(c: Array) -> bool: return c[0] == 1).size()
	_check(plan.size() == 12 and low == 7, "over half a storey the roof goes in two steps (%d low of %d)" % [low, plan.size()])
	blocks.put_roof(f, plan, 0)
	_check(blocks.best_house()["things"].has("bed") and blocks.best_house()["ready"], "a bed upstairs counts too")
	var double := 0
	for c in plan:
		for l in range(1, 7):
			if l != c[0] and blocks.pieces.has("%d %d %d %d r" % [f, l, c[1], c[2]]):
				double += 1
	_check(double == 0, "and no cell has two roofs")
	# The model house is nobody else's.
	var open := 0
	var cells: Rect2i = land.MODEL_CELLS.grow(1)
	for i in range(cells.position.x, cells.end.x):
		for j in range(cells.position.y, cells.end.y):
			if not blocks.is_closed(0, blocks.spot(0, i, j, "f"), "f") and blocks.in_grid(0, i, j, "f"):
				open += 1
	_check(open == 0 and blocks.is_closed(0, blocks.spot(0, 9, 9, "t"), "t"), "she cannot build against the model house or on Palikka (%d open)" % open)
	for id in blocks.pieces.keys():
		if id.begins_with("%d " % f):
			blocks.take(id)


## The hedgehogs' maze: the yarn shows the way, the hedges cannot be climbed
## before the story is over, and then she flies over them.
# ------------------------------------------------------------ the climbing planet

## Runs and jumps from one place to the next one as a player would: ✕ at the
## edge, and once more at the top of the jump. True if she stands there after it.
func _leap(space: Node, from: Vector3, to: Vector3, how := "jump") -> bool:
	var player: CharacterBody3D = space.player
	var up := from.normalized()
	var way := to - from
	way -= up * way.dot(up)
	player.global_position = from + up * (1.2 if how == "bounce" else 0.1)
	player.velocity = Vector3.ZERO
	player.facing = way.normalized()
	space.rig.look_toward(to)
	if how == "bounce":
		# Up and down on the hammock first.
		Input.action_press("jump")
		for i in 400:
			await get_tree().physics_frame
			if player.velocity.dot(up) > 9.0:
				break
	else:
		await _ticks(8)
	var twice := false
	var off := false
	for i in 170:
		var left: Vector3 = to - player.global_position
		var rise := left.dot(up)
		left -= up * rise
		if left.length() > 0.3:
			_steer(space, (player.global_position + left).normalized(), clampf(left.length() * 1.2, 0.35, 1.0))
		else:
			_lean(0.0, 0.0)
		if how == "jump":
			if player.is_on_floor():
				if absf(rise) < 0.5 and left.length() < 1.4:
					_lean(0.0, 0.0)
					Input.action_release("jump")
					return true
				if i > 4 and not off and (way.length() - left.length() > 0.35 or way.length() < 1.0):
					Input.action_press("jump")
					off = true
			elif off and not twice and player.velocity.dot(up) < 0.6 and rise > -0.2:
				Input.action_release("jump")
				await _ticks(1)
				Input.action_press("jump")
				twice = true
		elif player.is_on_floor() and absf(rise) < 0.5 and left.length() < 1.6:
			_lean(0.0, 0.0)
			Input.action_release("jump")
			return true
		elif how == "bounce" and rise < 0.0:
			Input.action_release("jump")
		await get_tree().physics_frame
	_lean(0.0, 0.0)
	Input.action_release("jump")
	await _ticks(2)
	return false


## Between two boards: kicks off one and the other, and then lands on the ledge.
func _kick_up(space: Node, from: Vector3, to: Vector3, across: Vector3) -> bool:
	var player: CharacterBody3D = space.player
	var up := from.normalized()
	player.global_position = from + up * 0.1
	player.velocity = Vector3.ZERO
	space.rig.look_toward(to)
	await _ticks(8)
	var side := signf(across.dot(to - from))
	if side == 0.0:
		side = 1.0
	var kicks := 0
	Input.action_press("jump")
	for i in 260:
		var left: Vector3 = to - player.global_position
		var rise := left.dot(up)
		left -= up * rise
		if player.is_on_floor() and absf(rise) < 0.5 and left.length() < 2.0:
			_lean(0.0, 0.0)
			Input.action_release("jump")
			return true
		if rise < -0.1 or kicks >= 3 or (kicks > 1 and rise < 0.55):
			_steer(space, (player.global_position + left).normalized(), clampf(left.length() * 1.5, 0.2, 1.0))
		else:
			# Toward the board, and a little toward the ledge.
			_steer(space, (player.global_position + across * side * 3.0 + (left - across * left.dot(across)) * (0.6 if rise < 0.9 else 0.0)).normalized())
			if player._wall_time > 0.0 and player.velocity.dot(up) < 3.0 and not player.is_on_floor():
				Input.action_release("jump")
				await _ticks(1)
				Input.action_press("jump")  # (held down: a high kick)
				kicks += 1
				side = -side
				await _ticks(3)
		await get_tree().physics_frame
	_lean(0.0, 0.0)
	Input.action_release("jump")
	return false


## Points the hook at `to` and flies there. True if she stands close to it afterwards.
func _hook_to(space: Node, from: Vector3, to: Vector3, ring: Node3D = null) -> bool:
	var player: CharacterBody3D = space.player
	var up := from.normalized()
	var mine := player.global_position.distance_to(from) < 4.0 and player.is_on_floor()
	if not mine:
		player.global_position = from + up * 0.1
		player.velocity = Vector3.ZERO
		await _ticks(10)
	for shot in 3:
		for k in 6:
			space.rig.look_toward(to)
			var eye: Vector3 = space.rig.camera.global_position
			space.rig.pitch = clampf(asin((to - eye).normalized().dot(up)), space.rig.MIN_PITCH, space.rig.AIM_PITCH)
			await _ticks(3)
		if space.hook._found.is_empty():
			return false
		if ring != null and space.hook._found.get("node") != ring:
			return false
		_press("eat")
		await _ticks(6)
		for i in 160:
			await get_tree().physics_frame
			if not space.hook.pulling and (player.is_on_floor() or ring != null):
				break
		if ring != null:
			return true
		await _ticks(20)
		if absf((player.global_position - to).dot(up)) < 1.0 and player.global_position.distance_to(to) < 4.5:
			return true
	return false


## On the climbing planet the jetpack does nothing, and nobody says a word about it.
func _no_jetpack(space: Node) -> void:
	var player: CharacterBody3D = space.player
	var had := Game.has("jetpack")
	var said := []
	var listen := func(text: String) -> void: said.append(text)
	Game.add("jetpack")
	Game.take_off("jetpack")
	player.place(space.here.village(space.here.LANDING_AT), Vector3.UP)
	await _ticks(60)
	Game.toast.connect(listen)
	player.jetpack.call_here()
	await _ticks(60)
	_check(not Game.is_wearing("jetpack"), "the jetpack does not come to her here")
	Game.wear("jetpack")
	var floor_at: float = player.jetpack.above_ground()
	var highest := 0.0
	var burned := false
	Input.action_press("jump")
	for i in 150:
		await get_tree().physics_frame
		burned = burned or player.jetpack.burning
		highest = maxf(highest, player.jetpack.above_ground() - floor_at)
	Input.action_release("jump")
	Game.toast.disconnect(listen)
	_check(not burned and highest > 0.5 and highest < 5.0, "and on her back it does not lift her (%.1f m)" % highest)
	_check(said.is_empty(), "and no message comes of it%s" % ("" if said.is_empty() else ": " + str(said)))
	player.jetpack.call_here()
	await _ticks(60)
	_check(not Game.is_wearing("jetpack"), "but she can take it off")
	if not had:
		Game.owned.erase("jetpack")


func _quest_climb(space: Node) -> void:
	var player: CharacterBody3D = space.player
	for word in ["climb", "climb_bells", "climb_coins", "climb_best"]:
		Game.extra.erase(word)
	for item in ["grapple", "ninja_band", "dress_ninja"]:
		Game.take_off(item)
		Game.owned.erase(item)
	Game.changed.emit()
	await _visit(space, 11)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var quest: Node = land.quest
	var place := func(tree: Node3D, at: Vector3) -> Vector3:
		return tree.global_transform * at
	_check(player.wings.flaps() == 1, "her wings flap only once before the bells have rung")
	await _no_jetpack(space)

	# Up the easy tree, from one platform to the next, with jumps only.
	var from: Vector3 = place.call(land.lesson, Vector3(0.0, 0.3, 5.6))
	var fell := []
	for k in land.lesson.route.size():
		var to: Vector3 = place.call(land.lesson, land.lesson.route[k][0])
		if not await _leap(space, from, to):
			fell.append(k)
		from = to
	_check(fell.is_empty(), "she gets up the first tree by jumping (%d steps%s)" % [land.lesson.route.size(), "" if fell.is_empty() else ", not %s" % str(fell)])
	_check(quest._tassu.reach_distance(player.global_position) < 4.0, "Mestari Tassu is up there")
	var front: Vector3 = quest._tassu.global_position - quest._tassu.global_basis.z * 1.4
	player.global_position = front + front.normalized() * 0.1
	await _ticks(20)
	_check(quest._tassu.reach_distance(player.global_position) < player.REACH, "she can talk to him")
	quest._tassu.interact(player)
	await _skip_talk()
	await _ticks(20)
	_check(quest.step() == quest.STEP.BELLS and Game.bar_selected() == "grapple", "he gives her the hook, and it is in her hand")
	_check(quest._coins.size() > 45, "coins float along the ways up (%d)" % quest._coins.size())

	# Every step of every tower with a bell, the way it is meant to be taken.
	for t in land.towers.size():
		var tree: Node3D = land.towers[t]
		var route: Array = tree.route
		fell = []
		from = place.call(tree, Vector3(route[0][0].x, 0.3, route[0][0].z) * Vector3(1.0, 1.0, 1.0) + Vector3(route[0][0].x, 0.0, route[0][0].z).normalized().rotated(Vector3.UP, 0.9) * 2.4)
		if route[0][1] == "ride":
			fell = await _ride_up(space, tree)
		else:
			for k in route.size():
				var to: Vector3 = place.call(tree, route[k][0])
				var done := false
				for attempt in 3:
					if route[k][1] == "kick":
						done = await _kick_up(space, from, to, tree.global_basis.z.normalized())
					else:
						done = await _leap(space, from, to, "bounce" if route[k][1] == "bounce" else "jump")
					if done:
						break
				if not done:
					fell.append(k)
				from = to
		_check(fell.is_empty(), "she gets up tower %d without the hook (%d steps%s)" % [t + 1, route.size(), "" if fell.is_empty() else ", not %s" % str(fell)])
		# And its bell rings when she walks into it.
		player.global_position = place.call(tree, tree.bell_at + Vector3(0.0, -1.6, 0.6))
		await _ticks(30)
		_check(quest.rung().has(t), "bell %d rings" % (t + 1))
	_check(quest.step() == quest.STEP.GIANT, "with all five ringing it is time for the tallest tree")

	# The tallest one, with the hook.
	var giant: Node3D = land.giant
	fell = []
	from = place.call(giant, Vector3(0.0, 0.3, 8.0))
	for k in giant.route.size():
		var to: Vector3 = place.call(giant, giant.route[k][0])
		var done := false
		if k == 0:
			done = await _leap(space, from, to)
		else:
			# (From the outer side of her platform.)
			var out := from - giant.global_transform * Vector3(0.0, giant.to_local(from).y, 0.0)
			player.global_position = from + out.normalized() * 1.2 + from.normalized() * 0.1
			player.velocity = Vector3.ZERO
			await _ticks(10)
			done = await _hook_to(space, player.global_position, to)
		if not done:
			fell.append(k)
		from = to
	_check(fell.is_empty(), "the hook takes her up the tallest tree (%d steps%s)" % [giant.route.size(), "" if fell.is_empty() else ", not %s" % str(fell)])
	var rings := 0
	var tried := 0
	for ring in get_tree().get_nodes_in_group("hook_ring"):
		if not ring.can_process() or ring.get_parent() != giant:
			continue
		tried += 1
		for step in giant.route:
			var start: Vector3 = place.call(giant, step[0])
			if (ring.global_position - start).dot(start.normalized()) > 1.0 and ring.global_position.distance_to(start) < 12.0:
				player.global_position = start
				if await _hook_to(space, start, ring.global_position, ring):
					rings += 1
					break
	_check(rings == tried and tried > 0, "the golden rings throw her on (%d of %d)" % [rings, tried])
	var coins := Game.coins
	front = quest._tassu.global_position - quest._tassu.global_basis.z * 1.4
	player.global_position = front + front.normalized() * 0.1
	player.velocity = Vector3.ZERO
	await _ticks(20)
	_check(quest._tassu.reach_distance(player.global_position) < player.REACH, "Tassu waits on top of it")
	quest._tassu.interact(player)
	await _ticks(5)
	_check(quest._tassu.reach_distance(player.global_position) < player.REACH, "and stays there while he talks")
	await _skip_talk()
	await _ticks(20)
	_check(quest.step() == quest.STEP.DONE and Game.has("ninja_band") and Game.has("dress_ninja") and Game.coins >= coins + quest.THANKS, "she is a ninja now, with clothes and coins")
	_check(player.wings.flaps() > 1, "and her wings work here as everywhere")
	await _no_jetpack(space)
	_check(planet.arc(quest._tassu.global_position.normalized(), land.village(land.TASSU_HOME)) < 1.0, "Tassu comes down")

	# Against the clock.
	await _hear(space, quest._tassu)
	await _ticks(20)
	land.left()
	_check(not quest.running, "going to another planet ends the run against the clock")
	await _hear(space, quest._tassu)
	await _ticks(20)
	_check(quest.running, "she can ring them again against the clock")
	for t in land.towers.size():
		player.global_position = place.call(land.towers[t], land.towers[t].bell_at + Vector3(0.0, -1.6, 0.6))
		await _ticks(110)
	_check(not quest.running and float(Game.extra.get("climb_best", 0.0)) > 1.0, "and gets her best time (%.1f s)" % float(Game.extra.get("climb_best", 0.0)))
	_check(not land.may_land(land.village(land.TOWERS[0])) and land.may_land(land.village(land.LANDING_AT)), "the rocket lands only in the clearing")

	# From one small tree to the next with the hook, all round the planet.
	var lonely := 0
	for tree in land.trees:
		var close := 0
		for other in land.trees:
			if other != tree and planet.arc(tree.global_position.normalized(), other.global_position.normalized()) < 17.0:
				close += 1
		if close == 0:
			lonely += 1
	_check(lonely == 0, "there is always another tree within the hook's reach (%d lonely, %d trees)" % [lonely, land.trees.size()])


## A place on one of the platforms of a floor that turns.
func _on_arm(body: Node3D) -> Vector3:
	for shape in body.get_children():
		if shape is CollisionShape3D:
			return body.global_transform * ((shape as Node3D).position + Vector3(0.0, 0.3, 0.0))
	return body.global_position


## Up the tower whose floors turn round: waits until a platform of the next floor is near, and hops on.
func _ride_up(space: Node, tree: Node3D) -> Array:
	var player: CharacterBody3D = space.player
	var floors := []
	for child in tree.get_children():
		if child is AnimatableBody3D:
			floors.append(child)
	var fell := []
	var carried := 0.0
	for k in floors.size():
		var done := false
		for attempt in 4:
			# Standing on one platform of this floor (or beside the tree).
			var now: Node3D = floors[k - 1] if k > 0 else null
			if now != null:
				player.global_position = _on_arm(now)
				player.velocity = Vector3.ZERO
				var was := player.global_position
				await _ticks(60)
				carried = maxf(carried, player.global_position.distance_to(was))
			else:
				player.global_position = tree.global_transform * Vector3(0.0, 0.4, 5.8)
				await _ticks(10)
			for wait in 900:
				var goal := Vector3.INF
				for shape in floors[k].get_children():
					if shape is CollisionShape3D and shape.shape is CylinderShape3D and shape.shape.radius > 1.0:
						var at: Vector3 = floors[k].global_transform * ((shape as Node3D).position + Vector3(0.0, 0.2, 0.0))
						var away := at - player.global_position
						away -= player.up_direction * away.dot(player.up_direction)
						if away.length() < 2.9 and away.length() > 1.7:
							goal = at
							break
				if goal != Vector3.INF:
					done = await _leap(space, player.global_position, goal)
					break
				await get_tree().physics_frame
			if done:
				break
		if not done:
			fell.append(k)
	_check(carried > 0.4, "the turning platforms carry her along (%.1f m in a second)" % carried)
	var last: Node3D = floors.back()
	var top := false
	for attempt in 3:
		player.global_position = _on_arm(last)
		player.velocity = Vector3.ZERO
		await _ticks(6)
		var inward: Vector3 = player.global_position - tree.global_transform * Vector3(0.0, tree.to_local(player.global_position).y, 0.0)
		top = await _leap(space, player.global_position, tree.global_transform * Vector3(0.0, 11.7, 0.0) + inward.normalized() * 1.3)
		if top:
			break
	if not top:
		fell.append("top")
	return fell


func _quest_maze(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 8)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var quest: Node = land.quest
	var maze = land.maze
	for word in ["maze", "maze_coins"]:
		Game.extra.erase(word)
	for item in ["magic_yarn", "butterfly_wings"]:
		Game.take_off(item)
		Game.owned.erase(item)
	Game.changed.emit()
	await _hear(space, quest._siiri)
	_check(quest.step() == quest.STEP.SEARCH and Game.bar_selected() == "magic_yarn", "Siiri gives her the magic yarn, and it is in her hand")

	# She cannot get over a hedge, whatever she tries.
	Game.add("jetpack")
	var escapes := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for attempt in 8:
		var cell := rng.randi_range(1, maze.outside - 1)
		var at: Vector3 = maze.place(cell)
		var out: Vector3 = (at - maze.middle * at.dot(maze.middle)).normalized()
		player.place(at, (at + out * 0.1).normalized())
		await _ticks(6)
		for i in 100:
			_steer(space, (at + out * (0.2 if attempt % 2 == 0 else -0.2)).normalized())
			if i % 14 == 2:
				_press("jump")
			if i == 40:
				_press("run")
			if i == 60:
				Input.action_press("jump")
			await get_tree().physics_frame
		Input.action_release("jump")
		_lean(0.0, 0.0)
		await _ticks(30)
		if player.global_position.length() - planet.height(player.global_position.normalized()) > 1.5:
			escapes += 1
	_check(escapes == 0, "she cannot climb the hedges, nor fly over them with the jetpack (%d of 8)" % escapes)
	Game.take_off("jetpack")

	# The yarn rolls ahead and she runs after it, all the way to the heart.
	player.place(maze.gate(), maze.middle)
	Game.bar_index = Game.bar_items().find("magic_yarn")
	Game.changed.emit()
	await _ticks(20)
	var yarn: Node = quest._yarn
	var rolls := 0
	var ticks := 0
	var furthest := 0.0
	Input.action_press("run")
	while maze.cell_at(player.global_position.normalized()) != 0 and ticks < 60 * 120:
		if not yarn._rolling:
			_press("eat")
			await _ticks(5)
			rolls += 1
			if rolls > 12:
				break
		var goal: Vector3 = yarn._at
		furthest = maxf(furthest, planet.arc(player.global_position.normalized(), goal))
		if planet.arc(player.global_position.normalized(), goal) > 0.8:
			_steer(space, goal)
		else:
			_lean(0.0, 0.0)
		await get_tree().physics_frame
		ticks += 1
	Input.action_release("run")
	_lean(0.0, 0.0)
	_check(maze.cell_at(player.global_position.normalized()) == 0, "she follows the yarn to the heart of the maze (%.0f s, %d times △, at most %.0f m behind)" % [ticks / 60.0, rolls, furthest])
	_check(Game.extra.get("maze_coins", []).size() >= 0 and quest._coins.size() > 15, "coins wait in the dead ends (%d)" % quest._coins.size())

	# Lost, with the ball waiting somewhere else: △ starts it again from where she is.
	player.place(maze.gate(), maze.middle)
	await _ticks(10)
	yarn._stop()
	Game.bar_index = Game.bar_items().find("magic_yarn")
	Game.changed.emit()
	_press("eat")
	await _ticks(30)
	var strayed: Vector3 = maze.gate().slerp(maze.middle, 17.0 / planet.arc(maze.gate(), maze.middle)).normalized()
	player.place(maze.place(maze.cell_at(strayed)), maze.middle)
	await _ticks(90)
	var waited: float = planet.arc(player.global_position.normalized(), yarn._at)
	_press("eat")
	await _ticks(4)
	_check(yarn._rolling and waited > 9.0 and planet.arc(player.global_position.normalized(), yarn._at) < 2.0, "when she has lost the yarn, △ brings it back to her (it was %.0f m away)" % waited)

	# Her bike comes into her own passage, also when she stands against a hedge and faces it.
	Game.extra["bike_rides"] = 1
	space.give_bike()
	var behind := 0
	var came := 0
	for attempt in 12:
		var cell := rng.randi_range(1, maze.outside - 1)
		var at: Vector3 = maze.place(cell)
		var out: Vector3 = (at - maze.middle * at.dot(maze.middle)).normalized()
		if attempt % 3 == 2:
			out = out.cross(at).normalized()
		player.place((at + out * 1.8 / planet.ground_radius * (1.0 if attempt % 2 == 0 else -1.0)).normalized(), (at + out * (0.3 if attempt % 2 == 0 else -0.3)).normalized())
		await _ticks(6)
		space.my_bike.put_away()
		space.my_bike.call_here()
		if not space.my_bike.out:
			continue
		came += 1
		if maze.way(maze.cell_at(player.global_position.normalized()), maze.cell_at(space.my_bike.global_position.normalized())).size() > 5:
			behind += 1
		await _ticks(2)
	space.my_bike.put_away()
	_check(came == 12 and behind == 0, "the bike she calls comes into her own passage (%d of 12 came, %d behind a hedge)" % [came, behind])
	player.place(maze.middle, maze.gate())
	await _ticks(10)
	_check(float(land._flower.get_meta("bounce")) < 1.5, "the big flower throws her only a little before she has found Nappi")
	Game.bar_index = Game.bar_items().find("magic_yarn")

	await _hear(space, quest._nappi)
	_check(quest.step() == quest.STEP.FOUND and player.wings.worn(), "she finds Nappi and gets the butterfly wings")
	player.place(maze.middle, maze.gate())
	player.global_position += player.global_position.normalized() * 1.5
	_lean(0.0, 0.0)
	await _ticks(40)
	Input.action_press("jump")
	var top := 0.0
	var landings := 0
	ticks = 0
	while planet.arc(player.global_position.normalized(), planet.plaza_dir) > 27.0 and ticks < 60 * 60:
		_steer(space, land.village(Vector2(0.0, -20.0)))
		if ticks % 70 == 60:
			Input.action_release("jump")
		elif ticks % 70 == 64:
			Input.action_press("jump")
		await get_tree().physics_frame
		ticks += 1
		top = maxf(top, player.wings.height)
		if player.is_on_floor() and player._air_time == 0.0 and ticks % 10 == 0:
			landings += 1
	Input.action_release("jump")
	_lean(0.0, 0.0)
	_check(planet.arc(player.global_position.normalized(), planet.plaza_dir) <= 27.0, "she flies home over the hedges (%.0f s, %.1f m up, %d)" % [ticks / 60.0, top, landings])
	_check(top > 6.0 and top < 40.0, "the big flower throws her high (%.1f m)" % top)
	await _ticks(120)
	_check(planet.arc(quest._nappi.global_position.normalized(), land.village(quest.NAPPI_HOME)) < 1.0, "Nappi is at home too")
	var purse: int = Game.coins
	await _hear(space, quest._siiri)
	_check(quest.step() == quest.STEP.DONE and Game.coins == purse + quest.THANKS, "Siiri thanks her with %d coins" % quest.THANKS)

	# Hide and seek, again and again.
	for round_number in 2:
		await _hear(space, quest._nappi)
		_check(quest._hiding > 0 and maze.cell_at(quest._nappi.global_position.normalized()) == quest._hiding, "Nappi hides in the maze (cell %d)" % quest._hiding)
		_check(Game.bar_selected() == "magic_yarn", "and the yarn is in her hand for finding him")
		purse = Game.coins
		await _hear(space, quest._nappi)
		_check(quest._hiding < 0 and Game.coins == purse + quest.HIDE_PRIZE, "and she finds him again")
	# A coin in a dead end.
	var coin: Dictionary = quest._coins[0]
	var many: int = quest._coins.size()
	purse = Game.coins
	player.place(coin["dir"], maze.middle)
	await _ticks(20)
	_check(quest._coins.size() == many - 1 and Game.coins == purse + quest.COIN_WORTH and quest._taken().has(coin["number"]), "a coin in a dead end is hers, and stays taken")
	_check(land.may_land(land.rocket_home()) and not land.may_land(maze.place(40)) and land.may_land(land.nearest_land(maze.place(200))), "the rocket lands only in the garden")
	_check(land.may_fly(), "and now she may fly here")


## The Christmas lights: dark at first, eight buttons along the path, the giant
## tree, the elf's gifts, the presents, and the ice.
func _quest_winter(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 9)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var quest: Node = land.quest
	await _ticks(30)
	_check(land.level < 0.02 and land.night_tint.x < 0.06 and land._lantern.visible, "the winter planet is dark, and she has a little light")
	player.place(land.round_dir(Vector2(40.0, 0.0)), land.round_dir(Vector2(50.0, 0.0)))
	await _ticks(10)
	_check(quest.pointer_info().is_empty() and quest.way().get("text", "") == "Tiuku", "she may look for Tiuku herself, but the way is known")
	await _hear(space, quest._tiuku)
	_check(quest.step() == quest.STEP.LIGHTS, "Tiuku asks her to put the lights on")
	player.place(land.round_dir(Vector2(40.0, 0.0)), land.round_dir(Vector2(50.0, 0.0)))
	await _ticks(10)
	_check(quest.way().get("text", "") == "Iso nappi", "and then to the next button")
	quest.press(7)
	_check(quest.lit().is_empty() and not land.finished, "the last button does not work before the others")
	player.place(land.round_dir(land.WAY[0]), land.round_dir(land.WAY[1]))
	await _ticks(10)
	Input.action_press("run")
	var ticks := 0
	var stuck := 0
	var pressed := 0
	var sign_ok := 0
	var brightest := 0.0
	for k in range(1, land.WAY.size()):
		var goal: Vector3 = land.round_dir(land.WAY[k])
		var began := ticks
		while planet.arc(player.global_position.normalized(), goal) > 1.4 and ticks - began < 60 * 12:
			_steer(space, goal)
			await get_tree().physics_frame
			ticks += 1
		if ticks - began >= 60 * 12:
			stuck += 1
		var button: int = land.BUTTON_ON_WAY.find(k)
		if button < 0:
			continue
		sign_ok += 1 if quest.next_button() == button else 0
		var at: Vector3 = land.places[button]["dir"]
		began = ticks
		while quest.buttons[button].reach_distance(player.global_position) > player.REACH - 0.3 and ticks - began < 240:
			_steer(space, at)
			await get_tree().physics_frame
			ticks += 1
		_lean(0.0, 0.0)
		_press("interact")
		await _ticks(6)
		pressed += 1 if land.places[button]["lit"] else 0
		await _ticks(40)
		brightest = maxf(brightest, land.level)
	Input.action_release("run")
	_lean(0.0, 0.0)
	_check(stuck == 0, "she can run right round the planet along the path (%.0f s, stuck %d times)" % [ticks / 60.0, stuck])
	_check(pressed == 8 and sign_ok == 8, "and press every button on the way (%d, the sign was right %d times)" % [pressed, sign_ok])
	_check(land.finished and quest.step() == quest.STEP.LIT, "the eighth makes the tree grow")
	await _ticks(60 * 8)
	_check(land._tree.visible and land._tree.scale.is_equal_approx(Vector3.ONE) and land._star.visible, "the giant tree is there with its star (%.0f m)" % land.TREE_HIGH)
	_check(is_equal_approx(land.level, 1.0) and land.night_tint.x > 0.5, "and the whole planet is light (it was at most %.2f before)" % brightest)
	_check(quest._bursts.size() < 14, "fireworks go off")
	var purse: int = Game.coins
	await _hear(space, quest._tiuku)
	_check(quest.step() == quest.STEP.DONE and Game.is_wearing("hat_santa") and Game.is_wearing("necklace_lights") and Game.coins == purse + quest.THANKS, "Tiuku gives her an elf's hat, a string of lights and coins")
	var opened := 0
	for present in quest._gifts:
		var up: Vector3 = present.global_position.normalized()
		var near := false
		if present.number == 5:
			player.place(up, planet.plaza_dir)
			player.global_position = present.global_position + present.global_basis.x * 0.9 + up * 0.3
			await _ticks(30)
			near = present.reach_distance(player.global_position) < player.REACH and player.is_on_floor() and player.global_position.distance_to(up * planet.ground_radius) > 4.0
		else:
			player.place((up + present.global_basis.z * -1.2 / planet.ground_radius).normalized(), up)
			await _ticks(20)
			near = present.reach_distance(player.global_position) < player.REACH
		if near:
			present.interact(player)
			await _ticks(3)
			opened += 1
	_check(opened == 6 and quest.opened().size() == 6, "she can open all six presents (%d)" % opened)
	# Up the ice castle by jumping.
	var castle: Vector3 = land.round_dir(land.CASTLE_AT)
	player.place(land.round_dir(land.CASTLE_AT + Vector2(0.0, -2.6)), castle)
	await _ticks(20)
	var top := 0.0
	for i in 60 * 14:
		_steer(space, land.castle_top().normalized())
		if i % 50 == 5:
			Input.action_press("jump")
		elif i % 50 == 25:
			Input.action_release("jump")
		elif i % 50 == 27:
			Input.action_press("jump")
		elif i % 50 == 45:
			Input.action_release("jump")
		await get_tree().physics_frame
		if player.is_on_floor():
			top = maxf(top, player.global_position.length() - planet.ground_point(castle).length())
	Input.action_release("jump")
	_lean(0.0, 0.0)
	_check(top > 4.0, "she can jump up to the top of the ice castle (%.1f m)" % top)
	# She slides on the ice.
	var slid := []
	for at in [land.LAKE + Vector2(-4.5, -2.0), Vector2(25.0, -9.0)]:
		var from: Vector3 = land.round_dir(at)
		player.place(from, land.round_dir(at + Vector2(6.0, 0.0)))
		await _ticks(10)
		for i in 60:
			_steer(space, land.round_dir(at + Vector2(20.0, 0.0)))
			await get_tree().physics_frame
		_lean(0.0, 0.0)
		var stopped: Vector3 = player.global_position
		await _ticks(50)
		slid.append(player.global_position.distance_to(stopped))
	_check(slid[0] > 1.0 and slid[0] > slid[1] * 3.0, "she slides on the ice (%.1f m, on snow %.1f m)" % slid)
	var mode: int = quest._mode
	quest.buttons[7].interact(player)
	_check(quest._mode != mode, "the button on the square changes the colours")
	_check(not land.may_land(land.square) and land.may_land(land.rocket_home()) and land.push_out(land.square * 50.0).length() > 3.0, "the rocket keeps clear of the tree")


## The bridge railway: up the stairs, into the wagon, round to the other station.
func _quest_train(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 1)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var train: Node3D = land.get_node("BridgeTrain")
	var first: Node3D = land.get_node("Train")
	for which in 2:
		var foot: Vector3 = train.stairs_foot(planet, which)
		var middle: Vector3 = train._station_spot(which, 1.0, -2.35)
		player.place((foot * 1.02 - middle * 0.02).normalized(), middle)
		await _ticks(40)
		_check(player.is_on_floor() and not player.swimming, "station %d: she stands at the foot of the stairs" % (which + 1))
		for i in 60 * 9:
			_steer(space, middle)
			await get_tree().physics_frame
			if planet.arc(player.global_position.normalized(), middle) < 0.8:
				break
		_lean(0.0, 0.0)
		await _ticks(20)
		var high: float = player.global_position.length() - planet.ground_radius
		_check(high > 4.1 and high < 4.7 and player.is_on_floor(), "station %d: the stairs take her up to the platform (%.1f m, %.1f m from its middle)" % [which + 1, high, planet.arc(player.global_position.normalized(), middle)])
	train.jump_to(PI * 0.98)
	train.jump_to(PI)
	player.global_position = train._wagon.global_transform * Vector3(0.0, 0.8, 0.0)
	await _ticks(20)
	_check(train.reach_distance(player.global_position) == 0.0, "she can stand in the wagon up there")
	train.interact(player)
	var ticks := 0
	var lowest := 100.0
	var crossed := 100.0
	while ticks < 60 * 70:
		await get_tree().physics_frame
		ticks += 1
		lowest = minf(lowest, player.global_position.length())
		crossed = minf(crossed, planet.track_distance(train._wagon.global_position.normalized()))
		if train.at_station and train.station == 0:
			break
	_check(train.at_station and train.station == 0 and player.riding, "it takes her round to the other station (%.0f s)" % (ticks / 60.0))
	_check(lowest > planet.ground_radius + 4.0 and crossed < 0.2, "over the first railway, and never down (%.1f m, %.1f m)" % [lowest, crossed])
	train.interact(player)
	await _ticks(20)
	_check(not player.riding, "and she gets up again")
	# The first train drives under the bridge without touching it, and no leg stands on its line.
	player.place(land.village(Vector2(0.0, 5.0)), planet.plaza_dir)
	var blocked := 0
	var seeing := PhysicsRayQueryParameters3D.new()
	seeing.collision_mask = 1
	seeing.exclude = [first._engine._solid_body.get_rid(), first._wagon._solid_body.get_rid()]
	for k in 720:
		var angle := TAU * k / 720.0
		for aside: float in [-0.75, 0.0, 0.75]:
			var dir: Vector3 = first._spot(angle, aside)
			seeing.from = dir * 40.5
			seeing.to = dir * 42.6
			var hit: Dictionary = land.get_world_3d().direct_space_state.intersect_ray(seeing)
			if not hit.is_empty():
				blocked += 1
	_check(blocked == 0, "nothing stands on the first railway (%d)" % blocked)


## Every window with only the controller: from the pause menu to each of them and
## back to the same picture, and the arrows reach everything there is to press.
func _test_windows(hud: Node) -> void:
	var view := hud.get_viewport()
	for thing in ["rod", "lure_fly", "lure_spoon", "jacket_rain", "scarf_red"]:
		Game.add(thing)
	Game.add("fish", 3)
	Game.add("trout")
	Game.coins = 40
	await _pad(JOY_BUTTON_START)
	_check(hud._window_kind == "pause" and view.gui_get_focus_owner() != null, "Options opens the pause menu, with something chosen")
	_check(_out_of_reach(hud) == "", "the arrows reach every button of the pause menu%s" % _out_of_reach(hud))
	await _pad(JOY_BUTTON_DPAD_DOWN)
	for kind: String in ["book", "lures", "graphics", "keys"]:
		var picture: Button = view.gui_get_focus_owner()
		var named := picture.text
		await _pad(JOY_BUTTON_A)
		_check(hud._window_kind == kind and view.gui_get_focus_owner() != null, "%s opens from the pause menu, with something chosen" % named)
		_check(_out_of_reach(hud) == "", "the arrows reach everything in it%s" % _out_of_reach(hud))
		if kind == "keys":
			var page: int = hud._tab
			await _pad(JOY_BUTTON_RIGHT_SHOULDER)
			await _pad(JOY_BUTTON_DPAD_RIGHT)
			_check(hud._tab == page + 2, "R1 and the arrow turn the pages of the buttons")
			page = hud._tab
			for far: float in [0.3, 0.6, 0.8, 1.0, 1.0, 0.9, 0.4, 0.0]:
				var push := InputEventJoypadMotion.new()
				push.axis = JOY_AXIS_LEFT_X
				push.axis_value = far
				Input.parse_input_event(push)
				await _ticks(1)
			_check(hud._tab == (page + 1) % hud._menu.PAGES.size(), "one push of the stick turns one page")
		await _pad(JOY_BUTTON_B)
		var back: Button = view.gui_get_focus_owner()
		_check(hud._window_kind == "pause" and back != null and back.text == named, "○ comes back to the same picture")
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_B)
	_check(hud._window == null and not get_tree().paused, "and ○ once more to the game")
	for kind: String in ["kiosk", "goods", "clothes", "wardrobe"]:
		Game.shop_requested.emit(kind)
		await _ticks(5)
		_check(hud._window_kind == "shop" and _out_of_reach(hud) == "", "the arrows reach everything: %s%s" % [kind, _out_of_reach(hud)])
		await _pad(JOY_BUTTON_B)
		_check(hud._window == null, "and ○ closes it")
	Game.counts.clear()
	Game.add("candy", 2)
	Game.add("fish", 3)
	while Game.bar_selected() != "candy":
		Game.bar_step(1)
	Game.coins = 40
	Game.shop_requested.emit("kiosk")
	await _ticks(5)
	await _type_key(KEY_E, 101)
	await _ticks(2)
	_check(Game.count("candy") == 3 and Game.coins < 40, "E buys the chosen thing, as the button with □ says")
	for tile: Button in hud._shelves.tiles:
		if tile.also_do.is_valid():
			tile.grab_focus()
	await _pad(JOY_BUTTON_Y)
	_check(Game.count("fish") == 0 and Game.count("candy") == 3, "△ sells all the fish, and eats nothing from her bag")
	await _pad(JOY_BUTTON_B)
	Game.owned.clear()
	Game.counts.clear()
	Game.coins = 0


## What in the open window cannot be reached with the arrows from the thing that is chosen now.
func _out_of_reach(hud: Node) -> String:
	var found: Array[Control] = [hud.get_viewport().gui_get_focus_owner()]
	if found[0] == null:
		return ": nothing is chosen"
	var at := 0
	while at < found.size():
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var next := found[at].find_valid_focus_neighbor(side)
			if next != null and not found.has(next):
				found.append(next)
		at += 1
	var missed := ""
	for button: Button in hud._window.find_children("*", "Button", true, false):
		if button.focus_mode == Control.FOCUS_ALL and button.is_visible_in_tree() and not button.disabled and not found.has(button):
			missed += ", " + (button.text if button.text != "" else str(button.get("does")))
	return missed


## Every hidden thing on every planet can be reached on foot.
func _test_secrets(space: Node) -> void:
	var player: CharacterBody3D = space.player
	for number in range(1, space.lands.size() + 1):
		await _visit(space, number)
		var land: Node = space.here
		if land.secrets == null:
			_check(false, "%s has hidden things" % land.title)
			continue
		Game.extra.erase("secrets")
		var got := 0
		for thing in land.secrets._hidden:
			var node: Node3D = thing["node"]
			var up := node.global_position.normalized()
			var near := false
			for turn in 8:
				var side: Vector3 = land.planet.upright_basis(up, land.planet.plaza_dir).x.rotated(up, turn * TAU / 8.0)
				player.place((up + side * 1.4 / land.planet.ground_radius).normalized(), up)
				await _ticks(12)
				if not player.swimming and land.secrets.reach_distance(player.global_position) < player.REACH:
					near = true
					break
			if near:
				var before: int = land.secrets.score().x
				land.secrets.interact(player)
				await _ticks(5)
				if land.secrets.score().x > before:
					got += 1
					continue
			print("  note  %s: '%s' cannot be reached" % [land.title, thing["id"]])
		_check(got == land.secrets._hidden.size() and got >= 5, "%s: all %d hidden things can be found" % [land.title, got])


## The shops' pages, the house on every planet, the sledding ring, and the sea
## with its boats.
func _selftest_lands(world: Node) -> void:
	var space: Node = world.space
	var player: CharacterBody3D = space.player
	var items: GDScript = Game.Items
	Game.effects.clear()

	# (What hangs in the vaatehuone: tests/koti.gd. The fitting booth and the racks of the shop: tests/talot.gd.)

	# In the shops: L1 / R1 keep the focus on the rack they go to, and selling
	# the last fish of a kind does not move her on to the next kind.
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	Game.shop_requested.emit("clothes")
	await _ticks(5)
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_X)
	_check(hud._tab == 1 and hud._window != null, "R1 and then □ stays on the rack she went to (%d)" % hud._tab)
	hud.close_window()
	await _ticks(5)
	Game.counts.clear()
	Game.add("fish", 2)
	Game.add("trout", 1)
	Game.shop_requested.emit("kiosk")
	await _ticks(5)
	for button in hud._buttons:
		if button.does == "Myy":
			button.grab_focus()
			break
	for i in 3:
		await _pad(JOY_BUTTON_A)
	_check(Game.count("fish") == 0 and Game.count("trout") == 1, "tapping on after the last perch is sold does not sell the trout")
	hud.close_window()
	await _ticks(5)
	Game.owned.clear()
	Game.coins = 60
	Game.shop_requested.emit("goods")
	await _ticks(5)
	for i in 3:
		await _pad(JOY_BUTTON_A)
	_check(Game.has("rod") and not Game.has("rod_good"), "tapping on after buying the first thing does not buy the next")
	if hud._window != null:
		hud.close_window()
	await _ticks(5)

	# The lures: none at first, then one to put on and take off again.
	Game.owned.clear()
	Game.extra.erase("lure")
	Game.add("rod")
	Game.add("lure_fly")
	Game.add("lure_spoon")
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(hud._window_kind == "lures" and get_tree().paused, "the up arrow opens the lures, and the game waits")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_A)
	_check(Game.lure() != "", "the last lure of the list goes on her line (%s)" % Game.lure())
	var none: Button = hud._buttons[0]
	_check(none.does == "Ota pois" and not none.disabled and hud._window_kind == "lures", "then there is a button to take it off")
	none.grab_focus()
	await _pad(JOY_BUTTON_A)
	_check(Game.lure() == "", "and that takes every lure off")
	await _pad(JOY_BUTTON_A)
	_check(hud._window == null and not get_tree().paused, "one more press closes the window, and the game goes on")
	Game.owned.clear()

	# The graphics menu: every look, then the pixels, and what she chose stays.
	var looks: Node = hud.get_parent().looks
	hud.open_graphics()
	await _ticks(3)
	_check(hud._window_kind == "graphics" and get_tree().paused, "the graphics menu opens, and the game waits")
	_check(looks.look_name == "book" and hud.get_viewport().gui_get_focus_owner() == hud._buttons[0], "it starts from the look in use, the picture book")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	_check(looks.look_name == "plain" and looks._picture.material == null and not looks._brush.visible, "the controller picks the next look (%s)" % looks.look_name)
	for button in hud._buttons.slice(0, looks.LOOKS.size()):
		button.pressed.emit()
		await _ticks(2)
		_check(button.button_pressed and looks.LOOKS[looks.look_name]["title"] == button.text and looks.pixels == looks._suits(looks.look_name), "%s is chosen, with the pixels that suit it" % button.text)
	for button in hud._buttons.slice(looks.LOOKS.size(), -1):
		button.pressed.emit()
		await _ticks(2)
		_check(looks.PIXELS[looks.pixels][0] == button.text and looks.look_name == "glow", "pixels: %s, %d rows" % [button.text, looks._world.size.y])
	hud._buttons[0].pressed.emit()
	_check(looks.look_name == "book" and looks._picture.material != null and looks._brush.visible, "the picture book comes back")
	hud.close_window()
	await _ticks(5)
	_check(hud._window == null and not get_tree().paused, "closing it lets the game go on")

	await _test_windows(hud)
	await _quest_music(space)

	# The same home behind the door of every planet.
	var room: Node3D = space.room
	for number in [1, 2, 3, 4]:
		await _visit(space, number)
		var land: Node = space.here
		var house: Node3D = land.house
		var door: Node3D = null
		for node in get_tree().get_nodes_in_group("interactable"):
			if house.is_ancestor_of(node):
				door = node
		player.place(house.way_out(), house.global_position.normalized())
		await _ticks(30)
		_check(player.is_on_floor() and door.reach_distance(player.global_position) < player.REACH,
				"%s: she can stand at the door of her house" % land.title)
		# Walking straight at the door must take her onto the porch, not get her stuck.
		Input.action_press("move_forward")
		await _ticks(70)
		Input.action_release("move_forward")
		_check(Game._prompt == door.prompt(), "%s: at the door she is offered to go in (%s)" % [land.title, Game._prompt])
		door.interact(player)
		await _ticks(60)
		_check(player.indoors and player.is_on_floor() and room._room.visible, "%s: the door takes her into her home" % land.title)
		room.go(false)
		await _ticks(60)
		_check(not player.indoors and player.is_on_floor() and player.planet == land.planet
				and player.global_position.distance_to(house.global_position) < 8.0, "%s: and back out on the same planet" % land.title)

	await _selftest_sled(space)
	await _selftest_sea(space)
	await _visit(space, 1)


## The endless sledding hill.
func _selftest_sled(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 3)
	var land: Node = space.here
	var sled: Node3D = land.sled
	var station: Vector3 = sled.global_position
	player.place((station.normalized() + sled.global_basis.x.normalized() * 1.7 / 40.0).normalized(), station.normalized())
	await _ticks(20)
	_check(Game._prompt == "[E]  Laske mäkeä!", "at the station she is offered to go sledding (%s)" % Game._prompt)
	Game.coins = 0
	sled.interact(player)
	_check(player.riding and player.girl.visible and space.sled == sled, "she sits in the sled")
	await _ticks(int(60 * sled.UP_TIME) + 20)
	_check(sled.mode == sled.Mode.SLEDDING, "the balloon takes her up to the ring")
	# A lap without touching anything, watching that she stays on the snow.
	var slow := 100.0
	var fast := 0.0
	var off := 0.0
	var flown := 0.0
	var below := 0.0
	var nearest := 1000.0
	var ticks := 0
	var last: Vector3 = player.global_position
	var jump := 0.0
	while sled.rounds < 1 and ticks < 60 * 80:
		await get_tree().physics_frame
		ticks += 1
		slow = minf(slow, sled.speed())
		fast = maxf(fast, sled.speed())
		off = maxf(off, absf(sled._aside))
		flown = maxf(flown, sled._air)
		below = minf(below, sled._lift - land.ring_height(sled._angle, sled._aside))
		nearest = minf(nearest, space.rig.camera.global_position.length())
		jump = maxf(jump, player.global_position.distance_to(last))
		last = player.global_position
	_check(sled.rounds == 1, "left alone the sled goes all the way round (%.0f s)" % (ticks / 60.0))
	_check(slow >= sled.SLOWEST - 0.1 and fast > 17.0, "it never stops, and is fast downhill (%.0f to %.0f m/s)" % [slow, fast])
	_check(flown > 0.3 and flown < 3.0, "it flies a little over the tops of the hills (%.1f s)" % flown)
	_check(below > -0.05 and jump < 1.2, "it never sinks into the snow or leaps (%.2f m)" % jump)
	_check(nearest > 45.0, "the camera never comes near the ground of the planet")
	# Full speed and hard to one side for a lap: the bank keeps her on.
	Input.action_press("move_right")
	Input.action_press("run")
	var seen := 0
	ticks = 0
	while sled.rounds < 2 and ticks < 60 * 60:
		await get_tree().physics_frame
		ticks += 1
		off = maxf(off, absf(sled._aside))
		seen = maxi(seen, sled.stars)
	Input.action_release("move_right")
	Input.action_release("run")
	_check(sled.rounds == 2 and off <= land.TRACK_HALF + 0.01, "she cannot fall off the side")
	# Steering at the next star all the time collects stars, and stars are coins.
	Game.coins = 0
	ticks = 0
	while sled.rounds < 3 and ticks < 60 * 60:
		var goal: Dictionary = {}
		var best := 1000.0
		for star in sled.hill.stars:
			var away: float = sled.hill._ahead(sled._angle, star["angle"])
			if not star["gone"] and star["lift"] < 1.0 and away > 1.0 and away < best:
				best = away
				goal = star
		var side: float = 0.0 if goal.is_empty() else goal["aside"] - sled._aside
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(side) > 0.3:
			Input.action_press("move_right" if side > 0.0 else "move_left")
		await get_tree().physics_frame
		ticks += 1
		seen = maxi(seen, sled.stars)
	Input.action_release("move_left")
	Input.action_release("move_right")
	_check(seen > 8 and Game.coins >= 3, "steering at the stars collects them (%d stars, %d coins)" % [seen, Game.coins])
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	await _ticks(12)
	_check(sled.in_air(), "she can jump with the sled")
	await _ticks(90)
	# Down again with the balloon, tapping □ all the way and after it.
	Input.action_press("interact")
	await _ticks(2)
	Input.action_release("interact")
	_check(sled.mode == sled.Mode.GOING_DOWN, "□ calls the balloon")
	var lowest := 1000.0
	for i in 60 * 10:
		if i % 12 == 0:
			Input.action_press("interact")
		elif i % 12 == 6:
			Input.action_release("interact")
		await get_tree().physics_frame
		if player.riding:
			lowest = minf(lowest, player.global_position.length())
		if not player.riding:
			break
	for i in 60:
		if i % 12 == 0:
			Input.action_press("interact")
		elif i % 12 == 6:
			Input.action_release("interact")
		await get_tree().physics_frame
	Input.action_release("interact")
	_check(not player.riding and player.is_on_floor() and player.girl.visible and space.sled == null
			and player.global_position.distance_to(station) < 6.0, "it takes her back to the station")
	_check(lowest > 39.5, "without going through the ground")
	_check(absf(space.rig._arm.spring_length - space.rig.distance) < 1.5, "and the camera comes back to her")
	var from := player.global_position
	Input.action_press("move_back")
	await _ticks(60)
	Input.action_release("move_back")
	_check(player.global_position.distance_to(from) > 1.5, "she can walk away from the sled")


## The sea of the water planet: boats, cats in boats, and sea fish.
func _selftest_sea(space: Node) -> void:
	var player: CharacterBody3D = space.player
	await _visit(space, 4)
	var land: Node = space.here
	var planet: Node3D = land.planet
	var fishing: Node = space.fishing
	_check(fishing.planet == planet and planet.water_kind(-planet.island_dir) == "sea", "the water planet has a sea")
	# Out along the jetty, on foot.
	player.place(land.village(Vector2(0.0, 13.5)), land.village(Vector2(0.0, 24.0)))
	await _ticks(20)
	Input.action_press("move_forward")
	await _ticks(150)
	Input.action_release("move_forward")
	await _ticks(20)
	_check(not player.swimming and player.is_on_floor() and planet.bank_distance(player.global_position.normalized()) < -3.0,
			"she can walk out along the jetty (%.1f m out, at height %.2f)" % [
			-planet.bank_distance(player.global_position.normalized()), player.global_position.length()])
	var offers := {}
	for number in land.boats.size():
		var boat: Node3D = land.boats[number]
		var near := 1000.0
		for k in 20:
			var spot: Vector3 = land.village(Vector2(0.0, land.JETTY_FROM + k * 0.5)) * 40.2
			near = minf(near, boat.reach_distance(spot))
		if near < player.REACH:
			offers[number] = true
	_check(offers.size() == 3, "all three boats can be boarded from the jetty (%d)" % offers.size())

	# Tapping □ again and again at the jetty: she gets into the boat and stays there.
	player.place(land.village(Vector2(0.4, 20.6)), land.village(Vector2(3.0, 20.6)))
	await _ticks(20)
	_check(Game._prompt == "[E]  Hyppää veneeseen", "on the jetty she is offered to get into a boat (%s)" % Game._prompt)
	for i in 5:
		Input.action_press("interact")
		await _ticks(6)
		Input.action_release("interact")
		await _ticks(6)
	_check(player.boat == land.boats[0], "tapping □ again and again gets her into it, not in and out")
	await _ticks(60)
	# From one boat straight into the next one.
	land.boats[1].interact(player)
	await _ticks(10)
	_check(player.boat == land.boats[1] and not land.boats[0].is_ridden()
			and get_tree().root.find_child("Hud", true, false)._guides["boat"].visible, "from one boat into another the guide stays")
	player.place(land.rocket_home(), planet.plaza_dir)
	await _ticks(10)
	_check(not get_tree().root.find_child("Hud", true, false)._guides["boat"].visible, "and goes away when she is out of it")

	# Each boat goes where she steers, and never over the island, the jetty or another boat.
	Game.owned.clear()
	Game.add("rod")
	for number in land.boats.size():
		var boat: Node3D = land.boats[number]
		boat.interact(player)
		_check(player.riding and player.boat == boat, "boat %d: she sits in it" % (number + 1))
		var began: Vector3 = boat.dir
		var dry := 100.0
		var close := 100.0
		var furthest := 0.0
		for leg in 4:
			Input.action_press(["move_forward", "move_left", "move_back", "move_right"][(leg + number) % 4])
			Input.action_press("run")
			for i in 60 * 6:
				await get_tree().physics_frame
				dry = minf(dry, -planet.bank_distance(boat.dir))
				furthest = maxf(furthest, planet.arc(began, boat.dir))
				for other in land.cat_boats:
					close = minf(close, planet.arc(other.dir, boat.dir))
				for thing in land.obstacles:
					close = minf(close, planet.arc(thing[0], boat.dir) - float(thing[1]))
			for action in ["move_forward", "move_left", "move_back", "move_right", "run"]:
				Input.action_release(action)
		_check(furthest > 20.0, "boat %d: sails out to sea (%.0f m)" % [number + 1, furthest])
		_check(dry > 2.0 and close > 1.0, "boat %d: keeps clear of the island and the other boats (%.1f, %.1f m)" % [number + 1, dry, close])
		_check(space.rig.camera.global_position.length() > 40.0, "boat %d: the camera stays above the water" % (number + 1))
		# Round to the far side by force, to fish in the open sea.
		boat.dir = land.at_sea(150.0 + 40.0 * number, 60.0)
		await _ticks(60)
		_check(Game._prompt == "[E]  Kalasta", "boat %d: out at sea she is offered to fish (%s)" % [number + 1, Game._prompt])
		fishing.start()
		await _ticks(60)
		_check(fishing.state == fishing.State.WAIT, "boat %d: the float lands on the sea" % (number + 1))
		_check(planet.water_kind(fishing._target.normalized()) == "sea", "boat %d: in sea water" % (number + 1))
		fishing._wait = 0.0
		await _ticks(10)
		fishing.press()
		await _ticks(5)
		var kind: String = fishing._species
		_check(items_of_sea().has(kind), "boat %d: a sea fish bites (%s)" % [number + 1, kind])
		await _land_fish(fishing)
		await _ticks(90)
		_check(Game.count(kind) > 0 and player.boat == boat, "boat %d: and she lands it in the boat" % (number + 1))
		# Ashore again.
		boat.dir = land.at_sea(60.0 + 60.0 * number, land.SHORE + 1.0)
		await _ticks(20)
		_check(Game._prompt == "[E]  Nouse maihin", "boat %d: by the beach she is offered to step ashore (%s)" % [number + 1, Game._prompt])
		Input.action_press("interact")
		await _ticks(2)
		Input.action_release("interact")
		await _ticks(60)
		_check(not player.riding and player.boat == null and player.is_on_floor() and not player.swimming, "boat %d: and stands on the beach" % (number + 1))

	# Over the side, and back in from the water.
	var boat: Node3D = land.boats[0]
	boat.dir = land.at_sea(200.0, 45.0)
	boat.interact(player)
	await _ticks(20)
	var seat_height: float = player.global_position.length()
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	var hop := 0.0
	for i in 90:
		await get_tree().physics_frame
		hop = maxf(hop, player.global_position.length() - seat_height)
	_check(hop > 0.5, "she hops up out of the boat (%.1f m)" % hop)
	# A magic banana at sea: the copies swim, where they can be seen.
	Game.add("banana")
	player._use_item("banana")
	await _ticks(60)
	var swimmers := 0
	for node in space.get_children():
		if node.get_script() == player.Clone and node.global_position.length() > planet.water_level - 0.6:
			swimmers += 1
	_check(swimmers == player.COPIES, "magic copies made at sea swim on the water (%d)" % swimmers)
	for i in 60 * 3:
		_look_up(space)
		await get_tree().physics_frame
	_check(space.rig.camera.global_position.length() > planet.water_level, "the camera stays above the water while she swims")
	_check(player.swimming and not player.riding, "she can jump into the sea")
	_check(boat.reach_distance(player.global_position) < player.REACH, "and reach the boat from the water (%.1f m)" % boat.reach_distance(player.global_position))
	boat.interact(player)
	await _ticks(10)
	_check(player.boat == boat and not player.swimming, "and climb back in")

	# The cats at sea.
	var friend: Node3D = land.cat_boats[0]
	boat.dir = (friend.dir + friend.dir.cross(Vector3.UP).normalized() * 3.0 / 40.0).normalized()
	await _ticks(30)
	_check(Game._prompt == "[E]  Moikkaa kissaa", "beside a cat's boat she is offered to say hello (%s)" % Game._prompt)
	var had: int = Game.count("herring")
	friend.interact(player)
	friend.interact(player)
	_check(Game.count("herring") == had + 1, "the cat gives her a fish, once")
	var first: Vector3 = land.cat_boats[4].dir
	await _ticks(120)
	_check(planet.arc(first, land.cat_boats[4].dir) > 1.0, "some of the cats sail round the island")

	# A boat left behind finds its own way home.
	player.place(land.rocket_home(), planet.plaza_dir)
	await _ticks(10)
	boat.dir = land.at_sea(200.0, 80.0)
	boat._alone = boat.LEFT_TIME
	await _ticks(10)
	_check(planet.arc(boat.dir, boat.mooring) < 0.5, "a boat left far away comes back to the jetty")
	# Swimming far out: she is never lost, as the rocket is marked and boats come home.
	_check(not space.lands[3].nearest_land(-planet.island_dir).is_equal_approx(-planet.island_dir), "the rocket lands on the island, not in the sea")


## Looks up as far as it goes, as with the stick held.
func _look_up(_space: Node) -> void:
	Controls._look.y -= 0.05


func items_of_sea() -> Array:
	var kinds := []
	for id in Game.Items.FISH:
		if Game.Items.FISH[id]["waters"].has("sea"):
			kinds.append(id)
	return kinds


## Clicks through a conversation until its box closes.
func _finish_talk(hud: Node) -> void:
	await _ticks(2)
	var guard := 0
	while hud._talk_box.visible and guard < 30:
		hud._next_line()
		guard += 1
		await _ticks(1)
	await _ticks(2)


## A thing for soft darts to hit, for the self-test.
class TestTarget extends Node3D:
	var hits := 0
	var radius := 0.3

	func _ready() -> void:
		add_to_group("dart_target")

	func can_be_hit() -> bool:
		return true

	func hit_by_dart(_point: Vector3) -> void:
		hits += 1


## Puts one of the things on the screen there, to take a picture of it.
func _show_ui(hud: Node, what: String) -> void:
	match what.get_slice(":", 0):
		"talk":
			hud.say("Mirri", ["Hei! Olen Mirri. Osaatko kalastaa?"])
		"long":
			hud.say("Professori Viiksi", ["Tämä on oikein pitkä juttu raketista, kuusta ja kaikista niistä kaloista, joita sinä olet pyytänyt lammesta tänään."])
		"toast":
			hud.show_toast("Kolikot eivät riitä. Myy kaloja kioskille!")
		"big":
			hud.show_big("NYT!")
		"race", "hurry":
			hud.show_race("Aika 8   ·   Renkaat 5/12", what == "hurry")
		"counters":
			Game.coins += 5
			Game.add("fish", 1)
		"bar":
			Game.bar_step(1)
		"keys":
			hud.open_keys()
			hud._menu.show_keys(int(what.get_slice(":", 1)) if ":" in what else 0)
		_:
			hud.show_guide(what)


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
	var radius: float = planet.ground_radius

	# Standing and walking.
	await _ticks(40)
	_check(player.is_on_floor(), "she stands on the ground at the start")
	_check(absf(player.global_position.length() - radius) < 0.4, "she is at ground height at the start")
	_check(world.day > 0.95, "it is day in the village (day = %.2f)" % world.day)
	_check_first_view(world)
	Input.action_press("move_forward")
	await _ticks(100)
	Input.action_release("move_forward")
	_check(Game._prompt.to_lower().contains("raket"), "holding forward from there leads to the rocket (%s)" % Game._prompt.to_lower())
	Game.add("rod")
	_check(world.hello() == "Tervetuloa takaisin!", "with a rod she is welcomed back")
	Game.owned.clear()
	# From the middle of the town to the shops.
	player.place(world.village(world.SPAWN), world.village(world.GOODS_AT))
	await _ticks(20)
	var from := player.global_position
	Input.action_press("move_forward")
	await _ticks(60)
	var walked := from.distance_to(player.global_position)
	_check(walked > 3.2 and walked < 4.5, "walking for one second covers about 4 m (%.2f)" % walked)
	for i in 60 * 6:
		await get_tree().physics_frame
		if world.shops["goods"].reach_distance(player.global_position) < player.REACH * 0.7:
			break
	Input.action_release("move_forward")
	var to_counter: float = world.shops["goods"].reach_distance(player.global_position)
	_check(to_counter < player.REACH,
			"holding forward from the middle of the town leads to the goods shop counter (%.2f m)" % to_counter)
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
	_args["look"] = "30,-107"  # (puisto: she starts north of the park, which has a hedge now)
	_go(world, "30,-47")
	await _ticks(20)
	var highest := -100.0
	var lowest := 100.0
	var travelled := 0.0
	var lost_footing := 0
	var rounds := 0
	var lap := [true]
	var hopped := -100  # when she last had to hop over something, until she stands again
	var last := player.global_position
	Input.action_press("move_forward")
	Input.action_press("run")
	for i in 60 * 42:
		await get_tree().physics_frame
		var here := player.global_position
		var above: float = here.length() - planet.height(here.normalized())
		# Over water she may swim or bounce on a lily leaf; only dry land counts.
		# (And while she hops over something on purpose, nothing does.)
		if player.is_on_floor() and i > hopped + 20:
			hopped = -100
		if planet.bank_distance(here.normalized()) > 1.5 and hopped < 0:
			highest = maxf(highest, above)
		lowest = minf(lowest, above)
		travelled += here.distance_to(last)
		# (kyla: a tree of the woods may stand just in her way: she goes round it, as a child would)
		# (or a house, like the observatory: then she needs a few steps to the side)
		if here.distance_to(last) < 0.02 and i > 60 and not Input.is_action_pressed("move_left"):
			rounds += 1
			Input.action_press("move_left")
			Input.action_press("jump")  # (it may be a fallen log)
			hopped = i
			if rounds % 3 == 0:
				Input.action_release("move_forward")
			get_tree().create_timer(0.3 if rounds % 3 != 0 else 1.1).timeout.connect(func() -> void:
				Input.action_release("move_left")
				Input.action_release("jump")
				if lap[0]:
					Input.action_press("move_forward"))
		last = here
		if not player.is_on_floor() and not player.swimming and hopped < 0:
			lost_footing += 1
	lap[0] = false
	Input.action_release("move_left")
	Input.action_release("move_forward")
	Input.action_release("run")
	_check(travelled > 2.0 * PI * radius * 0.8, "she runs most of the way round the planet (%.0f m; at last %.1f m east and %.1f m south, %s)" % [travelled,
			player.global_position.dot(planet.plaza_east), player.global_position.dot(planet.plaza_south), "by day" if player.global_position.dot(planet.plaza_dir) > 0.0 else "on the night side"])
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

	# The two fish of the story cannot get away: the bite waits for her.
	fishing.interact(player)
	await _ticks(60)
	fishing._wait = 0.0
	await _ticks(60 * 3)
	_check(fishing.state == fishing.State.BITE, "in the story a bite waits until she pulls")
	fishing.stop()
	await _ticks(20)
	# After the story a missed bite is not a failure: she simply waits for the next one.
	Game.extra["rocket_fixed"] = true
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
	await _put_fish_away(fishing)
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
	# A big rare fish wiggles free if she holds on through its thrashing... (Now and then it is too tired to: three tries.)
	var escaped := false
	for attempt in 3:
		fishing.interact(player)
		await _ticks(60)
		fishing._wait = 0.0
		await _ticks(10)
		fishing._species = "pike"
		fishing.press()
		await _ticks(2)
		Input.action_press("interact")
		for i in 60 * 20:
			await get_tree().physics_frame
			if fishing.state != fishing.State.FIGHT:
				break
		escaped = fishing.state == fishing.State.WAIT
		Input.action_release("interact")
		if escaped:
			break
		await _ticks(60)
		await _put_fish_away(fishing)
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
	Game.extra.erase("rocket_fixed")
	Game.extra.erase("fisher")
	Game.extra.erase("bag_cm")  # (a fish without a size, as it was given to her)
	Game.counts.clear()
	Game.counts["fish"] = 1

	# Fish depend on the water: taimen in the river, lahna in the lake, hohtokala at night.
	fishing._target = world.village(world.MAIN_RIVER[2]) * planet.water_level
	_check(planet.water_kind(fishing._target.normalized()) == "river", "the river is river water")
	var seen := {}
	for i in 300:
		seen[fishing._pick_fish()] = true
	_check(seen.has("trout") and not seen.has("bream") and not seen.has("glowfish"), "river fish bite in the river")
	fishing._target = world.village(world.DAY_WATERS[0][0]) * planet.water_level
	seen.clear()
	for i in 300:
		seen[fishing._pick_fish()] = true
	_check(planet.water_kind(fishing._target.normalized()) == "lake" and seen.has("bream"), "lahna bites in the lake")
	fishing._target = world.night(world.NIGHT_WATERS[0][0]) * planet.water_level
	seen.clear()
	for i in 300:
		seen[fishing._pick_fish()] = true
	_check(seen.has("glowfish") and not seen.has("roach"), "hohtokala bites in night water")
	# A lure brings its fish more often.
	fishing._target = world.village(world.DAY_WATERS[0][0]) * planet.water_level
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
	var float_feet: float = planet.water_level - player.FLOAT_DEPTH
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
	for i in 90:
		await get_tree().physics_frame
		if i == 40:
			Input.action_release("jump")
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
	_args["look"] = "%f,%f" % [world.DAY_CAMPFIRE_AT.x, world.DAY_CAMPFIRE_AT.y]
	_go(world, "%f,%f" % [world.DAY_CAMPFIRE_AT.x - 1.8, world.DAY_CAMPFIRE_AT.y - 0.9])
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
		await _ticks(8)
		Input.action_release("jump")
		await _ticks(3)
		Input.action_release("move_forward")
		await _ticks(30)
		_check(train._in_wagon(), "she can jump into the %s wagon from beside it (ended at %s)" % [
				"moving" if moving else "standing", str(wagon.to_local(player.global_position))])

	if _args.get("selftest", "") == "first":
		_report()
		return
	await _selftest_round_three(world)
	await _test_moves(world)
	await _test_calls(world.space)

	await _selftest_story(world)

	await _selftest_flight(world)
	await _selftest_lands(world)
	await _selftest_quests(world.space)
	_report()


## Says how the tests went, and quits.
func _report() -> void:
	# Who has said something that has no recording in the folder voices?
	for line in load("res://scripts/voices.gd").silent:
		print("  note  not read aloud: " + String(line).replace("\n", " / "))
	if _fails.is_empty():
		print("SELFTEST PASS  (%d checks)" % _checks)
	else:
		print("SELFTEST FAIL  (%d of %d checks failed)" % [_fails.size(), _checks])
	get_tree().quit(0 if _fails.is_empty() else 1)
