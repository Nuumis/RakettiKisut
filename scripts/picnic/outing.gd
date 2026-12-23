extends Node3D
## One picnic, from the moment the blanket flies out of her hands until the basket is packed again.
## picnic.gd makes it and gives it its place: the middle of the blanket on the ground, -z away from her.
##
##   throw   she shakes the blanket out; it sails open and settles; the basket hops onto its corner
##   lay     she sits and sets out up to five treats; whoever likes what is there comes to sit down
##   eat     □ she takes a treat, bites, and gives half to a guest; everybody eats
##   after   all is eaten: gifts, a photograph, full bellies. She may sit there as long as she likes
##   sky     she leans back on the empty blanket and looks up: a cloud (by night the stars) turns into something
##   pack    the blanket gathers itself into the basket, the guests go home
##
## All the time it holds the buttons (it is in the group "ride", see player.gd), and she can stop at any moment
## with ○. If something else takes her away, it packs itself up.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Props := preload("res://scripts/props.gd")
const Garden := preload("res://scripts/garden.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Build := preload("res://scripts/build.gd")
const Items := preload("res://scripts/items.gd")
const Cloth := preload("res://scripts/picnic/cloth.gd")
const Food := preload("res://scripts/picnic/food.gd")
const Guest := preload("res://scripts/picnic/guest.gd")
const Guests := preload("res://scripts/picnic/guests.gd")
const Strip := preload("res://scripts/picnic/strip.gd")
const SkyShow := preload("res://scripts/picnic/sky_show.gd")

const THROW := 2.25        # seconds from her first swing until the blanket lies still
const STAND := Vector3(0.0, 0.0, 1.52)
const SEAT := Vector3(0.0, 0.0, 0.52)
const BASKET := Vector3(-0.98, 0.0, -0.56)
const MOST_FOOD := 5
## Where the treats stand, in the order they are set out.
const SPOTS := [Vector3(0.0, 0.0, -0.34), Vector3(0.36, 0.0, -0.16), Vector3(-0.36, 0.0, -0.18), Vector3(0.30, 0.0, -0.64), Vector3(-0.32, 0.0, -0.66)]
## Where the guests sit, and what they look toward.
const PLACES := [[Vector3(0.90, 0.0, 0.40), Vector3(0.10, 0.0, -0.55)], [Vector3(-0.88, 0.0, 0.42), Vector3(-0.08, 0.0, -0.55)], [Vector3(1.10, 0.0, -0.62), Vector3(-0.25, 0.0, -0.25)]]
const BIG := {"deer": 0.36, "doe": 0.32, "crane": 0.3, "goat": 0.25, "swan": 0.22, "seal": 0.2, "fawn": 0.12, "bear": 0.12}
const SKY_FAR := 62.0       # where the cloud is that she looks at
const SKY_SIZE := 17.0
## Which guest is glad to see itself up there.
const LIKENESS := {"cat": ["cat"], "bear": ["bear"], "rabbit": ["rabbit", "hare"], "duck": ["duck", "swan", "duckling"], "snail": ["snail"], "fish": ["cat", "otter", "seal"]}
const BITE_LIFT := 0.32
const BITE := 0.52

signal over

var picnic          # picnic.gd
var world
var player
var place := "village"
var state := "go"
var guests: Array[Node3D] = []
## [id, model, spot] of what stands on the blanket.
var laid: Array = []
var eaten: Array = []

var _time := 0.0
var _clock := 0.0
var _cloth: Cloth
var _basket: Node3D
var _seat: Node3D
var _seat_at := Transform3D.IDENTITY
var _start := Transform3D.IDENTITY   # where she was, and how long she needs to the edge of the blanket
var _run := 0.12
var _lantern: Node3D
var _strip: Strip
var _hud
var _how: Callable
var _stick := false
var _again := 0.0
var _swing := 0.0
var _far := 2.62
var _sounded := 0
# eating
var _bite_time := -1.0
var _bitten := 0
var _in_hand: Node3D
var _hand_id := ""
var _laugh := 0.0
var _turn_of := 0
var _calls := 0          # how many treats have been set out: after the second somebody comes anyway
var _photo_at := -1.0
var _taken := false
var _brought: Array = []
var _news: Array = []
var _prize := ""
# looking at the sky
var _sky: SkyShow
var _sky_way := 0.0      # which way she looks, and how far the camera has turned up there
var _sky_view := 0.0
var _sky_tilt := 0.195
var _sky_side := 1.0     # round which side of her
var _down := 0.0         # how far she leans back
var _blows := -1.0
var _points := 0.0
var _found_at := -1.0
var _slid := 0.0


func _ready() -> void:
	process_physics_priority = -10
	add_to_group("interactable")
	add_to_group("ride")
	_hud = get_tree().root.find_child("Hud", true, false)
	_cloth = Cloth.new()
	add_child(_cloth)
	_cloth.dress(picnic.cloth_now())
	_cloth.sew(_low)
	_cloth.unfold = 0.0
	_cloth.set_hands(STAND + Vector3(0.0, 0.62, -0.22))
	_cloth.set_basket(BASKET + Vector3(0.0, 0.3, 0.0))
	_seat = Node3D.new()
	_seat.top_level = true
	add_child(_seat)
	_start = Transform3D(player.global_basis.orthonormalized(), player.global_position)
	_run = maxf(_start.origin.distance_to(_spot(STAND).origin) / 3.6, 0.12)
	_seat.global_transform = _start
	_seat_at = _start
	_basket = Food.basket()
	add_child(_basket)
	_basket.global_transform = _spot(STAND + Vector3(-0.52, 0.0, -0.1), 20.0)
	player.board(_seat)
	_how = _posture
	player.girl.pose_as(_how, 0.16)
	player.girl.hold_thing(Node3D.new())  # (empty hands)
	if _hud != null:
		_hud.show_guide("picnic", true)  # (no action bar, no other hints)
	world.note_thing(global_position.normalized(), 0.1)
	Garden.paint().set_shader_parameter(&"laid", Vector4(global_position.x, global_position.y, global_position.z, 1.88))
	_find_view()
	player.rig.show_from(_camera, 2.0, true)
	place = Guests.place_at(world, global_position.normalized())


## Does she sit here? (The buttons are ours: see player.gd.)
func is_ridden() -> bool:
	return state != "gone" and player.riding and player._seat == _seat


func reach_distance(_from: Vector3) -> float:
	return -1.0 if is_ridden() else INF


func prompt() -> String:
	return ""


# ------------------------------------------------------------ the ground

## How high the ground is there, in this frame.
func _low(x: float, z: float) -> float:
	return to_local(world.planet.ground_point((global_transform * Vector3(x, 0.0, z)).normalized())).y


## A place of this frame on the ground (or on the cloth), upright; `turn` in degrees.
func _spot(at: Vector3, turn := 0.0, lift := 0.0) -> Transform3D:
	var dir := (global_transform * Vector3(at.x, 0.0, at.z)).normalized()
	var basis_: Basis = world.planet.upright_basis(dir, (global_transform * Vector3(at.x, 0.0, at.z - 1.0)).normalized())
	return Transform3D(basis_ * Basis(Vector3.UP, deg_to_rad(turn)), world.planet.ground_point(dir) + dir * (at.y + lift))


## The same, looking toward another place of this frame.
func _facing(at: Vector3, to: Vector3, lift := 0.0) -> Transform3D:
	var here := _spot(at, 0.0, lift)
	var there := _spot(to)
	here.basis = world.planet.upright_basis(here.origin.normalized(), there.origin.normalized())
	return here


# ------------------------------------------------------------ the camera

## From where is there a clear view of all of them? The trees may stand in the way on one side.
func _find_view() -> void:
	# (Straight before her everybody is seen best, a little to one side it is prettier.)
	var space_ := get_world_3d().direct_space_state
	var best := -1.0
	for turn: float in [0.25, -0.35, 0.8, -0.9, 1.3, -1.4]:
		var from := global_transform * Vector3(0.0, 0.5, 0.0)
		var to := _view(turn, 3.6)
		var not_her: Array[RID] = [player.get_rid()]
		var hit := space_.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | 4, not_her))
		var clear := 1.0 if hit.is_empty() else from.distance_to(hit["position"]) / from.distance_to(to)
		if clear > best + 0.12:
			best = clear
			_swing = turn
			_far = clampf(3.6 * clear - 0.4, 2.1, 2.62)


