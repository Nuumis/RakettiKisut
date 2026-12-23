extends Control
## What one sees through the big telescope of the observatory (night/observatory.gd): the night sky in the round of the eyepiece,
## and in it a picture made of stars that has not been joined yet. The star where the line goes next twinkles; she takes the
## light there with the stick (or the mouse), or presses ✕, and the line is drawn. When the last one is joined the picture lights up, and
## from then on it shines in the sky of the night side as well. L1 and R1 go from one picture to another. Nothing can go wrong.
##
## Game.page_requested.emit("res://scripts/ui_stars.gd", {"sign": "cat"})      # (without a name: the first that is not ready)

const Signs := preload("res://scripts/night/star_signs.gd")
const Style := preload("res://scripts/ui_style.gd")
const Pal := preload("res://scripts/pal.gd")

const SKY := Color("2b2850")
const SKY_LOW := Color("453a6c")
const WISP := Color("5a4a82")
const BRASS := Color("d9a94e")
const BRASS_DARK := Color("8f6530")
const LIGHT := Color("fff3c4")
const GOLD := Color("ffd36e")
## Five tones that sound well one after another: C, D, E, G, A, and on.
const TONES := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

var hud
var info := {}

var _ids: Array = Signs.SIGNS.keys()
var _at := 0
var _done := 0              # so many steps of the way are drawn
var _light := Vector2.ZERO  # where her light is, in the picture's own measure
var _draws := 1.0           # how far the newest line is
var _glow := 0.0            # how far the ready picture has lit up
var _time := 0.0
var _slide := 0.0
var _slide_from := 0.0
var _dust: Array = []       # the other stars: [place, size, when it twinkles]
var _name: PanelContainer
var _word: Label
var _hops := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 130:
		_dust.append([Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 1.3, rng.randf_range(0.8, 2.6), rng.randf() * TAU])
	_name = PanelContainer.new()
	_name.add_theme_stylebox_override("panel", Style.note(2, 30.0, 6.0))
	_word = Style.words("", Style.NAMES, true)
	_name.add_child(_word)
	add_child(_name)
	_name.visible = false
	var ready := Signs.ready_ones()
	_at = _ids.find(info.get("sign", ""))
	if _at < 0:
		_at = 0
		for i in _ids.size():
			if not ready.has(_ids[i]):
				_at = i
				break
	_begin()
	Sfx.play("whoosh", -14.0, 0.8)


func _sign() -> Dictionary:
	return Signs.SIGNS[_ids[_at]]


func _is_ready() -> bool:
	return _done >= (_sign()["way"] as Array).size() - 1


func _begin() -> void:
	var it := _sign()
	_draws = 1.0
	_hops = false
	_done = (it["way"] as Array).size() - 1 if Signs.ready_ones().has(_ids[_at]) else 0
	_glow = 1.0 if _is_ready() else 0.0
	_light = it["stars"][it["way"][_done]]
	_name.visible = false
	if _is_ready():
		_show_name()


func _show_name() -> void:
	_word.text = _sign()["name"]
	_name.reset_size()
	Style.come(_name)
	_name.visible = true
	_place_name()


func _place_name() -> void:
	var r := _radius()
	# On the brass at the top: all twelve small stars are at the bottom.
	_name.position = Vector2(size.x * 0.5 - _name.size.x * 0.5, maxf(_middle().y - r - _name.size.y * 0.62, 5.0))


func _middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.485)


func _radius() -> float:
	return minf(size.x, size.y) * 0.435


func _on_screen(p: Vector2) -> Vector2:
	return _middle() + Vector2(p.x + _slide, -p.y + 0.08) * _radius() * 0.70


# ------------------------------------------------------------ what she does

func turn(step: int) -> void:
	_at = posmod(_at + step, _ids.size())
	_slide = 0.9 * signf(step)
	_begin()
	Sfx.play("blip", -6.0, 1.1)


