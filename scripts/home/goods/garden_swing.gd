extends "res://scripts/home/goods/thing.gd"
## A swing that hangs from the ceiling of the play room on ropes with leaves round them. (Its place is
## on the floor; she looks toward -Z.)

const Swing := preload("res://scripts/props/swing.gd")


func set_up() -> void:
	var up: float = room.ceiling_at(position.x + get_parent().position.x, position.z + get_parent().position.z)
	var swing := Swing.new()
	swing.position = Vector3(0.0, up, 0.0)
	swing.far = 0.20
	swing.seconds = 2.9
	swing.rest = Props.rest(swing, "swing")
	swing.rest.position = Vector3(0.0, 0.44 - up, 0.0)
	add_child(swing)
	part(paint.bind(up), Transform3D.IDENTITY, swing)
	shades(Vector2(0.55, 0.34))


static func paint_whole(p: Paint) -> void:
	p.take(paint.bind(1.55), Transform3D(Basis(), Vector3(0.0, 1.55, 0.0)))


static func paint(p: Paint, up: float) -> void:
	var seat := 0.42 - up
	var board := []
	for k in 21:
		var t := k / 20.0 * 2.0 - 1.0
		board.append(Vector2(t * 0.30, -0.115 - 0.012 * cos(t * PI * 0.5)))
	for k in 21:
		var t := 1.0 - k / 20.0 * 2.0
		board.append(Vector2(t * 0.30, 0.115 + 0.012 * cos(t * PI * 0.5)))
	p.add(Paint.plate(board, 0.036, 0.013), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, seat, 0.0)), Join.VELVET, 0.4)
	p.add(Paint.plate(Paint.heart(0.13), 0.006, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, seat + 0.019, 0.0)), CREAM)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(side * 0.255, seat - 0.03, 0.0), Vector3(side * 0.258, seat * 0.5, 0.0), Vector3(side * 0.260, 0.0, 0.0)], 0.0135, 7, 1), Transform3D.IDENTITY, GOLD)
		p.add(Paint.ball(0.028, 10, 7), Transform3D(Basis(), Vector3(side * 0.255, seat - 0.035, 0.0)), GOLD)
		p.add(Paint.lathe([Vector2(0.0, -0.045), Vector2(0.030, -0.042), Vector2(0.036, -0.012), Vector2(0.050, 0.0), Vector2(0.0, 0.0)], 14), Transform3D(Basis(), Vector3(side * 0.260, 0.0, 0.0)), GOLD)
		var count := roundi((-0.15 - seat) / 0.082)
		for k in count:
			var y := seat + 0.24 + k * 0.082
			if y > -0.10:
				break
			var a := k * 2.2 + side
			var out := Vector3(cos(a), 0.0, sin(a))
			p.add(Paint.bar([Vector3(side * 0.2565, y, 0.0), Vector3(side * 0.2565, y + 0.022, 0.0) + out * 0.045, Vector3(side * 0.2565, y + 0.006, 0.0) + out * 0.090], [0.010, 0.046, 0.004], 0.006, Vector3.UP, 0.002), Transform3D.IDENTITY, Paint.tones(Pal.PINE, 0.12, 3)[k % 3])
			if k % 4 == 1:
				var here := Vector3(side * 0.2565, y + 0.03, 0.0) - out * 0.030
				for j in 5:
					var b := j * TAU / 5.0
					p.add(Paint.ball(0.013, 7, 5), Transform3D(Basis(), here + Vector3(cos(b) * 0.018, sin(b) * 0.018, 0.0)), [ROSE, CREAM, Pal.YELLOW][(k / 4) % 3])
				p.add(Paint.ball(0.010, 7, 5), Transform3D(Basis(), here + Vector3(0.0, 0.0, 0.010)), GOLD)