func _view(turn: float, far: float) -> Vector3:
	var at := global_transform * Vector3(sin(turn) * far, 0.0, -cos(turn) * far)
	var dir := at.normalized()
	var ground: Vector3 = world.planet.ground_point(dir)
	return ground + dir * (1.02 + (far - 2.4) * 0.35)


func _camera() -> Transform3D:
	if _sky_view <= 0.0:
		return _on_blanket()
	# It goes round her to a place low behind her: her ears, the guests, the tree tops, and above them the whole sky.
	var k := smoothstep(0.0, 1.0, _sky_view)
	var usual := _on_blanket()
	var from := to_local(usual.origin)
	var a := atan2(from.x, -from.z)
	var side := _sky_side
	var angle := lerpf(a, PI * side - _sky_way - 0.15 - 0.05 * sin(_clock * 0.17), k)
	var far := lerpf(Vector2(from.x, from.z).length(), 2.85, k) + 0.15 * sin(k * PI)
	var up := global_basis.y.normalized()
	var at := global_transform * Vector3(sin(angle) * far, 0.0, -cos(angle) * far)
	# (As high as she sits; but on a slope never in the ground, and then it looks a little less upward.)
	var ground: Vector3 = world.planet.ground_point(at.normalized())
	var high := maxf(1.0, to_local(ground).y + 0.6)
	_sky_tilt = 0.195 - 0.26 * maxf(0.0, high - 1.15)
	at = ground + at.normalized() * lerpf(from.y - _low(from.x, from.z), high - to_local(ground).y, k)
	var to := Vector3(0.05, 0.3, 0.02).lerp(Basis(Vector3.UP, _sky_way) * Vector3(0.45, high + _sky_tilt * 10.0, -7.0), k * k)
	return Transform3D(Basis(), at).looking_at(global_transform * to, up)


func _on_blanket() -> Transform3D:
	var near := 0.0 if state in ["go", "throw", "lay"] else 0.22
	var sway := sin(_clock * 0.13) * 0.34
	var at := _view(_swing + sway, _far + (0.55 if state in ["go", "throw"] else 0.0) - near)
	var up := global_basis.y.normalized()
	var to := global_transform * Vector3(0.05, 0.30 if state != "lay" else 0.10, 0.02)
	return Transform3D(Basis(), at).looking_at(to, up)


# ------------------------------------------------------------ every moment

func _physics_process(delta: float) -> void:
	if state == "gone":
		return
	_time += delta
	_clock += delta
	_seat_at = _seat.global_transform
	for k in range(guests.size() - 1, -1, -1):
		if not is_instance_valid(guests[k]):
			guests.remove_at(k)  # (it has gone home)
	if state != "pack" and not is_ridden():
		_break_off()
		return
	if state != "pack" and not player.girl._posture.is_valid():
		player.girl.pose_as(_how, 0.2)
	match state:
		"go":
			# A few steps to the place where she can shake it out.
			var part := clampf(_time / _run, 0.0, 1.0)
			_seat.global_transform = _arc(_start, _spot(STAND), part, 0.0)
			_basket.global_transform = _spot_beside(_seat.global_transform)
			if part >= 1.0:
				_go("throw")
		"throw":
			_throw()
		"lay", "eat", "after", "sky":
			_buttons(delta)
		"pack":
			_packing()
	if _bite_time >= 0.0:
		_chew(delta)
	_look_up(delta)
	_laugh = maxf(0.0, _laugh - delta)
	if is_instance_valid(_strip):
		_strip.visible = not Game.ui_open
	_mind_guests()


## The basket at her left side while she steps into place.
func _spot_beside(her: Transform3D) -> Transform3D:
	var up := her.origin.normalized()
	var at: Vector3 = world.planet.ground_point((her.origin - her.basis.x * 0.52 + her.basis.z * 0.1).normalized())
	return Transform3D(Basis.looking_at(-her.basis.z, up) * Basis(Vector3.UP, 0.35), at + up * 0.10 * absf(sin(_time * 9.0)))


func _go(to: String) -> void:
	state = to
	_time = 0.0


func _throw() -> void:
	_cloth.unfold = clampf((_time - 0.16) / (THROW - 0.16), 0.0, 1.0)
	if _sounded == 0 and _time > 0.22:
		_sounded = 1
		Sfx.play("cloth", -5.0, 0.8)
	if _sounded == 1 and _time > 0.62:
		_sounded = 2
		Sfx.play("whoosh", -13.0, 0.75)
	if _sounded == 2 and _time > THROW * 0.86:
		_sounded = 3
		Sfx.play("cloth", -13.0, 0.62)
		var up := global_basis.y.normalized()
		for k in 5:
			var side := global_basis * Vector3(cos(k * 1.26), 0.0, sin(k * 1.26))
			Puffs.one(self, global_position + side * 1.25 + up * 0.05, side * 0.3 + up * 0.12, 0.05)
	# The basket jumps onto its corner, and its lid springs open.
	var from := _spot(STAND + Vector3(-0.52, 0.0, -0.1), 20.0)
	var to := _spot(BASKET, 152.0, Cloth.LIFT)
	var hop := clampf((_time - THROW - 0.05) / 0.46, 0.0, 1.0)
	_basket.global_transform = _arc(from, to, hop, 0.62)
	if hop >= 1.0 and _sounded == 3:
		_sounded = 4
		Sfx.play("land", -15.0, 1.2)
		_open_basket()
	# And so does she, onto its near edge.
	var seat := clampf((_time - THROW - 0.02) / 0.5, 0.0, 1.0)
	_seat.global_transform = _arc(_spot(STAND), _spot(SEAT, 0.0, 0.035), seat, 0.24)
	if _time > THROW + 0.75:
		_go("lay")
		_light()
		_strip = Strip.new()
		if _hud != null:
			_hud._root.add_child(_strip)
			_hud._root.move_child(_strip, 0)
		else:
			add_child(_strip)
		_tell()


