extends "res://scripts/home/room.gd"
## Vaatehuone: the dressing room. Everything she owns to wear is in the open here, and nothing else:
## shirts, jackets, trousers and dresses on their rails in the order of the rainbow, hats on heads of
## cats, shoes in pairs, what is worn round the neck on pegs, necklaces beside the dressing table.
## Of what she has on there is an empty hanger.
##
## In the middle of the back wall is the mirror with three wings (mirror.gd), before it a podium. On the
## little stage at the right four dress forms keep whole outfits for her, and from the hat box jumps a
## surprise. Whenever she changes here she spins round in a whirl of cloth (whirl.gd).
##
## The clothes of each place are melted into one shape (hung.gd) and made again only when something
## has changed there. Game.extra["outfits"]: what the dress forms wear, four times part -> id.

const Items := preload("res://scripts/items.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Look := preload("res://scripts/look.gd")
const Hung := preload("res://scripts/home/hung.gd")
const Doll := preload("res://scripts/home/doll.gd")
const Whirl := preload("res://scripts/home/whirl.gd")
const Mirror := preload("res://scripts/home/mirror.gd")
const BULBS := preload("res://shaders/home_bulbs.gdshader")
const MAKER := "res://scripts/ui_maker.gd"

const VELVET := Join.VELVET
const BRASS := Join.BRASS
const LINEN := Join.LINEN
const CASE := [Color("b57e50"), Color("83553a")]     # the wood of the furniture here
const CASE_PALE := [Color("c9955f"), Color("966642")]
const MINT := [Color("a9cfae"), Color("7aa688")]
const NIGHT := [Color("3f4d7c"), Color("2c3760")]
const BLUSH := [Color("f3c6b4"), Color("d0988a")]

## How high the rails are, and the boards for the shoes and for the hats.
const RAIL_HIGH := 1.54
const RAIL_LOW := 0.93
const SHOES := [0.105, 0.365, 0.625]
const HATS := [0.93, 1.42, 1.91]
const SHELF_TOP := 2.40
## Where the podium is, and where the pile of hat boxes stands.
const PODIUM := Vector2(1.0, 9.85)
const BOXES := Vector2(-0.72, 9.5)
const FORMS := 4

## What hangs or stands where: name -> {"parts", "wall", "make" (a function), "it" (the Hung), "was"}.
var _places := {}
var _mirrors: Array = []
var _bulbs: ShaderMaterial
var _lid: Node3D
var _spring: Node3D
var _hops := 0.0
var _waits := 3.0
var _party := 0.0
var _trying := {}
var _busy := false
var _forms: Hung
var _forms_wear := ""
var _shaft: MeshInstance3D


func _init() -> void:
	super()
	corners = Plan.eight(Plan.VAATEHUONE_AT, Plan.VAATEHUONE_SIZE)
	high = 3.6
	casts = false  # no sun comes in here
	ceiling_hole = PackedVector2Array(Plan.eight(Plan.VAATEHUONE_AT, 1.05))
	walls_look = {"color": [Color("f6dfc9"), Color("cfa691")], "kind": 1, "cell": 0.36, "a": [Color("efc6b4"), Color("c1907f")], "b": [Color("d9a852"), Color("a5763a")],
			"dado": 0.8, "panel": [Color("f7ead2"), Color("cbb193")], "ceiling": [Color("f5e8cf"), Color("c8ae90")]}
	floor_look = {"color": [Color("cf9c69"), Color("986a45")], "a": [Color("b67e50"), Color("805437")], "kind": 3, "cell": 0.13, "turned": PI * 0.25}


## The ids of all that hangs and stands here now: what she owns and is not wearing.
func hanging() -> Array:
	var ids := []
	for place: Dictionary in _places.values():
		for id: String in _owned(place["parts"]):
			if not Game.is_wearing(id) and id not in ids:
				ids.append(id)
	return ids


func furnish() -> void:
	_build_middle()
	await home.breathe()
	_build_mirror()
	await home.breathe()
	_build_bay(1)
	_build_bay(7)
	await home.breathe()
	_build_shelves()
	_build_table()
	await home.breathe()
	_build_stage()
	_build_door()
	_build_portraits(5, 2.72)
	await home.breathe()
	_build_ceiling_lights()
	_place("shirts", 1, ["shirt"], func(it: Hung, ids: Array) -> void: await _hang(it, ids, 1, RAIL_HIGH))
	_place("legs", 1, ["legs"], func(it: Hung, ids: Array) -> void: await _hang(it, ids, 1, RAIL_LOW))
	_place("jackets", 7, ["jacket"], func(it: Hung, ids: Array) -> void: await _hang(it, ids, 7, RAIL_HIGH))
	_place("dresses", 7, ["dress"], func(it: Hung, ids: Array) -> void: await _hang(it, ids, 7, RAIL_LOW))
	_place("hats", 3, ["head", "glasses"], _set_hats)
	_place("shoes", 3, ["feet", "socks"], _set_shoes)
	_place("scarves", 5, ["neck", "hands"], _set_scarves)
	_place("necklaces", 5, ["necklace"], _set_necklaces)
	_place("bags", 2, ["back", "pack"], _set_bags)
	_forms = Hung.new()
	add_child(_forms)
	note_loose(_forms, 6)
	for name: String in _places:
		await _fill(name)
		await home.breathe()
	_dress_forms()
	Game.changed.connect(_refresh)
	await home.breathe()
	await _sell()


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(2, 1.27, 1.62), Vector3(-1.6, 2.1, 10.4), Vector3(4.0, 1.2, 6.0))
	perch(on_floor(2.55, 6.35, 145.0), {"work": "sit", "also": ["wash", "loaf"]})
	perch(on_floor(-0.95, 10.75, -40.0), {"work": "loaf", "also": ["wash", "sleep"]})
	paint.group = STAYS
	offer("furn_throne", on_floor(2.75, 9.45, 0.0), preload("res://scripts/home/goods/throne.gd"))
	await home.breathe()
	offer("furn_perfume", on_floor(-0.78, 5.38, 0.0), preload("res://scripts/home/goods/perfume.gd"))
	await home.breathe()


# ------------------------------------------------------------ what she can do here

func _wardrobe(part: String) -> void:
	_trying = Game.wearing.duplicate()
	Game.shop_requested.emit("wardrobe")
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	if hud != null and hud._window != null and Items.rack_of(part) > 0:
		hud._show_rack(Items.rack_of(part))


## `words`, when she has anything for these parts of the body.
func _if_any(words: String, parts: Array) -> Callable:
	return func() -> String: return words if Game.owned.keys().any(func(it: String) -> bool: return Items.ITEMS.get(it, {}).get("wear", "") in parts) else ""


func _look_in_mirror(_who: Node) -> void:
	if ResourceLoader.exists(MAKER):
		Sfx.play("blip")
		Game.page_requested.emit(MAKER, {"mirror": true})
	else:
		_wardrobe("jacket")


