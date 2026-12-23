extends Node3D
## The coat rack (naulakko), in the clothes shop and in her home. Everything
## she owns but is not wearing can be seen on it: jackets on the upper rail,
## dresses and scarves on the lower one, hats on the shelf on top, necklaces on
## hooks along the edge of that shelf and boots on the board at the bottom. When she takes something off it appears here, and
## when she puts it on only an empty hanger is left.
##
## □ opens the window for changing clothes. It stands on this node's position
## and its front is toward -Z.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Items := preload("res://scripts/items.gd")
const Outfit := preload("res://scripts/outfit.gd")

const WIDTH := 2.5
const SHELF_HEIGHT := 1.42
const UPPER_RAIL := 1.26
const LOWER_RAIL := 0.74
const BOARD_HEIGHT := 0.14

var _clothes: Node3D
## What was on the rack last time, so it is only filled again when that changes.
var _shown := ""


func _ready() -> void:
	add_to_group("interactable")
	_build()
	_clothes = Build.pivot(self)
	Game.changed.connect(_refresh)
	_refresh()


## A little further than the true distance, so that a shop counter next to the
## rack wins when she stands between the two.
func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_transform * Vector3(0.0, 0.0, -0.3)) + 0.5


func prompt() -> String:
	return "[E]  Naulakko"


func interact(_player: Node) -> void:
	Game.shop_requested.emit("wardrobe")


## The ids of everything hanging on the rack now.
func hanging() -> Array:
	var ids := []
	for i in Items.WARDROBE.size():
		for id in Items.on_rack(i, Game.look()["kind"]):
			if Game.has(id) and not Game.is_wearing(id):
				ids.append(id)
	return ids


# ------------------------------------------------------------ what is on it

func _refresh() -> void:
	var now := ""
	for i in Items.WARDROBE.size():
		for id in Items.on_rack(i, Game.look()["kind"]):
			if Game.has(id):
				now += id + ("- " if Game.is_wearing(id) else "+ ")
	if now == _shown:
		return
	_shown = now
	for child in _clothes.get_children():
		_clothes.remove_child(child)
		child.queue_free()
	# (area sankari) There are more clothes than room now: of each kind the newest ones hang here, each in its
	# own place, so nothing moves about when one is taken. The window shows them all.
	_fill_many(["jacket", "shirt"], UPPER_RAIL, -1.08, 1.08, 9, true)
	_fill_many(["dress", "legs"], LOWER_RAIL, -1.0, 0.5, 6, true)
	_fill_many(["neck"], LOWER_RAIL, 0.62, 1.1, 3, true)
	_fill("necklace", SHELF_HEIGHT - 0.01, -1.12, 1.12, false, -0.235)
	_fill_many(["head", "glasses"], SHELF_HEIGHT + 0.02, -1.0, 1.0, 5, false)
	_fill_many(["feet", "socks"], BOARD_HEIGHT + 0.02, -1.1, 0.2, 4, false)
	_fill_many(["back", "pack"], BOARD_HEIGHT + 0.02, 0.4, 1.0, 2, false)


## The newest `room` things she has for these parts of the body, side by side from `left` to `right`.
func _fill_many(parts: Array, height: float, left: float, right: float, room: int, hangs: bool) -> void:
	var kind: String = Game.look()["kind"]
	var ids: Array = Game.owned.keys().filter(func(id: String) -> bool:
		var item: Dictionary = Items.ITEMS.get(id, {})
		return item.get("wear", "") in parts and not item.get("gadget", false) and item.get("for", kind) == kind)
	ids = ids.slice(-room)
	var places := maxi(ids.size(), mini(room, 4))
	for i in ids.size():
		var x := lerpf(left, right, (i + 0.5) / places)
		if hangs:
			_hanger(Vector3(x, height, 0.0))
		if Game.is_wearing(ids[i]):
			continue
		var piece := Outfit.piece(ids[i])
		piece.position = Vector3(x, height - (0.08 if hangs else 0.0), 0.0)
		# Turned a little, as clothes on a rail are, so that many fit.
		piece.rotation_degrees.y = 38.0 if hangs else 0.0
		_clothes.add_child(piece)


## Puts her clothes for one part of the body side by side from `left` to `right`,
## `front` metres behind the middle of the rack (so less than 0 is in front of it).
func _fill(part: String, height: float, left: float, right: float, hangs: bool, front := 0.0) -> void:
	var ids: Array = Items.clothes_for(part)
	for i in ids.size():
		if not Game.has(ids[i]):
			continue
		var x := lerpf(left, right, (i + 0.5) / ids.size())
		if hangs:
			_hanger(Vector3(x, height, 0.0))
		if Game.is_wearing(ids[i]):
			continue
		var piece := Outfit.piece(ids[i])
		piece.position = Vector3(x, height - (0.08 if hangs else 0.0), front)
		# Turned a little, as clothes on a rail are, so that nine jackets fit.
		piece.rotation_degrees.y = 38.0 if part == "jacket" else 0.0
		_clothes.add_child(piece)


func _hanger(at: Vector3) -> void:
	var hanger := Build.pivot(_clothes, at, Vector3(0.0, 38.0, 0.0))
	var wood := Mat.pair(Pal.SAND)
	Build.cylinder(hanger, 0.008, 0.008, 0.07, Mat.pair(Pal.DARK), Vector3(0.0, -0.025, 0.0), Vector3.ZERO, 5)
	for side in [-1.0, 1.0]:
		Build.box(hanger, Vector3(0.15, 0.022, 0.022), wood, Vector3(0.065 * side, -0.08, 0.0), Vector3(0.0, 0.0, -22.0 * side))
	Build.no_shadows(hanger)


# ------------------------------------------------------------ the rack itself

func _build() -> void:
	var dark := Mat.pair(Pal.DARK)
	var wood := Mat.pair(Pal.WOOD)
	var half := WIDTH * 0.5
	for side in [-1.0, 1.0]:
		Build.cylinder(self, 0.035, 0.035, SHELF_HEIGHT + 0.1, dark, Vector3(half * side, (SHELF_HEIGHT - 0.1) * 0.5, 0.0), Vector3.ZERO, 8)
		Build.box(self, Vector3(0.07, 0.07, 0.52), dark, Vector3(half * side, 0.035, 0.0))
		Build.sphere(self, 0.055, Mat.pair(Pal.RED), Vector3(half * side, SHELF_HEIGHT + 0.06, 0.0), Vector3.ONE, 8)
	for height in [UPPER_RAIL, LOWER_RAIL]:
		Build.cylinder(self, 0.018, 0.018, WIDTH, dark, Vector3(0.0, height, 0.0), Vector3(0.0, 0.0, 90.0), 6)
	Build.box(self, Vector3(WIDTH - 0.06, 0.035, 0.42), wood, Vector3(0.0, SHELF_HEIGHT, 0.0))
	Build.box(self, Vector3(WIDTH - 0.06, 0.035, 0.42), wood, Vector3(0.0, BOARD_HEIGHT, 0.0))
	# A little brass hook for every necklace there is.
	var necklaces := Items.clothes_for("necklace").size()
	for i in necklaces:
		Build.sphere(self, 0.016, Mat.cel(Color("f0c75e"), Color("c4953a")),
				Vector3(lerpf(-1.12, 1.12, (i + 0.5) / necklaces), SHELF_HEIGHT - 0.006, -0.226), Vector3.ONE, 6)
	Decor.solid_box(self, Vector3(WIDTH + 0.1, 1.7, 0.4), Vector3(0.0, 0.65, 0.0))