func _arc(from: Transform3D, to: Transform3D, part: float, high: float) -> Transform3D:
	var soft := smoothstep(0.0, 1.0, part)
	var now := Transform3D(from.basis.orthonormalized().slerp(to.basis.orthonormalized(), soft), from.origin.lerp(to.origin, soft))
	now.origin += to.basis.y.normalized() * sin(part * PI) * high
	return now


func _open_basket() -> void:
	var at := _basket.global_transform
	_basket.queue_free()
	_basket = Props.make("picnic_basket:open", {}, {"rests": false, "solid": false})
	add_child(_basket)
	_basket.global_transform = at
	_squash(_basket)
	Sfx.play("creak", -16.0, 1.5)


func _squash(node: Node3D, much := 0.16) -> void:
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3(1.0 + much, 1.0 - much, 1.0 + much), 0.07).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector3(1.0 - much * 0.5, 1.0 + much * 0.5, 1.0 - much * 0.5), 0.10)
	tween.tween_property(node, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _is_dark() -> bool:
	return player.daylight <= 0.42


## Where it is dark, a lantern stands on the blanket.
func _light() -> void:
	if not _is_dark():
		return
	_lantern = Props.make("lantern", {}, {"solid": false})
	add_child(_lantern)
	_lantern.global_transform = _spot(Vector3(0.62, 0.0, -0.98), 0.0, 0.33)
	_squash(_lantern)


# ------------------------------------------------------------ what the buttons do

func _buttons(delta: float) -> void:
	if Game.input_blocked():
		_stick = true
		return
	if _hud != null and _hud._talk_box.visible:
		return
	if Input.is_action_just_pressed("back") or (Input.is_physical_key_pressed(KEY_BACKSPACE) and state != "sky"):
		if state == "sky":
			_sit_up()
		else:
			pack()
		return
	if state != "lay":
		return
	var way := Input.get_axis("move_left", "move_right")
	var step := int(Input.is_action_just_pressed("ui_right")) - int(Input.is_action_just_pressed("ui_left"))
	if absf(way) > 0.55:
		_again -= delta
		if not _stick or _again <= 0.0:
			step = signi(int(signf(way)))
			_again = 0.38 if not _stick else 0.15
			_stick = true
	elif absf(way) < 0.3:
		_stick = false
	if step != 0:
		_strip.step(step)
	var turn := int(Input.is_action_just_pressed("bar_next")) - int(Input.is_action_just_pressed("bar_prev"))
	if turn != 0 and picnic.cloths().size() > 1:
		picnic.next_cloth(turn)
		_cloth.dress(picnic.cloth_now())
		Sfx.play("cloth", -10.0, randf_range(0.9, 1.1))


## □
func interact(_who: Node = null) -> void:
	match state:
		"lay":
			_lay()
		"eat":
			_take()
		"after":
			if _taken:
				_lie_down()
		"sky":
			_blow()


## △
func show_off() -> void:
	match state:
		"lay":
			if not laid.is_empty():
				_begin()
		"eat", "after":
			_album()


func _tell() -> void:
	if _strip == null:
		return
	match state:
		"lay":
			var list := []
			for id: String in Guests.ALWAYS:
				list.append([id, 0])
			for id: String in Food.on_blanket():
				list.append([id, Game.count(id)])
			_strip.set_foods(list)
			_strip.buttons = [["ps_square", "Laita viltille"]] + ([["ps_triangle", "Syödään!"]] if not laid.is_empty() else []) + [["ps_circle", "Pakkaa kori"]]
		"eat":
			_strip.set_foods([])
			_strip.buttons = [["ps_square", "Maista"], ["ps_triangle", "Retkikirja"], ["ps_circle", "Pakkaa kori"]]
		"after":
			_strip.set_foods([])
			_strip.buttons = ([["ps_square", "Katsele tähtiä" if _is_dark() else "Katsele pilviä"]] if _taken else []) + [["ps_triangle", "Retkikirja"], ["ps_circle", "Pakkaa kori"]]
		"sky":
			_strip.set_foods([])
			_strip.buttons = [["ps_square", "Toivo tähdeltä" if _is_dark() else "Puhalla pilveä"], ["ps_circle", "Takaisin"]]


func _album() -> void:
	if _bite_time < 0.0:
		Game.page_requested.emit("res://scripts/ui_picnics.gd", {"place": place})


# ------------------------------------------------------------ setting the food out

func _lay() -> void:
	if laid.size() >= MOST_FOOD or _strip.foods.is_empty():
		return
	var id: String = _strip.foods[_strip.chosen][0]
	if not id in Guests.ALWAYS and not Game.use(id):
		return
	_strip.nudge()
	var spot := laid.size()
	var model := Food.model(id, true)
	add_child(model)
	var from := _basket.global_transform
	from.origin += global_basis.y.normalized() * 0.2
	var to := _spot(SPOTS[spot], (spot * 77) % 50 - 25.0, Cloth.LIFT + 0.004)
	laid.append([id, model, spot])
	model.global_transform = from
	Sfx.play("pop", -10.0, randf_range(0.95, 1.2) + spot * 0.05)
	var fly := model.create_tween()
	fly.tween_method(func(k: float) -> void: model.global_transform = _arc(from, to, k, 0.42).scaled_local(Vector3.ONE * lerpf(0.4, 1.0, k)), 0.0, 1.0, 0.46)
	fly.tween_callback(func() -> void:
		Sfx.play("land", -19.0, randf_range(1.2, 1.5))
		_squash(model, 0.2))
	_calls += 1
	_laugh = maxf(_laugh, 0.5)
	_invite(id)
	_tell()
	if laid.size() >= MOST_FOOD:
		get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
			if is_inside_tree() and state == "lay":
				_begin())