## Puts on all of `wearing` at once (part -> id), in a whirl of cloth.
func change_into(wearing: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	var colors := []
	for id: String in wearing.values():
		var pair := Pal.pair_named(Items.ITEMS[id].get("color", "RED"))
		if not pair in colors:
			colors.append(pair)
	Whirl.round_her(home.space.player, self, colors, func() -> void:
		Game.wearing.clear()
		for id: String in wearing.values():
			Game.put_in(Game.wearing, id)
		Game._touch()
		_party = 1.0
		_busy = false)


## Something of everything she has, as it happens to come.
func surprise() -> Dictionary:
	var by := {}
	for id: String in _owned(["shirt", "legs", "dress", "jacket", "head", "glasses", "neck", "hands", "necklace", "socks", "feet", "back", "pack"]):
		var part: String = Items.ITEMS[id]["wear"]
		if not by.has(part):
			by[part] = []
		by[part].append(id)
	var chance := {"jacket": 0.35, "head": 0.75, "glasses": 0.3, "neck": 0.3, "hands": 0.2, "necklace": 0.4, "socks": 0.7, "back": 0.15, "pack": 0.3}
	var out := {}
	for again in 6:
		out = {}
		var whole: bool = by.has("dress") and (randf() < 0.45 or not (by.has("shirt") and by.has("legs")))
		for part: String in by:
			if part in ["shirt", "legs"] and whole or part == "dress" and not whole or randf() > chance.get(part, 1.0):
				continue
			out[part] = (by[part] as Array).pick_random()
		if out != Game.wearing:
			break
	return out


func _process(delta: float) -> void:
	var player: CharacterBody3D = home.space.player
	var at := her()
	if _shaft != null:
		shine_down(_shaft)
	if home.now == id:
		var fast := clampf(player.velocity.length() / 5.0, 0.0, 1.0)
		for name: String in ["shirts", "legs", "jackets", "dresses", "scarves"]:
			if _places.has(name):
				(_places[name]["it"] as Hung).passed(at, fast)
		if not _trying.is_empty() and get_tree().root.find_child("Hud", true, false)._window == null:
			# She has been trying things on: she shows herself to the mirror.
			if _trying != Game.wearing and not player.riding:
				_party = 1.0
				Whirl.round_her(player, self, _colors_on_her())
			_trying = {}
	if _party > 0.0:
		_party = maxf(0.0, _party - delta / 2.4)
		_bulbs.set_shader_parameter(&"party", smoothstep(0.0, 0.25, _party))
		for mirror: Mirror in _mirrors:
			(mirror.material_override as ShaderMaterial).set_shader_parameter(&"gleam", 1.25 - _party * 1.5)
	_let_box_hop(delta, at)


func _colors_on_her() -> Array:
	return Game.wearing.values().map(func(id: String) -> Array: return Pal.pair_named(Items.ITEMS[id].get("color", "RED")))


func _draw_mirrors() -> void:
	if not seen or not is_inside_tree() or not home.space.player.indoors:
		return
	# (From the other rooms they are small and far: one of them is drawn anew in each frame.)
	var near: bool = home.now == id
	for k in _mirrors.size():
		_mirrors[k].reflect(home.space.rig.camera, not near and Engine.get_process_frames() % _mirrors.size() != k)


## The rooms that show in its mirrors.
func looks_into() -> Array:
	return ["tupa", "makuuhuone"] if _mirrors.any(func(m: Mirror) -> bool: return m._view != null and m._view.render_target_update_mode != SubViewport.UPDATE_DISABLED) else []


# ------------------------------------------------------------ the clothes

## (For the test of a full room: as if she had everything so many times.)
static var times := 1

## All she owns for these parts of the body, in the order of the rainbow, the pale and the dark ones last.
func _owned(parts: Array) -> Array:
	var ids: Array = Game.owned.keys().filter(func(id: String) -> bool:
		var item: Dictionary = Items.ITEMS.get(id, {})
		return item.get("wear", "") in parts and Look.suits(id, Game.look()))
	var shade := func(id: String) -> float:
		var c: Color = Pal.pair_named(Items.ITEMS[id].get("color", "RED"))[0]
		var turn: float = parts.find(Items.ITEMS[id]["wear"]) * 10.0
		return turn + (fposmod(c.h + 0.04, 1.0) if c.s > 0.28 else 2.0 - c.v)
	if times > 1:
		var more := []
		for k in times:
			more.append_array(ids)
		ids = more
	ids.sort_custom(func(a: String, b: String) -> bool: return shade.call(a) < shade.call(b))
	return ids


func _place(name: String, wall: int, parts: Array, make: Callable) -> void:
	_places[name] = {"parts": parts, "wall": wall, "make": make, "it": null, "was": "-"}


func _refresh() -> void:
	for name: String in _places:
		_fill(name)
	if _forms_wear != str(outfits()):
		_dress_forms()


func _fill(name: String) -> void:
	var place: Dictionary = _places[name]
	var ids := _owned(place["parts"])
	var now := ",".join(ids.map(func(id: String) -> String: return id + ("-" if Game.is_wearing(id) else "")))
	if now == place["was"]:
		return
	place["was"] = now
	var it := Hung.new()
	it.layers = 1 << layer_bit()
	paint.group = place["wall"]
	await place["make"].call(it, ids)
	it.finish()
	if Controls.testing:
		print("vaatehuone: %s %d, %d triangles" % [name, ids.size(), it.triangles])
	if place["it"] != null:
		_loose = _loose.filter(func(entry: Array) -> bool: return entry[0] != place["it"])
		(place["it"] as Node).queue_free()
	place["it"] = it
	add_child(it)
	it.visible = not is_gone(place["wall"])
	note_loose(it, place["wall"])


## Clothes on hangers along the wall `wall`, each turned aside and pressed as flat as the crowd needs.
func _hang(it: Hung, ids: Array, wall: int, up: float) -> void:
	var half := 1.16
	var room_for := maxi(ids.size(), 7)
	var gap := 2.0 * half / room_for
	var turn := acos(clampf(gap / 0.42, 0.24, 0.94))
	var flat := clampf(gap / 0.21, 0.36, 0.85)
	var dense := ids.size() > 9
	var taken := {}
	for i in ids.size():
		taken[int((i + 0.5) * room_for / ids.size())] = ids[i]
	for k in room_for:
		if not done:
			await home.breathe()
		var u := -half + (k + 0.5) * gap
		var rail := against(wall, u, up, 0.31)
		var way := rail * Transform3D(Basis(Vector3.UP, turn + 0.05 * sin(k * 7.3)), Vector3.ZERO)
		_hanger(it, way * Transform3D(Basis(), Vector3(0.0, -0.085, 0.0)), rail.origin, dense)
		if not taken.has(k) or Game.is_wearing(taken[k]):
			continue
		var low := -0.118 if Items.ITEMS[taken[k]]["wear"] == "legs" else -0.045
		var piece := Outfit.piece(taken[k])
		var parts: Variant = piece.get("parts")
		if parts is Dictionary and parts.has("head"):
			# The hood of a costume hangs down behind it, flat and empty.
			(parts["head"] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.88) * Basis.from_scale(Vector3(0.66, 0.70, 0.34)), Vector3(0.0, 0.600, 0.075))
		it.add(piece, way * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, flat)), Vector3(0.0, low, 0.0)), rail.origin, dense)


static func _hanger(it: Hung, at: Transform3D, hook: Vector3, plain := false) -> void:
	it.add_shape(_shape("wood", plain), at, Pal.SAND, hook)
	it.add_shape(_shape("hook", plain), at, BRASS, hook)


static var _shapes := {}

static func _shape(which: String, plain: bool) -> Array:
	var key := [which, plain]
	if not _shapes.has(key):
		if which == "wood":
			_shapes[key] = Paint.bar([Vector3(-0.135, -0.052, 0.0), Vector3(-0.07, -0.018, 0.0), Vector3(0.0, 0.0, 0.0), Vector3(0.07, -0.018, 0.0), Vector3(0.135, -0.052, 0.0)], 0.020, 0.017, Vector3.BACK, 0.006)
		else:
			_shapes[key] = Paint.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.045, 0.0), Vector3(0.02, 0.068, 0.0), Vector3(0.016, 0.098, 0.0), Vector3(-0.010, 0.102, 0.0), Vector3(-0.022, 0.082, 0.0)], 0.0045, 4, 1 if plain else 2)
	return _shapes[key]


## Hats on the heads of cats, and glasses on the noses of those that are left.
func _set_hats(it: Hung, ids: Array) -> void:
	var hats := ids.filter(func(id: String) -> bool: return Items.ITEMS[id]["wear"] == "head")
	var glasses := ids.filter(func(id: String) -> bool: return Items.ITEMS[id]["wear"] == "glasses")
	var heads := maxi(12, hats.size() + ceili(glasses.size() * 0.5))
	var rows := 3 if heads <= 24 else 4
	var each := ceili(float(heads) / rows)
	heads = each * rows
	var furs := [{}, {"wood": [Color("c9bfb2"), Color("938a80")], "mark": [Color("9b9188"), Color("6f675f")]}, {"wood": [Color("f3e6cb"), Color("cdb491")], "mark": [Color("e2a765"), Color("ae7445")]},
			{"wood": [Color("7a4f3a"), Color("55362a")], "mark": [Color("5a3a2c"), Color("43291f")]}, {"wood": [Color("f0b27a"), Color("bd7f55")], "mark": Pal.WHITE}, {"wood": [Color("58504f"), Color("3c3537")], "mark": [Color("453f3e"), Color("2f2a2b")]}]
	for k in heads:
		if not done:
			await home.breathe()
		var row := k / each
		var gap := 2.62 / each
		var u := -1.31 + (k % each + 0.5) * gap
		var up: float = ([HATS[1], HATS[0], HATS[2], SHELF_TOP][row]) + 0.02
		var at := against(3, u, up, [0.215, 0.27, 0.175, 0.24][row] + (0.04 if k % 2 == 0 and gap < 0.40 else 0.0)) * Transform3D(Basis(Vector3.UP, 0.16 * sin(k * 4.7) - u * 0.10), Vector3.ZERO)
		at = at * Transform3D(Basis.from_scale(Vector3.ONE * minf(0.96, lerpf(1.0, gap / 0.375, 0.7))), Vector3.ZERO)
		var it_head := Clay.still(null, "home_cat_head", furs[(k * 5 + row) % furs.size()])
		it.add(it_head, at, Vector3.INF, heads > 12)
		# (The hats begin in the middle of the upper row.)
		if k < hats.size() and not Game.is_wearing(hats[k]):
			_on_head(it, hats[k], at * Transform3D(Basis(), Vector3(0.0, 0.250, 0.0)), heads > 24)
		var g := heads - 1 - k
		if g < glasses.size() and not Game.is_wearing(glasses[g]):
			_on_head(it, glasses[g], at * Transform3D(Basis(), Vector3(0.0, 0.250, 0.0)), heads > 24)


