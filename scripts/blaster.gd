extends Node3D
## The toy blaster. While it is chosen in the action bar she holds it, an
## aiming dot shows in the middle of the screen, and △ (or R2, or a mouse
## click) shoots a chunky soft dart where the camera looks. Darts fly in a
## soft arc, stick to whatever they hit for a moment and pop away. Cats just
## say "Miau!" when hit. Anything in the group "dart_target" with a method
## hit_by_dart(point) is told when a dart reaches it (the meteor is one), and
## aiming is forgiving: a dart passing near enough counts.
##
## The snow cannon (the prize of the sled race) works the same way, but shoots
## snowballs. Some things need just those: their variable `needs` says
## "snow_cannon" (the hot machine on the ringed planet, race_quest.gd).
##
## space.gd makes this and sets `world` to itself, so it works on both planets.

const Pal := preload("res://scripts/pal.gd")
const Planet := preload("res://scripts/planet.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## How fast a dart leaves the blaster, and how quickly it falls.
const SPEED := 26.0
const FALL := 7.0
## Shortest time between two shots, in seconds.
const RELOAD := 0.3
## How long a dart lives, and how long it stays stuck to something.
const LIFE := 3.0
const STUCK := 2.5
## Pointing within this angle of a target sends the dart straight at it.
const AIM_HELP := deg_to_rad(22.0)
## How near a dart must pass a target to count as a hit, in metres.
const NEAR_ENOUGH := 1.2

## Set by space.gd before this is added to it.
var world
## The other girl, when two play (friend.gd). Set by main.gd.
var friend: Node3D

var _darts: Array[Dictionary] = []  # {node, velocity, age, stuck, target}
var _ready_in := 0.0
var _dot: Control
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	add_to_group("blaster")
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_dot = AimDot.new()
	screen.add_child(_dot)
	_ray.collision_mask = 1


## Takes away every dart in the air (she has gone to the other planet).
func clear() -> void:
	for dart in _darts:
		dart["node"].queue_free()
	_darts.clear()


func held() -> bool:
	# In a boat she can shoot too, but not in the train, the swing, the sled or the rocket.
	return Game.holding_tool() and Game.bar_selected() != "grapple" and not Game.ui_open and (not world.player.riding or world.player.boat != null)


## Shoots one dart, if the blaster is in her hand and has had time to reload.
func fire() -> void:
	if not held() or _ready_in > 0.0:
		return
	_ready_in = RELOAD
	var camera: Camera3D = world.rig.camera
	var aim := -camera.global_basis.z
	# Forgiving aim: pointing roughly at a target (within AIM_HELP) sends the dart straight at it.
	var start_point: Vector3 = world.player.global_position + Planet.up(world.player.global_position) * 1.0
	var chosen: Node3D = null
	var snowy := Game.bar_selected() == "snow_cannon"
	for target in _targets(snowy):
		var to: Vector3 = (target as Node3D).global_position - start_point
		# The player aims with the dot on the screen, so what she sees counts too:
		# straight above, the two can be far apart.
		var seen: Vector3 = (target as Node3D).global_position - camera.global_position
		if to.length() < 60.0 and minf(aim.angle_to(to), aim.angle_to(seen)) < AIM_HELP:
			# Darts fall a little on the way, so aim as much higher.
			var flight := to.length() / SPEED
			aim = (to + Planet.up(start_point) * (0.5 * FALL * flight * flight - 0.8 * flight)).normalized()
			chosen = target
			break
	var up: Vector3 = Planet.up(world.player.global_position)
	var start: Vector3 = world.player.global_position + up * 1.0 + aim * 0.6
	var velocity := aim * SPEED + up * 0.8
	_send_off(start, velocity, chosen, snowy, false)
	Twin.tell("shot", [start, velocity, snowy])
	Sfx.play("plop", -4.0, 1.1 if snowy else 1.6)


func _send_off(start: Vector3, velocity: Vector3, chosen: Node3D, snowy: bool, theirs: bool) -> void:
	var dart := _make_snowball() if snowy else _make_dart()
	add_child(dart)
	dart.global_position = start
	_darts.append({"node": dart, "velocity": velocity, "age": 0.0, "stuck": -1.0, "target": chosen, "snowy": snowy, "theirs": theirs})


## The other player shot this in her copy of the game. Here it flies the same
## way, and does nothing to the things of this copy; but it can hit this girl.
func their_shot(start: Vector3, velocity: Vector3, snowy: bool) -> void:
	_send_off(start, velocity, null, snowy, true)
	Sfx.play("plop", -12.0, 1.1 if snowy else 1.6)


## True if a dart on its way from `from` to `to` reaches the girl it can hit:
## the other one, or this one if the other one shot it. It only makes her hop.
func _hits_girl(from: Vector3, to: Vector3, theirs: bool) -> bool:
	if not theirs:
		if friend == null or not friend.is_hit(from, to):
			return false
		friend.hop()
		return true
	if world.player.indoors or world.rocket.in_flight():
		return false
	var middle: Vector3 = world.player.global_position + Planet.up(world.player.global_position) * 0.65
	if Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) > 0.65:
		return false
	world.player.girl.celebrate()
	Game.toast.emit("Osuma! Kaverisi osui sinuun.")
	return true


