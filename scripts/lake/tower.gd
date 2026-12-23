extends Node3D
## The diving tower of the lake. Its stairs go up from the round end of the jetty, and from the platform a springboard
## reaches out over the deep water: whoever runs along it is thrown up, turns somersaults (✕ in the air) and splashes in.
## Three cats on a raft hold up cards for every jump from up there. The least anybody gets is a 7, and whoever falls in
## in the middle of a somersault makes such a splash that the judges are soaked, and laugh, and show a 10 for that.
##
## lake_side.gd makes it, sets `world` and `marks` (water_marks.gd) and calls build().

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")
const Planet := preload("res://scripts/planet.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")

## (models/lake.py: how high the platform is, where the stairs end and where the platform ends)
const HIGH := 2.35
const STAIRS := 3.25
const BACK := 4.95
const BOARD_LONG := 1.70
const NEAR := 26.0

const JUDGES := [
	{"coat": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Cast.COCOA, "mask": Cast.COCOA, "tail_tip": Cast.COCOA}, "gear": "bow_red"},
	{"coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "stripes": Cast.TABBY, "bib": 0.8}, "gear": "glasses,bowtie_leaf"},
	{"coat": {"build": "fluffy", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "stripes": Cast.TABBY_GREY}, "gear": "scarf_yellow"},
]

var world
var marks: Node3D

var raft: Node3D            # (props/afloat.gd)
var cards: Array[Node3D] = []
## The cards of the last jump, and how many somersaults there were in it.
var scores: Array = []
var turns := 0

var _numbers: Array[Label3D] = []
var _cats: Array = []
var _board: Node3D
var _bend := 0.0
var _bending := 0.0
var _up_there := false      # she has been on the platform and has not come down yet
var _before := 0            # what girl.tricks was when she jumped
var _top := 0.0
var _flying := 0.0
var _show := -1.0           # seconds since the cards went up


## `foot`: the place on the jetty where the stairs begin; `dir`, `toward`: which way they go.
func build(foot: Vector3, toward: Vector3) -> void:
	var up := foot.normalized()
	var ahead := (toward - up * toward.dot(up)).normalized()
	# It stands upright in its middle, not at its foot: the planet is round.
	var middle := (foot + ahead * 3.3).normalized()
	transform = Transform3D(world.planet.upright_basis(middle, toward), foot)
	var body := Props.make("lake_tower", {}, {"solid": false})
	add_child(body)
	_board = Node3D.new()
	_board.position = Clay.mark("prop_lake_tower", "board")
	add_child(_board)
	_board.add_child(Props.make("lake_board"))
	_solids()
	world.horizon.watch(self, middle, 4.0, 5.2)
	for m in 4:
		world.note_thing((foot + ahead * (1.0 + m * 1.6)).normalized(), 1.2)


func _solids() -> void:
	var wood := StaticBody3D.new()
	wood.collision_layer = 4  # (she walks on it, and the camera looks through)
	wood.collision_mask = 0
	add_child(wood)
	var slope := atan2(HIGH, STAIRS)
	var long := Vector2(HIGH, STAIRS).length()
	var stairs := Transform3D(Basis(Vector3.RIGHT, slope), Vector3(0.0, HIGH * 0.5, -STAIRS * 0.5))
	_box(wood, Vector3(0.98, 0.24, long + 0.3), stairs * Transform3D(Basis(), Vector3(0.0, -0.12, 0.0)))
	# Nobody can swim in where the stairs are low over the water.
	_box(wood, Vector3(0.98, 1.5, 1.6), Transform3D(Basis(), Vector3(0.0, -0.87, -0.95)))
	for s in [-1.0, 1.0]:
		_box(wood, Vector3(0.06, 0.72, long), stairs * Transform3D(Basis(), Vector3(0.53 * s, 0.34, 0.0)))
		_box(wood, Vector3(0.06, 0.78, BACK - STAIRS), Transform3D(Basis(), Vector3(0.87 * s, HIGH + 0.37, -(STAIRS + BACK) * 0.5)))
		_box(wood, Vector3(0.36, 0.78, 0.06), Transform3D(Basis(), Vector3(0.70 * s, HIGH + 0.37, -STAIRS)))
	_box(wood, Vector3(1.78, 0.14, BACK - STAIRS), Transform3D(Basis(), Vector3(0.0, HIGH - 0.07, -(STAIRS + BACK) * 0.5)))
	# The end of the board that lies on the platform: she walks up onto it.
	var top := _board.position.y + 0.062
	_box(wood, Vector3(0.46, 0.10, 0.75), Transform3D(Basis(Vector3.RIGHT, atan2(top - HIGH, 0.7)), Vector3(0.0, (HIGH + top) * 0.5 - 0.05, _board.position.z + 0.60)))
	var spring := StaticBody3D.new()
	spring.collision_layer = 4
	spring.collision_mask = 0
	spring.add_to_group("trampoline")
	add_child(spring)
	_box(spring, Vector3(0.48, 0.10, BOARD_LONG + 0.22), Transform3D(Basis(), Vector3(0.0, top - 0.05, _board.position.z - BOARD_LONG * 0.5 + 0.11)))


