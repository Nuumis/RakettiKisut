extends Node3D
## The ice-cream cart of the park, with Vaapukka behind it. □: she chooses one of three flavours from the strip, pays, and
## goes on with a cone in her hand: she licks it as she walks, it gets smaller, and at last she eats the wafer.
## (Bought where she stands; what she carries in her bag is not touched.)
##
## town_park.gd makes it, sets `world` and stands it on the ground: -z is where the customers are.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Items := preload("res://scripts/items.gd")
const Strip := preload("res://scripts/picnic/strip.gd")
const Cone := preload("res://scripts/park/cone.gd")

const FLAVOURS := ["ice_cream", "ice_cream_strawberry", "ice_cream_blueberry"]
const CONES := {"ice_cream": "cone_vanilla", "ice_cream_strawberry": "cone_strawberry", "ice_cream_blueberry": "cone_blueberry"}
const HER := Vector3(0.0, 0.0, -0.86)

## Set by town_park.gd.
var world
var cat: Node3D

var _seat: Node3D
var _riding := false
var _strip: Strip
var _hud
var _stick := false
var _wait := 0.0


func _ready() -> void:
	process_physics_priority = -10
	add_to_group("interactable")
	add_to_group("ride")
	add_child(Props.make("ice_cart"))
	var stool := Node3D.new()
	stool.position = Vector3(0.0, 0.36, 0.45)  # (kissat)
	add_child(stool)
	var step := Props.make("crate")
	step.position = Vector3(0.0, 0.0, 0.48)
	step.scale = Vector3(1.0, 0.36 / maxf(Props.size("crate").size.y, 0.05), 1.0)
	add_child(step)
	cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Vaapukka", "coat": {"build": "fluffy", "fur": [Color("f3b8bb"), Color("d08c98")], "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.8,
			"gear": "candyhat"}, "work": "sell", "thing": "ice", "spot": Vector3(0.0, 0.328, -0.13), "also": ["wave"], "every": Vector2(20, 40), "on": stool, "greets": true, "pet": false})
	_seat = Node3D.new()
	_seat.position = HER
	_seat.rotation.y = PI
	add_child(_seat)


func is_ridden() -> bool:
	return _riding and world.player.riding and world.player._seat == _seat


func reach_distance(from: Vector3) -> float:
	if _riding:
		return -1.0
	return INF if Cone.of(world.player) != null else from.distance_to(to_global(HER + Vector3(0.0, 0.3, 0.0))) * 0.85


func prompt() -> String:
	return "[E]  Osta jäätelö"


func interact(_who: Node) -> void:
	if _riding:
		_buy()
		return
	_riding = true
	world.player.board(_seat)
	world.player.girl.pose_as(_standing, 0.2)
	world.player.rig.show_from(_camera, 0.8, true)
	_wait = 0.25
	Sfx.play("blip")
	_hud = get_tree().root.find_child("Hud", true, false)
	if _hud != null:
		_hud.show_guide("ice", true)
		_strip = Strip.new()
		_strip.set_foods(FLAVOURS.map(func(id: String) -> Array: return [id, 0]))
		_strip.buttons = [["ps_square", "Osta"], ["coin", str(_price())], ["ps_circle", "Ei nyt"]]
		_hud.add_child(_strip)


func _price() -> int:
	return int(Items.ITEMS[FLAVOURS[0]]["price"])


func show_off() -> void:
	pass


func _standing(_seconds: float, _girl: Node) -> Dictionary:
	var t := Time.get_ticks_msec() * 0.001
	return {"pose": [0.03, 0.03, 0.0, 0.0, 0.05, 0.05, 0.12, 0.12, 0.2, 0.2, 0.05, 0.0], "up": 0.0, "turn": Vector3.ZERO, "head": Vector3(0.05, 0.12 * sin(t * 1.4), 0.0), "tail": 0.9}


func _camera() -> Transform3D:
	return Transform3D(Basis(), to_global(Vector3(-1.35, 1.35, -2.65))).looking_at(to_global(Vector3(0.05, 0.82, 0.1)), global_basis.y)


func _stop() -> void:
	if not _riding:
		return
	_riding = false
	var player = world.player
	if is_instance_valid(_strip):
		_strip.leave()
	if is_instance_valid(_hud):
		_hud.show_guide("")
	player.girl.pose_as()
	player.rig.stop_showing()
	if player.riding and player._seat == _seat:
		player.leave(to_global(HER + Vector3(0.0, 0.0, -0.1)).normalized(), to_global(Vector3.ZERO).normalized())


func _physics_process(delta: float) -> void:
	if not _riding:
		return
	if not is_ridden():
		_stop()
		return
	_wait -= delta
	if Game.input_blocked():
		_stick = true
		return
	if Input.is_action_just_pressed("back") or Input.is_physical_key_pressed(KEY_BACKSPACE):
		_stop()
		return
	var way := Input.get_axis("move_left", "move_right")
	var step := int(Input.is_action_just_pressed("ui_right")) - int(Input.is_action_just_pressed("ui_left"))
	if absf(way) > 0.5:
		if not _stick:
			step = signi(int(signf(way)))
		_stick = true
	elif absf(way) < 0.3:
		_stick = false
	if step != 0 and is_instance_valid(_strip):
		_strip.step(step)


func _buy() -> void:
	if _wait > 0.0:
		return
	var id: String = FLAVOURS[_strip.chosen if is_instance_valid(_strip) else 0]
	if Game.coins < _price():
		# A child without money gets one all the same, but not all day long.
		if float(Game.extra.get("ice_gift", -9999.0)) > Time.get_unix_time_from_system() - 600.0:
			Sfx.play("nope", -6.0)
			cat.say("Kolikot loppuivat? Tule kohta uudestaan.")
			return
		Game.extra["ice_gift"] = Time.get_unix_time_from_system()
		cat.say("Tämän saat ihan ilmaiseksi.")
	else:
		Game.coins -= _price()
		Sfx.play("coin", -8.0)
	cat.greet()
	_stop()
	Cone.start(world.player, CONES[id])