func _on_head(it: Hung, id: String, head: Transform3D, coarse := false) -> void:
	var piece := Outfit.piece(id)
	var joint: Vector3 = (piece.get("parts")["head"] as Node3D).position
	it.add(piece, head * Transform3D(Basis(), -joint), Vector3.INF, coarse)


func _set_shoes(it: Hung, ids: Array) -> void:
	var each := maxi(6, ceili(ids.size() / 3.0))
	for i in ids.size():
		if Game.is_wearing(ids[i]):
			continue
		var gap := 2.56 / each
		var at := against(3, -1.28 + (i % each + 0.5) * gap, SHOES[2 - i / each] + 0.018, 0.21)
		it.add(Outfit.piece(ids[i]), at * Transform3D(Basis(Vector3.UP, 0.30 * (1.0 if i % 2 == 0 else -1.0)).scaled(Vector3.ONE * clampf(gap / 0.27, 0.72, 1.0)), Vector3.ZERO), Vector3.INF, each > 9)


func _set_scarves(it: Hung, ids: Array) -> void:
	var pegs := maxi(8, ids.size())
	for k in pegs:
		var peg := on_wall(5, -1.32 + (k + 0.5) * 2.64 / pegs, 2.06, 0.03)
		it.add_shape(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.010, 0.07), Vector2(0.021, 0.08), Vector2(0.016, 0.10), Vector2(0.0, 0.103)], 7), peg * Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3.ZERO), BRASS)
		if k >= ids.size() or Game.is_wearing(ids[k]):
			continue
		var hook := peg * Vector3(0.0, 0.02, 0.085)
		var hands: bool = Items.ITEMS[ids[k]]["wear"] == "hands"
		it.add(Outfit.piece(ids[k]), Transform3D(peg.basis * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), hook + Vector3.DOWN * (0.05 if hands else 0.02)), hook)


func _set_necklaces(it: Hung, ids: Array) -> void:
	var each := maxi(4, ceili(ids.size() / 4.0))
	for i in ids.size():
		if Game.is_wearing(ids[i]):
			continue
		var board := i % 2
		var row := (i / 2) / each
		var u := (-0.93 if board == 0 else 0.93) - 0.27 + ((i / 2) % each + 0.5) * 0.54 / each
		var hook := on_wall(5, u, 1.60 - row * 0.29, 0.055)
		it.add(Outfit.piece(ids[i]), hook * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, 0.0)), hook.origin)


func _set_bags(it: Hung, ids: Array) -> void:
	for i in mini(ids.size(), 6):
		if Game.is_wearing(ids[i]):
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := on_wall(2, side * 1.27, 1.72 - (i / 2) * 0.52, 0.17)
		it.add(Outfit.piece(ids[i]), at * Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3.ZERO), at.origin)


# ------------------------------------------------------------ the dress forms

func outfits() -> Array:
	var kept: Array = Game.extra.get("outfits", [])
	var out := []
	for k in FORMS:
		var one: Dictionary = kept[k] if k < kept.size() and kept[k] is Dictionary else {}
		var good := {}
		for part: String in one:
			if Game.has(one[part]) and Items.ITEMS.has(one[part]) and Look.suits(one[part], Game.look()):
				good[part] = one[part]
		out.append(good)
	return out


func _keep_outfit(k: int, wearing: Dictionary) -> void:
	var all := outfits()
	all[k] = wearing.duplicate()
	Game.extra["outfits"] = all
	Game.save_game()
	_dress_forms()


func form_at(k: int) -> Transform3D:
	return against(6, (k - (FORMS - 1) * 0.5) * 0.70, 0.125, 0.56) * Transform3D(Basis(Vector3.UP, (k - 1.5) * -0.10), Vector3.ZERO)


func _dress_forms() -> void:
	var it := Hung.new()
	it.layers = 1 << layer_bit()
	var all := outfits()
	_forms_wear = str(all)
	var linens := [{}, {"linen": BLUSH, "mark": [Color("e0a292"), Color("b97b70")]}, {"linen": MINT, "mark": [Color("86b390"), Color("5f8a6c")]}, {"linen": [Color("c4b6dc"), Color("9685b3")], "mark": [Color("a593c4"), Color("7a6999")]}]
	for k in FORMS:
		it.add(Clay.still(null, "home_dummy", linens[k]), form_at(k))
		if not all[k].is_empty():
			it.add(Doll.dressed(all[k], Game.look()), form_at(k) * Transform3D(Basis(), Vector3(0.0, 0.048, 0.0)))
	it.finish()
	if _forms != null:
		_loose = _loose.filter(func(entry: Array) -> bool: return entry[0] != _forms)
		_forms.queue_free()
	_forms = it
	add_child(it)
	it.visible = not is_gone(6)
	note_loose(it, 6)


func _form_text(k: int) -> String:
	var kept: Dictionary = outfits()[k]
	if _busy:
		return ""
	if kept.is_empty():
		return "[E]  Laita asu talteen" if not Game.wearing.is_empty() else ""
	return "[E]  Tyhjennä nukke" if kept == Game.wearing else "[E]  Pue tämä asu"


func _use_form(k: int) -> void:
	var kept: Dictionary = outfits()[k]
	if kept.is_empty():
		Sfx.play("plop", -4.0)
		_keep_outfit(k, Game.wearing)
	elif kept == Game.wearing:
		Sfx.play("blip", -4.0, 0.8)
		_keep_outfit(k, {})
	else:
		change_into(kept)


# ------------------------------------------------------------ the podium and the boxes

func _build_middle() -> void:
	# A red carpet from the door to the podium.
	var door := on_floor(1.0, 5.02)
	Join.runner(paint, door, 1.15, 3.85, VELVET, Join.GOLD_CLOTH)
	var at := on_floor(PODIUM.x, PODIUM.y)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(1.08, 0.0), Vector2(1.08, 0.055), Vector2(1.06, 0.075), Vector2(0.80, 0.075), Vector2(0.80, 0.135), Vector2(0.78, 0.155), Vector2(0.0, 0.155)], 28), at, CASE_PALE, 0.6)
	paint.add(Paint.hoop(1.08, 0.016, 28, 5), at * Transform3D(Basis(), Vector3(0.0, 0.070, 0.0)), BRASS)
	paint.add(Paint.hoop(0.80, 0.016, 28, 5), at * Transform3D(Basis(), Vector3(0.0, 0.150, 0.0)), BRASS)
	Join.round_rug(paint, at * Transform3D(Basis(), Vector3(0.0, 0.153, 0.0)), [[0.70, VELVET, 16], [0.56, LINEN], [0.52, VELVET]])
	paint.add(Paint.plate(Paint.star(5, 0.36, 0.17), 0.014, 0.004), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.180, 0.0)), Join.GOLD_CLOTH)
	ground_under(Vector2(1.9, 1.9), at, 0.7)
	var cone := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for k in 16:
		var a := k * TAU / 16.0
		points.append(at * Vector3(cos(a) * 1.22, 0.0, sin(a) * 1.22))
		points.append(at * Vector3(cos(a) * 0.80, 0.165, sin(a) * 0.80))
	cone.points = points
	var shape := CollisionShape3D.new()
	shape.shape = cone
	body.add_child(shape)
	spot(at * Transform3D(Basis(), Vector3(0.0, 0.16, 0.0)), "[E]  Vaihda vaatteet", func(_who: Node) -> void: _wardrobe("jacket"), Vector2(0.45, 0.45), 0.5)

	# The pile of hat boxes; from the uppermost jumps a surprise.
	var pile := on_floor(BOXES.x, BOXES.y, 20.0)
	Join.clay(paint, "home_hatbox", pile * Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(1.28, 1.1, 1.28)), Vector3.ZERO), {"one": MINT, "two": LINEN})
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.245, 0.0), Vector2(0.245, 0.05), Vector2(0.235, 0.062), Vector2(0.0, 0.062)], 20), pile * Transform3D(Basis(), Vector3(0.0, 0.225, 0.0)), Pal.LEAF)
	Join.clay(paint, "home_hatbox", pile * Transform3D(Basis(), Vector3(0.012, 0.287, 0.0)))
	ground_under(Vector2(0.4, 0.4), pile)
	solid_round(0.24, 0.58, pile.origin)
	_spring = Node3D.new()
	_spring.transform = pile * Transform3D(Basis(), Vector3(0.012, 0.33, 0.0))
	add_child(_spring)
	part(func(p: Paint) -> void:
		var coil := []
		for k in 34:
			var a := k * TAU / 7.0
			coil.append(Vector3(cos(a) * 0.05, k * 0.0125, sin(a) * 0.05))
		p.add(Paint.tube(coil, 0.007, 5, 1), Transform3D.IDENTITY, BRASS)
		for side: float in [-1.0, 1.0]:
			p.add(Paint.cushion(Vector3(0.13, 0.13, 0.05), 0.012, 0.02, 3), Transform3D(Basis(Vector3.BACK, side * 0.5 + PI * 0.25), Vector3(side * 0.06, 0.47, 0.0)), VELVET if side < 0.0 else Join.GOLD_CLOTH)
		p.add(Paint.plate(Paint.star(5, 0.11, 0.055), 0.03, 0.008), Transform3D(Basis(), Vector3(0.0, 0.52, -0.02)), Join.GOLD_CLOTH), Transform3D.IDENTITY, _spring)
	_spring.scale.y = 0.02
	_lid = Node3D.new()
	_lid.transform = pile * Transform3D(Basis(), Vector3(0.012, 0.495, 0.0))
	_lid.set_meta("at", _lid.position)
	add_child(_lid)
	var lid := Clay.still(_lid, "home_hatbox_lid")
	lid.layers = 1 << layer_bit()
	spot(pile * Transform3D(Basis(), Vector3(0.0, 0.05, 0.0)), func() -> String: return "" if _busy else "[E]  Yllätysasu", _open_box, Vector2(0.25, 0.25), 0.85)


