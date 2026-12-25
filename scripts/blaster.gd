extends Node3D
## The toy blaster. While it is chosen in the action bar she holds it, an
## aiming dot shows in the middle of the screen, and R2 (or △, or a mouse
## click) shoots a chunky soft dart to what the dot is on. With L2 (or the right
## mouse button) she takes aim first, see aiming.gd. Darts fly in a soft arc with
## a streak behind them, stick to whatever they hit, wobble there and pop away.
## Cats just say "Miau!" when hit. Anything in the group "dart_target" with a
## method hit_by_dart(point) is told when a dart reaches it (the meteor is one).
## Shooting is forgiving: a shot passing near enough counts, and from the hip it
## is enough to point roughly the right way.
##
## The snow cannon (the prize of the sled race) works the same way, but shoots
## snowballs. Some things need just those: their variable `needs` says
## "snow_cannon" (the hot machine on the ringed planet, race_quest.gd).
##
## The star cannon (from Tuike on the lake planet, sky_quest.gd) shoots big golden stars: they fly faster and further, go
## to what is only roughly ahead, and burst into sparks that reach wider.
##
## space.gd makes this and sets `world` to itself, so it works on both planets.

const Pal := preload("res://scripts/pal.gd")
const Planet := preload("res://scripts/planet.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Puffs := preload("res://scripts/puffs.gd")

## How fast a dart leaves the blaster, and how quickly it falls.
const SPEED := 38.0
const FALL := 7.0
## Shortest time between two shots, in seconds.
const RELOAD := 0.3
## How long a dart lives, and how long it stays stuck to something.
const LIFE := 3.0
const STUCK := 2.5
## Pointing within this angle of a target sends the dart straight at it: from the
## hip, and when she takes aim (then its own size counts as well).
const AIM_HELP := deg_to_rad(22.0)
const SIGHT_HELP := deg_to_rad(4.0)
## Targets further away than this are out of reach, and so far does the dot see, in metres.
const RANGE := 60.0
const SEES := 70.0
## How near a dart must pass a target to count as a hit, in metres.
const NEAR_ENOUGH := 1.2
## The same for the star cannon, which can do more.
const STAR_SPEED := 50.0
const STAR_RELOAD := 0.45
const STAR_HELP := deg_to_rad(30.0)
const STAR_RANGE := 90.0
const STAR_NEAR := 2.4

## Set by space.gd before this is added to it.
var world
## The other girl, when two play (friend.gd). Set by main.gd.
var friend: Node3D

var _darts: Array[Dictionary] = []  # {node, velocity, age, stuck, target}
var _ready_in := 0.0
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	add_to_group("blaster")
	_ray.collision_mask = 1


## Takes away every dart in the air (she has gone to the other planet).
func clear() -> void:
	for dart in _darts:
		dart["node"].queue_free()
	_darts.clear()


## Everything is moved by `by`: she has jumped over to the planet next door, and what she has shot flies on.
func shift(by: Vector3) -> void:
	for dart in _darts:
		dart["node"].global_position += by


func held() -> bool:
	# In a boat she can shoot too, but not in the train, the swing, the sled or the rocket.
	return Game.holding_tool() and Game.bar_selected() != "grapple" and not Game.ui_open and not world.player.soar.on and (not world.player.riding or world.player.boat != null)


## Shoots one dart, if the blaster is in her hand and has had time to reload.
func fire() -> void:
	if not held() or _ready_in > 0.0:
		return
	var kind := Game.bar_selected()
	var starry := kind == "star_cannon"
	_ready_in = STAR_RELOAD if starry else RELOAD
	var up: Vector3 = Planet.up(world.player.global_position)
	var ahead: Vector3 = -world.rig.camera.global_basis.z
	# Straight to what she points at: a target if there is one, or whatever the dot is on.
	var chosen := _target_ahead(kind)
	var goal := chosen.global_position if chosen != null else pointed_at()
	var mouth := _leaves_from(up)
	var start := mouth
	if world.aiming.sure():
		# It flies along the line she looks along, so that it goes past whatever the
		# dot goes past. It is only seen coming out of the gun, just below.
		var eye: Vector3 = world.rig.camera.global_position
		start = eye + ahead * maxf(0.3, (mouth - eye).dot(ahead))
	var way := goal - start
	if chosen == null and way.dot(ahead) < (0.05 if world.aiming.sure() else 1.0):
		way = ahead * RANGE  # (it is right in front of her, or beside her)
	# It falls a little on the way, so it sets out as much higher.
	var speed := STAR_SPEED if starry else SPEED
	var flight := way.length() / speed
	var velocity := way.normalized() * speed + up * 0.5 * FALL * minf(flight, 1.2)
	world.aiming.kick({"snow_cannon": 1.5, "star_cannon": 1.8}.get(kind, 1.0))
	_send_off(start, velocity, chosen, kind, false)
	_darts[-1]["below"] = mouth - start
	_muzzle_puff(mouth, way.normalized(), up, kind)
	Twin.tell("shot", [start, velocity, kind])
	if starry:
		Sfx.play("starshot", -6.0, randf_range(0.96, 1.05))
	elif kind == "snow_cannon":
		Sfx.play("foomp", -2.0, randf_range(0.94, 1.06))
	else:
		Sfx.play("thwip", -3.0, randf_range(0.95, 1.07))
		Sfx.play("ratchet", -17.0)


## Where the dot is: the first thing in the middle of the picture that is not
## nearer than she is, or a place far off if there is nothing.
func pointed_at() -> Vector3:
	var camera: Camera3D = world.rig.camera
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	var her: Vector3 = world.player.global_position + Planet.up(world.player.global_position) * 0.8
	_ray.from = eye + ahead * maxf(0.0, (her - eye).dot(ahead))
	_ray.to = eye + ahead * SEES
	_ray.exclude = [world.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	return hit["position"] if not hit.is_empty() else _ray.to


## The target she points at, or the one nearest to the dot: from the hip it is
## enough to point roughly at it.
func _target_ahead(kind: String) -> Node3D:
	var camera: Camera3D = world.rig.camera
	var ahead := -camera.global_basis.z
	var her: Vector3 = world.player.global_position + Planet.up(world.player.global_position) * 1.0
	var sure: bool = world.aiming.sure()
	var best: Node3D = null
	var nearest := INF
	for target in _targets(kind):
		var to := target.global_position - her
		# The player aims with the dot on the screen, so what she sees counts too:
		# straight above, the two can be far apart.
		var seen := target.global_position - camera.global_position
		if to.length() > (STAR_RANGE if kind == "star_cannon" else RANGE):
			continue
		var off := ahead.angle_to(seen) if sure else minf(ahead.angle_to(to), ahead.angle_to(seen))
		var help := STAR_HELP if kind == "star_cannon" else AIM_HELP
		if sure:
			help = SIGHT_HELP + atan(float(target.get("radius") if "radius" in target else 0.5) / maxf(seen.length(), 1.0))
		if off < help and off < nearest:
			nearest = off
			best = target
	return best


## The mouth of the gun, or her chest if there is a wall between the two.
func _leaves_from(up: Vector3) -> Vector3:
	var chest: Vector3 = world.player.global_position + up * 0.75
	var mouth: Vector3 = world.aiming.muzzle()
	_ray.from = chest
	_ray.to = mouth + (mouth - chest).normalized() * 0.15
	_ray.exclude = [world.player.get_rid()]
	return mouth if get_world_3d().direct_space_state.intersect_ray(_ray).is_empty() else chest


## A puff of air and a few sparks, or a little cloud of snow, at the mouth of the gun.
func _muzzle_puff(at: Vector3, way: Vector3, up: Vector3, kind: String) -> void:
	var snowy := kind == "snow_cannon"
	var small: float = 0.5 if world.aiming.sure() else 1.0  # (it is right in front of the camera)
	var side := way.cross(up).normalized()
	var over := side.cross(way)
	for k in 7 if snowy else 5:
		var a := k * TAU / (7.0 if snowy else 5.0) + randf() * 0.5
		var out := side * cos(a) + over * sin(a)
		var mat: Material = Mat.glow(Color("f4fbff")) if snowy else Mat.glow(Color("ffd86b") if k % 2 == 0 else Color("fff6cf"))
		_bit(at + out * 0.03 * small, at + out * randf_range(0.16, 0.26) * small + way * randf_range(0.1, 0.4) * small, (0.035 if snowy else 0.018) * small, mat, 0.2)


## A little ball that flies from one place to another and is gone.
func _bit(from: Vector3, to: Vector3, size: float, mat: Material, seconds: float) -> void:
	var bit := Build.sphere(self, 1.0, mat, Vector3.ZERO, Vector3.ONE * size, 7)
	bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bit.global_position = from
	var tween := bit.create_tween()
	tween.tween_property(bit, "global_position", to, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(bit, "scale", Vector3.ONE * size * 0.05, seconds).set_ease(Tween.EASE_IN)
	tween.tween_callback(bit.queue_free)


func _send_off(start: Vector3, velocity: Vector3, chosen: Node3D, kind: String, theirs: bool) -> void:
	var snowy := kind == "snow_cannon"
	var dart := _make_star() if kind == "star_cannon" else _make_snowball() if snowy else _make_dart()
	add_child(dart)
	dart.global_position = start
	_darts.append({"node": dart, "velocity": velocity, "age": 0.0, "stuck": -1.0, "target": chosen, "kind": kind, "snowy": snowy, "starry": kind == "star_cannon", "theirs": theirs})


## The other player shot this in her copy of the game. Here it flies the same
## way, and does nothing to the things of this copy; but it can hit this girl.
func their_shot(start: Vector3, velocity: Vector3, kind: String) -> void:
	_send_off(start, velocity, null, kind, true)
	Sfx.play({"snow_cannon": "foomp", "star_cannon": "starshot"}.get(kind, "thwip"), -15.0)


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
	var pointed := _target_ahead(Game.bar_selected()) if held() else null
	world.aiming.on_target = pointed != null
	world.rig.sticky = pointed != null and world.aiming.sure()
	if held() and not Game.input_blocked() and Input.is_action_pressed("fire"):
		fire()
	var space := get_world_3d().direct_space_state
	for i in range(_darts.size() - 1, -1, -1):
		var d := _darts[i]
		var node: Node3D = d["node"]
		d["age"] += delta
		if d["stuck"] >= 0.0:
			d["stuck"] += delta
			# It wobbles on its sucker, less and less.
			var t: float = d["stuck"]
			node.basis = (d["rest"] as Basis) * Basis.from_euler(Vector3(sin(t * 38.0), cos(t * 31.0) - 1.0, 0.0) * 0.3 * exp(-t * 5.5))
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
			velocity = (chosen.global_position - node.global_position).normalized() * (STAR_SPEED if d["starry"] else SPEED)
		d["velocity"] = velocity
		var from := node.global_position
		var to := from + velocity * delta
		# Targets first: a near miss still counts.
		if _hits_girl(from, to, d["theirs"]):
			Sfx.play("blip", -2.0, 1.4)
			_puff(to)
			_pop(i)
			continue
		var target := _target_near(from, to, d["kind"]) if not d["theirs"] else null
		if target != null:
			target.call("hit_by_dart", to)
			world.aiming.tell_hit()
			Sfx.play("hit", -2.0)
			if d["snowy"]:
				_puff(to)
			elif d["starry"]:
				_star_burst(to)
			else:
				Puffs.stars(world.player, to, Planet.up(to))
			_pop(i)
			continue
		_ray.from = from
		_ray.to = to
		_ray.exclude = [world.player.get_rid()]
		var hit := {} if chosen != null else space.intersect_ray(_ray)
		if hit.is_empty() and _in_the_neighbour(to):
			hit = {"position": to}  # (what is on the planet next door is not solid from here)
			if not d["snowy"] and not d["starry"]:
				_pop(i)
				continue
		if not hit.is_empty():
			node.global_position = hit["position"]
			if not d["theirs"]:
				_tell_cats(hit["position"])
			if d["snowy"]:
				# A snowball bursts; only a dart sticks.
				_puff(hit["position"])
				_pop(i)
				continue
			if d["starry"]:
				_star_burst(hit["position"])
				Sfx.play("sparkle", -16.0, 1.3)
				_pop(i)
				continue
			d["stuck"] = 0.0
			# It sits a little askew, between the way it came and the way the wall faces.
			var into := (velocity.normalized() - (hit["normal"] as Vector3) * 0.8).normalized()
			node.look_at(node.global_position + into, _not_along(into, Planet.up(node.global_position)))
			node.position -= into * 0.11
			d["rest"] = node.basis
			(node.get_node(^"Streak") as Node3D).visible = false
			Sfx.play("stick", -9.0, randf_range(0.92, 1.1))
			continue
		node.global_position = to
		node.look_at(to + velocity, _not_along(velocity, Planet.up(node.global_position)))
		if d["snowy"]:
			node.rotate_object_local(Vector3.RIGHT, d["age"] * 9.0)
			d["snow"] = float(d.get("snow", 0.0)) + delta
			if d["snow"] > 0.03:
				d["snow"] = 0.0
				_bit(to, to - velocity * 0.02 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.16, 0.035, Mat.glow(Color("f4fbff")), 0.35)
		elif d["starry"]:
			node.rotate_object_local(Vector3.FORWARD, d["age"] * 8.0)
			d["snow"] = float(d.get("snow", 0.0)) + delta
			if d["snow"] > 0.025:
				d["snow"] = 0.0
				var aside := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5)
				_bit(to, to - velocity * 0.012 + aside * 0.5, randf_range(0.03, 0.055), Mat.glow(Color("ffd86b") if randf() < 0.6 else Color("fff6cf")), 0.5)
		else:
			# The streak behind it grows out of the mouth of the gun.
			(node.get_node(^"Streak") as Node3D).scale = Vector3(1.0, 1.0, clampf(d["age"] * 9.0, 0.05, 1.0))
		var below: Vector3 = d.get("below", Vector3.ZERO)
		if below != Vector3.ZERO:
			below *= maxf(0.0, 1.0 - d["age"] * 8.0)
			for part: Node3D in node.get_children():
				if not part.has_meta("at"):
					part.set_meta("at", part.position)
				part.position = (part.get_meta("at") as Vector3) + node.global_basis.inverse() * below
			if below == Vector3.ZERO:
				d["below"] = below


## An "up" for look_at() that does not lie along `way`.
static func _not_along(way: Vector3, up: Vector3) -> Vector3:
	return up if absf(way.normalized().dot(up)) < 0.99 else up.cross(Vector3(0.31, 0.2, 0.93))


## True inside the planet next door.
func _in_the_neighbour(at: Vector3) -> bool:
	var next: Node3D = world.here.neighbour
	return next != null and next.planet != null and next.is_inside_tree() and at.distance_to(next.global_position) < next.planet.ground_radius


## Everything that can be hit right now with what this one shoots.
func _targets(kind: String) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for target in get_tree().get_nodes_in_group("dart_target"):
		if "needs" in target and target.needs != "" and target.needs != kind:
			continue
		if target.can_process() and target.can_be_hit():
			found.append(target)
	return found


## Something in the group "dart_target" close to the dart's path this step.
func _target_near(from: Vector3, to: Vector3, kind: String) -> Node3D:
	for target in _targets(kind):
		var spot: Vector3 = target.global_position
		var reach: float = (STAR_NEAR if kind == "star_cannon" else NEAR_ENOUGH) + float(target.get("radius") if "radius" in target else 0.0)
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
	var snow := Mat.pair([Color("ffffff"), Color("c8e2ec")])
	Build.sphere(ball, 0.085, snow, Vector3.ZERO, Vector3.ONE, 12)
	for k in 6:
		var a := k * 2.39996
		Build.sphere(ball, 0.036, snow, Vector3(cos(a) * 0.055, (k - 2.5) * 0.024, sin(a) * 0.055), Vector3.ONE, 8)
	Build.bake(ball)
	Build.no_shadows(ball)
	return ball


## A plump golden star as big as her head.
func _make_star() -> Node3D:
	var star := Node3D.new()
	var spin := Build.pivot(star)
	Build.plate(spin, Build.star(5, 0.2, 0.11), 0.1, Mat.glow(Color("ffd45e")), Vector3.ZERO, Vector3.ZERO, 0.04)
	Build.plate(spin, Build.star(5, 0.115, 0.063), 0.13, Mat.glow(Color("fff3bf")), Vector3.ZERO, Vector3.ZERO, 0.03)
	Build.melt(star)
	Build.no_shadows(star)
	return star


## A star from the star cannon bursts: small ones and sparks fly to all sides.
func _star_burst(at: Vector3) -> void:
	for k in 14:
		var out := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()
		_bit(at + out * 0.15, at + out * randf_range(0.8, 1.7), randf_range(0.05, 0.1), Mat.glow([Color("ffd45e"), Color("fff3bf"), Color("ffb84d")][k % 3]), randf_range(0.4, 0.7))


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


## A chunky soft dart: a cream body with a red sucker at its nose (-Z), a red
## band and three little fins, and a streak of light that trails behind it.
func _make_dart() -> Node3D:
	var dart := Node3D.new()
	var cream := Mat.pair(Pal.CREAM)
	var red := Mat.pair(Pal.RED)
	var along := Vector3(-90.0, 0.0, 0.0)
	Build.lathe(dart, [Vector3(0.0, 0.1, 0.0), Vector3(0.028, 0.1, 0.0), Vector3(0.036, 0.09, 0.0), Vector3(0.036, -0.1, 0.0), Vector3(0.03, -0.11, 0.0), Vector3(0.0, -0.11, 0.0)], cream, Vector3.ZERO, along, 12)
	Build.lathe(dart, [Vector3(0.0, 0.142, 0.0), Vector3(0.04, 0.156, 0.0), Vector3(0.05, 0.15, 0.0), Vector3(0.036, 0.128, 0.0), Vector3(0.02, 0.116, 0.0), Vector3(0.018, 0.098, 0.0)], red, Vector3.ZERO, along, 14)
	Build.lathe(dart, [Vector3(0.036, 0.05, 0.0), Vector3(0.0385, 0.045, 0.0), Vector3(0.0385, 0.015, 0.0), Vector3(0.036, 0.01, 0.0)], red, Vector3.ZERO, along, 12)
	for k in 3:
		var fin := Build.pivot(dart, Vector3.ZERO, Vector3(0.0, 0.0, k * 120.0))
		Build.plate(fin, [Vector2(-0.05, 0.034), Vector2(-0.07, 0.07), Vector2(-0.125, 0.074), Vector2(-0.11, 0.034)], 0.012, red, Vector3.ZERO, Vector3(0.0, 90.0, 0.0), 0.003)
	Build.melt(dart)
	var streak := Build.pivot(dart, Vector3(0.0, 0.0, 0.1))
	streak.name = "Streak"
	Build.cylinder(streak, 0.0, 0.022, 0.95, Mat.glow(Color("fff6cf")), Vector3(0.0, 0.0, 0.475), Vector3(90.0, 0.0, 0.0), 6)
	Build.no_shadows(dart)
	return dart
