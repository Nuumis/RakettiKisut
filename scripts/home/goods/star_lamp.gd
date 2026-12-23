extends "res://scripts/home/goods/thing.gd"
## A lamp like the night sky with a cat's ears, on a stool. When it is lit it paints stars on the
## walls and on the ceiling, and they wander slowly; the room is dim then. It remembers whether it is lit.

const Spots := preload("res://scripts/home/goods/spots.gd")
const LAMP := Vector3(0.0, 0.590, 0.0)

var _light: MeshInstance3D
var _globe: Node3D
var _glow: OmniLight3D
var _on := false


func set_up() -> void:
	part(paint_stool)
	_globe = joint(LAMP)
	part(paint_globe, Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3.ZERO), _globe)
	_light = Spots.of(room, in_room(Transform3D(Basis(), LAMP + Vector3(0.0, 0.1, 0.0))).origin, 84, [Color("ffe594"), Color("fff5d0"), Color("ffd58a"), Color("bfe2ff")], "star", -0.12, 0.075)
	room.add_child(_light)
	room.note_loose(_light)
	_glow = room.lamp(LAMP + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.86, 0.60), 0.0, 3.2, self)
	room.solid_round(0.17, 0.7, in_room().origin)
	shades(Vector2(0.22, 0.22))
	_on = Game.extra.get("star_lamp", false)
	spot(Vector3(0.0, 0.0, 0.0), func() -> String: return "[E]  Sammuta tähdet" if _on else "[E]  Sytytä tähdet", func(_who: Node) -> void:
		_on = not _on
		Game.extra["star_lamp"] = _on
		Tones.play("home_bell", -14.0, 1.5 if _on else 0.9), Vector2(0.15, 0.15), 0.9)


func _process(delta: float) -> void:
	_light.bright = move_toward(_light.bright, 0.92 if _on else 0.0, delta * 0.8)
	_glow.light_energy = 0.55 * _light.bright
	if _light.bright > 0.0:
		_light.turned += delta * 0.035
		_globe.rotation.y = -_light.turned
		if room.home.now == room.id:
			room.home.dim = maxf(room.home.dim, _light.bright * 0.85)


static func paint_whole(p: Paint) -> void:
	paint_stool(p)
	p.take(paint_globe, Transform3D(Basis.from_scale(Vector3.ONE * 1.35), LAMP))


static func paint_stool(p: Paint) -> void:
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		p.add(Paint.tube([Vector3(cos(a) * 0.165, 0.0, sin(a) * 0.165), Vector3(cos(a) * 0.105, 0.36, sin(a) * 0.105)], [0.013, 0.021], 8, 1), Transform3D.IDENTITY, OAK, 0.4)
	p.add(Paint.lathe([Vector2(0.0, 0.350), Vector2(0.150, 0.350), Vector2(0.162, 0.366), Vector2(0.150, 0.384), Vector2(0.0, 0.386)], 22), Transform3D.IDENTITY, OAK, 0.6)
	p.add(Paint.plate(Paint.round_edge(0.120, 60, 10, 0.008), 0.006, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.389, 0.0)), Pal.CLOTH["LEMON"])
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.078, 0.0), Vector2(0.070, 0.026), Vector2(0.050, 0.046), Vector2(0.0, 0.046)], 18), Transform3D(Basis(), Vector3(0.0, 0.390, 0.0)), GOLD)


static func paint_globe(p: Paint) -> void:
	var night := [Color("46558f"), Color("2f3a69")]
	p.add(Paint.ball(0.132, 24, 14), Transform3D.IDENTITY, night)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate([Vector2(-0.052, -0.01), Vector2(0.052, -0.01), Vector2(0.006, 0.090), Vector2(-0.006, 0.090)], 0.034, 0.012), Transform3D(Basis(Vector3.BACK, side * -0.42), Vector3(side * 0.078, 0.095, 0.0)), night)
	for k in 17:
		var y := 1.0 - 2.0 * (k + 0.5) / 17.0
		var a := k * 2.39996
		var out := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		if y > 0.86 or y < -0.86:
			continue
		p.add(Paint.plate(Paint.star(5, 0.036 if k % 3 == 0 else 0.025, 0.017 if k % 3 == 0 else 0.012), 0.008, 0.002), Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.BACK, k * 1.3), out * 0.131), [Color("fff0b0")])