func _open_box(_who: Node) -> void:
	_hops = 2.2
	Sfx.play("boing", -6.0, randf_range(0.95, 1.08))
	change_into(surprise())


## Now and then the lid lifts a little, all by itself: something in there wants out.
func _let_box_hop(delta: float, at: Vector3) -> void:
	var home_at: Vector3 = _lid.get_meta("at")
	if _hops > 0.0:
		_hops -= delta
		var t := 2.2 - _hops
		# Up it flies on its spring, sways, and sinks back.
		var up := 0.62 * (1.0 - exp(-t * 9.0) * cos(t * 17.0)) if t < 1.5 else 0.62 * maxf(0.0, 1.0 - (t - 1.5) / 0.6)
		_lid.position = home_at + Vector3(0.10 * sin(t * 6.0) * exp(-t * 1.4), up * 0.92, 0.0)
		_lid.rotation = Vector3(0.5 * sin(t * 7.0) * exp(-t * 1.6), 0.35, 0.4 * sin(t * 5.3 + 1.0) * exp(-t * 1.4))
		_spring.scale.y = maxf(0.02, up * 1.35)
		_waits = randf_range(4.0, 9.0)
		return
	_waits -= delta
	var peek := 0.0
	if _waits < 0.7:
		peek = absf(sin((0.7 - _waits) / 0.7 * PI * 2.0)) * 0.05 * (1.6 if at.distance_to(home_at) < 2.5 else 1.0)
	if _waits < 0.0:
		_waits = randf_range(3.0, 8.0)
	_lid.position = home_at + Vector3.UP * peek
	_lid.rotation = Vector3(peek * 1.6, 0.35, peek * -1.2)
	_spring.scale.y = 0.02


# ------------------------------------------------------------ the mirror

const MIRROR_WIDE := 1.36
const MIRROR_TALL := 2.12
const WING_WIDE := 0.80
const WING_TALL := 1.86
const WING_TURN := 33.0

func _build_mirror() -> void:
	var frame := on_wall(0, 0.0, 0.24, 0.27)
	var wings := [
		[frame * Transform3D(Basis(), Vector3(0.0, MIRROR_TALL * 0.5, 0.0)), Vector2(MIRROR_WIDE, MIRROR_TALL), 0.62],
		[frame * Transform3D(Basis(), Vector3(MIRROR_WIDE * 0.5 + 0.075, WING_TALL * 0.5, 0.0)) * Transform3D(Basis(Vector3.UP, deg_to_rad(-WING_TURN)), Vector3.ZERO) * Transform3D(Basis(), Vector3(WING_WIDE * 0.5 + 0.05, 0.0, 0.0)), Vector2(WING_WIDE, WING_TALL), 0.36],
		[frame * Transform3D(Basis(), Vector3(-MIRROR_WIDE * 0.5 - 0.075, WING_TALL * 0.5, 0.0)) * Transform3D(Basis(Vector3.UP, deg_to_rad(WING_TURN)), Vector3.ZERO) * Transform3D(Basis(), Vector3(-WING_WIDE * 0.5 - 0.05, 0.0, 0.0)), Vector2(WING_WIDE, WING_TALL), 0.36],
	]
	var lamps := Paint.new()
	for k in 3:
		var at: Transform3D = wings[k][0]
		var big: Vector2 = wings[k][1]
		var arch: float = wings[k][2]
		var glass := Mirror.new()
		glass.fine = 340.0 if k == 0 else 260.0
		glass.turn = -1 if k == 0 else k - 1
		glass.transform = at
		glass.set_up(self, big, arch, ["vaatehuone", "tupa", "makuuhuone"])
		add_child(glass)
		note_loose(glass, 0)
		_mirrors.append(glass)
		# Its frame: a broad wooden one with a golden bead inside, and a board behind.
		var opening := {"u": 0.0, "wide": big.x, "low": -big.y * 0.5, "top": big.y * 0.5, "arch": arch}
		var lines := []
		for more: float in [0.055, -0.004, 0.056]:
			var line := []
			for p: Vector2 in outline_of(opening, more, 16):
				line.append(at * Vector3(p.x, p.y, 0.0))
			line.append(line[0])
			lines.append(line)
		paint.add(Paint.bar(lines[0], 0.125, 0.085, at.basis.z, 0.022, 0), Transform3D.IDENTITY, CASE, 0.8)
		paint.add(Paint.bar(lines[1], 0.022, 0.062, at.basis.z, 0.008, 0), Transform3D.IDENTITY, BRASS)
		var back := outline_of(opening, 0.05, 12)
		paint.add(Paint.plate(back, 0.02, 0.005), at * Transform3D(Basis(), Vector3(0.0, 0.0, -0.035)), CASE)
		# Lamps along the outside.
		var ring := outline_of(opening, 0.057, 20)
		var gone := 0.0
		var next := 0.30
		for i in range(1, ring.size()):
			var a: Vector2 = ring[i - 1]
			var b: Vector2 = ring[i]
			while gone + a.distance_to(b) >= next:
				var p := a.lerp(b, (next - gone) / a.distance_to(b))
				var inner: bool = k > 0 and (p.x < 0.0) == (k == 1) and p.y < big.y * 0.5 - arch
				if not inner:
					paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.024, 0.016), Vector2(0.0, 0.016)], 8), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(p.x, p.y, 0.042)), BRASS)
					lamps.put(Paint.ball(0.031, 9, 6), at * Vector3(p.x, p.y, 0.076), [Color("ffeeb4")])
				next += 0.215 if k == 0 else 0.23
			gone += a.distance_to(b)
	# The feet of it: a low chest with three drawers.
	paint.add(Paint.block(Vector3(MIRROR_WIDE + 0.26, 0.20, 0.36), 0.025), frame * Transform3D(Basis(), Vector3(0.0, -0.135, -0.02)), CASE_PALE, 0.8)
	for k in 3:
		var x := (k - 1) * 0.50
		paint.add(Paint.block(Vector3(0.45, 0.125, 0.03), 0.012), frame * Transform3D(Basis(), Vector3(x, -0.13, 0.165)), CASE, 0.7)
		paint.add(Paint.ball(0.019, 8, 5), frame * Transform3D(Basis(), Vector3(x, -0.125, 0.19)), BRASS)
	for side: float in [-1.0, 1.0]:
		var low := frame * Transform3D(Basis(), Vector3(side * (MIRROR_WIDE * 0.5 + 0.075), 0.0, 0.0)) * Transform3D(Basis(Vector3.UP, deg_to_rad(-WING_TURN * side)), Vector3.ZERO)
		paint.add(Paint.block(Vector3(WING_WIDE + 0.14, 0.07, 0.13), 0.02), low * Transform3D(Basis(), Vector3(side * (WING_WIDE * 0.5 + 0.05), -0.05, 0.0)), CASE_PALE, 0.8)
		for far: float in [0.12, WING_WIDE - 0.02]:
			paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.020, 0.05), Vector2(0.034, 0.16), Vector2(0.0, 0.16)], 8), low * Transform3D(Basis(), Vector3(side * far, -0.24, 0.0)), CASE)
	Join.clay(paint, "home_crest", frame * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.18), Vector3(0.0, MIRROR_TALL + 0.055, 0.03)))
	ground_under(Vector2(2.4, 0.5), on_wall(0, 0.0, 0.0, 0.2))
	paint.group = 0
	_bulbs = ShaderMaterial.new()
	_bulbs.shader = BULBS
	_bulbs.set_shader_parameter(&"middle", frame * Vector3(0.0, 1.0, 0.0))
	var lit := lamps.shown(false)
	lit.material_override = _bulbs
	add_child(lit)
	note_loose(lit, 0)
	solid(Vector3(1.7, 2.4, 0.5), on_wall(0, 0.0, 0.0, 0.10))
	for side: float in [-1.0, 1.0]:
		solid(Vector3(0.95, 2.2, 0.16), frame * Transform3D(Basis(), Vector3(side * (MIRROR_WIDE * 0.5 + 0.075), -0.24, 0.0)) * Transform3D(Basis(Vector3.UP, deg_to_rad(-WING_TURN * side)), Vector3(0.0, 0.0, 0.0)) * Transform3D(Basis(), Vector3(side * 0.5, 0.0, 0.0)))
	note_loose(lamp(frame * Vector3(0.0, 1.7, 1.0), Color(1.0, 0.88, 0.68), 0.95, 3.6), 0)
	spot(frame * Transform3D(Basis(), Vector3(0.0, -0.24, 0.75)), "[E]  Peili", _look_in_mirror, Vector2(0.55, 0.30), 0.55)
	RenderingServer.frame_pre_draw.connect(_draw_mirrors)