func _box(body: StaticBody3D, size: Vector3, at: Transform3D) -> void:
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	solid.shape = box
	solid.transform = at
	body.add_child(solid)


## The raft with the judges, at `dir`; they look toward the tower.
func seat_judges(dir: Vector3) -> void:
	var tip := (global_transform * Vector3(0.0, HIGH, -BACK - BOARD_LONG)).normalized()
	raft = Props.afloat(world, "lake_raft", dir, tip)
	var thing: Node3D = raft.thing
	var shade := Props.make("parasol", {"one": Pal.YELLOW, "two": Pal.WHITE}, {"solid": false})
	shade.position = Vector3(0.0, 0.42, 0.80)
	shade.rotation.x = 0.05
	thing.add_child(shade)
	world.horizon.watch(raft, dir, 1.6, 2.2)
	get_parent().later(_judges)


func _judges() -> void:
	var thing: Node3D = raft.thing
	var places: Dictionary = Clay.mesh("prop_lake_raft").get_meta("marks")
	for k in 3:
		var seat := Node3D.new()
		var at: Array = places["place%d" % k]
		seat.position = Vector3(at[0], at[1], at[2])
		seat.rotation.y = -0.12 * (k - 1)
		thing.add_child(seat)
		var what := {"seat": seat, "moves": true, "coat": JUDGES[k]["coat"], "gear": JUDGES[k]["gear"], "also": ["sit", "wash"], "greets": false, "pet": false}
		_cats.append(BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, what))
		var card := Node3D.new()
		card.position = seat.position + Vector3(0.0, 0.34, -0.30)
		card.rotation.y = seat.rotation.y
		card.add_child(Props.make("lake_card"))
		var number := Label3D.new()
		number.font = load("res://fonts/names.tres")
		number.font_size = 128
		number.pixel_size = 0.0024
		number.modulate = Pal.SCARLET
		number.outline_size = 0
		number.double_sided = false
		number.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		number.position = Clay.mark("prop_lake_card", "word") + Vector3(0.0, 0.0, -0.004)
		number.rotation.y = PI
		card.add_child(number)
		card.visible = false
		thing.add_child(card)
		cards.append(card)
		_numbers.append(number)


func _physics_process(delta: float) -> void:
	var who: CharacterBody3D = world.player
	if who.global_position.distance_squared_to(global_position) > NEAR * NEAR:
		_up_there = false
		if _show >= 0.0:
			_put_cards_away()
		return
	var at: Vector3 = to_local(who.global_position)
	_spring(who, at, delta)
	_follow(who, at, delta)
	if _show >= 0.0:
		_hold_cards(delta)


