extends RefCounted
## A kite in the air on its string, with a cat's face and a long tail with bows. It is one draw and all its movement is in
## shaders/kite.gdshader. Zero is where the string is held (a spool in the ground, a hand); it flies up and away toward -Z.

const Pal := preload("res://scripts/pal.gd")
const Cloth := preload("res://scripts/cloth.gd")
const Paint := preload("res://scripts/props/paint.gd")
const SHADER := preload("res://shaders/kite.gdshader")

## Where it flies, from the hand.
const PLACE := Vector3(0.45, 3.35, -2.35)
const TAIL := 1.9

static var _mesh: ArrayMesh


static func fly(at: Vector3, colors := []) -> MeshInstance3D:
	if _mesh == null:
		_mesh = _sew()
	var kite := MeshInstance3D.new()
	kite.name = "Kite"
	kite.mesh = _mesh
	var paints := [Pal.RED, Pal.YELLOW, Pal.WHITE, Pal.DENIM, Pal.ROSE, Pal.DARK, Cloth.ROPE, Pal.LEAF]
	for k in mini(colors.size(), 2):
		paints[k] = colors[k]
	kite.material_override = Paint.with(paints, SHADER, {"middle": PLACE})
	kite.position = at
	kite.visibility_range_end = 95.0
	kite.custom_aabb = AABB(PLACE - Vector3(1.6, 3.5, 1.2), Vector3(3.2, 5.0, 4.2))
	kite.set_meta("keep", true)
	return kite


## UV.x: how far along the string (0 to 1), UV.y: metres along the tail (-1: the string); UV2.x: 1 for what turns with the kite.
static func _sew() -> ArrayMesh:
	var sew := Cloth.Sewing.new()
	# The string hangs through a little.
	var last := []
	for i in 13:
		var t := i / 12.0
		var at := PLACE * t + Vector3(0.0, -0.34, 0.10) * 4.0 * t * (1.0 - t)
		var now := []
		for k in 3:
			var out := Vector3(cos(k * TAU / 3.0), 0.0, sin(k * TAU / 3.0))
			now.append(sew.point(at + out * 0.0085, out, 2, Vector2(t, -1.0)))
		if i > 0:
			for k in 3:
				sew.piece4(last[k], now[k], now[(k + 1) % 3], last[(k + 1) % 3])
		last = now
	# Its cloth leans back against the wind; its face looks down to whoever holds it.
	var back := PLACE.normalized()
	var up := (Vector3.UP - back * Vector3.UP.dot(back)).normalized().lerp(back, 0.28).normalized()
	var x := Vector3.RIGHT
	var face := x.cross(up).normalized()  # (toward the hand)
	if face.dot(-PLACE) < 0.0:
		face = -face
	var spot := func(across: float, high: float, out := 0.0) -> Vector3: return PLACE + x * across + up * high + face * out
	var way := Vector2(1.0, 0.0)
	var on := Vector2(1.0, 0.0)
	var corners := [[0.0, 0.52, 0.0], [0.37, 0.10, 0.0], [0.0, -0.54, 0.0], [-0.37, 0.10, 0.0]]
	var middle := [0.0, 0.10, -0.05]
	for k in 4:
		var a: Array = corners[k]
		var b: Array = corners[(k + 1) % 4]
		var three: Array[Vector3] = [spot.callv(middle), spot.callv(a), spot.callv(b)]
		var normal := (three[1] - three[0]).cross(three[2] - three[0]).normalized()
		if normal.dot(face) < 0.0:
			normal = -normal
		var ids := []
		for p in three:
			ids.append(sew.point(p, normal, k % 2, way, on))
		sew.piece(ids[0], ids[1], ids[2])
	# The sticks are behind it.
	for pair: Array in [[corners[0], corners[2]], [corners[3], corners[1]]]:
		var a: Vector3 = spot.call(pair[0][0], pair[0][1], -0.012)
		var b: Vector3 = spot.call(pair[1][0], pair[1][1], -0.012)
		var wide := (b - a).cross(face).normalized() * 0.010
		var four := []
		for p: Vector3 in [a - wide, a + wide, b + wide, b - wide]:
			four.append(sew.point(p, -face, 6, way, on))
		sew.piece4(four[0], four[1], four[2], four[3])
	# A face on both sides.
	for side: float in [1.0, -1.0]:
		var disc := func(across: float, high: float, wide: float, tall: float, paint: int, out: float) -> void:
			var hub: int = sew.point(spot.call(across, high, out * side), face * side, paint, way, on)
			var ring := []
			for k in 9:
				var a := k / 9.0 * TAU
				ring.append(sew.point(spot.call(across + cos(a) * wide, high + sin(a) * tall, out * side), face * side, paint, way, on))
			for k in 9:
				sew.piece(hub, ring[k], ring[(k + 1) % 9])
		for s: float in [-1.0, 1.0]:
			disc.call(0.115 * s, 0.155, 0.044, 0.058, 2, 0.006)
			disc.call(0.115 * s, 0.148, 0.022, 0.034, 5, 0.012)
			disc.call(0.185 * s, 0.045, 0.030, 0.020, 4, 0.006)
		disc.call(0.0, 0.055, 0.026, 0.018, 4, 0.010)
	# The tail with its bows.
	var root: Vector3 = spot.call(0.0, -0.54)
	var down := (Vector3.DOWN * 0.8 + back * 0.35).normalized()
	last = []
	for i in 15:
		var s := i / 14.0 * TAIL
		var at := root + down * s + Vector3(0.10 * sin(s * 3.0), 0.0, 0.0)
		var now := []
		for w: float in [-0.012, 0.012]:
			now.append(sew.point(at + x * w, Vector3(0.0, 0.3, 1.0).normalized(), 2, Vector2(1.0, s), on))
		if i > 0:
			sew.piece4(last[0], last[1], now[1], now[0])
		last = now
		if i > 1 and i % 3 == 2:
			for w: float in [-1.0, 1.0]:
				var paint: int = [0, 3, 1, 7][(i / 3) % 4]
				var a := sew.point(at, Vector3(0.2 * w, 0.2, 1.0).normalized(), paint, Vector2(1.0, s), on)
				var b := sew.point(at + Vector3(0.140 * w, 0.066, 0.014), Vector3(0.2 * w, 0.2, 1.0).normalized(), paint, Vector2(1.0, s), on)
				var c := sew.point(at + Vector3(0.140 * w, -0.060, 0.014), Vector3(0.2 * w, 0.2, 1.0).normalized(), paint, Vector2(1.0, s), on)
				sew.piece(a, b, c)
	return sew.done()