# ------------------------------------------------------------ furniture along the walls

## The carved board on top of a piece of furniture `wide` metres wide: a low wave with a pair of cat's ears.
static func _crown(wide: float) -> Array:
	var h := wide * 0.5
	return [Vector2(-h, 0.0), Vector2(h, 0.0), Vector2(h, 0.075), Vector2(h * 0.86, 0.12), Vector2(h * 0.62, 0.10), Vector2(h * 0.40, 0.13), Vector2(0.29, 0.20), Vector2(0.25, 0.37), Vector2(0.225, 0.385),
			Vector2(0.10, 0.275), Vector2(0.0, 0.262), Vector2(-0.10, 0.275), Vector2(-0.225, 0.385), Vector2(-0.25, 0.37), Vector2(-0.29, 0.20), Vector2(-h * 0.40, 0.13), Vector2(-h * 0.62, 0.10), Vector2(-h * 0.86, 0.12), Vector2(-h, 0.075)]


func _put_crown(at: Transform3D, wide: float, what: Array, colors: Array) -> void:
	paint.add(Paint.plate(_crown(wide), 0.05, 0.012), at, CASE, 0.6)
	paint.add(Paint.plate(_crown(wide - 0.14).map(func(p: Vector2) -> Vector2: return Vector2(p.x, p.y * 0.72)), 0.02, 0.006), at * Transform3D(Basis(), Vector3(0.0, 0.022, 0.026)), CASE_PALE, 0.4)
	paint.add(Paint.plate(what, 0.03, 0.009), at * Transform3D(Basis(), Vector3(0.0, 0.125, 0.045)), colors)


## An open wardrobe with two rails, under a scalloped canopy.
func _build_bay(wall: int) -> void:
	var at := on_wall(wall, 0.0)
	var wide := 2.52
	for side: float in [-1.0, 1.0]:
		Join.post(paint, at * Transform3D(Basis(), Vector3(side * wide * 0.5, 0.06, 0.52)), 1.96, 0.034, CASE)
		for up: float in [RAIL_HIGH, RAIL_LOW]:
			paint.add(Paint.bar([at * Vector3(side * wide * 0.5, up, 0.0), at * Vector3(side * wide * 0.5, up, 0.52)], 0.05, 0.05, Vector3.UP, 0.012, 0), Transform3D.IDENTITY, CASE)
			paint.add(Paint.hoop(0.026, 0.012, 10, 5), at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * (wide * 0.5 - 0.03), up, 0.31)), BRASS)
	for up: float in [RAIL_HIGH, RAIL_LOW]:
		paint.add(Paint.tube([Vector3(-wide * 0.5, 0.0, 0.0), Vector3(0.0, -0.008, 0.0), Vector3(wide * 0.5, 0.0, 0.0)], 0.015, 7, 3), at * Transform3D(Basis(), Vector3(0.0, up, 0.31)), BRASS)
	# A calm board behind the clothes, the floor of it, the roof, the cloth and the crown.
	paint.add(Paint.block(Vector3(wide - 0.02, 1.92, 0.02), 0.004), at * Transform3D(Basis(), Vector3(0.0, 1.05, 0.014)), MINT, 0.3)
	for k in 4:
		paint.add(Paint.block(Vector3(0.022, 1.9, 0.012), 0.003), at * Transform3D(Basis(), Vector3((k - 1.5) * wide / 4.0, 1.05, 0.028)), Paint.tone(MINT, -0.07))
	# Paws, hearts and stars are stencilled on it: it is pretty also while there is little to hang on it.
	var pale := Paint.mixed(MINT, LINEN, 0.85)
	for k in 16:
		var where := at * Transform3D(Basis(Vector3.BACK, 0.22 * sin(k * 4.3)), Vector3(((k % 4) - 1.5 + (0.12 if k / 4 % 2 == 0 else -0.12)) * wide / 4.0, 1.77 - 0.37 * (k / 4), 0.026))
		match (k + k / 4 * 2) % 3:
			0:
				paint.add(Paint.plate(Paint.round_edge(0.050, 14, 3, 0.10), 0.004, 0.001), where * Transform3D(Basis(), Vector3(0.0, -0.022, 0.0)), pale)
				for toe in 4:
					var a := PI * (0.20 + 0.20 * toe)
					paint.add(Paint.plate(Paint.round_edge(0.021, 10), 0.004, 0.001), where * Transform3D(Basis(), Vector3(cos(a) * 0.078, sin(a) * 0.072 - 0.012, 0.0)), pale)
			1:
				paint.add(Paint.plate(Paint.heart(0.125), 0.004, 0.001), where, pale)
			2:
				paint.add(Paint.plate(Paint.star(5, 0.074, 0.034), 0.004, 0.001), where, pale)
	# A row of drawers below, one of them not quite shut: something striped wants out.
	paint.add(Paint.block(Vector3(wide - 0.06, 0.29, 0.44), 0.016), at * Transform3D(Basis(), Vector3(0.0, 0.215, 0.235)), CASE, 0.8)
	for k in 4:
		var x := (k - 1.5) * (wide - 0.12) / 4.0
		var out := 0.055 if k == (1 if wall == 1 else 2) else 0.0
		paint.add(Paint.block(Vector3((wide - 0.12) / 4.0 - 0.035, 0.205, 0.03 + out), 0.012), at * Transform3D(Basis(), Vector3(x, 0.215, 0.463 + out * 0.5)), Paint.tone(CASE_PALE, [0.0, 0.03, -0.03, 0.02][k]), 0.8)
		for side: float in [-1.0, 1.0]:
			paint.add(Paint.ball(0.018, 8, 5), at * Transform3D(Basis(), Vector3(x + side * 0.13, 0.225, 0.489 + out)), BRASS)
		if out > 0.0:
			var sock := [Vector3(x - 0.10, 0.325, 0.50), Vector3(x - 0.09, 0.332, 0.535), Vector3(x - 0.085, 0.29, 0.553), Vector3(x - 0.09, 0.235, 0.556)]
			for j in 3:
				paint.add(Paint.bar([sock[j], sock[j + 1]], 0.075, 0.018, Vector3.BACK if j > 0 else Vector3.UP, 0.007), at, VELVET if j % 2 == 0 else LINEN)
	paint.add(Paint.block(Vector3(wide + 0.14, 0.085, 0.62), 0.02), at * Transform3D(Basis(), Vector3(0.0, 0.0425, 0.31)), CASE_PALE, 0.8)
	paint.add(Paint.block(Vector3(wide + 0.20, 0.055, 0.66), 0.018), at * Transform3D(Basis(), Vector3(0.0, 2.04, 0.33)), CASE, 0.8)
	Join.valance(paint, at * Transform3D(Basis(), Vector3(0.0, 2.015, 0.60)), wide - 0.04, 0.21, 12, VELVET, LINEN)
	paint.add(Paint.bar([Vector3(-wide * 0.5, 0.0, 0.0), Vector3(wide * 0.5, 0.0, 0.0)], 0.03, 0.02, Vector3.BACK, 0.006), at * Transform3D(Basis(), Vector3(0.0, 2.002, 0.618)), BRASS)
	_put_crown(at * Transform3D(Basis(), Vector3(0.0, 2.065, 0.60)), wide * 0.86, Paint.heart(0.13), VELVET)
	# What is on its roof.
	if wall == 1:
		Join.clay(paint, "home_hatbox", at * Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 1.05), Vector3(-0.92, 2.07, 0.30)), {"one": BLUSH, "two": LINEN})
		Join.clay(paint, "home_hatbox_lid", at * Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 1.05), Vector3(-0.92, 2.29, 0.30)), {"one": BLUSH, "ribbon": VELVET})
		_suitcase(at * Transform3D(Basis(Vector3.UP, -0.12), Vector3(0.86, 2.07, 0.28)), 0.58, Pal.LEAF)
		_suitcase(at * Transform3D(Basis(Vector3.UP, 0.10), Vector3(0.80, 2.27, 0.28)), 0.46, Pal.GINGER)
	else:
		_suitcase(at * Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.90, 2.07, 0.28)), 0.56, Pal.DENIM)
		Join.clay(paint, "home_hatbox", at * Transform3D(Basis(Vector3.UP, 1.4), Vector3(0.94, 2.07, 0.30)), {"one": Pal.YELLOW, "two": LINEN})
		Join.clay(paint, "home_hatbox_lid", at * Transform3D(Basis(Vector3.UP, 1.4), Vector3(0.94, 2.285, 0.30)), {"one": Pal.LEAF, "ribbon": Pal.YELLOW})
	ground_under(Vector2(wide, 0.6), on_wall(wall, 0.0, 0.0, 0.3))
	paint.group = wall
	solid(Vector3(wide + 0.1, 2.1, 0.60), on_wall(wall, 0.0, 0.0, 0.30))
	# The left half of it is for the upper rail, the right half for the lower one.
	var words := {1: ["[E]  Paidat", "shirt", "[E]  Housut ja hameet", "legs"], 7: ["[E]  Takit", "jacket", "[E]  Mekot ja haalarit", "dress"]}
	for k in 2:
		var for_part: String = words[wall][k * 2 + 1]
		spot(on_wall(wall, (k - 0.5) * wide * 0.5, 0.0, 0.85), _if_any(words[wall][k * 2], [for_part]), func(_who: Node) -> void: _wardrobe(for_part), Vector2(wide * 0.25, 0.1), 0.95)