## Whoever likes that best comes. If nobody has come after the second treat, somebody comes anyway.
func _invite(treat: String) -> void:
	var there: Array = guests.map(func(g: Node3D) -> String: return g.id)
	var who := Guests.who_comes_for(place, treat, there)
	if who == "" and _calls >= 2 and there.size() < mini(_calls - 1, 2):
		for id: String in Guests.of(place).slice(0, 2):
			if not id in there:
				who = id
				break
	if who != "":
		_call_guest(who)


func _call_guest(who: String) -> void:
	var at: int = guests.size()
	if at >= PLACES.size():
		return
	var guest := Guest.new(who)
	guest.planet = world.planet
	add_child(guest)
	guest.top_level = true
	guests.append(guest)
	var spot: Vector3 = PLACES[at][0]
	var more: float = BIG.get(guest.kind, 0.0)
	spot += Vector3(signf(spot.x) * more, 0.0, more * (0.35 if at < 2 else -0.2))
	var on_cloth: bool = absf(spot.x) < Cloth.HALF.x and absf(spot.z) < Cloth.HALF.y
	guest.come(_way_in(spot, at), _facing(spot, PLACES[at][1], Cloth.LIFT if on_cloth else 0.0), 0.5)
	guest.arrived.connect(_welcome.bind(guest))
	get_tree().create_timer(0.35, false).timeout.connect(guest.voice.bind(-15.0))


## Where it comes from: five to seven metres off, where there is dry ground and a clear way, seen by the camera.
func _way_in(spot: Vector3, number: int) -> Transform3D:
	var best := Vector3(signf(spot.x) * 6.0, 0.0, 2.0)
	var score := -INF
	var space_ := get_world_3d().direct_space_state
	var end := _spot(spot).origin
	for k in 14:
		var a := k * TAU / 14.0 + number * 0.4
		var far := 5.2 + 1.6 * fposmod(k * 0.618, 1.0)
		var at := Vector3(sin(a) * far, 0.0, -cos(a) * far)
		var there := _spot(at).origin
		var mark := 0.0
		# (Not through her and the food, nor from right behind the camera.)
		mark -= 3.0 if signf(at.x) != signf(spot.x) and absf(at.x) > 1.5 else 0.0
		mark -= 2.0 if absf(angle_difference(a, -_swing)) < 0.5 or absf(angle_difference(a, _swing)) < 0.5 else 0.0
		mark += 0.8 if at.z > 0.5 else 0.0
		for part: float in [0.0, 0.35, 0.7]:
			if world.planet.bank_distance(there.lerp(end, part).normalized()) < 0.2:
				mark -= 6.0
		var up := end.normalized()
		if not space_.intersect_ray(PhysicsRayQueryParameters3D.create(there + up * 0.35, end + up * 0.35, 1 | 4, [player.get_rid()])).is_empty():
			mark -= 4.0
		if mark > score:
			score = mark
			best = at
	return _facing(best, spot)


func _welcome(guest: Node3D) -> void:
	if state == "pack":
		return
	Wildlife.heart(self, guest.global_position + global_basis.y.normalized() * guest.top(), global_basis.y.normalized())
	_laugh = 1.4
	if guest.is_cat:
		Sfx.play("meow2", -10.0, randf_range(1.0, 1.2))
	if state in ["eat", "after"] and eaten.size() > 0:
		return


# ------------------------------------------------------------ eating

func _begin() -> void:
	_go("eat")
	_tell()
	Sfx.play("chime", -14.0, 1.0)
	_laugh = 1.2
	# When all of this place have been here, an old friend from somewhere else may drop in.
	if guests.size() < 3 and Guests.of(place).all(func(g: String) -> bool: return picnic.times_met(g) > 0) and randf() < 0.7:
		var friend := Guests.friend_for(place, picnic.album()["met"], guests.map(func(g: Node3D) -> String: return g.id))
		if friend != "":
			_call_guest(friend)
	# The first two of this place want to come to any picnic.
	for id: String in Guests.of(place).slice(0, 2):
		var there: Array = guests.map(func(g: Node3D) -> String: return g.id)
		if there.size() < 2 and not id in there:
			_call_guest(id)


## She takes the next treat from the blanket.
func _take() -> void:
	if _bite_time >= 0.0 or laid.is_empty():
		return
	var one: Array = laid.pop_front()
	_hand_id = one[0]
	_in_hand = one[1]
	_bite_time = 0.0
	_bitten = 0
	eaten.append(_hand_id)
	Sfx.play("pop", -14.0, randf_range(0.9, 1.1))
	# From the blanket into her left hand.
	var model := _in_hand
	var from := model.global_transform.orthonormalized()
	var small := 0.62
	var fly := model.create_tween()
	fly.tween_method(func(k: float) -> void:
		if not is_instance_valid(model) or _bitten > 0:
			return
		var hand: Transform3D = _hand()
		model.global_transform = _arc(from, hand, k, 0.12).scaled_local(Vector3.ONE * lerpf(1.0, small, k)), 0.0, 1.0, BITE_LIFT)
	model.set_meta("small", small)


## The middle of her left hand, upright.
func _hand() -> Transform3D:
	var at: Vector3 = player.girl._own_l.global_position
	return Transform3D(_seat.global_basis.orthonormalized(), at + _seat.global_basis.y.normalized() * -0.02)


func _chew(delta: float) -> void:
	_bite_time += delta
	var drinks: bool = Items.ITEMS[_hand_id].get("drink", false)
	var bites := int((_bite_time - BITE_LIFT) / BITE) + 1 if _bite_time > BITE_LIFT else 0
	if is_instance_valid(_in_hand) and _bite_time > BITE_LIFT:
		var small: float = _in_hand.get_meta("small", 0.62) * [1.0, 0.82, 0.64, 0.5][mini(_bitten, 3)]
		_in_hand.global_transform = _hand().scaled_local(Vector3.ONE * small)
	if bites > _bitten and _bitten < 3:
		_bitten += 1
		Sfx.play("gulp" if drinks else "crunch", -10.0, randf_range(0.92, 1.1))
		if not drinks and is_instance_valid(_in_hand):
			Guest.crumbs(_seat, _in_hand.global_position, world.planet)
		if _bitten == 3:
			_share()
	if _bite_time > BITE_LIFT + BITE * 3.0 + 0.55:
		_bite_time = -1.0
		_laugh = 1.5
		if laid.is_empty():
			_all_gone()


