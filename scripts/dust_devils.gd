extends Node3D
## Two friendly whirlwinds that wander about on Mars, far from the village.
## Anyone who steps into one is lifted high up and floats softly down again.
##
## mars_planet.gd makes this and sets `world`.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")

const PACE := 1.7
## Stepping this near the middle of one lifts her, this fast (metres, and metres per second).
const REACH := 1.5
const LIFT := 10.5
## They stay at least this far from the landing place.
const FROM_VILLAGE := 27.0
const RINGS := 8

## Set by the planet before this is added to it.
var world

var _devils: Array[Dictionary] = []  # {node, rings, dir, heading, rest}
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 12
	for start in [world.village(Vector2(-30.0, 2.0)), world.night(Vector2(-4.0, 20.0))]:
		var node := Node3D.new()
		var rings: Array[Node3D] = []
		for k in RINGS:
			var part := float(k) / (RINGS - 1)
			var ring := Build.pivot(node, Vector3(0.0, 0.15 + part * 3.3, 0.0))
			var wide := lerpf(0.3, 1.25, part * part * 0.6 + part * 0.4)
			Build.torus(ring, wide * 0.72, wide, Mat.pair([Pal.SAND, world.STRIPE][k % 2]), Vector3.ZERO, Vector3(9.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.86))
			# A lump on each, so that one can see it spin.
			Build.sphere(ring, 0.13 + part * 0.1, Mat.pair(world.STRIPE), Vector3(wide * 0.9, 0.05, 0.0), Vector3(1.0, 0.7, 1.6), 7)
			rings.append(ring)
		Build.no_shadows(node)
		add_child(node)
		_devils.append({"node": node, "rings": rings, "dir": start, "heading": start.cross(Vector3(0.3, 0.9, 0.1)).normalized(), "rest": 0.0})


func _process(delta: float) -> void:
	_time += delta
	var planet: Planet = world.planet
	for devil in _devils:
		var dir: Vector3 = devil["dir"]
		var heading: Vector3 = devil["heading"]
		heading = heading.rotated(dir, sin(_time * 0.23 + dir.x * 5.0) * 0.5 * delta)
		# Away from the village and from water.
		for keep in [[planet.plaza_dir, FROM_VILLAGE], [world.village(world.SPRING_AT), 9.0]]:
			if planet.arc(dir, keep[0]) < keep[1]:
				var out: Vector3 = dir - keep[0] * dir.dot(keep[0])
				heading = heading.slerp(out.normalized(), minf(1.0, 2.5 * delta)).normalized()
		dir = (dir + heading * PACE * delta / Planet.RADIUS).normalized()
		heading = (heading - dir * heading.dot(dir)).normalized()
		devil["dir"] = dir
		devil["heading"] = heading
		var node: Node3D = devil["node"]
		node.transform = Transform3D(Basis.looking_at(heading, dir), planet.ground_point(dir))
		for k in devil["rings"].size():
			var ring: Node3D = devil["rings"][k]
			ring.rotation.y = -_time * (7.0 - k * 0.45) + k
			ring.position.x = sin(_time * 2.1 + k * 0.7) * 0.05 * k
			ring.position.z = cos(_time * 1.7 + k * 0.6) * 0.05 * k


func _physics_process(delta: float) -> void:
	var player = world.player
	for devil in _devils:
		devil["rest"] = maxf(0.0, devil["rest"] - delta)
		if devil["rest"] > 0.0 or player.indoors or world.space.rocket.in_flight():
			continue
		var node: Node3D = devil["node"]
		var up: Vector3 = devil["dir"]
		var local := node.to_local(player.global_position)
		if Vector2(local.x, local.z).length() > REACH or local.y > 3.5:
			continue
		devil["rest"] = 2.5
		Sfx.play("whoosh", -2.0)
		var rover: Node = world.space.rover
		if rover.is_ridden():
			rover.toss(up * LIFT * 0.8)
		elif not player.riding:
			player.launch(up * LIFT + (devil["heading"] as Vector3) * 2.0)
			player.girl.jump()
		else:
			continue
		if not Game.extra.get("whirled", false):
			Game.extra["whirled"] = true
			Game.toast.emit("Hui! Pyörretuuli nosti sinut ilmaan!")