func _suitcase(at: Transform3D, wide: float, colors: Array) -> void:
	paint.add(Paint.cushion(Vector3(wide, 0.19, 0.36), 0.004, 0.035, 3), at * Transform3D(Basis(), Vector3(0.0, 0.10, 0.0)), colors)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.045, 0.202, 0.372), 0.012), at * Transform3D(Basis(), Vector3(side * wide * 0.27, 0.10, 0.0)), Pal.DARK)
		paint.add(Paint.block(Vector3(0.055, 0.04, 0.02), 0.006), at * Transform3D(Basis(), Vector3(side * wide * 0.27, 0.11, 0.185)), BRASS)
	paint.add(Paint.tube([Vector3(-0.07, 0.09, 0.18), Vector3(-0.05, 0.10, 0.225), Vector3(0.05, 0.10, 0.225), Vector3(0.07, 0.09, 0.18)], 0.011, 6), at, Pal.DARK)


## Shoes below and heads of cats for the hats above.
func _build_shelves() -> void:
	var at := on_wall(3, 0.0)
	var wide := 2.74
	paint.add(Paint.block(Vector3(wide - 0.04, SHELF_TOP - 0.10, 0.02), 0.004), at * Transform3D(Basis(), Vector3(0.0, SHELF_TOP * 0.5 + 0.03, 0.012)), MINT, 0.35)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.055, SHELF_TOP, 0.44), 0.018), at * Transform3D(Basis(), Vector3(side * wide * 0.5, SHELF_TOP * 0.5, 0.22)), CASE, 0.8)
		paint.add(Paint.ball(0.045, 9, 6), at * Transform3D(Basis(), Vector3(side * wide * 0.5, SHELF_TOP + 0.05, 0.40)), BRASS)
	var tones := Paint.tones(CASE_PALE, 0.07)
	var boards := SHOES + HATS + [SHELF_TOP]
	for k in boards.size():
		# (The higher ones are not so deep: the hats below them are to be seen from above.)
		var deep: float = 0.43 if k < 4 else [0.37, 0.31, 0.42][k - 4]
		var middle := deep * 0.5 + 0.005
		paint.add(Paint.bar([Vector3(-wide * 0.5, 0.0, middle), Vector3(-wide * 0.17, -0.008, middle), Vector3(wide * 0.17, -0.008, middle), Vector3(wide * 0.5, 0.0, middle)], deep, 0.036, Vector3.UP, 0.012, 0), at * Transform3D(Basis(), Vector3(0.0, boards[k], 0.0)), tones[(k * 3) % 4], 0.8)
		# A little edge of cloth on the boards of the hats, and the skirting.
		if k in [3, 4, 5]:
			Join.valance(paint, at * Transform3D(Basis(), Vector3(0.0, boards[k] - 0.012, deep + 0.008)), wide - 0.08, 0.055, 26, LINEN, BLUSH)
	paint.add(Paint.block(Vector3(wide, 0.09, 0.03), 0.01), at * Transform3D(Basis(), Vector3(0.0, 0.045, 0.40)), CASE, 0.8)
	ground_under(Vector2(wide, 0.44), on_wall(3, 0.0, 0.0, 0.22))
	paint.group = 3
	solid(Vector3(wide + 0.05, 2.3, 0.44), on_wall(3, 0.0, 0.0, 0.22))
	spot(on_wall(3, -wide * 0.25, 0.0, 0.72), _if_any("[E]  Hatut ja lasit", ["head", "glasses"]), func(_who: Node) -> void: _wardrobe("head"), Vector2(wide * 0.25, 0.1), 0.95)
	spot(on_wall(3, wide * 0.25, 0.0, 0.72), _if_any("[E]  Kengät ja sukat", ["feet", "socks"]), func(_who: Node) -> void: _wardrobe("feet"), Vector2(wide * 0.25, 0.1), 0.95)


## The dressing table with its mirror, and boards for the necklaces on both sides of it.
func _build_table() -> void:
	var at := on_wall(5, 0.0)
	# The top is shaped like a bean, and a frill of cloth hangs round it.
	var bean := []
	for k in 28:
		var a := k * TAU / 28.0
		var x := cos(a) * 0.78
		var y := sin(a) * 0.29
		if y < 0.0:
			y *= 1.0 - 0.42 * exp(-x * x * 7.0)
		else:
			y = minf(y * 1.4, 0.27)
		bean.append(Vector2(x, -y))
	paint.add(Paint.plate(bean, 0.045, 0.014), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.535, 0.31)), LINEN)
	for layer: Array in [[0.505, 0.09, 0.93, BLUSH, 0.020], [0.505, 0.035, 0.90, BLUSH, 0.0]]:
		if layer[4] > 0.0:
			continue
		var rows := []
		for j in 5:
			var v := j / 4.0
			var row := PackedVector3Array()
			for k in 84:
				var t := k / 84.0 * 28.0
				var p: Vector2 = (bean[int(t)] as Vector2).lerp(bean[(int(t) + 1) % 28], fposmod(t, 1.0)) * float(layer[2])
				var fold := 1.0 + (1.0 - v) * 0.055 * sin(k * TAU / 6.0)
				row.append(Vector3(p.x * fold, lerpf(layer[1], layer[0], v), 0.31 - p.y * fold))
			rows.append(row)
		paint.add(Paint.sheet(rows, true, true), at, layer[3])
	paint.add(Paint.tube(range(29).map(func(k: int) -> Vector3: return Vector3(bean[k % 28].x * 0.955, 0.488, 0.31 - bean[k % 28].y * 0.955)), 0.013, 5, 1), at, Join.GOLD_CLOTH)
	# Its mirror has a pair of ears, and seven lamps.
	var glass := at * Transform3D(Basis(), Vector3(0.0, 1.02, 0.10))
	var upright := Basis(Vector3.RIGHT, PI * 0.5)
	paint.add(Paint.plate(Paint.round_edge(0.30, 26), 0.03, 0.006), glass, [Color("dfeee6"), Color("b4d0cb")])
	paint.add(Paint.hoop(0.315, 0.036, 26, 7), glass * Transform3D(upright, Vector3(0.0, 0.0, 0.012)), BRASS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.plate([Vector2(-0.085, -0.03), Vector2(0.085, -0.03), Vector2(0.030, 0.125), Vector2(0.0, 0.145), Vector2(-0.030, 0.125)], 0.05, 0.016), glass * Transform3D(Basis(Vector3.BACK, -side * 0.62), Vector3(side * 0.205, 0.265, 0.006)), BRASS)
		paint.add(Paint.plate([Vector2(-0.045, 0.0), Vector2(0.045, 0.0), Vector2(0.0, 0.092)], 0.02, 0.006), glass * Transform3D(Basis(Vector3.BACK, -side * 0.62), Vector3(side * 0.205, 0.265, 0.030)), BLUSH)
		paint.add(Paint.plate([Vector2(-0.02, -0.16), Vector2(0.02, -0.16), Vector2(0.12, 0.16), Vector2(0.08, 0.16)], 0.012, 0.003), glass * Transform3D(Basis(), Vector3(-0.10 + side * 0.045, 0.05, 0.017)), [Color("f4fbf4"), Color("d7e9e3")])
	for k in 7:
		var a := PI * (0.20 + 0.60 * k / 6.0)
		if k in [1, 5]:
			continue
		paint.add(Paint.ball(0.026, 8, 5), glass * Transform3D(Basis(), Vector3(cos(a) * 0.318, sin(a) * 0.318, 0.055)), Join.GLOW)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.10, 0.02), Vector2(0.03, 0.04), Vector2(0.025, 0.14), Vector2(0.0, 0.14)], 12), at * Transform3D(Basis(), Vector3(0.0, 0.557, 0.10)), BRASS)
	_small_things(at * Transform3D(Basis(), Vector3(0.0, 0.558, 0.31)))
	# Velvet boards with hooks.
	for side: float in [-1.0, 1.0]:
		var board := at * Transform3D(Basis(), Vector3(side * 0.93, 1.37, 0.022))
		paint.add(Paint.plate(Paint.round_rect(0.66, 0.74, 0.09), 0.035, 0.012), board, CASE)
		paint.add(Paint.plate(Paint.round_rect(0.57, 0.65, 0.06), 0.02, 0.006), board * Transform3D(Basis(), Vector3(0.0, 0.0, 0.017)), Pal.LEAF)
		for row in 2:
			for k in 4:
				paint.add(Paint.ball(0.011, 6, 4), board * Transform3D(Basis(), Vector3(-0.27 + (k + 0.5) * 0.135, 0.232 - row * 0.29, 0.034)), BRASS)
	# The board with the pegs above.
	paint.add(Paint.bar([Vector3(-1.40, 0.0, 0.0), Vector3(1.40, 0.0, 0.0)], 0.13, 0.035, Vector3.BACK, 0.014), at * Transform3D(Basis(), Vector3(0.0, 2.06, 0.02)), CASE, 0.8)
	ground_under(Vector2(1.5, 0.55), on_wall(5, 0.0, 0.0, 0.3))
	paint.group = 5
	solid(Vector3(1.5, 0.56, 0.52), on_wall(5, 0.0, 0.0, 0.28))
	Join.clay(paint, "home_pouf", on_wall(5, 0.0, 0.0, 1.0) * Transform3D(Basis.from_scale(Vector3(0.82, 1.0, 0.82)), Vector3.ZERO))
	ground_under(Vector2(0.4, 0.4), on_wall(5, 0.0, 0.0, 1.0))
	paint.group = 5
	solid_round(0.30, 0.29, on_wall(5, 0.0, 0.0, 1.0).origin)
	spot(on_wall(5, -0.95, 0.0, 0.65), _if_any("[E]  Korut", ["necklace"]), func(_who: Node) -> void: _wardrobe("necklace"), Vector2(0.35, 0.2), 0.85)
	spot(on_wall(5, 0.95, 0.0, 0.65), _if_any("[E]  Huivit ja käsineet", ["neck", "hands"]), func(_who: Node) -> void: _wardrobe("neck"), Vector2(0.35, 0.2), 0.85)


