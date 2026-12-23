extends "res://scripts/home/goods/thing.gd"
## A bench of red velvet before the aquarium: there one sits and looks at the fishes. (She looks toward -Z.)

func set_up() -> void:
	part(paint)
	var rest := Props.rest(self, "sit", [[Vector3(-0.28, 0.375, 0.0), 0.0], [Vector3(0.28, 0.375, 0.0), 0.0]])
	rest.word = "Katsele kaloja"
	stands(Vector3(1.16, 0.36, 0.40))


static func paint(p: Paint) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.add(Paint.tube([Vector3(x * 0.50, 0.0, z * 0.145), Vector3(x * 0.515, 0.05, z * 0.155), Vector3(x * 0.47, 0.13, z * 0.130), Vector3(x * 0.50, 0.24, z * 0.140)], [0.024, 0.017, 0.022, 0.032], 9, 3), Transform3D.IDENTITY, GOLD)
	p.add(Paint.block(Vector3(1.13, 0.060, 0.37), 0.020), Transform3D(Basis(), Vector3(0.0, 0.250, 0.0)), NUT, 0.8)
	p.add(Paint.cushion(Vector3(1.10, 0.115, 0.36), 0.018, 0.045, 5), Transform3D(Basis(), Vector3(0.0, 0.325, 0.0)), Join.VELVET)
	for k in 5:
		for j in 2:
			p.add(Paint.ball(0.013, 8, 5), Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), Vector3((k - 2) * 0.205, 0.392, (j - 0.5) * 0.150)), GOLD)
	for x: float in [-1.0, 1.0]:
		var roll := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x * 0.525, 0.400, -0.165))
		p.add(Paint.drum(0.058, 0.058, 0.33, 18, 0.018), roll, Join.VELVET)
		for z: float in [-0.172, 0.172]:
			p.add(Paint.plate(Paint.round_edge(0.034, 14), 0.014, 0.004), Transform3D(Basis(), Vector3(x * 0.525, 0.400, z)), GOLD)
	for k in 23:
		for z: float in [-1.0, 1.0]:
			p.add(Paint.tube([Vector3((k - 11) * 0.048, 0.225, z * 0.187), Vector3((k - 11) * 0.048, 0.185, z * 0.190)], [0.006, 0.009], 5, 1), Transform3D.IDENTITY, GOLD)
