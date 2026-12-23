extends Node3D
## (talot) The fitting booth of the clothes shop ("[E]  Kokeile asua"). She steps in, the curtain is drawn, it rumbles
## in there, garments and buttons fly over the top, and out she comes in other clothes than before: a whole outfit of
## what the shop sells to a child like her. They are only tried on: she wears them as long as she is in the shop and has
## her own again when she goes out (give_back()), or as soon as she buys or changes something.
##
##     var booth := TryOn.new()                # stands on the floor, its opening toward -Z
##     booth.world = world

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")
const Wear := preload("res://scripts/shop_wear.gd")
const Items := preload("res://scripts/items.gd")
const Puffs := preload("res://scripts/puffs.gd")

const STRIPES := [[Color("ee8a8a"), Color("c9606a")], [Color("fbf1d8"), Color("dccba4")]]
const POSTS := Parts.GILT
## The opening, half as wide, and how high the rail of the curtain is.
const HALF := 0.56
const RAIL := 1.72
const DEEP := 0.52
## When things happen, in seconds from the button.
const SHUT := 0.36
const CHANGED := 1.15
const OPENS := 1.62
const DONE := 3.1
## What does not clash with anything.
const QUIET := ["CREAM", "WHITE", "WOOD", "DARK", "DENIM", "COCOA", "SAND"]

var world  # may be missing (in the studio)
## The clothes she is trying on: part of the body -> item id. Empty when she wears her own.
var trying := {}
## How often somebody has been in there.
var times := 0

var _own := {}
var _body := Node3D.new()
var _halves: Array[Node3D] = []
var _seat := Node3D.new()
var _flying: Array[Node3D] = []
var _drawn := 0.0       # how far the curtain is drawn (0 open, 1 shut)
var _drawing := 0.0
var _time := -1.0
var _bits := 0
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("interactable")
	process_physics_priority = -10
	_dice.randomize()
	add_child(_body)
	var paint := Painted.new()
	_frame(paint)
	_body.add_child(paint.shown(true))
	for s: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(s * HALF, 0.0, -DEEP)
		half.add_child(_curtain(s).shown(true))
		_body.add_child(half)
		_halves.append(half)
	add_child(_seat)
	_seat.position = Vector3(0.0, 0.04, -0.02)
	_draw_curtain()


# ------------------------------------------------------------ what it looks like

