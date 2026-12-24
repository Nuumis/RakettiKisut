extends RefCounted
## Tests and studio pictures of the hero (girl.gd, look.gd, outfit.gd).
##
## For the studio (--make=res://scripts/tests/sankari.gd:NAME --with=word,word):
##   kid     one child: words like kind:boy, hair:curls, skin:night, own:dungarees, and wear:ITEM, wear:ITEM
##   turns   the same child four times, big (with --row --turn=0 --near)
##   doing   the same child doing all kinds of things (with --row --across=6 --turn=140)
##   all     every choice of one thing side by side: all --with=hair,girl
##   heads   some hair styles from three sides
##   shapes  every shape of clothes for one part of the body: shapes --with=shirt
##   one     one shape of clothes from four sides: one --with=jacket,collar
##   starts  the six ready children to begin from: starts --with=boy
##   reacts  what react() can do: reacts --with=boy,tail:fox --frames=4 --every=0.35
##   many    children side by side, each in things from clothes.gd: many --with=girl,shirt_cat+legs_skirt,dress_gown
##           (the first word is the child: boy+hair:afro+skin:oak)
##   worn    a child in every shape for one part of the body: worn --with=jacket,boy
##   skirts  every shape that has a skirt, while she does one thing: skirts --with=bike
##   motifs  all the small pictures and patterns that can be on clothes

const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")
const Outfit := preload("res://scripts/outfit.gd")
const HeroBody := preload("res://scripts/hero_body.gd")


static func kid(a := "", b := "", c := "", d := "", e := "", f := "", g := "") -> Node3D:
	return _made([a, b, c, d, e, f, g])


static func _made(words: Array) -> Node3D:
	var look := {}
	var wearing := {}
	var girl := Girl.new()
	for word: String in words:
		var pair := word.split(":")
		if Look.KINDS.has(word):
			look["kind"] = word
		if pair.size() < 2:
			continue
		if pair[0] == "wear":
			wearing[Look.Items.ITEMS[pair[1]]["wear"]] = pair[1]
		elif pair[0] == "only":
			# Only the head, to look at it closely.
			girl.ready.connect(func() -> void:
				girl._skin.visible = false
				girl._body.position.y -= 0.5
				girl.set_process(false)
				for piece: Node3D in girl.outfit_pieces:
					piece.visible = piece.get_parent() == girl._head
				for rod: Node3D in [girl._rod_back, girl._rod_hand]:
					for part: Node3D in rod.get_children():
						part.visible = false)
		elif pair[0] == "hold":
			girl.ready.connect(func() -> void: girl.hold_item(pair[1]))
		else:
			look[pair[0]] = pair[1]
	girl.look = Look.of(look)
	girl._dressed = wearing
	# (The long rod on her back would make the pictures small.)
	girl.ready.connect(func() -> void:
		for rod: Node3D in [girl._rod_back, girl._rod_hand]:
			rod.scale = Vector3.ONE * 0.01)
	return girl