## Half of it flies to the one who likes it best, or whose turn it is.
func _share() -> void:
	var half := _in_hand
	_in_hand = null
	var here := guests.filter(func(g: Node3D) -> bool: return g.state == "here" and not g.is_eating())
	if here.is_empty() or not is_instance_valid(half):
		if is_instance_valid(half):
			half.queue_free()
		return
	var to: Node3D = null
	for g: Node3D in here:
		if _hand_id in Guests.wants(g.id) and not g.get_meta("fed", false):
			to = g
			break
	if to == null:
		_turn_of += 1
		to = here[_turn_of % here.size()]
	to.set_meta("fed", true)
	var loves: bool = _hand_id in Guests.wants(to.id)
	var from := half.global_transform.orthonormalized()
	var end: Transform3D = to.global_transform.orthonormalized()
	end.origin += end.basis * Vector3(0.0, 0.12, -0.34)
	var fly := half.create_tween()
	fly.tween_method(func(k: float) -> void: half.global_transform = _arc(from, end, k, 0.34).scaled_local(Vector3.ONE * 0.36), 0.0, 1.0, 0.5)
	fly.tween_callback(func() -> void:
		if not is_instance_valid(to) or to.state != "here":
			half.queue_free()
			return
		half.get_parent().remove_child(half)
		half.transform = Transform3D.IDENTITY.scaled(Vector3.ONE * 0.45)
		var piece := Node3D.new()
		piece.add_child(half)
		to.feed(piece, _pleased.bind(to, loves)))
	# The others nibble at what fell.
	for g: Node3D in here:
		if g != to and not g.is_cat and randf() < 0.7:
			g.body.mood = "eat"
			get_tree().create_timer(1.6, false).timeout.connect(g.sit_up)


func _pleased(guest: Node3D, loves: bool) -> void:
	guest.voice(-10.0)
	guest.glad(true)
	_laugh = 1.2
	if loves:
		# Its very favourite! Stars, and one hop more.
		Puffs.stars(self, guest.global_position + global_basis.y.normalized() * 0.55, global_basis.y.normalized())
		Sfx.play("sparkle", -13.0, 1.15)
		get_tree().create_timer(0.42, false).timeout.connect(guest.glad.bind(true))


## The last one has been eaten: whoever has brought something gives it, all look up, and a picture is taken.
func _all_gone() -> void:
	_go("after")
	_tell()
	var wait := 0.7
	for g: Node3D in guests:
		if g.state != "here":
			continue
		var gift: String = picnic.gift_of(g.id)
		if gift == "":
			continue
		get_tree().create_timer(wait, false).timeout.connect(_give.bind(g.get_instance_id(), gift))
		wait += 1.5
	_photo_at = _clock + wait + 0.9


func _give(who: int, gift: String, map := false) -> void:
	var guest := instance_from_id(who) as Node3D
	if guest == null or guest.state != "here" or state != "after":
		return
	# (Now and then it is a treasure map instead, if there is room for one: area aarteet.)
	map = (map or randi() % 6 == 0) and Game.found_map()
	var got: String = "" if map else picnic.take_gift(gift)
	if not map:
		_brought.append(got if got != "" else "coin")
	guest.voice(-9.0)
	guest.glad(false)
	var model: Node3D
	if map:
		model = _thing("lure")
	elif got == "" or got == "coin":
		model = Node3D.new()
		var coin := load("res://scripts/decor.gd").paw_coin() as Node3D
		coin.scale = Vector3.ONE * 0.6
		coin.position.y = 0.12
		model.add_child(coin)
	else:
		model = Food.model(got) if Items.ITEMS[got].get("treat", false) else _thing(got)
	add_child(model)
	var from: Transform3D = guest.global_transform.orthonormalized()
	from.origin += from.basis * Vector3(0.0, 0.25, -0.25)
	var to := _spot(Vector3(0.0, 0.0, -0.22), 0.0, Cloth.LIFT)
	var away := _basket.global_transform.orthonormalized()
	away.origin += away.basis.y * 0.25
	var fly := model.create_tween()
	fly.tween_method(func(k: float) -> void: model.global_transform = _arc(from, to, k, 0.5), 0.0, 1.0, 0.5)
	fly.tween_callback(func() -> void:
		Sfx.play("catch", -10.0, 1.05)
		_squash(model, 0.2)
		Puffs.stars(self, model.global_position + global_basis.y.normalized() * 0.25, global_basis.y.normalized()))
	fly.tween_interval(0.95)
	fly.tween_method(func(k: float) -> void: model.global_transform = _arc(to, away, k, 0.45).scaled_local(Vector3.ONE * lerpf(1.0, 0.3, k)), 0.0, 1.0, 0.45)
	fly.tween_callback(model.queue_free)
	_laugh = 1.4


func _thing(id: String) -> Node3D:
	var called: String = {"bouquet": "flower_bucket", "flour": "sack:flour", "egg": "eggs", "wool": "cushion", "lure": "map:rolled"}.get(id, "map:rolled")
	var node := Node3D.new()
	var it := Props.make(called, {}, {"rests": false, "solid": false})
	it.scale = Vector3.ONE * 0.6
	node.add_child(it)
	return node


# ------------------------------------------------------------ the guests, all the time

func _mind_guests() -> void:
	var her: Vector3 = _seat.global_position + global_basis.y.normalized() * 0.5
	for g: Node3D in guests:
		if not is_instance_valid(g):
			continue
		if state == "sky" and _sky_view > 0.2 and is_instance_valid(_sky):
			g.looks_at = _sky.global_position
		elif _taken_soon():
			g.looks_at = player.rig.camera.global_position
		elif g.is_eating():
			g.looks_at = Vector3.INF
		elif _bite_time >= 0.0 or int(_clock * 0.4 + g.get_instance_id() % 7) % 3 != 0:
			g.looks_at = her
		elif not laid.is_empty():
			g.looks_at = (laid[0][1] as Node3D).global_position
		else:
			var others := guests.filter(func(o: Node3D) -> bool: return is_instance_valid(o) and o != g)
			g.looks_at = her if others.is_empty() else (others[0] as Node3D).global_position + global_basis.y.normalized() * 0.3
	if _photo_at > 0.0 and _clock > _photo_at and state == "after":
		_photo_at = -1.0
		_take_photo()


func _taken_soon() -> bool:
	return _photo_at > 0.0 and _clock > _photo_at - 1.1


func _take_photo() -> void:
	if _taken:
		return
	_taken = true
	Sfx.play("ratchet", -16.0, 1.6)
	picnic.photograph(self)
	for g: Node3D in guests:
		if is_instance_valid(g) and g.state == "here":
			g.rest_now()
	_tell()


## Where the photograph is taken from: straight before them, a little low.
func photo_view() -> Transform3D:
	var at := _view(clampf(_swing, -0.5, 0.5), minf(_far, 2.9))
	at -= at.normalized() * 0.18
	return Transform3D(Basis(), at).looking_at(global_transform * Vector3(0.08, 0.36, 0.1), global_basis.y.normalized())


# ------------------------------------------------------------ clouds and stars

