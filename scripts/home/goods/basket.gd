extends "res://scripts/home/goods/cat_home.gd"
## A willow basket with a cushion, in which a round grey cat sleeps.

func set_up() -> void:
	part(paint_basket)
	place = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.105, 0.0))
	how = {"work": "sleep", "also": ["sleep", "loaf", "wash", "sleep"], "every": Vector2(30.0, 80.0), "coat": {"build": "round", "fur": [Color("8d97a8"), Color("626c80")], "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.6}, "size": 0.80, "greets": false}
	hand = 0.20
	room.solid_round(0.30, 0.22, in_room().origin)
	shades(Vector2(0.36, 0.32))
	move_in(Vector3(0.0, 0.0, 0.0), 1.05)


## Woven of willow: every strand goes over one post and under the next.
static func paint_basket(p: Paint) -> void:
	var willow := [Color("c99a5f"), Color("966b40")]
	var rows := 8
	for row in rows:
		var t := row / float(rows - 1)
		var radius := 0.255 + 0.075 * sin(t * PI * 0.62)
		var line := []
		for k in 48:
			var a := k * TAU / 48.0
			var over := 0.011 * (1.0 if (k / 2 + row) % 2 == 0 else -1.0)
			line.append(Vector3(cos(a) * (radius * 1.08 + over), 0.030 + t * 0.150, sin(a) * (radius * 0.96 + over)))
		line.append(line[0])
		p.add(Paint.tube(line, 0.0135, 5, 1), Transform3D.IDENTITY, Paint.tones(willow, 0.08, 3)[row % 3])
	for k in 24:
		var a := (k + 0.25) * TAU / 24.0
		p.add(Paint.tube([Vector3(cos(a) * 0.272, 0.02, sin(a) * 0.242), Vector3(cos(a) * 0.352, 0.105, sin(a) * 0.313), Vector3(cos(a) * 0.352, 0.185, sin(a) * 0.313)], 0.0085, 5, 2), Transform3D.IDENTITY, Paint.tone(willow, -0.13))
	# A plaited rim, a cushion, a blanket over the edge and a tag with a paw.
	for strand in 2:
		var line := []
		for k in 61:
			var a := k * TAU / 60.0
			var turn := k * TAU / 5.0 + strand * PI
			line.append(Vector3(cos(a) * (0.353 + cos(turn) * 0.011), 0.196 + sin(turn) * 0.011, sin(a) * (0.314 + cos(turn) * 0.011)))
		p.add(Paint.tube(line, 0.0135, 6, 1), Transform3D.IDENTITY, Paint.tone(willow, 0.05 - strand * 0.10))
	p.add(Paint.lathe([Vector2(0.0, 0.02), Vector2(0.255, 0.03), Vector2(0.305, 0.085), Vector2(0.290, 0.125), Vector2(0.200, 0.110), Vector2(0.0, 0.098)], 24), Transform3D(Basis.from_scale(Vector3(1.04, 1.0, 0.92)), Vector3.ZERO), ROSE)
	for k in 9:
		var a := k * 2.4
		var far := 0.055 + 0.024 * k
		p.add(Paint.plate(Paint.heart(0.034), 0.005, 0.001), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(cos(a) * far * 1.04, 0.103 + 0.02 * maxf(far - 0.17, 0.0), sin(a) * far * 0.92)), CREAM)
	for k in 5:
		var rows2 := []
		for j in 5:
			var place: Vector3 = [Vector3(0.0, 0.150, 0.262), Vector3(0.0, 0.212, 0.300), Vector3(0.0, 0.217, 0.330), Vector3(0.0, 0.150, 0.352), Vector3(0.0, 0.075, 0.345)][4 - j]
			var row := PackedVector3Array()
			for i in 3:
				row.append(place + Vector3(0.055 + (k + i * 0.5) * 0.030, 0.0, 0.004 * sin(k * 2.0 + i * 1.4) - 0.0011 * pow((k + i * 0.5), 2.0) * 1.7))
			rows2.append(row)
		p.skin(rows2, [TEAL, CREAM, TEAL, CREAM, TEAL][k], false, 0.0, true)