func _frame(to: Painted) -> void:
	var corners := [Vector3(-HALF - 0.03, 0, -DEEP), Vector3(HALF + 0.03, 0, -DEEP), Vector3(HALF + 0.03, 0, DEEP), Vector3(-HALF - 0.03, 0, DEEP)]
	for p: Vector3 in corners:
		to.put(Painted.lathe([Vector2(0.045, 0.0), Vector2(0.045, 0.05), Vector2(0.026, 0.07), Vector2(0.022, 0.9), Vector2(0.026, 1.76), Vector2(0.036, 1.8), Vector2(0.03, 1.84)], 8), p, POSTS)
		to.put(Painted.ball(0.05, 9, 6), p + Vector3(0, 1.88, 0), Pal.RED)
	# Walls of striped cloth on three sides, in soft folds.
	for side in 3:
		var a: Vector3 = corners[(side + 1) % 4]
		var c: Vector3 = corners[(side + 2) % 4]
		_folds(to, a, c, 0.05, RAIL, false)
	# The rail, the pelmet with its tongues, and a little tent on top.
	var many := 5
	for side in 4:
		var a: Vector3 = corners[side]
		var c: Vector3 = corners[(side + 1) % 4]
		to.add(Painted.tube([a + Vector3(0, RAIL, 0), c + Vector3(0, RAIL, 0)], 0.016, 6, 1), Transform3D.IDENTITY, POSTS)
		var way := (c - a).normalized()
		var out := Vector3.UP.cross(way) * -1.0
		for i in many:
			var p := a.lerp(c, float(i) / many) + out * 0.03
			var q := a.lerp(c, float(i + 1) / many) + out * 0.03
			var colors: Array = STRIPES[(i + side) % 2]
			for flip in 2:
				var rows := []
				for h: Array in [[RAIL + 0.13, 0.0], [RAIL - 0.02, 0.0], [RAIL - 0.09, 0.16], [RAIL - 0.135, 0.5]]:
					rows.append([p.lerp(q, h[1]) + Vector3(0, h[0], 0), q.lerp(p, h[1]) + Vector3(0, h[0], 0)])
				to.add(Painted.sheet(rows, false, flip == 1), Transform3D.IDENTITY, colors if flip == 0 else Painted.tone(colors, -0.15))
	for k in 8:
		var a0 := TAU * k / 8.0 + PI * 0.125
		var a1 := a0 + TAU / 8.0
		var colors: Array = STRIPES[k % 2]
		for flip in 2:
			var rows := []
			for h: Array in [[0.0, 0.52], [0.24, 0.42], [0.55, 0.26], [0.85, 0.16], [1.0, 0.12]]:
				var row := []
				for a: float in [a0, a1]:
					var way := Vector3(sin(a), 0, cos(a))
					# The foot of the tent is a square, its top a point.
					var reach: float = minf((HALF + 0.07) / maxf(absf(way.x), 0.01), (DEEP + 0.05) / maxf(absf(way.z), 0.01))
					row.append(way * reach * float(h[0]) + Vector3(0, RAIL + float(h[1]), 0))
				rows.append(row)
			to.add(Painted.sheet(rows, false, flip == 1), Transform3D.IDENTITY, colors if flip == 0 else Painted.tone(colors, -0.15))
	to.put(Painted.ball(0.055, 9, 6), Vector3(0, RAIL + 0.55, 0), POSTS)
	Wear.bow(to, Transform3D(Basis.IDENTITY, Vector3(0, RAIL + 0.06, -DEEP - 0.08)), 0.2, Pal.RED)
	# Inside: a round mat, a hook with a hanger, a lamp.
	to.put(Painted.lathe([Vector2(0.44, 0.0), Vector2(0.43, 0.02), Vector2(0.3, 0.022), Vector2(0.0, 0.02)], 18), Vector3.ZERO, Pal.RED)
	to.put(Painted.lathe([Vector2(0.3, 0.021), Vector2(0.29, 0.028), Vector2(0.0, 0.026)], 16), Vector3.ZERO, STRIPES[1])
	to.put(Painted.ball(0.07, 9, 6), Vector3(0, RAIL + 0.2, 0), [Color("fff0b8")])


## Cloth in folds between two posts, from y0 to y1, seen from both sides.
func _folds(to: Painted, a: Vector3, c: Vector3, y0: float, y1: float, loose: bool, many := 12) -> void:
	var way := (c - a).normalized()
	var out := Vector3.UP.cross(way) * -1.0
	for i in many:
		for flip in 2:
			var rows := []
			for y: float in [y1, lerpf(y0, y1, 0.45), y0]:
				var row := []
				for k in 3:
					var u := (i + k * 0.5) / many
					var deep := 0.022 * cos(u * many * PI) * (1.0 + (y1 - y) * (0.6 if loose else 0.2))
					row.append(a.lerp(c, u) + out * deep + Vector3(0, y, 0))
				rows.append(row)
			var colors: Array = STRIPES[(i / 2) % 2]
			to.add(Painted.sheet(rows, false, flip == 1), Transform3D.IDENTITY, colors if flip == 0 else Painted.tone(colors, -0.12))


## One half of the curtain: its outer edge is on x = 0, from where it is drawn to the middle.
func _curtain(s: float) -> Painted:
	var it := Painted.new()
	if s < 0.0:
		_folds(it, Vector3(0, 0, 0), Vector3(HALF, 0, 0), 0.04, RAIL - 0.02, true, 8)
	else:
		_folds(it, Vector3(-HALF, 0, 0), Vector3(0, 0, 0), 0.04, RAIL - 0.02, true, 8)
	return it


func _draw_curtain() -> void:
	for half in _halves:
		half.scale = Vector3(lerpf(0.17, 1.0, _drawn), 1.0, lerpf(1.7, 1.0, _drawn))


# ------------------------------------------------------------ using it

func reach_distance(from: Vector3) -> float:
	if _time >= 0.0:
		return -1.0 if _time > OPENS + 0.3 else INF
	var at := to_local(from)
	if absf(at.y) > 0.6:
		return INF
	return Vector2(at.x, at.z + 0.45).length() * 1.9


func prompt() -> String:
	return "[E]  Astu ulos" if _time >= 0.0 else "[E]  Kokeile asua"