func _process(delta: float) -> void:
	_time += delta
	_slide = move_toward(_slide, 0.0, delta * 3.4)
	_draws = minf(_draws + delta * 4.5, 1.0)
	if _is_ready():
		_glow = minf(_glow + delta * 1.1, 1.0)
		if Input.is_action_just_pressed("jump") and _glow >= 1.0:
			_go_on()
	else:
		var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var next := _next_star()
		if stick.length() > 0.2:
			var way := Vector2(stick.x, -stick.y)
			# The light is drawn a little to where it should go, if she goes there at all.
			var to := next - _light
			if way.normalized().dot(to.normalized()) > 0.35:
				way = way.lerp(to.normalized() * way.length(), 0.5)
			_light += way * delta * 1.15
			_hops = false
		elif _hops:
			_light = _light.move_toward(next, delta * 2.8)
		if Input.is_action_just_pressed("jump"):
			_hops = true
		_light = _light.limit_length(1.28)
		if _light.distance_to(next) < 0.115:
			_join()
	queue_redraw()


func _next_star() -> Vector2:
	var it := _sign()
	return it["stars"][it["way"][_done + 1]]


func _join() -> void:
	_light = _next_star()
	_done += 1
	_draws = 0.0
	_hops = false
	Sfx.play("chime", -9.0, pow(2.0, (TONES[mini(_done - 1, TONES.size() - 1)] - 7.0) / 12.0))
	if _is_ready():
		Signs.remember(_ids[_at])
		Sfx.play("sparkle", -4.0)
		get_tree().create_timer(0.7, true).timeout.connect(func() -> void:
			if is_inside_tree() and _is_ready():
				_show_name())


