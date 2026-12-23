extends RefCounted
## Washing on a line, that moves in the wind: one draw, whatever hangs there. See Props.washing().
## It is sewn with the tools of scripts/cloth.gd and moves in shaders/cloth.gdshader.

const Pal := preload("res://scripts/pal.gd")
const Cloth := preload("res://scripts/cloth.gd")

const WHITE_ := 0
const RED_ := 1
const BLUE_ := 2
const YELLOW_ := 3
const ROSE_ := 4
const LEAF_ := 5
const ROPE_ := 6
const PEG_ := 7

## What there is, in the order in which a line is filled.
const ALL := ["sheet", "shirt", "socks", "trousers", "towel", "dress", "socks", "shirt", "cloth"]
const BETWEEN := 0.075


## Fills a line between two places, as far as it goes. `what`: names out of ALL, or nothing for a bit of everything.
static func hang(from: Vector3, to: Vector3, sag := 0.22, what := [], up := Vector3.ZERO) -> Node3D:
	var frame := Cloth._frame(from, to, up)
	var long := from.distance_to(to)
	var sew := Cloth.Sewing.new()
	var rope := Cloth.Line.new(long, sag, frame.basis.inverse() * -Cloth._up(from, to, up))
	sew.rope(rope, 0.006, ROPE_, maxi(ceili(long / 0.22), 4))
	var names: Array = what if not what.is_empty() else ALL
	var row := []
	var full := 0.0
	for k in 40:
		if not what.is_empty() and k >= what.size():
			break
		var one := _garment(names[k % names.size()], k)
		if full + float(one["wide"]) + BETWEEN > long - 0.24:
			if what.is_empty() and k < names.size():
				continue
			break
		row.append(one)
		full += float(one["wide"]) + BETWEEN
	var spare := (long - 0.16 - full) / (row.size() + 1)
	var x := 0.08 + spare + BETWEEN * 0.5
	for k in row.size():
		var wide: float = row[k]["wide"]
		_put(sew, rope, (x + wide * 0.5) / long, row[k], k)
		x += wide + BETWEEN + spare
	return Cloth._hang(sew.done(), [Pal.WHITE, Pal.RED, Pal.DENIM, Pal.YELLOW, Pal.ROSE, Pal.LEAF, Cloth.ROPE, Pal.WOOD], frame, {"slack": 0.05 + sag * 0.10, "airy": 0.62}, "Washing")


