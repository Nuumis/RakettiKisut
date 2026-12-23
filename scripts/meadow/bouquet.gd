extends Node3D
## △ with a bunch of flowers in the action bar: she gives it to the cat beside her, any cat at all. The flowers fly to it,
## it is glad, and the bunch stays beside it in a little bucket. If nobody is near, she smells the flowers.
## Who has got flowers is remembered in Game.extra["flowers"] = {name: how many}. meadow.gd makes this one.

const Items := preload("res://scripts/items.gd")
const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const StoryCat := preload("res://scripts/story_cat.gd")

const REACH := 2.7
const THANKS := ["Minulle? Kiitos!", "Miten kaunis kimppu!", "Oi! Kiitos, ystävä.", "Nämä tuoksuvat kesältä."]
const COINS := 4           # the first time from each cat

var world
var ruusu: Callable        # Mummo Ruusu thanks in her own way: ruusu.call()

var _pose: Callable
var _busy := false
var _said := -1
var _bunch: Node3D
var _held := 0.0


func _ready() -> void:
	add_to_group("bouquet_giver")


## The nearest cat she could give them to: [the cat, its body, its name], or [].
func whom() -> Array:
	var from: Vector3 = world.player.global_position
	var best := []
	var near := REACH
	for one in get_tree().get_nodes_in_group("interactable"):
		if not (one is BusyCat or one is StoryCat) or not one.is_visible_in_tree():
			continue
		var body: Node3D = one.body if one is BusyCat else one._model
		if not is_instance_valid(body) or not body.has_method("greet") or not body.has_method("say"):
			continue
		var off: float = from.distance_to(body.global_position)
		if off < near:
			near = off
			best = [one, body, one.cat_name]
	return best


## △ (player.gd)
func call_here() -> void:
	var player = world.player
	if _busy or player.riding or player.swimming or player.indoors or Game.count("bouquet") <= 0 or world.player.get_parent() == null or not is_inside_tree():
		return
	var to := whom()
	if to.is_empty():
		_smell()
	elif to[2] == "Mummo Ruusu" and ruusu.is_valid():
		ruusu.call()
	else:
		_give(to[0], to[1], to[2])


func _hold(seconds: float, pose: Callable) -> void:
	_busy = true
	_pose = pose
	_held = 0.0
	_bunch = Props.make("bouquet", {}, {"solid": false, "rests": false})
	_bunch.top_level = true
	add_child(_bunch)
	_place_bunch()
	world.player.girl.hold_thing(Node3D.new())  # (nothing else in her hands)
	world.player.girl.pose_as(_pose, 0.18)
	get_tree().create_timer(seconds, false).timeout.connect(_done)


## Between her hands: before her breast, up at her nose while she smells them, held out while she gives them.
func _place_bunch() -> void:
	var her: Node3D = world.player.girl
	var up: Vector3 = her.global_position.normalized()
	var ahead := -her.global_basis.z.normalized()
	var near: float = _near(_held) if _pose == _smelling else 0.0
	var out: float = _out(_held) if _pose == _giving else 0.0
	var at := her.global_position + up * (0.36 + 0.07 * near + 0.06 * out) + ahead * (0.26 + 0.10 * near + 0.16 * out)
	var grow := smoothstep(0.0, 0.16, _held) * (1.0 - smoothstep(1.5, 1.7, _held))
	var lean := Basis(her.global_basis.x.normalized(), 0.18 * near - 0.35 * out)
	_bunch.global_transform = Transform3D(lean * Basis.looking_at(ahead, up).scaled(Vector3.ONE * maxf(1.5 * grow, 0.01)), at)


func _process(delta: float) -> void:
	if not is_instance_valid(_bunch):
		return
	_held += delta
	_place_bunch()


func _done() -> void:
	_busy = false
	if is_instance_valid(_bunch):
		_bunch.queue_free()
	if is_instance_valid(world.player) and world.player.girl._posture == _pose:
		world.player.girl.pose_as()
		world.player.girl.hold_thing(null)


func _near(t: float) -> float:
	return smoothstep(0.05, 0.4, t) * (1.0 - smoothstep(1.15, 1.6, t))


func _out(t: float) -> float:
	return smoothstep(0.05, 0.35, t) * (1.0 - smoothstep(0.9, 1.3, t))


## She buries her nose in them.
func _smell() -> void:
	_hold(1.7, _smelling)
	Sfx.play("cloth", -18.0, 1.6)
	var up: Vector3 = world.player.global_position.normalized()
	get_tree().create_timer(0.8, false).timeout.connect(func() -> void: Puffs.stars(self, world.player.global_position + up * 0.95, up))


