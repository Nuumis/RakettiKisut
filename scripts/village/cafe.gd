extends Node3D
## The café on the south side of the square: three little tables on cobbles, parasols, strings of lanterns, and a stall
## before the house of the waiter, Kuppi. She sits down at a table, picks something from a page with six pictures
## (ui_cafe.gd), Kuppi carries it to her on a tray on its back, and she eats it. The cat at the same table is glad with her.
##
## village.gd makes this part and sets `village`.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Rest := preload("res://scripts/props/rest.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Thrift := preload("res://scripts/village/thrift.gd")
const Eating := preload("res://scripts/eating.gd")
const Items := preload("res://scripts/items.gd")

## What there is to pick.
const MENU := ["cocoa", "juice", "ice_cream", "cinnamon_bun", "pancake", "strawberry_cake"]
## The tables, where the stall is, where Kuppi waits and where it stands to serve each table.
const TABLES := [Vector2(5.35, 8.75), Vector2(8.35, 8.35), Vector2(6.3, 11.5)]
const STALL := Vector2(9.75, 11.3)
const WAITS := Vector2(8.35, 11.1)
const SERVES := [Vector2(6.1, 9.6), Vector2(8.2, 9.5), Vector2(7.2, 11.2)]
const POLES := [Vector2(7.3, 7.0), Vector2(10.8, 9.2), Vector2(5.0, 13.0), Vector2(8.6, 13.0)]
const GUESTS := [
	{"coat": {"build": "slim", "fur": [Color("b08a62"), Color("866545")], "belly": Pal.CREAM, "socks": Pal.CREAM, "gear": "scarf_leaf"}, "tool": {"mug": Pal.LEAF},
		"lines": ["Täällä on kylän paras korvapuusti.", "Istu ihmeessä! Tuoli on lämmin."]},
	{"coat": {"build": "fluffy", "fur": Pal.PLUM, "belly": Pal.CREAM, "gear": "flower_rose"}, "tool": {"mug": Pal.ROSE},
		"lines": ["Minä juon kaakaota vain silloin, kun hengitän.", "Vaahtokarkki ensin, sitten kaakao."]},
	{"coat": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.7, "gear": "glasses"}, "tool": {"mug": Pal.DENIM},
		"lines": ["Shh. Katselen pilviä.", "Tuo pilvi on ihan kissan näköinen."]},
]

var world
var village
var kuppi: Node3D

var _tables: Array[Dictionary] = []
var _jobs: Array[int] = []
var _tray: Node3D
var _place := Vector3.UP
var _walk: Array[Vector3] = []
var _walking := false
var _then := Callable()


func _ready() -> void:
	var out := Props.start(world)
	var middle: Vector3 = world.village(Vector2(7.0, 10.1))
	for i in TABLES.size():
		_set_table(i, out)
	var stall: Node3D = out.put("market_stall:bread", world.village(STALL), world.village(Vector2(5.6, 7.5)))
	out.put("flower_pot:1", world.village(Vector2(8.6, 12.3)), middle)
	out.put("flower_pot:2", world.village(Vector2(10.6, 10.2)), middle)
	out.put("planter_box", world.village(Vector2(4.2, 10.7)), middle)
	out.put("planter_box", world.village(Vector2(4.3, 11.75)), middle)
	out.put("milk_churn", world.village(Vector2(11.1, 11.0)), middle)
	for p: Vector2 in POLES:
		out.put("pole", world.village(p), middle)
	out.finish()
	for pair: Array in [[0, 1], [1, 3], [3, 2], [2, 0]]:
		var a: Vector3 = world.village(POLES[pair[0]])
		var b: Vector3 = world.village(POLES[pair[1]])
		var string: Node3D = Props.lights(world.planet.ground_point(a) + a * 2.42, world.planet.ground_point(b) + b * 2.42, 0.5)
		Thrift.no_shadow(string)
		world.add_child(string)
		world.horizon.watch(string, ((a + b) * 0.5).normalized(), 3.0, 2.6)
	_put_sign(stall)

	_place = world.village(WAITS)
	kuppi = BusyCat.place(world, _place, world.village(Vector2(5.0, 6.5)), {
		"name": "Kuppi", "coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.DARK, Pal.DARK, Pal.GINGER], "tail_tip": Pal.DARK, "gear": "bowtie_red,apron_white"},
		"work": "tray", "also": ["wash", "wave"],  # (kissat)
		"lines": ["Tervetuloa! Istu pöytään, niin tuon herkkuja.", "Kannan tarjotinta selässäni. En ole ikinä pudottanut mitään. Melkein.", "Mansikkakakku on tänään erityisen mansikkainen."]})
	set_physics_process(false)


