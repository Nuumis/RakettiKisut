extends Node
## Cats that do something together: BusyCat.group([...], {"as": ...}) in busy_cat.gd.
##
##   "company"  at one table, round one fire: now and then two of them look at each other, and
##              when one lifts its mug the others do too
##   "band"     all play in the same time: `beat` is how many seconds there are from one beat to
##              the next. They begin and rest together. `on_beat` (a function with one number,
##              the beat) is called in every beat, for the one who plays the music; without it
##              they make their own ("accordion", "fiddle"): the first plays the tune, the others play along
##   "story"    the first one reads or tells, the others look at it, and laugh when it laughs
##   "ball"     they throw a ball to each other; two to five of them, 1.6 to 4 metres apart, with
##              the work "throw" and looking at each other
##   "chess"    two at one board (work "chess" for both, 0.56 m apart, face to face): one of them thinks and
##              moves, the other waits; the board and the pieces belong to the first one. With a table of
##              yours give both of them the "spot", the middle of its top
##   "row"      side by side, 0.44 m apart, all looking the same way, work "pass": baskets go from paw to paw,
##              from the first (the left-most of them, seen from behind) to the last; put a heap at both ends
##   "party"    all cheer, clap or dance to the same `beat`, whatever each of them does
##
## In all of them only one cat says hello to her, not all at once.

const HELLO_REST := 30.0

var cats: Array = []
var kind := "company"
var beat := 0.0
var on_beat := Callable()

var _next := 4.0
var _hello := -100.0
var _time := 0.0
var _last_beat := -1
var _playing := true
var _phase := 0.0
var _laughing := false
var _has := 0          # who has the ball
var _ball: Node3D
var _caught_times := 0
var _dice := RandomNumberGenerator.new()


static func join(list: Array, how: Dictionary) -> Node:
	var one := new()
	one.cats = list
	one.kind = how.get("as", "company")
	one.beat = how.get("beat", 0.5 if one.kind == "band" else 0.0)
	one.on_beat = how.get("on_beat", Callable())
	for cat in list:
		cat.group_of = one
	(list[0] as Node).add_child(one)
	return one


func _ready() -> void:
	_dice.randomize()
	_phase = _dice.randf_range(20.0, 30.0)
	if kind == "band":
		for cat in cats:
			cat.body.beat = beat
	elif kind == "party":
		for cat in cats:
			cat.body.beat = beat
	elif kind == "row":
		for cat in cats:
			cat.body.beat = 1.0  # (they are in time)
	elif kind == "chess":
		cats[1].body.tool_kind = "guest"
		if cats[1].body.work == "chess":
			cats[1].body._take_up("chess")
	elif kind == "ball":
		_begin_ball.call_deferred()


## Only one of them says hello, and then nobody for a while.
func may_greet(_who: Node) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - _hello < HELLO_REST:
		return false
	_hello = now
	return true


func _process(delta: float) -> void:
	_time += delta
	match kind:
		"company": _company(delta)
		"story": _story(delta)
		"band": _band(delta)
		"chess": _chess()
		"row": _row()


func _at_ease(cat: Node) -> bool:
	return cat._doing == 0 and not cat.busy and cat._look_for <= 0.0


