extends "res://scripts/home/goods/thing.gd"
## A mirror ball that hangs from the ceiling. □ under it and it turns: dots of coloured light run over
## the walls, a small cheerful beat plays, and she dances as long as she stays there (she may
## walk about in the lights too). It stops by itself, or when she presses again.
## Its place is that of the ceiling; `drop` is how far down the ball hangs.

const DROP := 0.62
const LASTS := 26.0
const BEAT := 0.27        # seconds in one of the sixteen steps of the tune
## Which steps have the drum, the small cymbal and which note the bass and the melody have (half tones from C, 99: none).
const DRUM := [1, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 0, 1, 0]
const BASS := [0, 99, 12, 99, 0, 99, 12, 99, 5, 99, 17, 99, 7, 99, 19, 99]
const SONG := [[16, 99, 19, 99, 24, 99, 19, 16, 17, 99, 21, 99, 19, 99, 17, 14], [16, 16, 99, 19, 24, 99, 26, 24, 21, 99, 24, 21, 19, 99, 23, 99]]

var _ball: Node3D
var _light: MeshInstance3D
var _left := 0.0
var _step := 0
var _next := 0.0
var _time := 0.0
var _dances := false
var _started := Vector3.ZERO
var _notes: Node3D


func set_up() -> void:
	part(func(p: Paint) -> void:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.022, -0.035), Vector2(0.060, -0.012), Vector2(0.064, 0.0), Vector2(0.0, 0.0)].slice(0, 4), 14), Transform3D.IDENTITY, Join.BRASS)
		p.add(Paint.tube([Vector3(0.0, -0.02, 0.0), Vector3(0.0, -DROP + 0.18, 0.0)], 0.005, 5, 1), Transform3D.IDENTITY, Join.BRASS), Transform3D.IDENTITY, null, false)
	_ball = joint(Vector3(0.0, -DROP, 0.0))
	part(paint_ball, Transform3D.IDENTITY, _ball)
	_light = Spots.of(room, in_room(Transform3D(Basis(), Vector3(0.0, -DROP, 0.0))).origin, 96, [Color("ff5f86"), Color("4fb4f5"), Color("ffc83d"), Color("5fd08a"), Color("b07af0")], "dot", -0.95, 0.075)
	room.add_child(_light)
	room.note_loose(_light)
	_light.visible = false
	_notes = Rising.of("star")
	add_child(_notes)
	var down: float = room.ground - in_room().origin.y
	spot(Vector3(0.0, down, 0.0), func() -> String: return "[E]  Disko" if _left <= 0.0 else "[E]  Lopeta", _use, Vector2(0.45, 0.45), 0.75)


func _use(who: Node) -> void:
	if _left > 0.0:
		_stop()
		return
	_left = LASTS
	_step = 0
	_next = 0.35
	_dances = true
	_started = who.global_position
	who.girl.pose_as(_dancing, 0.3)
	Sfx.music.words = true
	Tones.play("home_spring", -12.0)


func _stop() -> void:
	_left = 0.0
	Sfx.music.words = false
	_end_dance()


func _end_dance() -> void:
	if _dances and is_instance_valid(her) and her.girl._posture == Callable(self, "_dancing"):
		her.girl.pose_as(Callable(), 0.3)
	_dances = false


## Hips, arms and head in time with the drum, another figure every eight beats.
func _dancing(t: float, _girl: Node3D) -> Dictionary:
	var beat := t * PI / (BEAT * 2.0)
	var swing := sin(beat)
	var hop := absf(sin(beat))
	var arms := []
	match int(t / (BEAT * 8.0)) % 3:
		0: arms = [2.5 + swing * 0.4, 2.5 - swing * 0.4, 0.35, 0.35, 0.3, 0.3]
		1: arms = [0.7 + swing * 0.9, 0.7 - swing * 0.9, 0.25, 0.25, 0.9, 0.9]
		2: arms = [2.8 if swing > 0.0 else 0.2, 2.8 if swing < 0.0 else 0.2, 0.45, 0.45, 0.2, 0.2]
	return {"pose": [0.25 * maxf(swing, 0.0), 0.25 * maxf(-swing, 0.0), 0.45 * maxf(swing, 0.0), 0.45 * maxf(-swing, 0.0)] + arms + [0.10 + 0.05 * hop, 0.0],
			"up": 0.045 * hop, "turn": Vector3(0.0, sin(beat * 0.5) * 0.45, swing * 0.09), "head": Vector3(0.06 * hop, -0.25 * sin(beat * 0.5), -swing * 0.14), "laugh": true, "tail": 1.0, "ears": 0.3}