## To the next one that is not ready, or simply the next one.
func _go_on() -> void:
	var ready := Signs.ready_ones()
	for i in range(1, _ids.size() + 1):
		if not ready.has(_ids[(_at + i) % _ids.size()]):
			turn(i)
			_slide = 0.9
			return
	turn(1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not _is_ready():
		var p: Vector2 = (event.position - _middle()) / (_radius() * 0.70)
		_light = Vector2(p.x, -p.y + 0.08).limit_length(1.28)
		_hops = false
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _is_ready() and _glow >= 1.0:
		_go_on()


# ------------------------------------------------------------ painting it

func _draw() -> void:
	var middle := _middle()
	var r := _radius()
	draw_rect(Rect2(Vector2.ZERO, size), Color("241a1c"))
	# The sky: washes of paint, one over the other.
	draw_circle(middle, r, SKY)
	draw_colored_polygon(_wash(middle + Vector2(-r * 0.12, r * 0.30), r * 0.62, 0.32, 1.0), SKY_LOW)
	draw_colored_polygon(_wash(middle + Vector2(r * 0.30, -r * 0.34), r * 0.36, 0.55, 3.0), SKY.lerp(WISP, 0.45))
	draw_colored_polygon(_wash(middle + Vector2(-r * 0.36, r * 0.16), r * 0.30, 0.50, 5.0), WISP)
	for one: Array in _dust:
		var p: Vector2 = middle + one[0] * r * 0.74 + Vector2(_slide * r * 0.3, 0.0)
		if p.distance_to(middle) < r - 6.0:
			var bright := 0.45 + 0.35 * sin(_time * 1.3 + float(one[2]))
			draw_circle(p, float(one[1]) * r / 330.0, Color(LIGHT, bright))
	var it := _sign()
	var stars: Array = it["stars"]
	var way: Array = it["way"]
	if _glow > 0.0:
		var shape := PackedVector2Array()
		for i in way.size() - 1:
			shape.append(_on_screen(stars[way[i]]))
		if Geometry2D.triangulate_polygon(shape).size() > 0:
			draw_colored_polygon(shape, Color(GOLD, 0.24 * _glow))
	for i in _done:
		var a := _on_screen(stars[way[i]])
		var b := _on_screen(stars[way[i + 1]])
		if i == _done - 1:
			b = a.lerp(b, smoothstep(0.0, 1.0, _draws))
		draw_line(a, b, Color(GOLD, 0.25), r * 0.040 * (1.0 + 0.4 * _glow), true)
		draw_line(a, b, LIGHT, r * 0.013, true)
		draw_circle(a, r * 0.0065, LIGHT)
	for i in stars.size():
		var used := false
		for k in _done + 1:
			used = used or way[k] == i
		_star(_on_screen(stars[i]), r * (0.050 if used else 0.036), LIGHT if used else Color("cfc3ea"), i * 0.7)
	for p: Vector2 in it["eyes"]:
		if _glow > 0.0:
			_star(_on_screen(p), r * 0.034 * _glow, GOLD, 0.3)
	if not _is_ready():
		var next := _on_screen(_next_star())
		var beat := 0.5 + 0.5 * sin(_time * 4.5)
		draw_arc(next, r * (0.075 + 0.022 * beat), 0.0, TAU, 40, Color(GOLD, 0.9 - 0.4 * beat), r * 0.009, true)
		_star(next, r * (0.056 + 0.012 * beat), GOLD, 0.0)
		# Her light, with the thread it draws behind it.
		var here := _on_screen(_light)
		draw_line(_on_screen(stars[way[_done]]), here, Color(LIGHT, 0.55), r * 0.007, true)
		draw_circle(here, r * 0.040, Color(LIGHT, 0.22))
		draw_circle(here, r * 0.020, LIGHT)
	_ring(middle, r)
	_row(r)
	if _name.visible:
		_place_name()


func _wash(at: Vector2, big: float, flat: float, seed_: float) -> PackedVector2Array:
	var list := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var wide := big * (1.0 + 0.10 * sin(a * 3.0 + seed_) + 0.06 * sin(a * 5.0 + seed_ * 2.0))
		list.append(at + Vector2(cos(a) * wide, sin(a) * wide * flat))
	return list


func _star(at: Vector2, big: float, color: Color, turned: float) -> void:
	var list := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0 + 0.12 * sin(turned * 5.0)
		list.append(at + Vector2.from_angle(a) * big * (1.0 if i % 2 == 0 else 0.48))
	draw_colored_polygon(list, color)
	list.append(list[0])
	draw_polyline(list, color, maxf(1.5, big * 0.10), true)


## The brass of the eyepiece, with a rim that catches light and little screws.
func _ring(middle: Vector2, r: float) -> void:
	draw_arc(middle, r + 16.0, 0.0, TAU, 128, Color("4a2f26"), 48.0, true)
	draw_arc(middle, r + 13.0, 0.0, TAU, 128, BRASS_DARK, 32.0, true)
	draw_arc(middle, r + 9.0, 0.0, TAU, 128, BRASS, 17.0, true)
	draw_arc(middle, r + 7.0, PI * 1.05, PI * 1.62, 48, Color("f6dc94"), 5.0, true)
	draw_arc(middle, r - 1.0, 0.0, TAU, 128, Color("33201b"), 5.0, true)
	for i in 8:
		var p := middle + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * (r + 23.0)
		draw_circle(p, 5.0, Color("4a2f26"))
		draw_circle(p + Vector2(-0.8, -0.8), 3.4, BRASS)


## All twelve below, as small stars: those that are ready shine, and this one has a ring.
func _row(r: float) -> void:
	var ready := Signs.ready_ones()
	for i in _ids.size():
		var a := (i - (_ids.size() - 1) * 0.5) * 0.088
		var p := _middle() + Vector2(sin(a), cos(a)) * (r - r * 0.085)
		if i == _at:
			draw_arc(p, r * 0.040, 0.0, TAU, 28, Style.CHOSEN, r * 0.010, true)
		_star(p, r * 0.026, GOLD if ready.has(_ids[i]) else Color("7d6fa8"), 0.0)