## The board bends under her and throws her up, and quivers after that.
func _spring(who: CharacterBody3D, at: Vector3, delta: float) -> void:
	var out: float = _board.position.z - at.z
	var on := absf(at.x) < 0.42 and out > -0.2 and out < BOARD_LONG + 0.15 and absf(at.y - _board.position.y - 0.06) < 0.16
	if on and who.velocity.dot(who.global_basis.y) > 6.0 and _bending > -2.0:
		_bending = -5.5 * clampf(out / BOARD_LONG, 0.25, 1.0)
		Sfx.play("boing", -9.0, randf_range(0.82, 0.94))
	elif on:
		_bending -= 1.6 * out * delta * 60.0 * 0.1
	if absf(_bend) + absf(_bending) < 0.001:
		return
	_bending += (-_bend * 900.0 - _bending * 5.0) * delta
	_bend = clampf(_bend + _bending * delta, -0.22, 0.22)
	_board.rotation.x = _bend
	_board.scale.z = 1.0 - absf(_bend) * 0.12


func _follow(who: CharacterBody3D, at: Vector3, delta: float) -> void:
	var there := at.y > HIGH - 0.3 and absf(at.x) < 1.2 and at.z < -STAIRS + 0.2 and at.z > -BACK - BOARD_LONG - 0.3
	if who.riding or who.jetpack.burning:
		_up_there = false
		return
	if there:
		_up_there = true
		_before = who.girl.tricks
		_top = 0.0
		_flying = 0.0
		return
	if not _up_there:
		return
	_flying += delta
	var over: float = who.global_position.length() - float(world.planet.water_level)
	_top = maxf(_top, over)
	if who.swimming or over < -0.1:
		_up_there = false
		if _flying < 6.0 and _top > 1.6:
			_splashed(who)
	elif _flying > 0.3 and who.is_on_floor():
		_up_there = false  # (down the stairs again, or onto the raft)


func _splashed(who: CharacterBody3D) -> void:
	turns = who.girl.tricks - _before
	var flat: bool = turns > 0 and float(who.girl._trick_time) >= 0.0
	var way := (who.velocity - who.global_position.normalized() * who.velocity.dot(who.global_position.normalized())) * 0.25
	marks.splash(who.global_position.normalized() * float(world.planet.water_level), 2.6 if flat else clampf(0.9 + _top * 0.16, 1.0, 1.9), way)
	Sfx.play("splash", 1.0 if flat else -3.0, 0.72 if flat else 0.88)
	scores = []
	var good := 7 + mini(turns, 2) + (1 if _top > 4.6 else 0)
	for k in 3:
		scores.append(clampi(good + randi_range(-1, 1), 7, 10))
	if turns >= 1 and not flat and _top > 5.3:
		scores = [10, 10, 10]
	if flat:
		scores[randi() % 3] = 10
		world.rig.shake(0.8)
	_show = 0.0
	for k in 3:
		_numbers[k].text = str(scores[k])
		_cats[k].pause(6.0)


## They hop up one after the other, sway, and go down again.
func _hold_cards(delta: float) -> void:
	var was := _show
	_show += delta
	for k in 3:
		var begins := 0.75 + k * 0.32
		var t := _show - begins
		cards[k].visible = t > 0.0 and _show < 7.4
		if not cards[k].visible:
			continue
		if was <= begins:
			Sfx.play("pop", -10.0, 0.86 + 0.045 * (int(scores[k]) - 7) + 0.06 * k)
		var rise := 1.0 - pow(2.0, -9.0 * t) * cos(t * 13.0)
		rise *= 1.0 - smoothstep(6.6, 7.3, _show)
		cards[k].scale = Vector3.ONE * maxf(rise, 0.01) * 1.45
		cards[k].rotation.z = sin(t * 3.1 + k) * 0.07 * smoothstep(0.3, 1.0, t)
		_cats[k].body.reach(0, cards[k].global_position)
		_cats[k].body.reach(1, cards[k].global_position)
	if was < 1.75 and _show >= 1.75:
		var all: int = scores[0] + scores[1] + scores[2]
		if all >= 27:
			Sfx.play("sparkle", -6.0)
			for card in cards:
				marks.stars(card.global_position + card.global_position.normalized() * 0.35, 4 if all < 30 else 9)
		for cat in _cats:
			cat.body.glad()
	if _show > 7.6:
		_put_cards_away()


func _put_cards_away() -> void:
	_show = -1.0
	for card in cards:
		card.visible = false