## A brush, bottles, a jar of buttons and a little cat on the dressing table.
func _small_things(at: Transform3D) -> void:
	var bottle := func(x: float, z: float, size: float, colors: Array, top: Array) -> void:
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.042, 0.02), Vector2(0.036, 0.055), Vector2(0.013, 0.07), Vector2(0.013, 0.085), Vector2(0.0, 0.085)], 10), at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(x, 0.0, z)), colors)
		paint.add(Paint.ball(0.019 * size, 8, 5), at * Transform3D(Basis(), Vector3(x, 0.098 * size, z)), top)
	bottle.call(-0.52, -0.05, 1.15, Pal.ROSE, BRASS)
	bottle.call(-0.42, 0.05, 0.85, Pal.CLOTH["SKY"], LINEN)
	bottle.call(-0.40, -0.10, 1.0, Pal.CLOTH["MINT"], VELVET)
	# The brush.
	paint.add(Paint.plate(Paint.round_rect(0.075, 0.12, 0.036), 0.022, 0.008), at * Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.34, 0.014, 0.08)), VELVET)
	paint.add(Paint.bar([Vector3(0.0, 0.0, 0.05), Vector3(0.0, 0.004, 0.10), Vector3(0.0, 0.0, 0.17)], [0.018, 0.024, 0.016], 0.016, Vector3.UP, 0.005), at * Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.34, 0.014, 0.08)), VELVET)
	# Spools of ribbon.
	for k in 3:
		var where := Vector3(0.50 - k * 0.075, 0.0, -0.10 + k * 0.03)
		var color: Array = [Pal.YELLOW, Pal.LEAF, Pal.ROSE][k]
		paint.add(Paint.drum(0.030, 0.030, 0.010, 10), at * Transform3D(Basis(), where), CASE_PALE)
		paint.add(Paint.drum(0.022, 0.022, 0.040, 10), at * Transform3D(Basis(), where + Vector3.UP * 0.010), color)
		paint.add(Paint.drum(0.030, 0.030, 0.010, 10), at * Transform3D(Basis(), where + Vector3.UP * 0.050), CASE_PALE)


## The little stage with the four dress forms.
func _build_stage() -> void:
	var at := on_wall(6, 0.0)
	var rim := [Vector2(-1.52, 0.0), Vector2(1.52, 0.0)]
	for k in 17:
		var a := k * PI / 16.0
		rim.append(Vector2(cos(a) * 1.52, 0.55 + sin(a) * 0.42))
	var lie := Basis(Vector3.RIGHT, PI * 0.5)
	paint.add(Paint.plate(rim, 0.105, 0.012), at * Transform3D(lie, Vector3(0.0, 0.0525, 0.0)), CASE, 0.6)
	paint.add(Paint.plate(rim.map(func(p: Vector2) -> Vector2: return Vector2(p.x * 0.975, p.y * 0.965)), 0.03, 0.01), at * Transform3D(lie, Vector3(0.0, 0.110, 0.0)), CASE_PALE, 0.8)
	# The sky behind them, with a moon and stars.
	paint.add(Paint.block(Vector3(2.96, 2.14, 0.02), 0.004), at * Transform3D(Basis(), Vector3(0.0, 1.20, 0.014)), NIGHT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 26:
		var x := -1.38 + 2.76 * fposmod(k * 0.618 + 0.13, 1.0)
		var y := lerpf(0.75, 2.12, rng.randf())
		var big := rng.randf_range(0.022, 0.05)
		paint.add(Paint.plate(Paint.star(5, big, big * 0.45), 0.01, 0.002), at * Transform3D(Basis(Vector3.BACK, rng.randf() * TAU), Vector3(x, y, 0.028)), [Color("ffe9a6"), Color("d9b368")])
	var moon := []
	for k in 13:
		var a := -PI * 0.5 + k * PI / 12.0
		moon.append(Vector2(cos(a), sin(a)) * 0.17)
	for k in range(11, 0, -1):
		var a := -PI * 0.5 + k * PI / 12.0
		moon.append(Vector2(cos(a) * 0.085, sin(a) * 0.17))
	paint.add(Paint.plate(moon, 0.02, 0.005), at * Transform3D(Basis(Vector3.BACK, 0.35), Vector3(0.76, 1.86, 0.03)), [Color("ffe9a6"), Color("e0b45e")])
	curtains(func(p: Paint, cloth: Array, tie: Array) -> void:
		Join.curtains(p, at * Transform3D(Basis(), Vector3(0.0, 2.36, 0.62)), 3.02, 2.20, 0.62, cloth, tie)
		Join.valance(p, at * Transform3D(Basis(), Vector3(0.0, 2.36, 0.68)), 2.96, 0.27, 9, cloth, Paint.tone(cloth, 0.10)), VELVET)
	paint.add(Paint.bar([Vector3(-1.50, 0.0, 0.0), Vector3(1.50, 0.0, 0.0)], 0.035, 0.02, Vector3.BACK, 0.006), at * Transform3D(Basis(), Vector3(0.0, 2.352, 0.70)), Join.GOLD_CLOTH)
	# Lamps along its edge, each in a shell.
	for k in 7:
		var a := PI * (0.10 + 0.80 * k / 6.0)
		var lamp_at := at * Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 1.45, 0.125, 0.55 + sin(a) * 0.36))
		paint.add(Paint.ball(0.034, 8, 5), lamp_at * Transform3D(Basis(), Vector3(0.0, 0.026, -0.012)), Join.GLOW)
		var shell_rows := []
		for j in 4:
			var v := j / 3.0
			var row := PackedVector3Array()
			for i in 7:
				var b := PI * i / 6.0
				row.append(Vector3(cos(b) * (0.052 + 0.012 * v), 0.085 * v * (0.75 + 0.25 * sin(b)), sin(b) * 0.030 * (1.0 - v * 0.4) + 0.012))
			shell_rows.append(row)
		paint.add(Paint.sheet(shell_rows), lamp_at, BRASS)
		paint.add(Paint.sheet(shell_rows, false, true), lamp_at, BRASS)
	solid(Vector3(3.0, 0.12, 0.95), on_wall(6, 0.0, 0.0, 0.48))
	for k in FORMS:
		solid_round(0.16, 1.2, form_at(k).origin)
		spot(against(6, (k - 1.5) * 0.70, 0.12, 1.12), _form_text.bind(k), func(_who: Node) -> void: _use_form(k), Vector2(0.30, 0.25), 0.8)
	paint.group = 6
	note_loose(lamp(at * Vector3(0.0, 1.75, 1.15), Color(1.0, 0.84, 0.62), 0.6, 2.7), 6)