func interact(_who: Node) -> void:
	if _time >= 0.0:
		_out()
		return
	_time = 0.0
	_bits = 0
	times += 1
	world.player.board(_seat)
	world.player.girl.pose_as(_stand, 0.15)
	world.player.rig.show_from(_view, 0.55)
	Sfx.play("whoosh", -12.0, 1.3)


## Standing with her arms a little out, looking down at herself when the curtain has opened.
func _stand(_seconds: float, _girl: Node3D) -> Dictionary:
	if _time > OPENS:
		var t := _time - OPENS
		var up := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.1, 1.45, t))
		var hop := absf(sin(t * 7.5)) * 0.07 * (1.0 - smoothstep(0.5, 0.9, t))
		return {"pose": [0.0, 0.08, 0.0, 0.16, 0.25 * up, 0.25 * up, 0.25 + 0.9 * up, 0.25 + 0.9 * up, 0.3 + 0.7 * up, 0.3 + 0.7 * up, 0.07, 0.0], "up": hop,
				"turn": Vector3(0.0, sin(t * 3.2) * 0.32 * up, 0.0), "laugh": true, "tail": 1.0, "head": Vector3(0.0, 0.0, sin(t * 3.2) * 0.1 * up)}
	return {"pose": [0.0, 0.0, 0.0, 0.0, 0.1, 0.1, 0.2, 0.2, 0.3, 0.3, 0.05, 0.0], "up": 0.0}


## From the middle of the shop, a little to the side, at the height of her eyes.
func _view() -> Transform3D:
	var up := global_basis.y.normalized()
	var near := smoothstep(OPENS, OPENS + 0.7, _time)
	var at := to_global(Vector3(-0.34, 1.02 - 0.1 * near, -2.9 + 0.62 * near))
	return Transform3D(Basis.IDENTITY, at).looking_at(to_global(Vector3(0.05, lerpf(0.98, 0.66, near), 0.0)), up)


func _physics_process(delta: float) -> void:
	var girl: Node3D = world.player if world != null else null
	if girl == null:
		return
	_keep(girl)
	if _drawn != _drawing:
		_drawn = move_toward(_drawn, _drawing, delta * (4.4 if _drawing > 0.5 else 3.4))
		_draw_curtain()
	if _time < 0.0:
		return
	if not girl.riding:
		_tidy()  # something else took her away
		return
	var before := _time
	_time += delta
	if before < 0.05 and _time >= 0.05:
		_drawing = 1.0
		Sfx.play("snow", -7.0, 1.5)
	if _time > SHUT and _time < OPENS:
		# It rumbles: the booth shakes, and things fly over its top.
		var hard := sin((_time - SHUT) / (OPENS - SHUT) * PI)
		_body.rotation = Vector3(sin(_time * 31.0) * 0.022, 0.0, sin(_time * 26.0 + 1.0) * 0.032) * hard
		_body.scale = Vector3(1.0 + 0.03 * sin(_time * 38.0) * hard, 1.0 - 0.035 * sin(_time * 38.0) * hard, 1.0 + 0.03 * sin(_time * 38.0) * hard)
		if int((_time - SHUT) / 0.13) != _bits:
			_bits = int((_time - SHUT) / 0.13)
			_throw(_bits)
	if before < CHANGED and _time >= CHANGED:
		_dress_up(girl)
	if before < OPENS and _time >= OPENS:
		_body.rotation = Vector3.ZERO
		_body.scale = Vector3.ONE
		_drawing = 0.0
		Sfx.play("snow", -7.0, 1.8)
		Sfx.play("sparkle", -4.0)
		Puffs.stars(self, girl.global_position + girl.global_basis.y * 0.7, girl.global_basis.y.normalized())
	if before < OPENS + 0.5 and _time >= OPENS + 0.5:
		Sfx.play("chime", -8.0, 1.12)
	if _time > DONE or _time > OPENS + 0.3 and not Game.input_blocked() and (Input.is_action_just_pressed("jump") or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5):
		_out()