## A garment as strips of cloth: "parts": [[pieces across, [[metres below the rope, left, right, paint from here on], ...]], ...],
## "pegs": where it is pegged, "spots": [[across, down, size, paint], ...].
static func _garment(called: String, number: int) -> Dictionary:
	var other := number % 2 == 1
	match called:
		"sheet":
			return {"wide": 0.80, "pegs": [-0.37, 0.0, 0.37], "parts": [[7, [[0.0, -0.40, 0.40, WHITE_], [0.16, -0.40, 0.40, WHITE_], [0.36, -0.397, 0.40, WHITE_], [0.50, -0.395, 0.398, ROSE_], [0.525, -0.395, 0.398, WHITE_], [0.54, -0.395, 0.398, ROSE_], [0.575, -0.395, 0.397, WHITE_]]]]}
		"shirt":
			var tone := RED_ if other else BLUE_
			var body := []
			for k in 9:
				body.append([0.055 + k * 0.044, -0.150 - 0.002 * k, 0.150 + 0.002 * k, WHITE_ if k % 2 == 0 else tone])
			return {"wide": 0.50, "pegs": [-0.105, 0.105], "parts": [[3, body],
				[1, [[0.0, -0.150, -0.060, WHITE_], [0.030, -0.150, -0.036, WHITE_], [0.055, -0.150, 0.0, WHITE_]]], [1, [[0.0, 0.060, 0.150, WHITE_], [0.030, 0.036, 0.150, WHITE_], [0.055, 0.0, 0.150, WHITE_]]],
				[1, [[0.0, -0.156, -0.150, WHITE_], [0.045, -0.196, -0.150, tone], [0.090, -0.228, -0.150, WHITE_], [0.135, -0.250, -0.166, tone], [0.165, -0.256, -0.180, WHITE_]]],
				[1, [[0.0, 0.150, 0.156, WHITE_], [0.045, 0.150, 0.196, tone], [0.090, 0.150, 0.228, WHITE_], [0.135, 0.166, 0.250, tone], [0.165, 0.180, 0.256, WHITE_]]]]}
		"dress":
			return {"wide": 0.46, "pegs": [-0.070, 0.070], "parts": [[1, [[0.0, -0.095, -0.050, ROSE_], [0.045, -0.100, -0.030, ROSE_]]], [1, [[0.0, 0.050, 0.095, ROSE_], [0.045, 0.030, 0.100, ROSE_]]],
				[5, [[0.045, -0.100, 0.100, ROSE_], [0.150, -0.088, 0.088, YELLOW_], [0.178, -0.090, 0.090, ROSE_], [0.30, -0.150, 0.150, ROSE_], [0.44, -0.212, 0.212, WHITE_], [0.475, -0.228, 0.228, WHITE_]]]],
				"spots": [[-0.06, 0.245, 0.017, WHITE_], [0.05, 0.29, 0.017, WHITE_], [-0.115, 0.36, 0.017, WHITE_], [-0.01, 0.37, 0.017, WHITE_], [0.125, 0.385, 0.017, WHITE_]]}
		"trousers":
			var tone := LEAF_ if other else BLUE_
			return {"wide": 0.32, "pegs": [-0.110, 0.110], "parts": [[3, [[0.0, -0.140, 0.140, YELLOW_], [0.030, -0.142, 0.142, tone], [0.115, -0.148, 0.148, tone], [0.200, -0.152, 0.152, tone]]],
				[2, [[0.200, -0.152, 0.0, tone], [0.230, -0.154, -0.014, tone], [0.430, -0.158, -0.036, WHITE_], [0.472, -0.161, -0.033, WHITE_]]], [2, [[0.200, 0.0, 0.152, tone], [0.230, 0.014, 0.154, tone], [0.430, 0.036, 0.158, WHITE_], [0.472, 0.033, 0.161, WHITE_]]]],
				"spots": [[0.0, 0.110, 0.036, YELLOW_], [0.0, 0.110, 0.022, PEG_]]}  # (that is for the tail)
		"socks":
			var tone := LEAF_ if other else RED_
			var parts := []
			for x: float in [-0.065, 0.055]:
				parts.append([1, [[0.0, x - 0.030, x + 0.030, tone], [0.030, x - 0.030, x + 0.030, WHITE_], [0.060, x - 0.029, x + 0.029, tone], [0.090, x - 0.029, x + 0.029, WHITE_], [0.120, x - 0.030, x + 0.030, tone],
						[0.142, x - 0.033, x + 0.052, tone], [0.176, x - 0.024, x + 0.072, WHITE_], [0.196, x - 0.006, x + 0.056, WHITE_]]])
			return {"wide": 0.24, "pegs": [-0.065, 0.055], "parts": parts}
		"towel":
			var rows := []
			for k in 11:
				rows.append([k * 0.046, -0.16, 0.16, [YELLOW_, WHITE_][k % 2] if number % 3 != 0 else [LEAF_, WHITE_][k % 2]])
			return {"wide": 0.33, "pegs": [-0.135, 0.135], "parts": [[3, rows]]}
	return {"wide": 0.26, "pegs": [-0.10, 0.10], "parts": [[2, [[0.0, -0.13, 0.13, RED_], [0.024, -0.13, 0.13, WHITE_], [0.21, -0.13, 0.13, RED_], [0.234, -0.13, 0.13, RED_]]]], "spots": [[0.0, 0.118, 0.045, RED_]]}


