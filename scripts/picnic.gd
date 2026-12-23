extends Node3D
## Picnics on the home planet.
##
## With the basket (item "picnic_basket", from Mummo Ruusu under the old oak of the meadow) chosen in the action bar
## △ spreads the blanket on the grass before her, wherever there is room. What happens then is in picnic/outing.gd;
## who comes where, and for what, in picnic/guests.gd; the album is ui_picnics.gd.
##
## For others:
##   Picnic.album()            what she remembers of her picnics (Game.extra["picnics"], always whole):
##       "count": 4            how many there have been
##       "met": {"duck": 2}    how many times each guest has come (names: Guests.name_of(id))
##       "last": {"park": {"who": ["duck"], "food": ["bread"]}}     the latest one in each place
##       "log": [{"at": "park", "who": [...], "food": [...]}]       the last twelve, the newest last
##       "full": ["park"]      places where she has met everybody
##   Picnic.photo("park")      the photograph of the latest picnic there (512 x 320), or null
##   get_first_node_in_group("picnic").now        the picnic that is going on (outing.gd), or null
##   world.add_part(...) of a place may call prefer(dir) for a spot where a blanket fits well: it is taken when she is near it
##
## home_planet.gd makes this part, sets `world` and adds it to the world.

const Outing := preload("res://scripts/picnic/outing.gd")
const Guests := preload("res://scripts/picnic/guests.gd")
const Cloth := preload("res://scripts/picnic/cloth.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Props := preload("res://scripts/props.gd")
const Pal := preload("res://scripts/pal.gd")
const Sets := preload("res://scripts/clothes_sets.gd")

## Where the grandmother sits, in metres from the middle of the meadow, and what she says.
const RUUSU := Vector2(3.4, -8.6)
const GIFT_LINE := "Tässä sinulle eväskori! Viltti on pohjalla."
const LINES := ["Levitä viltti sinne, missä on kaunista.", "Ankat tulevat, kun viltillä on leipää.", "Karhunpentu tulee, jos sinulla on hunajaa.",
	"Joka paikassa on omat vieraansa.", "Eväät maistuvat ulkona paremmilta."]
## What she gets when she has met everybody of a place, in this order: something to wear, or a new blanket.
const SKY_FOR_CLOTH := 10
const PRIZES := ["wear", "stars", "wear", "daisies", "wear", "stripes", "wear", "paws", "wear", "wear", "wear", "wear"]
const PRIZE_COINS := 25
const STEEPEST := 0.91       # (the cosine of) how steep a slope may be under a blanket
const PHOTO := Vector2i(512, 320)

var world
var now: Node3D
var ruusu: Node3D


static var _photos := {}


func _ready() -> void:
	name = "Picnic"
	add_to_group("picnic")
	_place_ruusu()


# ------------------------------------------------------------ the album

static func album() -> Dictionary:
	var all = Game.extra.get("picnics")
	if typeof(all) != TYPE_DICTIONARY:
		all = {}
		Game.extra["picnics"] = all
	for key: String in ["met", "last"]:
		if typeof(all.get(key)) != TYPE_DICTIONARY:
			all[key] = {}
	for key: String in ["log", "full", "cloths"]:
		if typeof(all.get(key)) != TYPE_ARRAY:
			all[key] = []
	all["count"] = int(all.get("count", 0))
	if typeof(all.get("cloth")) != TYPE_STRING:
		all["cloth"] = "checks"
	return all


static func times_met(id: String) -> int:
	return int(album()["met"].get(id, 0))


## Writes down a picnic. Gives [the guests who came for the first time, the prize ("" for none)].
func remember(place: String, who: Array, food: Array, brought: Array) -> Array:
	var all := album()
	all["count"] += 1
	var news := []
	for id: String in who:
		if not all["met"].has(id):
			news.append(id)
		all["met"][id] = int(all["met"].get(id, 0)) + 1
	var one := {"at": place, "who": who.duplicate(), "food": food.duplicate(), "got": brought.duplicate()}
	all["last"][place] = one
	all["log"].append(one)
	while all["log"].size() > 12:
		all["log"].pop_front()
	var prize := ""
	if not place in all["full"] and Guests.of(place).all(func(id: String) -> bool: return all["met"].has(id)):
		all["full"].append(place)
		prize = _give_prize(all)
	Game.save_game()
	return [news, prize]


func _give_prize(all: Dictionary) -> String:
	var what: String = PRIZES[mini(all["full"].size() - 1, PRIZES.size() - 1)]
	if what == "wear":
		what = garment()
		if what != "":
			Game.add(what)
			return what
	elif not what in all["cloths"]:
		all["cloths"].append(what)
		all["cloth"] = what
		return "cloth:" + what
	Game.coins += PRIZE_COINS
	Game.changed.emit()
	return "coin"


## She has seen this in the clouds or in the stars (outing.gd, picnic/sky_show.gd). The tenth different one brings a
## blanket with the sky on it: gives "cloth:clouds" then, otherwise "".
func seen_in_sky(what: String) -> String:
	var all := album()
	if typeof(all.get("sky")) != TYPE_DICTIONARY:
		all["sky"] = {}
	all["sky"][what] = int(all["sky"].get(what, 0)) + 1
	if all["sky"].size() < SKY_FOR_CLOTH or "clouds" in all["cloths"]:
		return ""
	all["cloths"].append("clouds")
	all["cloth"] = "clouds"
	return "cloth:clouds"


## {figure: how many times}; those of the stars are called "star_cat" and so on.
static func seen_figures() -> Dictionary:
	var sky: Variant = album().get("sky")
	return sky if sky is Dictionary else {}


func cloths() -> Array:
	return ["checks"] + (album()["cloths"] as Array).filter(func(id: Variant) -> bool: return id is String and Cloth.CLOTHS.has(id))


func cloth_now() -> String:
	var mine: String = album()["cloth"]
	return mine if mine in cloths() else "checks"


func next_cloth(way: int) -> void:
	var list := cloths()
	album()["cloth"] = list[posmod(list.find(cloth_now()) + way, list.size())]


## What a guest has with it today: always something the first time, and now and then later. "" for nothing.
func gift_of(id: String) -> String:
	if times_met(id) > 0 and randf() > 0.3:
		return ""
	return Guests.GUESTS[id].get("brings", "")


## Gives it to her. The id of the thing, or "" when it was coins.
func take_gift(what: String) -> String:
	match what:
		"coins":
			Game.coins += 3
			Game.changed.emit()
			return ""
		"bottle":
			return Game.found_bottle()
	Game.add(what)
	return what


# ------------------------------------------------------------ the photographs

static func _photo_file(place: String) -> String:
	return "%s_picnic_%s.jpg" % [Game.save_path.trim_suffix(".json"), place]


static func photo(place: String) -> Texture2D:
	var key := _photo_file(place)
	if not _photos.has(key):
		_photos[key] = null
		if album()["last"].has(place) and FileAccess.file_exists(key):
			var image := Image.load_from_file(key)
			if image != null and not image.is_empty():
				_photos[key] = ImageTexture.create_from_image(image)
	return _photos[key]


## Takes one of a picnic, with a camera of its own: nothing of the screen is in it.
func photograph(outing: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var room := SubViewport.new()
	room.size = PHOTO
	room.msaa_3d = Viewport.MSAA_4X
	room.world_3d = outing.get_world_3d()
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var lens := Camera3D.new()
	lens.fov = 39.0
	lens.near = 0.1
	lens.far = 400.0
	room.add_child(lens)
	add_child(room)
	lens.global_transform = outing.photo_view()
	lens.current = true
	var key := _photo_file(outing.place)
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	var image := room.get_texture().get_image()
	room.queue_free()
	if image == null or image.is_empty():
		return
	image.convert(Image.FORMAT_RGB8)
	_photos[key] = ImageTexture.create_from_image(image)
	if Game.save_enabled:
		image.save_jpg(key, 0.86)


# ------------------------------------------------------------ choosing a place

## △ with the basket.
func call_here() -> void:
	var player = world.player
	if now != null or player.riding or player.indoors or player.swimming or not visible or world.space.here != world:
		return
	if not player.is_on_floor():
		return
	var place = find_spot(player.global_position, player.facing)
	if place == null:
		Sfx.play("nope", -4.0)
		Game.toast.emit("Tässä ei ole tilaa viltille.")
		return
	now = Outing.new()
	now.picnic = self
	now.world = world
	now.player = player
	now.over.connect(func() -> void: now = null, CONNECT_ONE_SHOT)
	now.transform = place
	world.add_child(now)


## Room for a blanket before her, or to one side: the frame of its middle, with -z away from where she will stand. null: none.
func find_spot(from: Vector3, ahead: Vector3) -> Variant:
	var up := from.normalized()
	ahead = (ahead - up * ahead.dot(up)).normalized()
	if world.planet.over_ground(from) > 0.5:
		return null
	for far: float in [1.52, 2.1, 2.9, 3.8, 4.8, 6.0]:
		for turn: float in [0.0, 0.35, -0.35, 0.75, -0.75, 1.2, -1.2, 1.8, -1.8, 2.5, -2.5, PI]:
			var way := ahead.rotated(up, turn)
			var dir := (from + way * far).normalized()
			var at := Transform3D(world.planet.upright_basis(dir, (from + way * (far + 2.0)).normalized()), world.planet.ground_point(dir))
			if fits(at) and (far < 2.5 or _way_is_free(from, at)):
				return at
	return null


## She runs there by herself: nothing solid (and no water) may be between her and the edge of the blanket.
func _way_is_free(from: Vector3, at: Transform3D) -> bool:
	var to := at * Vector3(0.0, 0.0, 1.52)
	for i in 5:
		if world.planet.bank_distance(from.lerp(to, i / 4.0).normalized()) < 0.2:
			return false
	for side: float in [-0.25, 0.25]:
		var aside := at.basis.x * side
		var ray := PhysicsRayQueryParameters3D.create(from + from.normalized() * 0.55 + aside, to + to.normalized() * 0.55 + aside, 1 | 4)
		ray.exclude = [world.player.get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true


func fits(at: Transform3D) -> bool:
	var planet = world.planet
	var middle := at.origin.normalized()
	if planet.track_distance(middle) < 3.4 or planet.high_distance(middle) < 3.3:
		return false
	# (The whole night town counts as shut, but its lawns are fine for a picnic: what stands there is found below.)
	if world.is_shut(middle) and middle.dot(-planet.plaza_dir) < cos(world.NIGHT_TOWN_SIZE / planet.ground_radius):
		return false
	# The ground may slope, but it must be even: `lean` lies on it as the blanket will.
	var ground := func(x: float, z: float) -> Vector3: return planet.ground_point((at * Vector3(x, 0.0, z)).normalized())
	var right: Vector3 = ((ground.call(1.0, 0.0) as Vector3) - (ground.call(-1.0, 0.0) as Vector3)).normalized()
	var back: Vector3 = ((ground.call(0.0, 1.0) as Vector3) - (ground.call(0.0, -1.0) as Vector3)).normalized()
	var over := back.cross(right).normalized()
	if over.dot(middle) < STEEPEST:
		return false
	var lean := Transform3D(Basis(right, over, right.cross(over)), at.origin)
	for z: float in [-1.0, 0.0, 1.0]:
		for x: float in [-1.0, 0.0, 1.0]:
			var there: Vector3 = ground.call(x * Cloth.HALF.x, z * (Cloth.HALF.y + 0.1))
			var dir := there.normalized()
			if planet.path_distance(dir) < 0.6 or planet.bank_distance(dir) < 0.25 or absf((lean.affine_inverse() * there).y) > 0.16:
				return false
	# Nothing stands there: no bench, no trunk, no cat.
	var look := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Cloth.HALF.x * 2.0 + 0.1, 0.7, Cloth.HALF.y * 2.0)
	look.shape = box
	look.transform = lean.translated_local(Vector3(0.0, 0.62, 0.0))
	look.collision_mask = 1 | 4
	look.exclude = [world.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty()


# ------------------------------------------------------------ the grandmother

## Something to wear that no shop sells and that she does not have yet, or "".
func garment() -> String:
	return Sets.gift("picnic", "boy" if String(Game.look().get("kind", "girl")) == "boy" else "girl", Game.has)


func _place_ruusu() -> void:
	var dir: Vector3 = world.around(world.MEADOW_AT, RUUSU)
	var toward: Vector3 = world.around(world.MEADOW_AT, RUUSU + Vector2(1.2, -3.0))
	var things := Props.start(world)
	things.put("blanket:striped", world.around(world.MEADOW_AT, RUUSU + Vector2(-0.35, 0.15)), toward)
	things.put("picnic_basket", world.around(world.MEADOW_AT, RUUSU + Vector2(-1.25, -0.1)), toward, {"turn": 24})
	things.put("cushion", dir, toward, {"turn": 12})
	things.finish()
	ruusu = BusyCat.place(world, dir, toward, {"name": "Mummo Ruusu", "coat": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.GINGER, "tail_tip": Pal.GINGER, "tip_length": 0.4},
		"gear": "glasses,flower_rose", "work": "knit", "also": ["drink", "wave"], "tool": {"yarn": Pal.ROSE, "yarn2": Pal.WHITE}, "lines": LINES if Game.has("picnic_basket") else [GIFT_LINE]})
	ruusu.called.connect(_talked)


## The first time she gives the basket away.
func _talked(what: String) -> void:
	if what != "talk" or Game.has("picnic_basket"):
		return
	ruusu.lines = LINES
	ruusu._last_line = 0
	var hud := get_tree().root.find_child("Hud", true, false)
	while hud != null and is_inside_tree() and hud._talk_box.visible:
		await get_tree().process_frame
	give_basket()


func give_basket() -> void:
	if Game.has("picnic_basket"):
		return
	Game.add("picnic_basket")
	var at := Game.bar_items().find("picnic_basket")
	if at >= 0:
		Game.bar_index = at
		Game.changed.emit()
	Sfx.play("catch")
	world.player.girl.celebrate()
	Game.toast.emit("Eväskori! Paina △, niin viltti lentää nurmelle.")
	Game.save_game()