## A garment or a few buttons fly up out of the booth and fall back in.
func _throw(number: int) -> void:
	var up := global_basis.y.normalized()
	var from := to_global(Vector3(0.0, RAIL + 0.1, -0.1))
	Sfx.play(["thwip", "ratchet", "pop"][number % 3], -13.0, 1.0 + 0.13 * (number % 4))
	for i in 3:
		var to := to_global(Vector3(_dice.randf_range(-0.8, 0.8), RAIL + _dice.randf_range(0.5, 0.95), _dice.randf_range(-0.75, 0.1)))
		Puffs._fly(self, from, to, _dice.randf_range(0.02, 0.045), Mat.pair(Wear.RAINBOW[_dice.randi() % 11]), 0.55)
	if number % 2 == 1:
		return
	var it := Node3D.new()
	var paint := Painted.new()
	Wear.hung(paint, Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), ["dress", "shirt", "trousers", "knit", "skirt"][_dice.randi() % 5], Wear.RAINBOW[_dice.randi() % 11], Wear.BONE)
	it.add_child(paint.shown(false))
	add_child(it)
	it.position = Vector3(0.0, RAIL - 0.3, 0.0)
	_flying.append(it)
	var side := _dice.randf_range(-0.42, 0.42)
	var spin := _dice.randf_range(3.0, 7.0) * (1.0 if side > 0.0 else -1.0)
	var fly := it.create_tween()
	fly.tween_method(func(t: float) -> void:
			it.position = Vector3(side * t * 1.4, RAIL - 0.3 + 4.6 * t * (1.0 - t) * 0.95, -0.1 * t)
			it.rotation = Vector3(t * 1.4, t * 2.0, spin * t), 0.0, 1.0, 0.8)
	fly.tween_callback(func() -> void:
			_flying.erase(it)
			it.queue_free())


## She comes out: a step forward, and the camera glides back behind her.
func _out() -> void:
	var girl: Node3D = world.player
	_tidy()
	var to := global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -DEEP - 0.42))
	girl.leave(to.origin.normalized(), to * Vector3(0, 0, -1))
	girl.global_transform = to.orthonormalized()
	girl.facing = -girl.global_basis.z
	Sfx.play("blip", -6.0, 1.1)


func _tidy() -> void:
	_time = -1.0
	_drawing = 0.0
	_body.rotation = Vector3.ZERO
	_body.scale = Vector3.ONE
	world.player.girl.pose_as()
	world.player.rig.stop_showing(0.7)


# ------------------------------------------------------------ the clothes

func _dress_up(girl: Node3D) -> void:
	_own = Game.wearing.duplicate()
	trying = pick(Game.look().get("kind", "girl"), _dice, trying if not trying.is_empty() else _own)
	girl.girl.set_outfit(trying)


## Whatever else changes, she keeps what she tries on, until her own clothes change.
func _keep(girl: Node3D) -> void:
	if trying.is_empty() or girl.girl._dressed == trying:
		return
	if Game.wearing == _own:
		girl.girl.set_outfit(trying)
	else:
		trying = {}


## Her own clothes again. True if she had others on.
func give_back() -> bool:
	if trying.is_empty():
		return false
	trying = {}
	var girl: Node3D = world.player
	girl.girl.set_outfit(Game.wearing)
	Puffs.ring(self, girl.global_position + girl.global_basis.y * 0.45, girl.global_basis.y.normalized(), 8, 0.5)
	Sfx.play("pop", -9.0, 1.2)
	return true


## A whole outfit of what is sold to a "girl" or a "boy": something for the body, and what goes well with its colours
## on the feet, on the head and round the neck. Nothing of what she wore `before`, if there is anything else.
static func pick(who: String, dice: RandomNumberGenerator, before := {}) -> Dictionary:
	var worn := {}
	var liked := {}
	var add := func(part: String) -> void:
		var good := []
		var any := []
		for id: String in Wear.sold(part, who):
			if before.values().has(id):
				continue
			any.append(id)
			var it: Dictionary = Items.ITEMS[id]
			var own: String = it.get("color", "RED")
			if liked.is_empty() or liked.has(own) or (own in QUIET and liked.has(it.get("trim", ""))):
				good.append(id)
		var from := good if good.size() > 0 else any
		if from.is_empty():
			return
		var id: String = from[dice.randi() % from.size()]
		Game.put_in(worn, id)
		for key: String in ["color", "trim", "third"]:
			liked[Items.ITEMS[id].get(key, "CREAM")] = true
	if dice.randf() < (0.6 if who == "girl" else 0.3):
		add.call("dress")
	if not worn.has("dress"):
		add.call("shirt")
		add.call("legs")
	add.call("feet")
	for it: Array in [["head", 0.85], ["jacket", 0.25], ["neck", 0.25], ["necklace", 0.25], ["glasses", 0.2], ["socks", 0.4], ["hands", 0.12]]:
		if dice.randf() < float(it[1]):
			add.call(it[0])
	return worn