## She leans back on the blanket. What a guest looks like comes first of all.
func _lie_down() -> void:
	_go("sky")
	_found_at = -1.0
	_laugh = 0.9
	Sfx.play("cloth", -14.0, 0.8)
	if not is_instance_valid(_sky):
		_sky = SkyShow.new()
		_sky.stars = _is_dark()
		for g: Node3D in guests:
			for what: String in LIKENESS:
				if is_instance_valid(g) and _is_like(g, what) and what in _sky.names() and not what in _sky.first and randf() < 0.75:
					_sky.first.append(what)
		_sky.top_level = true
		add_child(_sky)
		_sky.became.connect(_see)
	_sky_way = _open_way()
	_sky_side = _free_side()
	_tell()


func _is_like(guest: Node3D, what: String) -> bool:
	return (guest.is_cat and what == "cat") or guest.kind in LIKENESS.get(what, [])


## Which way is the sky open? Trees, houses and everything else the world has been told of are in the way if they stand
## between her and it, and so is what stands right behind her, where the camera goes.
func _open_way() -> float:
	var best := 0.0
	var most := -INF
	for turn: float in [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6]:
		var clear := -absf(turn) * 0.5
		for k in 7:
			var far := 2.4
			var a := turn + (k - 3) * 0.12
			while far < 15.0 and not world.is_taken((global_transform * Vector3(-sin(a) * far, 0.0, -cos(a) * far)).normalized()):
				far += 0.9
			clear += far / 15.0 * (1.0 if absi(k - 3) < 2 else 0.6)
		for far: float in [2.2, 3.0, 3.8, 4.6]:
			for aside: float in [-0.3, 0.0, 0.3]:
				var a := turn + PI + 0.15 + aside
				clear -= 0.35 if world.is_taken((global_transform * Vector3(-sin(a) * far, 0.0, -cos(a) * far)).normalized()) else 0.0
		if clear > most + 0.05:
			most = clear
			best = turn
	return best


## Round which side of her can the camera go without coming through a tree or an arch?
func _free_side() -> float:
	var space_ := get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.55
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.collision_mask = 1 | 4
	ask.exclude = [player.get_rid()]
	var hits := {1.0: 0, -1.0: 0}
	for side: float in hits:
		for k in 7:
			var angle := lerpf(_swing, PI * side, (k + 1) / 8.0)
			var at := global_transform * Vector3(sin(angle) * 3.3, 0.0, -cos(angle) * 3.3)
			ask.transform = Transform3D(Basis(), world.planet.ground_point(at.normalized()) + at.normalized() * 1.25)
			hits[side] += 0 if space_.intersect_shape(ask, 1).is_empty() else 1
	if hits[1.0] == hits[-1.0]:
		return 1.0 if _swing >= 0.0 else -1.0
	return 1.0 if hits[1.0] < hits[-1.0] else -1.0


## □ She blows at the cloud (by night she makes a wish and a star falls), and it becomes something else.
func _blow() -> void:
	if _sky_view < 0.6 or (_blows >= 0.0 and _blows < 1.2) or _sky._next != "":
		return
	_blows = 0.0
	_points = 0.0
	_found_at = -1.0
	if _is_dark():
		_sky.fall()
		Sfx.play("sparkle", -14.0, randf_range(1.2, 1.4))
	else:
		Sfx.play("whoosh", -11.0, randf_range(1.2, 1.4))
		var up := global_basis.y.normalized()
		var mouth: Vector3 = _seat.global_position + _seat.global_basis.z * -0.05 + up * 0.62
		var to := (_sky.global_position - mouth).normalized()
		for k in 7:
			Puffs.one(self, mouth + to * (0.25 + 0.16 * k) + up * 0.02 * k, to * (1.6 + 0.3 * k), 0.035 + 0.012 * k)


## Now one sees what it is: she points and laughs, and whoever sees itself up there is glad.
func _see(what: String) -> void:
	_found_at = _clock
	if state != "sky":
		return
	_points = 2.6
	_laugh = 1.8
	Sfx.play("chime", -13.0, [1.0, 1.12, 1.26][randi() % 3])
	var won: String = picnic.seen_in_sky(("star_" if _sky.stars else "") + what)
	if won != "":
		_prize = won
	var glad: Node3D = null
	for g: Node3D in guests:
		if is_instance_valid(g) and g.state == "here" and (glad == null or _is_like(g, what)):
			glad = g
	if glad != null and (_is_like(glad, what) or randf() < 0.5):
		get_tree().create_timer(0.55, false).timeout.connect(glad.voice.bind(-12.0))
		get_tree().create_timer(0.55, false).timeout.connect(glad.glad.bind(_is_like(glad, what)))


func _sit_up() -> void:
	_go("after")
	_blows = -1.0
	_points = 0.0
	Sfx.play("cloth", -14.0, 1.0)
	_tell()


func _look_up(delta: float) -> void:
	var there := state == "sky"
	if not there and _sky_view <= 0.0 and _down <= 0.0:
		return
	_down = move_toward(_down, 1.0 if there else 0.0, delta / 0.75)
	_sky_view = move_toward(_sky_view, 1.0 if there and _time > 1.5 else 0.0, delta / (2.1 if there else 1.2))
	if state != "pack":
		# (A little toward the middle, for her hands behind her.)
		_seat.global_transform = _spot(SEAT + Vector3(0.0, 0.0, -0.12 * smoothstep(0.0, 1.0, _down)), 0.0, 0.035)
	_points = maxf(0.0, _points - delta)
	if _blows >= 0.0:
		_blows += delta
	if is_instance_valid(_sky):
		var way := Basis(Vector3.UP, _sky_way + 0.045 * sin(_clock * 0.11))
		var to := global_basis.orthonormalized() * (way * Vector3(0.0, _sky_tilt + 0.355, -1.0)).normalized()
		var up := global_basis.y.normalized()
		var eye := global_transform * Vector3(0.0, 0.6, 2.3)
		_sky.global_transform = Transform3D(Basis.looking_at(-to, up) * Basis(Vector3.UP, PI), eye + to * SKY_FAR).scaled_local(Vector3.ONE * SKY_SIZE * (0.92 if _sky.stars else 1.0))
		_sky.visible = _sky_view > 0.02
		if there and _sky_view >= 1.0:
			if _sky.shown == "" and _sky._next == "":
				_sky.next()
			elif _blows > 0.55 and _found_at < 0.0 and _sky._next == "" and _blows < 0.55 + delta * 1.5:
				_sky.next()
			elif _found_at > 0.0 and _clock - _found_at > 11.0:
				_found_at = -1.0
				_sky.next()


# ------------------------------------------------------------ packing up