static func _put(sew: Cloth.Sewing, rope: Cloth.Line, t: float, what: Dictionary, number: int) -> void:
	var way := Vector2(4.0 * t * (1.0 - t), fmod(number * 0.382, 1.0))
	var wide: float = what["wide"]
	var pegs: Array = what["pegs"]
	for part: Array in what["parts"]:
		var many: int = part[0]
		var rows: Array = part[1]
		for k in rows.size() - 1:
			var paint: int = rows[k][3]
			var last := []
			for i in many + 1:
				var now := []
				for row: Array in [rows[k], rows[k + 1]]:
					var x := lerpf(row[1], row[2], float(i) / many)
					now.append(_point(sew, rope, t, x, row[0], paint, way, wide, pegs, number))
				if i > 0:
					sew.piece4(last[0], now[0], now[1], last[1])
				last = now
	for spot: Array in what.get("spots", []):
		for z: float in [-0.005, 0.005]:
			var hub := _point(sew, rope, t, spot[0], spot[1], spot[3], way, wide, pegs, number, z * (1.0 + float(spot[2]) * 4.0) if spot[3] != PEG_ else z * 1.6)
			var ring := []
			for k in 8:
				var q := Vector2.from_angle(k / 8.0 * TAU) * float(spot[2])
				ring.append(_point(sew, rope, t, spot[0] + q.x, spot[1] + q.y, spot[3], way, wide, pegs, number, z * (1.0 + float(spot[2]) * 4.0) if spot[3] != PEG_ else z * 1.6))
			for k in 8:
				sew.piece(hub, ring[k], ring[(k + 1) % 8])
	for x: float in pegs:
		_peg(sew, rope.at(t + x / rope.long), rope.down, way)


## A point of a garment: `x` from its middle, `y` below the rope. It hangs in folds, and sags between its pegs.
static func _point(sew: Cloth.Sewing, rope: Cloth.Line, t: float, x: float, y: float, paint: int, way: Vector2, wide: float, pegs: Array, number: int, before := 0.0) -> int:
	var low := 0.0
	for k in pegs.size() - 1:
		if x > pegs[k] and x < pegs[k + 1]:
			low = sin((x - pegs[k]) / (pegs[k + 1] - pegs[k]) * PI) * (pegs[k + 1] - pegs[k]) * 0.075
	var turn := x * (19.0 if wide > 0.6 else 27.0) + number * 1.7
	var much := 0.006 + 0.030 * minf(y * 1.9, 1.0)
	var z := sin(turn) * much
	var lean := -cos(turn) * much * (19.0 if wide > 0.6 else 27.0)
	var at := rope.at(t + x / rope.long) + rope.down * (y + low * (1.0 - minf(y * 1.5, 1.0))) + Vector3(0.0, 0.0, z + before)
	return sew.point(at, Vector3(lean, 0.12, 1.0).normalized(), paint, way, Vector2(y, 0.0))


## A little clothes peg.
static func _peg(sew: Cloth.Sewing, at: Vector3, down: Vector3, way: Vector2) -> void:
	var x := Vector3(0.0085, 0.0, 0.0)
	var z := Vector3(0.0, 0.0, 0.0115)
	var top := at - down * 0.024
	var low := at + down * 0.040
	var round := [x + z, -x + z, -x - z, x - z]
	for k in 4:
		var a: Vector3 = round[k]
		var b: Vector3 = round[(k + 1) % 4]
		var out := (a + b).normalized()
		sew.piece4(sew.point(top + b, out, PEG_, way), sew.point(top + a, out, PEG_, way), sew.point(low + a, out, PEG_, way, Vector2(0.040, 0.0)), sew.point(low + b, out, PEG_, way, Vector2(0.040, 0.0)))
	sew.piece4(sew.point(top + round[0], -down, PEG_, way), sew.point(top + round[1], -down, PEG_, way), sew.point(top + round[2], -down, PEG_, way), sew.point(top + round[3], -down, PEG_, way))