## Two of them look at each other; sometimes they all drink to each other.
func _company(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = _dice.randf_range(3.5, 8.0)
	var easy := cats.filter(_at_ease)
	if easy.size() < 2:
		return
	var a: Node3D = easy[_dice.randi() % easy.size()]
	easy.erase(a)
	var b: Node3D = easy[_dice.randi() % easy.size()]
	var long := _dice.randf_range(1.6, 2.8)
	a.look_at_place(_face(b), long)
	b.look_at_place(_face(a), long - 0.4)
	if _dice.randf() < 0.4:
		var all := true
		for cat in cats:
			all = all and cat.work == "drink" and cat.body._doing != null
		if all:
			for cat in cats:
				cat.body._doing.go("cheers")


static func _face(cat: Node3D) -> Vector3:
	return cat.body.global_transform * cat.body.skull().origin


func _story(delta: float) -> void:
	var teller: Node3D = cats[0]
	var laughs: bool = teller.body._doing != null and teller.body._doing.act == "laugh"
	if laughs and not _laughing:
		for i in range(1, cats.size()):
			if _at_ease(cats[i]) or cats[i]._look_for > 0.0:
				cats[i].body.wiggle()
	_laughing = laughs
	_next -= delta
	if _next <= 0.0:
		_next = _dice.randf_range(3.0, 5.0)
		for i in range(1, cats.size()):
			if cats[i]._doing == 0 and not cats[i].busy and _dice.randf() < 0.85:
				cats[i].look_at_place(_face(teller), _dice.randf_range(2.5, 5.5))


## The two works get to know each other each time both sit at the board.
func _chess() -> void:
	var a = cats[0].body._doing
	var b = cats[1].body._doing
	var both: bool = a != null and b != null and cats[0].body.work == "chess" and cats[1].body.work == "chess"
	if not both:
		for cat in cats:
			if cat.body.work == "chess" and cat.body._doing != null:
				cat.body._doing.mate = null
	elif a.mate != b:
		a.mate = b
		b.mate = a
		b.my_turn = not a.my_turn


func _row() -> void:
	for i in cats.size():
		var doing = cats[i].body._doing
		if doing != null and cats[i].body.work == "pass":
			doing.number = i
			doing.time = _time


func _band(delta: float) -> void:
	_phase -= delta
	if _phase <= 0.0:
		_playing = not _playing
		_phase = _dice.randf_range(24.0, 36.0) if _playing else _dice.randf_range(8.0, 14.0)
		for cat in cats:
			cat.body.beat = beat if _playing else 0.0
			if cat.body._doing != null and cat.body._doing.has_method("fall_in"):
				cat.body._doing.fall_in(_playing)
	if not _playing:
		return
	for cat in cats:
		if cat.body._doing != null:
			cat.body._doing.time = _time
	var now := int(_time / beat)
	if now != _last_beat:
		_last_beat = now
		if on_beat.is_valid():
			on_beat.call(now)
			return
		# Nobody else makes the music: they do. The first who can plays the tune, the others play along.
		var role := 0
		for cat in cats:
			if cat.body._doing != null and cat.body._doing.has_method("part"):
				cat.body._doing.part(now, role)
				role += 1


# ------------------------------------------------------------ playing ball

func _begin_ball() -> void:
	const Clay := preload("res://scripts/clay.gd")
	_ball = Node3D.new()
	cats[0].get_parent().add_child(_ball)
	_ball.name = "Ball"
	for cat in cats:
		cat.body.on_throw = func() -> void: pass
	var shape := Clay.still(_ball, "cat_ball")
	shape.name = "Ball"
	_throw_on()


func _throw_on() -> void:
	if not is_inside_tree() or not is_instance_valid(_ball):
		return
	var from: Node3D = cats[_has]
	var to_i := (_has + 1) % cats.size() if cats.size() == 2 else (_has + 1 + _dice.randi() % (cats.size() - 1)) % cats.size()
	var to: Node3D = cats[to_i]
	if from._doing != 0 or to._doing != 0 or from.busy or to.busy or from.body.work != "throw" or to.body.work != "throw":
		# One of them is being talked to: the others wait for it.
		get_tree().create_timer(1.0).timeout.connect(_throw_on)
		return
	var far := from.global_position.distance_to(to.global_position)
	var seconds := 0.62 + 0.09 * far
	from.look_at_place(_face(to), 0.8)
	from.body.throw_to(to.body.global_transform * to.body._doing.catch_at(), _ball, seconds, _caught.bind(to_i))
	from.body._doing.lets_go = func() -> void:
		if is_instance_valid(to) and to.body._doing != null and to.body._doing.has_method("catch"):
			to.body._doing.catch(_ball, seconds)


func _exit_tree() -> void:
	if is_instance_valid(_ball):
		_ball.queue_free()


func _caught(who: int) -> void:
	_has = who
	_caught_times += 1
	if is_inside_tree():
		get_tree().create_timer(_dice.randf_range(1.2, 2.6)).timeout.connect(_throw_on)