## The same child four times, big: from in front, half from the side, from the side and from behind (--row --turn=0).
static func turns(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Dictionary:
	var row := {}
	for turn: float in [172.0, 135.0, 90.0, 20.0]:
		var one := Node3D.new()
		var girl := _made([a, b, c, d, e, f, g, h])
		girl.rotation_degrees.y = turn
		one.add_child(girl)
		row[str(turn)] = one
	return row


## The six ready children to begin from: starts --with=girl (--row --across=6).
static func starts(kind := "girl") -> Dictionary:
	var row := {}
	for look: Dictionary in Look.starts(kind):
		var child := Girl.new()
		child.look = look
		row[str(row.size())] = child
	return row


## A child doing what react() can (--row --across=6; --frames=5 --every=0.25): reacts --with=boy
static func reacts(a := "", b := "", c := "", d := "", e := "") -> Dictionary:
	var row := {}
	for what: String in Girl.REACTIONS:
		var child := _made([a, b, c, d, e])
		child.ready.connect(func() -> void: child.react(what))
		row[what] = child
	return row


## Children side by side in different clothes (--row).
static func many(who := "girl", a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "", i := "", j := "") -> Dictionary:
	var row := {}
	for outfit: String in [a, b, c, d, e, f, g, h, i, j]:
		if outfit != "":
			var words: Array = Array(who.split("+"))
			for id in outfit.split("+"):
				words.append("wear:" + id if Look.Items.ITEMS.has(id) else id)
			row[outfit] = _made(words)
	return row


const DOING := ["stand", "walk", "run", "sit", "swim", "air", "tuck", "slide", "bike", "cheer", "glide", "rope"]


## The same child doing all kinds of things (--row --across=6 --turn=140). With `turn:90` seen from elsewhere.
static func doing(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Dictionary:
	var row := {}
	for what: String in DOING:
		var girl := _made([a, b, c, d, e, f, g, h])
		girl.ready.connect(_do.bind(girl, what))
		row[what] = girl
	return row


static func _do(girl: Girl, what: String) -> void:
	match what:
		"walk":
			girl.speed = 2.6
		"run":
			girl.speed = 7.0
		"sit":
			girl.position.y += 0.31
			girl.sit(true)
		"swim":
			girl.position.y += 0.35
			girl.swim(true)
		"air":
			girl.position.y += 0.2
			girl.on_floor = false
		"tuck":
			girl.position.y += 0.2
			girl.pose_as(func(_t: float, _g: Node3D) -> Dictionary:
				return {"pose": [2.0, 2.0, 2.2, 2.2, 1.5, 1.5, 0.15, 0.15, 1.5, 1.5, 0.06, 0.0], "turn": Vector3(-0.9, 0.0, 0.0), "laugh": true}, 0.01)
		"slide":
			girl.pose_as(func(_t: float, _g: Node3D) -> Dictionary:
				return {"pose": [1.5, 1.35, 0.1, 0.15, 2.5, 2.6, 0.5, 0.5, 0.2, 0.2, 0.12, 0.25], "up": -0.29, "laugh": true}, 0.01)
		"bike":
			girl.on_bike = true
		"cheer":
			girl.celebrate()
			girl.get_tree().create_timer(0.6).timeout.connect(girl.celebrate)
		"glide":
			girl.position.y += 0.2
			girl.on_floor = false
			girl.gliding = true
		"rope":
			girl.on_floor = false
			girl.roped = true
			girl.rope_slope = 1.0


static func all(part := "hair", kind := "girl", a := "", b := "", c := "", d := "") -> Dictionary:
	var row := {}
	for id in Look.choices(part, kind):
		row[id] = _made(["kind:" + kind, part + ":" + id, a, b, c, d])
	return row


## Every motif as the picture on a shirt, or (`all`) many of it, and every pattern (--row --turn=180 --across=8).
static func motifs(how := "picture") -> Dictionary:
	var row := {}
	var colors := ["RED", "WATER", "YELLOW", "PLUM", "LEAF", "DENIM", "ROSE", "GINGER"]
	for motif: String in Outfit.MOTIFS:
		var c: String = colors[row.size() % colors.size()]
		row[motif] = _lifted({"style": "tee", "color": c, "trim": "CREAM", "pattern": how, "motif": motif, "print": "CREAM", "print2": "RED" if c != "RED" else "YELLOW"}, "shirt", 0.27)
	for pattern: String in Outfit.PATTERNS:
		if not pattern in ["motifs", "picture"]:
			row[pattern] = _lifted({"style": "long", "color": colors[row.size() % colors.size()], "trim": "CREAM", "pattern": pattern, "print": "CREAM", "print2": "RED"}, "shirt", 0.27)
	return row


## Every shape of one part of the body as a thing by itself: shapes --with=shirt (--row --turn=165).
static func shapes(part := "shirt", kind := "girl", pattern := "", motif := "star") -> Dictionary:
	var row := {}
	for style: String in Outfit.STYLES[part]:
		row[style] = _lifted({"style": style, "color": "WATER", "trim": "CREAM", "third": "YELLOW", "pattern": pattern, "motif": motif, "print": "CREAM", "print2": "RED"}, part,
				{"dress": 0.60, "shirt": 0.30, "jacket": 0.36, "legs": 0.44, "hands": 0.12}.get(part, 0.0), kind == "boy")
	return row


## The same child in every shape of one part of the body: worn --with=jacket,boy (--row --turn=165), with words as in kid.
static func worn(part := "jacket", kind := "girl", a := "", b := "", c := "", d := "") -> Dictionary:
	var row := {}
	for style: String in Outfit.STYLES[part]:
		row[style] = _tries_on(["kind:" + kind, a, b, c, d], part, style, row.size())
	return row


## Every shape that has a skirt, in one of the ways of DOING: no leg may come through (--row --across=4 --turn=140):
## skirts --with=bike
static func skirts(what := "bike", kind := "girl", a := "", b := "") -> Dictionary:
	var row := {}
	for part: String in ["dress", "shirt", "legs", "jacket"]:
		for style: String in Outfit.STYLES[part]:
			if Outfit.style_of(part, {"style": style}, kind == "boy").has("skirt"):
				row[style] = _tries_on(["kind:" + kind, a, b], part, style, row.size())
				row[style].ready.connect(_do.bind(row[style], what))
	return row


## The same clothes on a seat, on the ground and in a run, each from in front and from the side (--row --turn=0 --across=6):
## seated --with=dress_gown,girl
static func seated(id := "dress_gown", kind := "girl") -> Dictionary:
	var row := {}
	for what: String in ["seat", "ground", "run"]:
		for turn: float in [170.0, 118.0]:
			var one := Node3D.new()
			var girl := _made(["kind:" + kind, "wear:" + id])
			girl.rotation_degrees.y = turn
			girl.ready.connect(func() -> void:
				if what == "run":
					girl.speed = 7.0
				else:
					girl.sit(true)
					girl.position.y = 0.31 if what == "seat" else 0.0)
			one.add_child(girl)
			if what == "seat":
				Outfit.Build.box(one, Vector3(0.62, 0.30, 0.36), Outfit.Mat.pair(Outfit.Pal.WOOD), Vector3(0.0, 0.15, 0.0), Vector3(0.0, turn, 0.0))
			row["%s_%d" % [what, turn]] = one
	return row


## A child who has one shape of clothes on, in one of eight colours.
static func _tries_on(words: Array, part: String, style: String, color: int) -> Girl:
	var girl: Girl = _made(words)
	girl.ready.connect(func() -> void:
		Look.Items.ITEMS["test_" + style] = {"style": style, "color": ["WATER", "RED", "YELLOW", "PLUM", "LEAF", "DENIM", "ROSE", "GINGER"][color % 8],
				"trim": "CREAM", "third": "YELLOW", "wear": part}
		var wearing: Dictionary = girl._dressed.duplicate()
		wearing[part] = "test_" + style
		if part == "shirt" and not wearing.has("legs"):
			wearing["legs"] = "legs_leggings"
		girl.set_outfit(wearing))
	return girl


## One shape as a thing by itself from in front, half from the side, from the side and from behind
## (--row --turn=0 --near): one --with=jacket,collar.
static func one(part := "shirt", style := "tee", kind := "girl", pattern := "", motif := "star") -> Dictionary:
	var row := {}
	for turn: float in [172.0, 135.0, 90.0, 20.0]:
		var holder := Node3D.new()
		var piece := _lifted({"style": style, "color": "WATER", "trim": "CREAM", "third": "YELLOW", "pattern": pattern, "motif": motif, "print": "CREAM", "print2": "RED"}, part,
				{"dress": 0.60, "shirt": 0.30, "jacket": 0.36, "legs": 0.44, "hands": 0.12}.get(part, 0.0), kind == "boy")
		piece.rotation_degrees.y = turn
		holder.add_child(piece)
		row[str(turn)] = holder
	return row


static func _lifted(garment: Dictionary, part: String, by: float, boy := false) -> Node3D:
	var holder := Node3D.new()
	var piece := Outfit.piece_of(garment, part, boy)
	piece.position.y = by
	holder.add_child(piece)
	return holder


## Some hair styles from in front, from the side and from behind, big (--row --turn=0 --across=6): heads --with=girl,curls,afro.
static func heads(kind := "girl", a := "", b := "", c := "", d := "", e := "", f := "") -> Dictionary:
	var row := {}
	for id: String in [a, b, c, d, e, f]:
		if id == "":
			continue
		for turn: float in [165.0, 90.0, 12.0]:
			var one := Node3D.new()
			var girl := _made(["kind:" + kind, "hair:" + id, "only:head"])
			girl.rotation_degrees.y = turn
			one.add_child(girl)
			row[id + str(turn)] = one
	return row


## All the hair of a girl or a boy, each in another colour, from one side (--row --turn=165|90|15 --across=7): hair_sheet --with=girl.
static func hair_sheet(kind := "girl", a := "", b := "", c := "") -> Dictionary:
	var row := {}
	var colors := Look.HAIR_COLORS.keys()
	for id in Look.choices("hair", kind):
		row[id] = _made(["kind:" + kind, "hair:" + id, "hair_color:" + colors[(row.size() * 3 + 2) % colors.size()], "only:head", a, b, c])
	return row


## What the dice give (--row --across=10): randoms --with=boy,20,3 (how many, and which throw).
static func randoms(kind := "", many := "20", throw := "1") -> Dictionary:
	seed(int(throw))
	var row := {}
	for i in int(many):
		var one := Girl.new()
		one.look = Look.random(kind)
		row[str(i)] = one
	return row


## A face shutting its eyes little by little, into a smile and into sleep (--row --turn=172 --across=6): blink --with=girl.
static func blink(kind := "girl") -> Dictionary:
	var row := {}
	for how: float in [1.0, -1.0]:
		for shut: float in [0.0, 0.25, 0.45, 0.65, 0.85, 1.0]:
			var girl := _made(["kind:" + kind, "only:head"])
			girl.ready.connect(func() -> void:
				girl.set_process(false)
				girl._face.set_shader_parameter(&"lids", Vector4(shut, shut, how, 1.0)))
			row["%s %s" % [how, shut]] = girl
	return row


## The coat rack of somebody who has bought everything (rack --with=boy,3: every third thing).
static func rack(kind := "girl", every := "1") -> Node3D:
	Game.set_look({"kind": kind})
	Game.owned.clear()
	Game.wearing.clear()
	var n := 0
	for id: String in Look.Items.ITEMS:
		if Look.Items.ITEMS[id].has("wear") and Look.suits(id, Game.look()):
			n += 1
			if n % int(every) == 0:
				Game.owned[id] = true
	return load("res://scripts/rack.gd").new()


## For pictures of the game: stage=sankari:boy+hair:afro+shirt_cat+legs_jeans makes the hero that child in those clothes.
## After ">" comes the stage of another area for this child: stage=sankari:boy+hair:spikes>kalastus:card:pike:78
func stage(dev: Node, space: Node, words: String) -> void:
	var look := {}
	var word := words.get_slice(">", 0)
	Game.wearing.clear()
	for part: String in word.split("+"):
		var pair := part.split(":")
		if Look.KINDS.has(part):
			look["kind"] = part
		elif pair.size() > 1:
			look[pair[0]] = pair[1]
	Game.set_look(look)
	for part: String in word.split("+"):
		if Look.Items.ITEMS.has(part):
			Game.add(part)
	space.player._refresh_outfit()
	if words.contains(">"):
		var next := words.get_slice(">", 1)
		await load("res://scripts/tests/%s.gd" % next.get_slice(":", 0)).new().stage(dev, space, next.substr(next.find(":") + 1))


## Pictures of the page where the hero is made (ui_maker.gd), from the start screen:
##   gd.sh pic sankari NAME --title=make --steps=wait:0.6,shot:a,right,x,wait:0.5,shot:b
## Steps: a button (left right up down x o t s l r), wait:SECONDS, shot:NAME (NAME_a.png), page:hair, look:kind=boy;hair=afro;...,
## mouse:x;y (a click there, on the 1280 x 720 canvas), row:N:EVERY:NAME (N pictures one after another), perf (how much is drawn,
## and the longest frame since the last time it was asked).
func title_steps(dev: Node, title: Control, steps: String, file: String) -> void:
	const PADS := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "x": JOY_BUTTON_A, "o": JOY_BUTTON_B,
			"t": JOY_BUTTON_Y, "s": JOY_BUTTON_X, "l": JOY_BUTTON_LEFT_SHOULDER, "r": JOY_BUTTON_RIGHT_SHOULDER}
	seed(5)
	var tree := dev.get_tree()
	var slow := [0.0, 0, Time.get_ticks_usec()]
	tree.process_frame.connect(func() -> void:
		var now := Time.get_ticks_usec()
		slow[0] = maxf(slow[0], (now - slow[2]) / 1000.0)
		slow[1] += int(now - slow[2] > 25000)
		slow[2] = now)
	title._make_one(5)
	for step in steps.split(","):
		var words := step.split(":")
		var maker: Control = title._maker
		if PADS.has(step):
			await dev._pad(PADS[step])
			await tree.create_timer(0.05).timeout
		match words[0]:
			"wait":
				await tree.create_timer(float(words[1])).timeout
			"shot":
				await _shoot(tree, file.replace(".png", "_%s.png" % words[1]) if words.size() > 1 else file)
			"row":
				for k in int(words[1]):
					await _shoot(tree, file.replace(".png", "_%s_%02d.png" % [words[3], k]))
					await tree.create_timer(float(words[2])).timeout
			"perf":
				print("perf: draw calls=%d  triangles=%d  the longest frame=%.0f ms, over 25 ms: %d, pictures left to draw: %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
						Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), slow[0], slow[1], maker._pictures.waiting()])
				slow[0] = 0.0
				slow[1] = 0
			"page":
				maker.open_page(words[1])
			"look":
				for pair in words[1].split(";"):
					maker.look[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
				maker.look = Look.of(maker.look)
				maker._kept[maker.look["kind"]] = maker.look.duplicate()
				maker.stage.who = maker.look["kind"]
				maker.stage.hero().set_look(maker.look)
				maker._draw_pictures()
			"mouse":
				var at := Vector2(float(words[1].get_slice(";", 0)), float(words[1].get_slice(";", 1)))
				await _click_at(tree, at)


func _shoot(tree: SceneTree, file: String) -> void:
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(file)
	print("shot: ", file)


# ------------------------------------------------------------ the test

func run(dev: Node, space: Node) -> void:
	_test_looks(dev)
	await _test_garments(dev)
	await _test_skirts(dev)
	_test_wearing(dev)
	await _test_player(dev, space)
	await _test_maker(dev)


## The page where the hero is made, as it is opened in the game (the mirror), with nothing but the controller, then
## with keys and the mouse.
func _test_maker(dev: Node) -> void:
	var tree := dev.get_tree()
	var hud: Node = tree.root.find_child("Hud", true, false)
	var was := Game.look()
	var before := Game.wearing.duplicate()
	var open := func() -> Control:
		Game.page_requested.emit("res://scripts/ui_maker.gd", {"mirror": true})
		await dev._ticks(50)
		return hud._page
	var page: Control = await open.call()
	dev._check(page != null and page.page == "hair" and page.look == was and Game.ui_open, "the mirror opens on the hair, with the child as she is")
	var ring := func() -> Array: return [page._part_of(page._line), page.lines[page._line][page._col].get("id")]
	dev._check(ring.call() == ["hair", was["hair"]], "the ring is on the hair she has %s" % [ring.call()])
	# Holding an arrow goes on along the shelf until it is let go.
	var down := InputEventJoypadButton.new()
	down.button_index = JOY_BUTTON_DPAD_RIGHT
	down.pressed = true
	Input.parse_input_event(down)
	await dev._ticks(50)
	var there: int = page._col
	down = down.duplicate()
	down.pressed = false
	Input.parse_input_event(down)
	await dev._ticks(4)
	var stopped: int = page._col
	await dev._ticks(30)
	dev._check(there >= 2 and page._col == stopped, "holding an arrow goes on, and letting go stops it (%d, %d)" % [there, stopped])
	while page._col != 0:
		await dev._pad(JOY_BUTTON_DPAD_LEFT)
	# Going along a shelf tries things on at once; going past another group changes nothing in it.
	await dev._pad(JOY_BUTTON_DPAD_RIGHT)
	var other: String = Look.choices("hair", was["kind"])[1]
	dev._check(page.look["hair"] == other and page.stage.hero().look["hair"] == other and Game.look() == was, "→ tries on the next hair at once, and nothing is saved yet")
	while page._part_of(page._line) == "hair":
		await dev._pad(JOY_BUTTON_DPAD_DOWN)
	dev._check(ring.call() == ["hair_color", was["hair_color"]] and page.look["hair_color"] == was["hair_color"], "↓ comes to the colours, on the one she has")
	await dev._pad(JOY_BUTTON_B)
	await dev._ticks(6)
	dev._check(hud._page == null and not Game.ui_open and Game.look() == was and Game.wearing == before, "○ leaves her as she was")

	# Everything with L1 and R1, the dice, and ready.
	page = await open.call()
	var pages := [page.page]
	for i in 6:
		await dev._pad(JOY_BUTTON_RIGHT_SHOULDER)
		if pages[-1] != page.page:
			pages.append(page.page)
	dev._check(pages == ["hair", "face", "ears", "own"], "R1 turns the pages to the last one %s" % [pages])
	await dev._pad(JOY_BUTTON_Y)
	var by_chance: Dictionary = page.look.duplicate()
	dev._check(by_chance != was and by_chance["kind"] == was["kind"] and page.stage.hero().look == by_chance, "△ makes a whole other child")
	for i in 5:
		await dev._pad(JOY_BUTTON_LEFT_SHOULDER)
	dev._check(page.page == "kind", "L1 turns back to the girl and the boy")
	await dev._ticks(40)
	await dev._pad(JOY_BUTTON_DPAD_LEFT)
	dev._check(page.look["kind"] != was["kind"], "the other of the two can be chosen")
	await dev._pad(JOY_BUTTON_DPAD_RIGHT)
	dev._check(page.look == by_chance, "and the first one is as she was left")
	await dev._pad(JOY_BUTTON_DPAD_LEFT)
	await dev._pad(JOY_BUTTON_DPAD_DOWN)
	for i in 2:
		await dev._pad(JOY_BUTTON_DPAD_RIGHT)
	var ready: Dictionary = page.look.duplicate()
	dev._check(ready == Look.starts(ready["kind"])[page._col], "↓ comes to the ready children, and trying one on is enough")
	await dev._pad(JOY_BUTTON_X)
	dev._check(Game.look() == ready and Game.extra.get("look") == ready, "□ means ready: this is the one who plays now")
	await dev._ticks(70)
	var player: Node = tree.root.find_child("World", true, false).space.player
	dev._check(hud._page == null and not Game.ui_open and player.girl.look == ready, "the page closes by itself, and she looks like that in the game")

	# In the mirror she has on what she wears in the game, but her own clothes are seen while they are chosen.
	var shop := "shirt_cat" if Look.suits("shirt_cat", ready) else "shirt_stripes"
	Game.add(shop)
	Game.wear(shop)
	page = await open.call()
	var on := func() -> bool: return (page.stage.hero()._dressed as Dictionary).values().has(shop)
	var seen := [on.call()]
	for i in 3:
		await dev._pad(JOY_BUTTON_RIGHT_SHOULDER)
	seen.append_array([page.page, on.call()])
	await dev._pad(JOY_BUTTON_LEFT_SHOULDER)
	seen.append(on.call())
	await dev._pad(JOY_BUTTON_B)
	await dev._ticks(6)
	dev._check(seen == [true, "own", false, true] and Game.is_wearing(shop), "the mirror shows what she wears, but not over the clothes that are being chosen %s" % [seen])
	Game.take_off(shop)

	# ✕ and nothing else: through every page to the end.
	page = await open.call()
	var pressed := 0
	while page != null and not page._over and pressed < 30:
		await dev._pad(JOY_BUTTON_A)
		pressed += 1
	dev._check(pressed < 14 and Game.look() == ready, "✕ alone leads through everything and changes nothing (%d presses)" % pressed)
	await dev._ticks(70)

	# Keys, and the mouse.
	page = await open.call()
	await dev._type_key(KEY_D, 0)
	dev._check(page.look["hair"] != ready["hair"], "D goes to the right")
	await dev._type_key(KEY_R, 0)
	dev._check(page.page == "face", "R turns the page")
	await dev._ticks(20)
	var third: Control = page.lines[1][2]
	await _click_at(tree, third.get_global_rect().get_center())
	dev._check(page.look["skin"] == third.id and page._col == 2, "a click on a picture puts it on (%s)" % page.look["skin"])
	await _click_at(tree, page._tabs[4].get_global_rect().get_center())
	dev._check(page.page == "own", "a click on a tab opens it")
	await dev._type_key(KEY_ESCAPE, 0)
	await dev._ticks(6)
	dev._check(hud._page == null and Game.look() == ready and not tree.paused, "Esc leaves, and she is as she was")
	Game.set_look(was)
	Game.wearing.merge(before, true)


## A click there, on the canvas that is 720 high.
static func _click_at(tree: SceneTree, at: Vector2) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = tree.root.get_final_transform() * at
		click.global_position = click.position
		Input.parse_input_event(click)
		await tree.process_frame
		await tree.process_frame


## No leg comes through any shape that has a skirt, whatever she does. (A tutu stands out above her legs.)
func _test_skirts(dev: Node) -> void:
	var worst := 0.0
	var which := "none"
	var tried := 0
	for part: String in ["dress", "shirt", "legs", "jacket"]:
		for style: String in Outfit.STYLES[part]:
			var row := Outfit.style_of(part, {"style": style}, false)
			if not row.has("skirt") or float(row["skirt"]["rest"]) > 0.9:
				continue
			tried += 1
			for what: String in ["run", "sit", "slide", "bike", "tuck"]:
				var girl := _tries_on([], part, style, 0)
				dev.add_child(girl)
				girl.set_process(false)
				_do(girl, what)
				for i in 80:
					girl._process(1.0 / 60.0)
					if i == 79 or (what == "run" and i > 40 and i % 5 == 0):
						var out := poking(girl)
						if out > worst:
							worst = out
							which = "%s, %s" % [style, what]
				girl.free()
			await dev.get_tree().process_frame
	dev._check(tried >= 9 and worst < 0.008, "no leg comes through a skirt (%d of them; the worst: %s, %.0f mm)" % [tried, which, worst * 1000.0])


## How far a leg or a shoe has come out through what hangs round her waist, in metres (0: it has not). The clothes are
## bent as the bones stand now, and each leg is followed from the hip to the knee and the ankle, and from there out to
## its skin: it may leave a skirt by the open hem, but not through the cloth.
static func poking(girl: Girl) -> float:
	var skin: Skin = girl._skin.skin
	var bones: Array[Transform3D] = []
	for i in skin.get_bind_count():
		bones.append(girl._bones.get_bone_global_pose(i) * skin.get_bind_pose(i))
	var walls: Array = []
	var legs: Array = []
	for shape: Node in girl._bones.get_children():
		if not (shape is MeshInstance3D and shape.visible and shape.skin != null):
			continue
		if not _pieces_of.has(shape.mesh):
			_pieces_of[shape.mesh] = _loose_and_legs(shape.mesh)
		var pieces: Array = _pieces_of[shape.mesh]
		if (pieces[0] as Array).is_empty():
			legs.append(pieces[1])
		else:
			var wall := TriangleMesh.new()
			var falls = shape.material_override.get_shader_parameter("falls")
			var faces := _bend(pieces[0], bones, falls if falls != null else 0.0)
			wall.create_from_faces(faces)
			walls.append([wall, faces, pieces[2]])
	var worst := 0.0
	for side in 2:
		var hip := girl._bones.get_bone_global_pose(HeroBody.Bone.LEG_L + side).origin
		var knee := girl._bones.get_bone_global_pose(HeroBody.Bone.SHIN_L + side).origin
		var ankle := girl._bones.get_bone_global_pose(HeroBody.Bone.FOOT_L + side).origin
		for wall: Array in walls:
			var through := _gone_through(wall, hip, knee)
			worst = maxf(worst, through + hip.distance_to(knee) if through > 0.0 else _gone_through(wall, knee, ankle))
			for places: Dictionary in legs:
				for joint: int in [HeroBody.Bone.LEG_L, HeroBody.Bone.SHIN_L, HeroBody.Bone.FOOT_L]:
					for at in _bend(places.get(joint + side, []), bones):
						var from := ankle
						if joint == HeroBody.Bone.LEG_L:
							from = Geometry3D.get_closest_point_to_segment(at, hip, knee)
						elif joint == HeroBody.Bone.SHIN_L:
							from = Geometry3D.get_closest_point_to_segment(at, knee, ankle)
						worst = maxf(worst, _gone_through(wall, from, at))
	return worst


## How far beyond the outside of the cloth one is after going from one place to another (0: not through it).
static func _gone_through(wall: Array, from: Vector3, to: Vector3) -> float:
	var far := from.distance_to(to)
	var way := (to - from) / maxf(far, 0.0001)
	var gone := 0.0
	while gone < far:
		var hit: Dictionary = wall[0].intersect_ray(from + way * gone, way)
		if hit.is_empty():
			return 0.0
		gone = from.distance_to(hit["position"]) + 0.0004
		var face: int = hit["face_index"]
		var out: Vector3 = (wall[1][face * 3 + 2] - wall[1][face * 3]).cross(wall[1][face * 3 + 1] - wall[1][face * 3])
		if wall[2][face] == 0 and out.dot(way) > 0.0:
			return maxf(far - gone, 0.0)
	return 0.0


static var _pieces_of := {}


## What of a garment hangs loose, as [points, four bones each, four weights each] (empty if nothing does); places on what goes
## with the legs, as such a list for each of their bones; and which of the loose triangles look inward or down.
static func _loose_and_legs(mesh: ArrayMesh) -> Array:
	var arrays := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var hangs := func(i: int) -> bool:
		var much := 0.0
		for k in 4:
			if bones[i * 4 + k] >= HeroBody.Bone.SKIRT:
				much += weights[i * 4 + k]
		return much > 0.5
	var take := func(list: Array, i: int) -> void:
		if list.is_empty():
			list.append_array([PackedVector3Array(), PackedInt32Array(), PackedFloat32Array()])
		list[0].append(points[i])
		for k in 4:
			list[1].append(bones[i * 4 + k])
			list[2].append(weights[i * 4 + k])
	var loose := []
	var inner := PackedByteArray()
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in corners.size() / 3:
		var three := [corners[i * 3], corners[i * 3 + 1], corners[i * 3 + 2]]
		if three.any(hangs):
			for c: int in three:
				take.call(loose, c)
			var middle: Vector3 = (points[three[0]] + points[three[1]] + points[three[2]]) / 3.0
			var looks: Vector3 = (points[three[2]] - points[three[0]]).cross(points[three[1]] - points[three[0]])
			inner.append(0 if looks.dot(Vector3(middle.x, 0.0, middle.z).normalized() + Vector3.UP * 0.6) > 0.0 else 1)
	var legs := {}
	for i in range(0, points.size(), 3):
		for k in 4:
			var bone := bones[i * 4 + k]
			if weights[i * 4 + k] > 0.55 and bone >= HeroBody.Bone.LEG_L and bone <= HeroBody.Bone.FOOT_R:
				if not legs.has(bone):
					legs[bone] = []
				take.call(legs[bone], i)
	return [loose, legs, inner]


## Bends points as their bones do, and lets the cloth fall beyond `falls` as hero_worn.gdshader does.
static func _bend(list: Array, bones: Array[Transform3D], falls := 0.0) -> PackedVector3Array:
	var bent := PackedVector3Array()
	if list.is_empty():
		return bent
	for i in (list[0] as PackedVector3Array).size():
		var was: Vector3 = list[0][i]
		var at := Vector3.ZERO
		for k in 4:
			var much: float = list[2][i * 4 + k]
			if much > 0.0:
				at += bones[list[1][i * 4 + k]] * was * much
		if falls > 0.0 and was.y < HeroBody.SKIRT_AT:
			var far := Vector2(Vector2(was.x, was.z).length() - HeroBody.SKIRT_WIDE, HeroBody.SKIRT_AT - was.y).length()
			var over := clampf(far - falls + Girl.FALL_SOFT, 0.0, 2.0 * Girl.FALL_SOFT)
			if over > 0.0:
				at = was + (at - was) * (minf(far, falls + Girl.FALL_SOFT) - over * over / (4.0 * Girl.FALL_SOFT)) / far
		bent.append(at)
	return bent


## The tables of look.gd hold together, and nothing strange in a save does harm.
func _test_looks(dev: Node) -> void:
	# A plain colour is only seen: above all, nobody's skin is ever given a name.
	for part: String in ["skin", "hair_color", "eyes"]:
		dev._check(Look.TABLES[part].values().all(func(one: Dictionary) -> bool: return not one.has("name")), "no names for the colours: %s" % part)
	dev._check(Look.of() == Look.TODAY and Look.of(null) == Look.TODAY and Look.of({"hair": "nothing", "skin": 5}) == Look.TODAY,
			"who has no look in the save is the girl there always was")
	dev._check(Look.of({"kind": "boy", "hair": "bunches", "own": "red_dress"}) == Look.HIM, "a boy gets nothing that is only for girls")
	for kind: String in Look.KINDS:
		var starts := Look.starts(kind)
		var all_known := true
		for i in starts.size():
			var wish: Dictionary = Look.STARTS[kind][i]
			for part: String in wish:
				all_known = all_known and starts[i][part] == wish[part]
		dev._check(starts.size() == 6 and all_known, "six %ss to begin from, and everything they have is in the tables" % kind)
		dev._check(Look.choices("own", kind).size() >= 5 and Look.choices("hair", kind).size() >= 12, "enough to choose from for a %s" % kind)
	var same := true
	for i in 40:
		var look := Look.random()
		same = same and Look.unpack(Look.pack(look)) == look and Look.of(look) == look and Look.of(JSON.parse_string(JSON.stringify(look))) == look
	dev._check(same, "a look comes through a save and a message as it was")


## Every garment there is can be made, for whom it is meant, and hangs on a rack. (Run this after adding garments.)
func _test_garments(dev: Node) -> void:
	var tree := dev.get_tree()
	var kids := {}
	for kind: String in Look.KINDS:
		kids[kind] = Girl.new()
		kids[kind].look = Look.of({"kind": kind})
		dev.add_child(kids[kind])
		kids[kind].visible = false
	var known := func(name: String) -> bool: return name == "CREAM" or Outfit.Pal.pair_named(name) != Outfit.Pal.CREAM
	var made := 0
	for id: String in Look.Items.ITEMS:
		var item: Dictionary = Look.Items.ITEMS[id]
		if not item.has("wear"):
			continue
		var wrong := PackedStringArray()
		var part: String = item["wear"]
		if not part in Look.Items.WARDROBE.reduce(func(all: Array, rack: Array) -> Array: return all + rack.slice(1), []):
			wrong.append("no rack for " + part)
		if not Look.KINDS.has(item.get("for", "girl")):
			wrong.append("for " + str(item["for"]))
		for word: String in ["color", "trim", "third", "print", "print2"]:
			if item.has(word) and not known.call(item[word]):
				wrong.append("colour " + str(item[word]))
		if item.has("pattern") and not Outfit.PATTERNS.has(item["pattern"]):
			wrong.append("pattern " + str(item["pattern"]))
		if item.has("motif") and not Outfit.MOTIFS.has(item["motif"]):
			wrong.append("motif " + str(item["motif"]))
		if not item.get("gift", false) and (int(item.get("price", 0)) < 5 or int(item["price"]) > 70 or not item.has("bought")):
			wrong.append("price or words")
		if item.get("stack", true):
			wrong.append("stack")
		for kind: String in Look.KINDS:
			if item.get("for", kind) != kind:
				continue
			kids[kind].set_outfit({part: id})
			if kids[kind].outfit_pieces.is_empty():
				wrong.append("nothing to see on a " + kind)
		var piece := Outfit.piece(id)
		dev.add_child(piece)
		if piece.find_children("*", "GeometryInstance3D", true, false).is_empty():
			wrong.append("nothing on the hanger")
		piece.free()
		if not wrong.is_empty():
			dev._check(false, "%s: %s" % [id, ", ".join(wrong)])
		made += 1
		if made % 12 == 0:
			await tree.process_frame
	dev._check(made > 70, "all %d garments can be worn and hung up" % made)
	for part: String in Outfit.STYLES:
		for style: String in Outfit.STYLES[part]:
			for boy: bool in [false, true]:
				var row := Outfit.style_of(part, {"style": style}, boy)
				var model: String = row.get("model", "")
				if model == "" or not ResourceLoader.exists("res://models/%s.res" % model):
					dev._check(false, "%s %s has a model (%s)" % [part, style, model])
	for kind: String in Look.KINDS:
		kids[kind].queue_free()


## What can be worn together, and what each child can have.
func _test_wearing(dev: Node) -> void:
	var was: Dictionary = Game.wearing.duplicate()
	var owned: Dictionary = Game.owned.duplicate()
	var extra: Dictionary = Game.extra.duplicate(true)
	Game.wearing.clear()
	Game.set_look({})
	for id: String in ["shirt_stripes", "legs_skirt", "hat_cap"]:
		Game.add(id)
	dev._check(Game.wearing == {"shirt": "shirt_stripes", "legs": "legs_skirt", "head": "hat_cap"}, "a shirt and a skirt are worn together (%s)" % Game.wearing)
	Game.add("dress_green")
	dev._check(Game.wearing == {"head": "hat_cap", "dress": "dress_green"}, "a dress goes on in place of both (%s)" % Game.wearing)
	Game.wear("shirt_stripes")
	dev._check(Game.wearing == {"head": "hat_cap", "shirt": "shirt_stripes"}, "and a shirt in place of the dress (%s)" % Game.wearing)
	Game.wear("legs_skirt")
	Game.set_look({"kind": "boy", "hair": "spikes"})
	dev._check(Game.wearing == {"head": "hat_cap", "shirt": "shirt_stripes"} and Game.look()["hair"] == "spikes", "what is not for boys comes off when the hero is one")
	Game.add("dress_gown")
	dev._check(not Game.wearing.has("dress"), "nor is it put on him as a present")
	var state := {"extra": JSON.parse_string(JSON.stringify(Game.extra)), "owned": Game.owned.keys(), "wearing": Game.wearing}
	dev._check(Game.slot_look(state)["look"] == Game.look() and Game.slot_look({"owned": []})["look"] == Look.TODAY, "a save tells who the hero is, and an old one shows today's girl")
	for i in Look.Items.WARDROBE.size():
		for id: String in Look.Items.on_rack(i, "boy"):
			if Look.Items.ITEMS[id].get("for", "boy") != "boy":
				dev._check(false, "%s is not on a boy's rack" % id)
	dev._check(Look.Items.on_rack(Look.Items.rack_of("dress"), "boy").size() < Look.Items.on_rack(Look.Items.rack_of("dress"), "girl").size(), "the shop shows a boy what is for him")
	Game.wearing = was
	Game.owned = owned
	Game.extra = extra
	Game.changed.emit()


## How long it takes to make a child and to dress it (everything has been loaded by now).
func _time_it(dev: Node) -> void:
	var times := []
	for step in 3:
		var from := Time.get_ticks_usec()
		var kids := []
		for i in 6:
			var kid := Girl.new()
			kid.look = Look.starts("boy" if i % 2 else "girl")[i]
			dev.add_child(kid)
			kids.append(kid)
		times.append((Time.get_ticks_usec() - from) / 6000.0)
		from = Time.get_ticks_usec()
		for kid: Girl in kids:
			kid.set_outfit({"jacket": "jacket_denim", "head": "hat_cap", "feet": "boots_red"})
		times.append((Time.get_ticks_usec() - from) / 6000.0)
		for kid: Girl in kids:
			kid.queue_free()
	dev._check(times[4] < 40.0, "a child is made in %.1f ms and dressed in %.1f ms (the first ones %.1f and %.1f)" % [times[4], times[5], times[0], times[1]])


## The hero in the game becomes another child while the game runs, in all kinds of poses.
func _test_player(dev: Node, space: Node) -> void:
	var tree := dev.get_tree()
	var girl: Girl = space.player.girl
	var extra: Dictionary = Game.extra.duplicate(true)
	dev._check(girl.look == Game.look(), "the hero is the child of this save")
	_time_it(dev)
	for kind: String in Look.KINDS:
		for look: Dictionary in Look.starts(kind):
			Game.set_look(look)
			await tree.process_frame
			if girl.look != look or girl._hair.is_empty() or girl.outfit_pieces.is_empty():
				dev._check(false, "the hero becomes another child at once (%s)" % look)
			girl.celebrate()
			for i in 3:
				await tree.physics_frame
	for id: String in Look.HAIR:
		girl.set_look({"kind": Look.HAIR[id].get("for", "girl"), "hair": id})
		girl.set_outfit({"head": "hat_beanie"})
		if girl._hair.is_empty():
			dev._check(false, "the hair %s is there" % id)
	for what: String in Girl.REACTS_TO:
		if girl.react(what) <= 0.0:
			dev._check(false, "something is done for a new %s" % what)
		await tree.process_frame
	girl.pose_as()
	Game.extra = extra
	Game.changed.emit()
	await tree.process_frame
	dev._check(girl.look == Game.look() and girl._dressed == Game.wearing, "and herself again")
	# The other player's child, as the messages tell it (twin.gd, friend.gd).
	var other := Look.starts("boy")[2]
	var friend: Node3D = space.get_node("Friend")
	friend._dress({"look": Look.pack(other), "glow": 0.0, "tint": Color.WHITE, "wear": {"head": "hat_cap"}, "rod": false, "fish": false, "held": ""})
	dev._check(friend._girl.look == other and friend._girl._dressed == {"head": "hat_cap"}, "the other player's child looks as it does in its own game")