func _process(delta: float) -> void:
	_time += delta
	var on := _left > 0.0
	_light.bright = move_toward(_light.bright, 0.75 if on else 0.0, delta * 0.9)
	room.home.dim = maxf(room.home.dim, _light.bright * 0.75)
	_ball.rotation.y += delta * (0.12 + 1.1 * _light.bright)
	if _light.visible:
		_light.turned -= delta * 0.55
	if not on:
		return
	_left -= delta
	if _dances and (her.velocity.length() > 1.2 or her.global_position.distance_to(_started) > 0.4 or her.riding):
		_end_dance()
	_next -= delta
	if _next <= 0.0:
		_next += BEAT
		var bar := (_step / 16) % 4
		var k := _step % 16
		if DRUM[k] == 1:
			Tones.play("home_kick", -7.0)
		if k % 2 == 1:
			Tones.play("home_hat", -15.0, randf_range(0.95, 1.05))
		if BASS[k] != 99:
			Tones.play("home_piano", -14.0, Tones.up(BASS[k] - 12.0))
		var note: int = SONG[0 if bar % 2 == 0 else 1][k]
		if note != 99 and _step >= 8:
			Tones.play("home_wood", -14.0, Tones.up(note - 12.0))
		if k % 4 == 0 and _dances:
			_notes.fling(global_transform.affine_inverse() * (her.global_position + her.global_basis.y * 1.05 + her.global_basis.x * randf_range(-0.3, 0.3)), 1.0)
		_step += 1
	if _left <= 0.0:
		_stop()


## (She may leave while it plays.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED and _left > 0.0 and room != null and not her.indoors:
		_stop()
		_light.bright = 0.0


const Spots := preload("res://scripts/home/goods/spots.gd")


static func paint_whole(p: Paint) -> void:
	p.take(paint_ball, Transform3D(Basis(), Vector3(0.0, 0.0, 0.0)))
	p.add(Paint.tube([Vector3(0.0, 0.18, 0.0), Vector3(0.0, 0.42, 0.0)], 0.005, 5, 1), Transform3D.IDENTITY, Join.BRASS)


static func paint_ball(p: Paint) -> void:
	p.add(Paint.ball(0.172, 20, 12), Transform3D.IDENTITY, Pal.GREY)
	var colors := [[Color("eef4f6"), Color("b7c6cf")], [Color("cfe3ec"), Color("93aebd")], [Color("f7dfe4"), Color("c9a4b3")], [Color("fff3cf"), Color("d3bd8c")], [Color("dcd3ef"), Color("a79bc6")]]
	for row in 9:
		var up := (row + 0.5) / 9.0 * PI - PI * 0.5
		var many := maxi(4, roundi(cos(up) * 20.0))
		for k in many:
			var a := (k + 0.5 * (row % 2)) * TAU / many
			var out := Vector3(cos(up) * cos(a), sin(up), cos(up) * sin(a))
			p.add(Paint.block(Vector3(0.047, 0.047, 0.012), 0.004), Transform3D(Basis.looking_at(-out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT), out * 0.174), colors[(k * 7 + row * 3) % 5])
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.040, 0.020), Vector2(0.012, 0.032), Vector2(0.0, 0.032)], 12), Transform3D(Basis(), Vector3(0.0, 0.166, 0.0)), Join.BRASS)
	# Two small ears on top.
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate([Vector2(-0.048, 0.0), Vector2(0.048, 0.0), Vector2(0.0, 0.080)], 0.030, 0.010), Transform3D(Basis(Vector3.BACK, side * -0.55), Vector3(side * 0.095, 0.140, 0.0)), GOLD)