func pack() -> void:
	if state in ["pack", "gone", "throw", "go", "sky"]:
		return
	# What was not eaten goes back into her bag.
	if _bite_time < 0.0 and not _taken and guests.any(func(g: Node3D) -> bool: return is_instance_valid(g) and g.state == "here") and not eaten.is_empty():
		_take_photo()
	_bite_time = -1.0
	if is_instance_valid(_in_hand):
		_in_hand.queue_free()
	_go("pack")
	_strip.leave()
	for one: Array in laid:
		if not one[0] in Guests.ALWAYS:
			Game.add(one[0])
		var model: Node3D = one[1]
		var from := model.global_transform.orthonormalized()
		var to := _basket.global_transform.orthonormalized()
		to.origin += to.basis.y * 0.25
		var fly := model.create_tween()
		fly.tween_interval(0.06 * float(one[2]))
		fly.tween_method(func(k: float) -> void: model.global_transform = _arc(from, to, k, 0.4).scaled_local(Vector3.ONE * lerpf(1.0, 0.3, k)), 0.0, 1.0, 0.32)
		fly.tween_callback(model.queue_free)
	laid.clear()
	_say_goodbye()
	_remember()
	Sfx.play("cloth", -6.0, 1.15)
	_sounded = 0


func _say_goodbye() -> void:
	var k := 0
	for g: Node3D in guests:
		if not is_instance_valid(g):
			continue
		var home := (g.global_position - global_position).normalized() * 6.5 + global_position
		var to := Transform3D(world.planet.upright_basis(home.normalized(), g.global_position.normalized()), world.planet.ground_point(home.normalized()))
		g.voice(-12.0)
		g.go_home(to, 0.25 + 0.3 * k)
		k += 1


func _packing() -> void:
	# She hops off backwards while the blanket gathers itself into the basket.
	var hop := clampf(_time / 0.5, 0.0, 1.0)
	if is_ridden():
		_seat.global_transform = _arc(_spot(SEAT, 0.0, 0.035), _spot(STAND + Vector3(0.35, 0.0, 0.05), 25.0, 0.0), hop, 0.2)
	_cloth.gather = clampf((_time - 0.35) / 1.05, 0.0, 1.0)
	if _lantern != null and _time > 0.3:
		_lantern.visible = false
	if _sounded == 0 and _time > 0.45:
		_sounded = 1
		Sfx.play("whoosh", -12.0, 1.0)
	if _sounded == 1 and _time > 1.4:
		_sounded = 2
		_cloth.visible = false
		Sfx.play("wood", -12.0, 1.1)
		_squash(_basket, 0.2)
	if _sounded == 2 and _time > 1.75:
		_sounded = 3
		# The full basket jumps to her.
		var from := _basket.global_transform
		var fly := _basket.create_tween()
		fly.tween_method(func(k: float) -> void: _basket.global_transform = _arc(from, _hand(), k, 0.7).scaled_local(Vector3.ONE * lerpf(1.0, 0.45, k)), 0.0, 1.0, 0.5)
		fly.tween_callback(func() -> void:
			_basket.visible = false
			Sfx.play("catch", -12.0, 1.0))
	if _sounded == 3 and _time > 2.35:
		_sounded = 4
		_let_go()
		if is_instance_valid(player):
			player.girl.celebrate()
		if not _news.is_empty() or _prize != "":
			Game.page_requested.emit("res://scripts/ui_picnics.gd", {"place": place, "news": _news, "prize": _prize})
	if _time > 9.0:
		state = "gone"
		queue_free()


## Something else has taken her along (or she flew home): everything is simply packed.
func _break_off() -> void:
	var went := state
	if went != "pack":
		if _strip != null:
			_strip.leave()
		for one: Array in laid:
			if not one[0] in Guests.ALWAYS:
				Game.add(one[0])
		_remember()
		_say_goodbye()
	_let_go()
	state = "gone"
	queue_free()


func _remember() -> void:
	if eaten.is_empty():
		return
	var who := []
	for g: Node3D in guests:
		if is_instance_valid(g) and (g.state == "here" or g.get_meta("fed", false)):
			who.append(g.id)
	var told: Array = picnic.remember(place, who, eaten, _brought)
	_news = told[0]
	_prize = told[1]


func _let_go() -> void:
	Garden.paint().set_shader_parameter(&"laid", Vector4.ZERO)
	if is_instance_valid(player):
		if player.girl._posture == _how:
			player.girl.pose_as()
			player.girl.hold_thing(null)
		if player.riding and player._seat == _seat:
			var at := _seat_at
			player.leave(at.origin.normalized(), (at.origin - at.basis.z).normalized())
		if player.rig._shot == _camera:
			player.rig.stop_showing(1.1)
	if _hud != null and is_instance_valid(_hud):
		_hud.show_guide("")
	over.emit()


func _exit_tree() -> void:
	if state != "gone" and (state != "pack" or _sounded < 4):
		state = "gone"
		_let_go()


# ------------------------------------------------------------ how she holds herself

## Order: thighs, knees, arms forward, arms aside, elbows (left, right), legs apart, leaning (- forward).
func _posture(_seconds: float, _girl: Node) -> Dictionary:
	if state == "go":
		var swing := sin(_time * 14.0) * smoothstep(0.12, 0.3, _run)
		return {"pose": [0.6 * swing, -0.6 * swing, 0.35 + 0.3 * swing, 0.35 - 0.3 * swing, 0.7, 0.7, 0.2, 0.2, 0.5, 0.5, 0.04, -0.08], "up": 0.0, "turn": Vector3.ZERO, "laugh": true}
	if state == "throw" and _time < THROW + 0.02:
		return _throwing()
	if state == "throw" and _time < THROW + 0.52:
		return {"pose": [0.9, 0.9, 1.1, 1.1, 0.7, 0.7, 0.5, 0.5, 0.4, 0.4, 0.06, 0.05], "up": 0.0, "turn": Vector3.ZERO, "laugh": true}
	if state == "pack":
		if _time < 0.5:
			return {"pose": [0.7, 0.7, 1.0, 1.0, 0.7, 0.7, 0.6, 0.6, 0.4, 0.4, 0.06, 0.0], "up": lerpf(-0.29, 0.0, _time / 0.5), "turn": Vector3.ZERO}
		# With a sweep of her arm she calls the blanket in.
		var call := smoothstep(0.35, 0.7, _time) * (1.0 - smoothstep(1.2, 1.5, _time))
		var catch := smoothstep(1.7, 1.95, _time)
		return {"pose": [0.0, 0.0, 0.0, 0.0, maxf(1.5 * call, 1.35 * catch), maxf(0.4 * call, 1.35 * catch), lerpf(0.2, 0.9, call) * (1.0 - catch) + 0.1 * catch, 0.25, 0.3, 0.3, 0.06, 0.06 * call],
				"up": 0.0, "turn": Vector3.ZERO, "head": Vector3(0.0, 0.2 * sin(_time * 5.0) * call, 0.0), "laugh": _time > 0.9, "tail": 0.8}
	if _down > 0.0:
		return _lying(_sitting())
	return _sitting()