func _physics_process(delta: float) -> void:
	_ready_in = maxf(0.0, _ready_in - delta)
	_dot.visible = held()
	if held() and not Game.input_blocked() and Input.is_action_pressed("fire"):
		fire()
	var space := get_world_3d().direct_space_state
	for i in range(_darts.size() - 1, -1, -1):
		var d := _darts[i]
		var node: Node3D = d["node"]
		d["age"] += delta
		if d["stuck"] >= 0.0:
			d["stuck"] += delta
			if d["stuck"] > STUCK:
				_pop(i)
			continue
		if d["age"] > LIFE:
			_pop(i)
			continue
		var velocity: Vector3 = d["velocity"]
		velocity -= Planet.up(node.global_position) * FALL * delta
		if not is_instance_valid(d["target"]) or not d["target"].can_be_hit():
			d["target"] = null  # somebody else got it first
		var chosen: Node3D = d["target"]
		if chosen != null:
			# A dart sent at a target always gets there: it follows the target,
			# and lamps, branches and strings of lights do not stop it.
			velocity = (chosen.global_position - node.global_position).normalized() * SPEED
		d["velocity"] = velocity
		var from := node.global_position
		var to := from + velocity * delta
		# Targets first: a near miss still counts.
		if _hits_girl(from, to, d["theirs"]):
			Sfx.play("blip", -2.0, 1.4)
			_puff(to)
			_pop(i)
			continue
		var target := _target_near(from, to, d["snowy"]) if not d["theirs"] else null
		if target != null:
			target.call("hit_by_dart", to)
			Sfx.play("blip", -2.0, 1.4)
			if d["snowy"]:
				_puff(to)
			_pop(i)
			continue
		_ray.from = from
		_ray.to = to
		_ray.exclude = [world.player.get_rid()]
		var hit := {} if chosen != null else space.intersect_ray(_ray)
		if not hit.is_empty():
			node.global_position = hit["position"]
			if not d["theirs"]:
				_tell_cats(hit["position"])
			if d["snowy"]:
				# A snowball bursts; only a dart sticks.
				_puff(hit["position"])
				_pop(i)
				continue
			d["stuck"] = 0.0
			Sfx.play("plop", -10.0, 1.2)
			continue
		node.global_position = to
		node.look_at(to + velocity, Planet.up(node.global_position))


## Everything that can be hit right now with a dart, or with a snowball if `snowy`.
func _targets(snowy: bool) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for target in get_tree().get_nodes_in_group("dart_target"):
		if "needs" in target and target.needs == "snow_cannon" and not snowy:
			continue
		if target.can_process() and target.can_be_hit():
			found.append(target)
	return found


## Something in the group "dart_target" close to the dart's path this step.
func _target_near(from: Vector3, to: Vector3, snowy: bool) -> Node3D:
	for target in _targets(snowy):
		var spot: Vector3 = target.global_position
		var reach: float = NEAR_ENOUGH + float(target.get("radius") if "radius" in target else 0.0)
		var closest := Geometry3D.get_closest_point_to_segment(spot, from, to)
		if closest.distance_to(spot) < reach:
			return target
	return null


## Cats and other animals near where a dart lands are not hurt, only surprised: "Miau!"
func _tell_cats(point: Vector3) -> void:
	if world.here.wildlife != null:
		world.here.wildlife.surprise(point)
	for keeper in get_tree().get_nodes_in_group("cat_keeper"):
		for s in keeper.cats:
			if s.cat.global_position.distance_to(point) < 0.8:
				keeper.talk_to(s)
				return


func _pop(index: int) -> void:
	var node: Node3D = _darts[index]["node"]
	_darts.remove_at(index)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.05, 0.15)
	tween.tween_callback(node.queue_free)


func _make_snowball() -> Node3D:
	var ball := Node3D.new()
	Build.sphere(ball, 0.1, Mat.glow(Color("f4fbff")), Vector3.ZERO, Vector3.ONE, 9)
	Build.no_shadows(ball)
	return ball


## A burst of snow where a snowball hits.
func _puff(at: Vector3) -> void:
	Sfx.play("snow", -6.0, randf_range(0.9, 1.2))
	var up := Planet.up(at)
	var snow := Mat.glow(Color("f4fbff"))
	for k in 9:
		var flake := Build.sphere(self, randf_range(0.04, 0.09), snow, Vector3.ZERO, Vector3.ONE, 6)
		flake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flake.global_position = at
		var out := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()
		var tween := flake.create_tween()
		tween.tween_property(flake, "global_position", at + out * 0.5 + up * 0.35, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(flake, "scale", Vector3.ONE * 0.05, 0.4)
		tween.tween_callback(flake.queue_free)


## A chunky soft dart: blue body, orange suction-cup tip, nose toward -Z.
func _make_dart() -> Node3D:
	var dart := Node3D.new()
	Build.cylinder(dart, 0.045, 0.045, 0.28, Mat.cel(Color("4a8fd0"), Color("2f6aa0")), Vector3.ZERO,
			Vector3(90.0, 0.0, 0.0), 8)
	Build.cylinder(dart, 0.06, 0.04, 0.05, Mat.cel(Color("f08a3c"), Color("c86a26")), Vector3(0.0, 0.0, -0.16),
			Vector3(90.0, 0.0, 0.0), 8)
	for k in 3:
		var fin := Build.pivot(dart, Vector3(0.0, 0.0, 0.12), Vector3(0.0, 0.0, k * 120.0))
		Build.box(fin, Vector3(0.01, 0.07, 0.08), Mat.cel(Color("f08a3c"), Color("c86a26")), Vector3(0.0, 0.06, 0.0))
	Build.no_shadows(dart)
	return dart


## The small aiming dot in the middle of the screen.
class AimDot extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if visible:
			position = get_tree().root.get_visible_rect().size * 0.5
			queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 7.0, Pal.COFFEE)
		draw_circle(Vector2.ZERO, 4.5, Pal.LEMON)
		draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 24, Pal.COFFEE, 2.5)
