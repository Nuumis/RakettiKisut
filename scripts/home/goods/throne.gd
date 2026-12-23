extends "res://scripts/home/goods/cat_home.gd"
## A high cushion of silk with tassels on a golden foot, and on it a white cat with a crown: it thinks that all the clothes are its own.

func set_up() -> void:
	part(paint)
	place = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.0, 0.655, 0.0))
	how = {"work": "sit", "also": ["loaf", "wash", "sleep", "sit"], "every": Vector2(26.0, 60.0), "coat": {"build": "fluffy", "fur": [Color("fbf6ec"), Color("d2cadb")], "belly": Pal.WHITE}, "size": 0.80, "greets": true}
	hand = 0.34
	word = "Silitä kuninkaallista"
	room.solid_round(0.23, 0.9, in_room().origin)
	shades(Vector2(0.34, 0.34))
	move_in(Vector3(0.0, 0.0, 0.0), 1.0)


static func paint(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.185, 0.0), Vector2(0.195, 0.020), Vector2(0.175, 0.042), Vector2(0.090, 0.066), Vector2(0.048, 0.110), Vector2(0.036, 0.180), Vector2(0.056, 0.250), Vector2(0.066, 0.300), Vector2(0.040, 0.350), Vector2(0.036, 0.420),
			Vector2(0.090, 0.470), Vector2(0.210, 0.490), Vector2(0.222, 0.508), Vector2(0.205, 0.526), Vector2(0.0, 0.528)], 28), Transform3D.IDENTITY, GOLD)
	for k in 8:
		var a := k * TAU / 8.0
		p.add(Paint.ball(0.017, 9, 6), Transform3D(Basis(), Vector3(cos(a) * 0.222, 0.508, sin(a) * 0.222)), Join.VELVET if k % 2 == 0 else TEAL)
	p.add(Paint.cushion(Vector3(0.44, 0.115, 0.44), 0.035, 0.045, 5), Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.0, 0.590, 0.0)), Pal.CLOTH["LILAC"])
	p.add(Paint.plate(Paint.star(8, 0.150, 0.115), 0.006, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.660, 0.0)), GOLD)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var corner := Vector3(x * 0.222, 0.590, z * 0.222)
			p.add(Paint.ball(0.017, 9, 6), Transform3D(Basis(), corner), GOLD)
			for k in 6:
				var a := k * TAU / 6.0
				p.add(Paint.tube([corner, corner + Vector3(x * 0.012 + cos(a) * 0.008, -0.040, z * 0.012 + sin(a) * 0.008), corner + Vector3(x * 0.014 + cos(a) * 0.017, -0.110, z * 0.014 + sin(a) * 0.017)], [0.006, 0.008, 0.007], 5, 1), Transform3D.IDENTITY, GOLD)