func _set_table(i: int, out: RefCounted) -> void:
	var at: Vector2 = TABLES[i]
	var dir: Vector3 = world.village(at)
	var in_way := (-at).normalized().rotated([0.25, -0.2, 0.1][i])  # her chair is toward the square
	var table: Node3D = out.put("cafe_table", dir, world.village(at + in_way))
	var seat: Array = Props.seats_of("prop_cafe_chair")[0]
	var hers: Node3D = out.put("cafe_chair", world.village(at + in_way * 0.6), dir, {"rests": false})
	var his: Node3D = out.put("cafe_chair", world.village(at - in_way * 0.6), dir, {"rests": false})
	var rest := Seat.new()
	rest.name = "Rest"
	rest.seats = [seat]
	rest.cafe = self
	rest.number = i
	hers.add_child(rest)
	# The cat on the other chair.
	var chair := Node3D.new()
	chair.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(seat[1]))), seat[0])
	his.add_child(chair)
	var guest: Node3D = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": GUESTS[i]["coat"], "work": "drink", "also": ["sit"], "seat": chair, "tool": GUESTS[i]["tool"], "lines": GUESTS[i]["lines"], "greets": i == 0})
	# The parasol stands behind the cat, so that it never hides her.
	out.put("market_umbrella", world.village(at - in_way * 1.12 + in_way.orthogonal() * 0.55), dir, {"colors": [{"one": Pal.RED}, {"one": Pal.LEAF}, {"one": Pal.YELLOW}][i]})
	var top: Vector3 = table.get_meta("top", Vector3(0.0, 0.52, 0.0))
	_tables.append({"table": table, "seat": rest, "guest": guest, "spot": top + Vector3(0.05, 0.0, -0.13), "state": "", "id": "", "food": null})


## "Kahvila" on a board over the stall, between two cat ears.
func _put_sign(stall: Node3D) -> void:
	var b := Building.new(5)
	var at := Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, -0.52))
	b.sign_board(at, "KAHVILA", 0.24, Pal.LEAF, Building.CORNER, Building.GILT, 1.5)
	for s: float in [-1.0, 1.0]:
		b.out.add(Painted.bar([Vector3(0.6 * s, 1.7, -0.45), Vector3(0.6 * s, 2.45, -0.45)], 0.06, 0.05, Vector3.BACK, 0.012), Transform3D.IDENTITY, Building.TIMBER)
		b.out.add(Painted.plate([Vector2(-0.13, 0.0), Vector2(0.13, 0.0), Vector2(0.03, 0.22), Vector2(-0.03, 0.22)], 0.05, 0.012), Transform3D(Basis(Vector3.BACK, -0.3 * s), Vector3(0.55 * s, 2.66, -0.5)), Pal.LEAF)
	var board := b.finish()
	stall.add_child(board)


# ------------------------------------------------------------ ordering

func open_menu(i: int) -> void:
	Game.page_requested.emit("res://scripts/ui_cafe.gd", {"menu": MENU, "pick": order.bind(i)})


## What one pays: never more than one has.
static func price(id: String) -> int:
	return int(Items.ITEMS[id].get("price", 3)) if Game.coins >= int(Items.ITEMS[id].get("price", 3)) else 0


func order(id: String, i: int) -> void:
	var t := _tables[i]
	if t["state"] != "":
		return
	Game.coins -= price(id)
	Game.changed.emit()
	Game.save_game()
	Sfx.play("coin", -6.0)
	t["state"] = "coming"
	t["id"] = id
	_jobs.append(i)
	if _jobs.size() == 1:
		_serve()


## Kuppi fetches it from the stall and brings it to the table.
func _serve() -> void:
	if _jobs.is_empty():
		_go([world.village(WAITS)], func() -> void:
			_face(world.village(Vector2(5.0, 6.5)))
			kuppi.busy = false)
		return
	var i := _jobs[0]
	var t := _tables[i]
	kuppi.busy = true
	kuppi.work = ""
	kuppi.body.sitting = false
	_go([world.village(STALL + Vector2(-1.05, -0.75))], func() -> void:
		_load_tray(t["id"])
		Sfx.play("doorbell", -14.0, 1.2)
		await get_tree().create_timer(0.5).timeout
		_go([world.village(WAITS), world.village(SERVES[i])], func() -> void:
			_face(world.village(TABLES[i]))
			_put_down(i)))


func _load_tray(id: String) -> void:
	_tray = Node3D.new()
	var board := Painted.new()
	board.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.2, 0.02), Vector2(0.2, 0.034), Vector2(0.18, 0.03), Vector2(0.17, 0.014), Vector2(0.0, 0.014)], 14), Transform3D.IDENTITY, Building.TIMBER_PALE, 0.5)
	_tray.add_child(board.shown())
	var food := make_food(id)
	food.position.y = 0.015
	_tray.add_child(food)
	kuppi.body.add_child(_tray)
	_hold_tray()
	Sfx.play("blip", -10.0, 1.3)