## She leans back on her hands and looks up. She points, and she blows.
func _lying(sits: Dictionary) -> Dictionary:
	var k := smoothstep(0.0, 1.0, _down)
	var t := _clock
	var toes := 0.09 * sin(t * 2.1)
	var pose := [1.86, 1.98, 0.42 + toes, 0.66 - toes, -0.95, -0.95, 0.38, 0.38, 0.04, 0.04, 0.16, 0.36]
	var head := Vector3(0.42 + 0.03 * sin(t * 0.7), 0.10 * sin(t * 0.37), 0.10 * sin(t * 0.45))
	var points := smoothstep(0.0, 0.35, _points)
	if points > 0.0:
		pose[5] = lerpf(pose[5], 2.95 + 0.08 * sin(t * 8.0), points)
		pose[7] = lerpf(pose[7], 0.85, points)
	if _blows >= 0.0 and _blows < 1.0:
		# In with the air, and out.
		var fill := smoothstep(0.0, 0.18, _blows) * (1.0 - smoothstep(0.2, 0.32, _blows))
		var out := smoothstep(0.22, 0.36, _blows) * (1.0 - smoothstep(0.7, 1.0, _blows))
		pose[11] += 0.10 * fill - 0.16 * out
		head.x += 0.10 * fill - 0.10 * out
	for i in 12:
		pose[i] = lerpf(sits["pose"][i], pose[i], k)
	return {"pose": pose, "up": -0.29, "turn": Vector3.ZERO, "head": (sits["head"] as Vector3).lerp(head, k),
			"eyes": 0.0, "laugh": _laugh > 0.0, "gaze": Vector2(0.0, 0.8 * k), "tail": 0.7, "ears": 0.5 * points}


func _sitting() -> Dictionary:
	# Sitting on the ground with her legs before her; the rest is what her hands and her face do.
	var t := _clock
	var toes := 0.05 * sin(t * 2.4)
	var pose := [PI * 0.5 + 0.21, PI * 0.5 + 0.33, 0.38 + toes, 0.60 - toes, -0.42, -0.42, 0.34, 0.34, 0.06, 0.06, 0.16, -0.14]
	pose[2] = 0.21 - asin(clampf(-0.02 / 0.13 - sin(0.21), -1.0, 1.0)) + toes
	pose[3] = 0.33 - asin(clampf(-0.02 / 0.13 - sin(0.33), -1.0, 1.0)) - toes
	var head := Vector3(0.05 + 0.06 * sin(t * 0.41), 0.30 * sin(t * 0.55) + 0.2 * sin(t * 0.23 + 1.0), 0.05 * sin(t * 0.37))
	var laugh := _laugh > 0.0
	var eyes := 0.0
	if state == "lay":
		# She leans over the food and looks at it.
		pose[11] = -0.20
		head = Vector3(-0.22, 0.16 * sin(t * 0.7), 0.0)
		if _laugh > 0.0:
			pose[4] = 0.9
			pose[8] = 0.6
	if laugh:
		var clap := sin(t * 15.0)
		head += Vector3(0.10, 0.0, 0.07 * sin(t * 9.0))
		if _bite_time < 0.0 and state != "lay":
			pose[4] = 1.0
			pose[5] = 1.0
			pose[6] = -0.05 + 0.10 * clap
			pose[7] = -0.05 + 0.10 * clap
			pose[8] = 0.9
			pose[9] = 0.9
			pose[11] = -0.05
	if _bite_time >= 0.0:
		var drinks: bool = Items.ITEMS[_hand_id].get("drink", false)
		var chewing := _bite_time - BITE_LIFT
		var since := fposmod(chewing, BITE) if chewing > 0.0 else 0.0
		var near := (1.0 - smoothstep(0.0, 0.16, since) + smoothstep(BITE - 0.14, BITE, since)) if chewing > 0.0 else smoothstep(0.0, BITE_LIFT, _bite_time)
		if _bitten >= 3:
			near = 0.0
		if drinks and _bitten < 3 and chewing > 0.0:
			near = 1.0
		pose[4] = lerpf(1.1, 1.62, near)
		pose[6] = lerpf(-0.18, -0.42, near)
		pose[8] = lerpf(1.1, 1.34, near)
		pose[11] = -0.08
		head = Vector3((0.32 if drinks and chewing > 0.0 and _bitten < 3 else -0.08 * near) + (sin(_bite_time * 21.0) * 0.035 if chewing > 0.0 else 0.0), 0.0, 0.0)
		eyes = 1.0 - near if _bitten > 0 and _bitten < 3 else 0.0
		if _bitten >= 3:
			# The other half goes to somebody: her hand reaches out.
			var out := smoothstep(0.0, 0.2, chewing - BITE * 2.0) * (1.0 - smoothstep(0.45, 0.9, chewing - BITE * 2.0))
			pose[4] = lerpf(pose[4], 1.35, out)
			pose[8] = lerpf(pose[8], 0.15, out)
			pose[6] = lerpf(pose[6], 0.25, out)
			laugh = true
	elif state == "after" and _clock > 6.0 and not laugh:
		eyes = smoothstep(0.55, 0.9, sin(t * 0.31)) * 0.8
	return {"pose": pose, "up": -0.29, "turn": Vector3.ZERO, "head": head, "eyes": eyes, "laugh": laugh, "tail": 0.9 if laugh else 0.3}


## She gathers it to her, swings it up over her head and lets it sail.
func _throwing() -> Dictionary:
	var t := _time
	var wind := smoothstep(0.0, 0.20, t) * (1.0 - smoothstep(0.24, 0.42, t))
	var up := smoothstep(0.22, 0.50, t) * (1.0 - smoothstep(0.85, 1.45, t))
	var arms := lerpf(lerpf(0.85, 0.35, wind), 2.55, up)
	arms = lerpf(arms, 0.55, smoothstep(1.5, 2.1, t))
	return {"pose": [0.35 * wind, 0.35 * wind, 0.65 * wind, 0.65 * wind, arms, arms, 0.16 + 0.2 * up, 0.16 + 0.2 * up, 0.35 + 0.5 * wind, 0.35 + 0.5 * wind, 0.07, 0.16 * up - 0.22 * wind - 0.10 * smoothstep(1.0, 1.5, t)],
			"up": -0.05 * wind + 0.02 * up, "turn": Vector3.ZERO, "head": Vector3(0.28 * up - 0.18 * smoothstep(1.3, 2.0, t), 0.0, 0.0), "gaze": Vector2(0.0, 0.5 * up), "laugh": t > 0.5, "tail": 0.7}