## Curtains at the door from the tupa, and pegs for bags at the other one.
func _build_door() -> void:
	paint.group = 4
	curtains(func(p: Paint, cloth: Array, tie: Array) -> void: Join.curtains(p, on_wall(4, 0.0, 2.72, 0.14), 3.06, 2.68, 0.60, cloth, tie), VELVET)
	for side: float in [-1.0, 1.0]:
		for k in 2:
			paint.add(Paint.tube([Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0.0, 0.07), Vector3(0.0, 0.03, 0.10)], 0.010, 6), on_wall(2, side * 1.27, 1.74 - k * 0.52, 0.03), BRASS)
			paint.add(Paint.plate(Paint.round_edge(0.05, 14), 0.02, 0.006), on_wall(2, side * 1.27, 1.74 - k * 0.52, 0.012), CASE)


## Three relations in golden frames: one with a bow tie, one with pearls, one with a flower.
func _build_portraits(wall: int, up: float) -> void:
	var furs := [{"wood": [Color("c9bfb2"), Color("938a80")], "mark": [Color("9b9188"), Color("6f675f")]}, {"wood": [Color("f3e6cb"), Color("cdb491")], "mark": [Color("e2a765"), Color("ae7445")]},
			{"wood": [Color("58504f"), Color("3c3537")], "mark": [Color("453f3e"), Color("2f2a2b")]}]
	var backs := [Pal.LEAF, NIGHT, BLUSH]
	for k in 3:
		var tall := 0.40 if k == 1 else 0.33
		var at := on_wall(wall, (k - 1) * 0.86, up + (0.07 if k == 1 else 0.0), 0.02) * Transform3D(Basis(Vector3.BACK, [0.03, 0.0, -0.04][k]), Vector3.ZERO)
		var egg: Array = Paint.round_edge(tall, 28).map(func(p: Vector2) -> Vector2: return Vector2(p.x * 0.80, p.y))
		paint.add(Paint.plate(egg, 0.03, 0.006), at, backs[k])
		var line := []
		for p: Vector2 in egg + [egg[0]]:
			line.append(at * Vector3(p.x * 1.04, p.y * 1.04, 0.012))
		paint.add(Paint.bar(line, 0.062, 0.05, at.basis.z, 0.016, 0), Transform3D.IDENTITY, BRASS)
		paint.add(Paint.tube([Vector3(-0.05, tall * 1.02, 0.0), Vector3(0.0, tall * 1.02 + 0.13, -0.005), Vector3(0.05, tall * 1.02, 0.0)], 0.005, 4, 1), at, Pal.DARK)
		paint.add(Paint.ball(0.017, 7, 5), at * Transform3D(Basis(), Vector3(0.0, tall * 1.02 + 0.13, 0.0)), BRASS)
		# The shoulders in their best clothes, and the head, all as flat as a medal.
		var flat := at * Transform3D(Basis.from_scale(Vector3(tall / 0.40, tall / 0.40, 0.30 * tall / 0.40)), Vector3(0.0, -tall * 0.93, 0.02))
		var coat: Array = [NIGHT, VELVET, Pal.LEAF][k]
		paint.add(Paint.plate([Vector2(-0.17, 0.05), Vector2(0.17, 0.05), Vector2(0.155, 0.16), Vector2(0.09, 0.235), Vector2(-0.09, 0.235), Vector2(-0.155, 0.16)], 0.16, 0.05), flat, coat)
		Join.clay(paint, "home_cat_head", flat * Transform3D(Basis(Vector3.UP, PI + [0.25, 0.0, -0.25][k]).scaled(Vector3.ONE * 1.12), Vector3(0.0, 0.055, 0.04)), furs[k])
		if k == 0:
			for side: float in [-1.0, 1.0]:
				paint.add(Paint.plate([Vector2(0.0, -0.012), Vector2(side * 0.07, -0.04), Vector2(side * 0.07, 0.04), Vector2(0.0, 0.012)], 0.10, 0.012), flat * Transform3D(Basis(), Vector3(0.0, 0.200, 0.16)), VELVET)
			paint.add(Paint.ball(0.02, 8, 5), flat * Transform3D(Basis(), Vector3(0.0, 0.200, 0.22)), VELVET)
		elif k == 1:
			for j in 9:
				var a := PI * (1.12 + 0.76 * j / 8.0)
				paint.add(Paint.ball(0.017, 7, 5), flat * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 2.0)), Vector3(cos(a) * 0.115, 0.245 + sin(a) * 0.075, 0.17)), LINEN)
		else:
			for j in 5:
				paint.add(Paint.ball(0.022, 7, 5), flat * Transform3D(Basis(), Vector3(-0.085 + cos(j * TAU / 5.0) * 0.027, 0.190 + sin(j * TAU / 5.0) * 0.027, 0.10)), Pal.ROSE)
			paint.add(Paint.ball(0.017, 7, 5), flat * Transform3D(Basis(), Vector3(-0.085, 0.190, 0.18)), Pal.YELLOW)


## A lamp like a cat's head under the skylight, and strings of small lamps from there to every corner.
func _build_ceiling_lights() -> void:
	paint.group = CEILING
	var middle := Vector3(Plan.VAATEHUONE_AT.x, ground, Plan.VAATEHUONE_AT.y)
	var hub := middle + Vector3.UP * 3.42
	# The skylight: a low lantern with glass on top.
	var rim := Plan.eight(Plan.VAATEHUONE_AT, 1.05)
	var low := []
	var top := []
	for c: Vector2 in rim + [rim[0]]:
		low.append(Vector3(c.x, ground + high, c.y))
		top.append(Vector3(c.x, ground + high + 0.45, c.y))
	part(func(p: Paint) -> void: p.skin([low, top], [Color("fff4d8"), Color("e2c79a")], false, 0.0, true), Transform3D.IDENTITY)
	paint.add(Paint.bar(low.map(func(p: Vector3) -> Vector3: return p + Vector3.DOWN * 0.02), 0.13, 0.08, Vector3.UP, 0.02, 0), Transform3D.IDENTITY, FRAME, 0.7)
	for k in 4:
		var a: Vector3 = top[k] + Vector3.DOWN * 0.05
		var b: Vector3 = top[k + 4] + Vector3.DOWN * 0.05
		paint.add(Paint.bar([a, b], 0.05, 0.05, Vector3.UP, 0.01, 0), Transform3D.IDENTITY, FRAME)
	var glass := []
	for c: Vector2 in rim:
		glass.append(Vector2(c.x, c.y))
	# (It lets no sunlight through, which would only make a blot on a wall: the shaft of light is made by itself.)
	var sky := part(func(p: Paint) -> void: p.add(Paint.plate(glass, 0.02, 0.004), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, ground + high + 0.45, 0.0)), [Color("fdf3cf")]), Transform3D.IDENTITY, null, true)
	sky.name = "Skylight"
	_shaft = shaft(middle + Vector3.UP * (high + 0.1), on_floor(PODIUM.x, PODIUM.y) * Vector3(0.0, 0.17, 0.0), 0.98, 0.92)
	# Beams from the corners to its rim.
	for k in 8:
		var c: Vector2 = corners[k]
		paint.add(Paint.bar([Vector3(c.x, ground + high - 0.06, c.y), Vector3(rim[k].x, ground + high - 0.03, rim[k].y)], 0.11, 0.12, Vector3.UP, 0.02, 0), Transform3D.IDENTITY, FRAME, 0.7)
	# The lamp.
	paint.add(Paint.tube([hub + Vector3.UP * 0.6, hub + Vector3.DOWN * 0.30], 0.010, 6, 1), Transform3D.IDENTITY, BRASS)
	var globe := middle + Vector3.UP * 2.86
	paint.put(Paint.ball(0.25, 16, 10), globe, [Color("fff0bd")], Vector3.ZERO, Vector3(1.0, 0.88, 0.95))
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.082, 0.0), Vector2(0.060, 0.06), Vector2(0.020, 0.135), Vector2(0.0, 0.145)], 9), Transform3D(Basis(Vector3.BACK, -side * 0.45), globe + Vector3(side * 0.145, 0.155, 0.0)), [Color("ffe08a")])
	paint.put(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.07, 0.03), Vector2(0.02, 0.05), Vector2(0.0, 0.05)], 12), globe + Vector3.UP * 0.21, BRASS)
	paint.put(Paint.ball(0.022, 8, 5), globe + Vector3(0.0, -0.225, 0.0), BRASS)
	for k in 8:
		var c: Vector2 = Plan.VAATEHUONE_AT.lerp(corners[k], 0.965)
		Join.lights(paint, hub, Vector3(c.x, ground + 3.18, c.y), 0.34, 9, [Color("ffe9a6"), Color("ffe9a6"), Color("ffd9a0")].map(func(c2: Color) -> Array: return [c2]))
	lamp(middle + Vector3.UP * 2.45, Color(1.0, 0.87, 0.64), 0.62, 6.2)