static func make_food(id: String) -> Node3D:
	var what := String(Items.ITEMS[id].get("model", id))
	if not ResourceLoader.exists("res://models/%s.res" % Props.model(what)):
		what = {"cocoa": "cup", "cinnamon_bun": "buns", "pancake": "pancakes", "carrot": "carrots", "honey": "honey", "sandwich": "sandwiches", "raspberry": "basket:berries", "strawberry": "basket:berries"}.get(id, "cookies")
	return Props.make(what)


func _hold_tray() -> void:
	var spot: Transform3D = kuppi.body.back_spot(0.5)
	_tray.transform = Transform3D(Basis.IDENTITY, spot.origin + Vector3(0.0, 0.005, 0.0))


func _put_down(i: int) -> void:
	var t := _tables[i]
	var food := make_food(t["id"])
	(t["table"] as Node3D).add_child(food)
	var to: Vector3 = t["spot"]
	var from: Vector3 = (t["table"] as Node3D).global_transform.affine_inverse() * _tray.global_position
	_tray.queue_free()
	_tray = null
	food.position = from
	var hop := create_tween()
	hop.tween_method(func(k: float) -> void: food.position = from.lerp(to, k) + Vector3(0.0, sin(k * PI) * 0.22, 0.0), 0.0, 1.0, 0.45)
	hop.tween_property(food, "scale", Vector3(1.12, 0.85, 1.12), 0.07)
	hop.tween_property(food, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hop.tween_callback(func() -> void:
		Sfx.play("wood", -14.0, 1.4)
		t["state"] = "served"
		kuppi.body.glad()
		_jobs.pop_front()
		await get_tree().create_timer(1.0).timeout
		_serve())
	t["food"] = food


func eat(i: int, who: Node3D) -> void:
	var t := _tables[i]
	if t["state"] != "served":
		return
	t["state"] = "eating"
	(t["food"] as Node3D).queue_free()
	t["food"] = null
	Eating.start(who, t["id"], func() -> void:
		t["state"] = ""
		var guest: Node3D = t["guest"]
		if is_instance_valid(guest) and not guest.busy:
			guest.body.glad())


# ------------------------------------------------------------ Kuppi walks

func _go(way: Array, then: Callable) -> void:
	_walk.assign(way)
	_then = then
	kuppi.busy = true
	kuppi.body.sitting = false
	set_physics_process(true)
	_walking = true


func _face(to: Vector3) -> void:
	kuppi.transform.basis = world.planet.upright_basis(_place, to)


func _physics_process(delta: float) -> void:
	if _tray != null:
		_hold_tray()
	if not _walking:
		return
	var goal := _walk[0]
	var left: float = world.planet.arc(_place, goal)
	# Not into her: it waits until she has gone by.
	var girl: Vector3 = world.player.global_position
	var ahead: Vector3 = kuppi.global_position - kuppi.global_basis.z * 0.5
	if not world.player.riding and girl.distance_to(ahead) < 0.55:
		kuppi.body.pace = 0.0
		return
	var pace := 1.55
	if left < 0.06:
		_walk.pop_front()
		if _walk.is_empty():
			kuppi.body.pace = 0.0
			_walking = false
			if _tray == null:
				set_physics_process(false)
			_then.call()
		return
	var want: Basis = world.planet.upright_basis(_place, goal)
	kuppi.transform.basis = Basis(kuppi.transform.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), minf(1.0, delta * 7.0)))
	_place = _place.slerp(goal, minf(1.0, pace * delta / left)).normalized()
	kuppi.position = world.planet.ground_point(_place)
	kuppi.body.pace = pace


## A chair at the café: □ asks for something instead of getting up (the stick or ✕ does that).
class Seat extends Rest:
	var cafe
	var number := 0

	func reach_distance(from: Vector3) -> float:
		if _who != null and cafe._tables[number]["state"] in ["coming", "eating"]:
			return INF
		return super(from)

	func prompt() -> String:
		if _who == null:
			return super()
		if cafe._tables[number]["state"] == "served":
			return "[E]  Juo" if Items.ITEMS[cafe._tables[number]["id"]].get("drink", false) else "[E]  Maista"
		return "[E]  Tilaa jotain"

	func interact(who: Node3D) -> void:
		if _who == null:
			super(who)
		elif cafe._tables[number]["state"] == "served":
			cafe.eat(number, who)
		else:
			cafe.open_menu(number)
