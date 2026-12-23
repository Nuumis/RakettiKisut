extends "res://scripts/home/goods/cat_home.gd"
## A nest under a window: a cloth on a ring of wood, and a black cat that looks out or sleeps.

func set_up() -> void:
	part(paint_nest)
	place = Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.2), Vector3(0.0, 0.055, 0.225))
	how = {"work": "sleep", "also": ["loaf", "sit", "sleep", "wash"], "every": Vector2(30.0, 80.0), "coat": {"build": "slim", "fur": Pal.CLOTH["BLACK"], "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.5}, "size": 0.74, "greets": false}
	hand = 0.20
	var down: float = room.ground - in_room().origin.y
	move_in(Vector3(0.0, down, 0.70), 1.0)


## A hammock on a ring of wood that sits under a window: its back edge is at the wall.
static func paint_nest(p: Paint) -> void:
	p.add(Paint.bar([Vector3(-0.30, 0.0, 0.025), Vector3(0.30, 0.0, 0.025)], 0.050, 0.030, Vector3.UP, 0.010), Transform3D.IDENTITY, NUT, 0.6)
	var ring := []
	for k in 25:
		var a := k * TAU / 24.0
		ring.append(Vector3(cos(a) * 0.335, 0.030, 0.235 + sin(a) * 0.205))
	p.add(Paint.tube(ring, 0.016, 7, 1), Transform3D.IDENTITY, OAK)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(side * 0.24, -0.26, 0.012), Vector3(side * 0.25, -0.12, 0.10), Vector3(side * 0.255, 0.018, 0.36)], [0.014, 0.017, 0.013], 7, 2), Transform3D.IDENTITY, NUT)
	var rows := []
	for j in 7:
		var t := j / 6.0
		var row := PackedVector3Array()
		for k in 25:
			var a := k * TAU / 24.0
			row.append(Vector3(cos(a) * 0.325 * t, 0.032 - 0.075 * (1.0 - t * t) + 0.006 * sin(a * 9.0) * t, 0.235 + sin(a) * 0.196 * t))
		rows.append(row)
	p.skin(rows, Pal.CLOTH["LEMON"], false, 0.0, true)
	for k in 18:
		var a := k * TAU / 18.0
		p.add(Paint.plate([Vector2(-0.044, 0.0), Vector2(0.044, 0.0), Vector2(0.030, -0.042), Vector2(0.0, -0.056), Vector2(-0.030, -0.042)], 0.006, 0.002), Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 0.350, 0.026, 0.235 + sin(a) * 0.220)), Join.VELVET if k % 2 == 0 else CREAM)
