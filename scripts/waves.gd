extends Node3D
## The waves of the water planet. Each is a long low ridge of water that comes
## in from the open sea toward the island, grows on the way and sinks away
## before it reaches the beach. They are gentle: boats and swimmers just go up
## and down with them, but the surfboard (surfboard.gd) can ride on one.
##
## water_planet.gd makes this and sets `world`. planet.gd asks swell() how high
## the water is somewhere.

const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")

const COUNT := 12
## Where a wave starts and where it has sunk away, in metres from the middle of the island.
const FAR := 64.0
const NEAR := 23.0
const SPEED := 4.2
const HIGH := 1.2
## Half as long as the ridge is, and how far it reaches ahead of its crest and behind it.
const HALF := 8.0
const AHEAD := 2.4
const BEHIND := 4.6
## The ends lag behind the middle, so that it is shaped like a bow.
const BEND := 0.018
## No waves come in over the jetty (it is at 90 degrees).
const JETTY_GAP := 26.0

var world

## (kalastus) Where somebody is fishing (a direction, or zero): waves lie down before they get there.
var calm := Vector3.ZERO
var _calm := Vector3.UP
var _calmed := 0.0

var _waves: Array[Dictionary] = []  # {bearing, away, size, high, node, dir, frame}


func _ready() -> void:
	process_physics_priority = -2  # before the boats that float on them
	var ridge := _ridge()
	var foam := _foam()
	for k in COUNT:
		var node := Node3D.new()
		add_child(node)
		Build.no_shadows(Build.add(node, ridge, Mat.cel(Color("55c8e2"), Color("2a9cc2")), Vector3.ZERO))
		Build.no_shadows(Build.add(node, foam, Mat.glow(Color("f2fdff")), Vector3.ZERO))
		var wave := {"node": node, "high": 0.0, "dir": Vector3.UP, "frame": Basis.IDENTITY}
		_waves.append(wave)
		_begin(wave, k)
		wave["away"] = lerpf(FAR, NEAR, fposmod(k * 0.618, 1.0))
	_physics_process(0.0)


## A wave sets out from the open sea, each from its own direction.
func _begin(wave: Dictionary, number: int) -> void:
	var part := (number + randf_range(0.2, 0.8)) / COUNT
	wave["number"] = number
	wave["bearing"] = 90.0 + JETTY_GAP + part * (360.0 - JETTY_GAP * 2.0)
	wave["away"] = FAR
	wave["size"] = randf_range(0.75, 1.0)


func _physics_process(delta: float) -> void:
	if calm != Vector3.ZERO:
		_calm = calm
	_calmed = move_toward(_calmed, 1.0 if calm != Vector3.ZERO else 0.0, delta * 0.7)
	for wave in _waves:
		wave["away"] -= SPEED * delta
		if wave["away"] < NEAR:
			_begin(wave, wave["number"])
		var away: float = wave["away"]
		var grown := smoothstep(FAR, FAR - 12.0, away) * smoothstep(NEAR, NEAR + 8.0, away) * float(wave["size"])
		var dir: Vector3 = world.at_sea(wave["bearing"], away)
		if _calmed > 0.0:
			grown *= 1.0 - _calmed * (1.0 - smoothstep(11.0, 19.0, _calm.angle_to(dir) * Planet.WATER_LEVEL))
		var frame: Basis = world.planet.upright_basis(dir, world.planet.island_dir)
		wave["high"] = HIGH * grown
		wave["dir"] = dir
		wave["frame"] = frame
		var node: Node3D = wave["node"]
		node.visible = grown > 0.02
		node.transform = Transform3D(frame * Basis.from_scale(Vector3(1.0, maxf(grown, 0.02), 1.0)), dir * Planet.WATER_LEVEL)


## How high the water stands above the calm sea at `dir`, in metres.
func swell(dir: Vector3) -> float:
	return ride(dir)[0]


## What the wave does at `dir`: [how high the water is there, which way the wave
## goes (an arrow along the sea), and whether this is its front side].
func ride(dir: Vector3) -> Array:
	var best := [0.0, Vector3.ZERO, false]
	for wave in _waves:
		if wave["high"] <= 0.02 or dir.dot(wave["dir"]) < 0.96:
			continue
		var off: Vector3 = (dir - wave["dir"]) * Planet.WATER_LEVEL
		var frame: Basis = wave["frame"]
		var x := off.dot(frame.x)
		var z := off.dot(frame.z) - x * x * BEND
		var high: float = wave["high"] * _shape(x, z)
		if high > best[0]:
			best = [high, -frame.z, z < 0.3]
	return best


## The shape of a wave 1 metre high: `x` metres along it from its middle, `z`
## metres behind its crest (or ahead, if less than nothing).
static func _shape(x: float, z: float) -> float:
	var along := clampf(1.0 - absf(x) / HALF, 0.0, 1.0)
	return smoothstep(0.0, 0.55, along) * (smoothstep(-AHEAD, 0.0, z) if z < 0.0 else smoothstep(BEHIND, 0.0, z))


static func _point(x: float, z: float, lift: float) -> Vector3:
	var back := z + x * x * BEND
	# The sea is round: far from the middle it falls away. (The node is squeezed
	# flat while the wave is small, which hardly shows.)
	return Vector3(x, _shape(x, z) * HIGH + lift - (x * x + back * back) / (2.0 * Planet.WATER_LEVEL), back)


static func _ridge() -> ArrayMesh:
	var rows := [-AHEAD - 0.3, -1.7, -1.1, -0.6, -0.2, 0.0, 0.5, 1.2, 2.2, 3.4, BEHIND + 0.3]
	return _sheet(rows, 18, -0.05)


## The white crest on top.
static func _foam() -> ArrayMesh:
	return _sheet([-0.42, -0.12, 0.2, 0.38], 18, 0.035, 0.72)


static func _sheet(rows: Array, columns: int, lift: float, part := 1.0) -> ArrayMesh:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows.size() - 1:
		for c in columns:
			var x0 := lerpf(-HALF, HALF, float(c) / columns) * part
			var x1 := lerpf(-HALF, HALF, float(c + 1) / columns) * part
			var narrow0 := 1.0
			var narrow1 := 1.0
			if part < 1.0:
				# The foam runs out to a point at both ends.
				narrow0 = 1.0 - absf(x0) / (HALF * part)
				narrow1 = 1.0 - absf(x1) / (HALF * part)
			var a := _point(x0, rows[r] * narrow0, lift)
			var b := _point(x1, rows[r] * narrow1, lift)
			var d := _point(x0, rows[r + 1] * narrow0, lift)
			var e := _point(x1, rows[r + 1] * narrow1, lift)
			for corner: Vector3 in [a, b, d, b, e, d]:
				sheet.add_vertex(corner)
	sheet.index()
	sheet.generate_normals()
	return sheet.commit()