func _smelling(t: float, _girl: Node) -> Dictionary:
	var near := _near(t)
	return {"pose": [0.0, 0.0, 0.0, 0.0, 0.85 + 0.25 * near, 0.85 + 0.25 * near, -0.16, -0.16, 0.75, 0.75, 0.04, -0.08 * near], "up": 0.02 * sin(t * 5.0) * near, "turn": Vector3.ZERO,
			"head": Vector3(-0.16 * near + 0.05 * sin(t * 9.0) * near, 0.0, 0.0), "eyes": near, "laugh": t > 1.1, "tail": 0.9}


func _giving(t: float, _girl: Node) -> Dictionary:
	var out := _out(t)
	return {"pose": [0.0, 0.0, 0.0, 0.0, 1.35 * out, 1.35 * out, -0.05, -0.05, 0.25, 0.25, 0.04, -0.20 * out], "up": 0.0, "turn": Vector3.ZERO, "head": Vector3(-0.10 * out, 0.0, 0.14 * out), "laugh": true, "tail": 1.0}


func _give(cat: Node3D, body: Node3D, called: String) -> void:
	Game.add("bouquet", -1)
	world.player.face_toward(body.global_position.normalized())
	_hold(1.35, _giving)
	if cat is BusyCat:
		cat.pause(3.5)
	var up := body.global_position.normalized()
	get_tree().create_timer(0.55, false).timeout.connect(_fly.bind(body.get_instance_id(), called, up))


func _fly(who: int, called: String, up: Vector3) -> void:
	var body := instance_from_id(who) as Node3D
	if body == null:
		return
	if is_instance_valid(_bunch):
		_bunch.queue_free()
	# Beside the cat, on the side where she stands.
	var side: Vector3 = world.player.global_position - body.global_position
	side = (side - up * side.dot(up)).normalized()
	var place := (body.global_position + side.cross(up) * 0.42 + side * 0.22).normalized()
	var vase := Node3D.new()
	var bucket := Props.make("flower_bucket", {}, {"solid": false, "rests": false})
	bucket.scale = Vector3.ONE * 0.62
	vase.add_child(bucket)
	world.add_child(vase)
	var on_ground: Vector3 = world.planet.ground_point(place)
	# (On a floor or a stage it stands as high as the cat does.)
	on_ground += place * maxf(0.0, body.global_position.length() - on_ground.length() - 0.03)
	var to := Transform3D(world.planet.upright_basis(place, world.player.global_position.normalized()), on_ground)
	var from: Vector3 = world.player.global_position + up * 0.6 - side * 0.3
	var fly := vase.create_tween()
	fly.tween_method(func(k: float) -> void: vase.global_transform = Transform3D(to.basis, from.lerp(to.origin, k) + up * sin(k * PI) * 0.45).scaled_local(Vector3.ONE * lerpf(0.4, 1.0, k)), 0.0, 1.0, 0.45)
	fly.tween_property(vase, "scale", Vector3(1.18, 0.84, 1.18), 0.07)
	fly.tween_property(vase, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.tween_interval(240.0)
	fly.tween_property(vase, "scale", Vector3.ONE * 0.01, 0.4)
	fly.tween_callback(vase.queue_free)
	get_tree().create_timer(0.5, false).timeout.connect(_thank.bind(who, called))


func _thank(who: int, called: String) -> void:
	var body := instance_from_id(who) as Node3D
	if body == null:
		return
	var up := body.global_position.normalized()
	_said = (_said + 1 + randi() % (THANKS.size() - 1)) % THANKS.size()
	body.say(THANKS[_said], 2.6)
	body.greet()
	body.glad()
	Sfx.play("meow", -9.0, randf_range(1.0, 1.2))
	for k in 3:
		get_tree().create_timer(0.05 + 0.22 * k, false).timeout.connect(func() -> void: Wildlife.heart(self, body_top(who, k), up))
	var all: Dictionary = Game.extra["flowers"] if typeof(Game.extra.get("flowers")) == TYPE_DICTIONARY else {}
	Game.extra["flowers"] = all
	if not all.has(called):
		Game.coins += COINS
		Game.changed.emit()
		Sfx.play("coin", -8.0)
	all[called] = int(all.get(called, 0)) + 1
	Game.save_game()


func body_top(who: int, k: int) -> Vector3:
	var body := instance_from_id(who) as Node3D
	if body == null:
		return world.player.global_position * 1.02
	return body.global_position + body.global_position.normalized() * (0.62 + 0.05 * k) + body.global_basis.x.normalized() * (k - 1) * 0.16
