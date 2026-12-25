extends Node3D
## The other girl, when two play together (twin.gd): she is shown where the
## other copy of the game says she is, in her own clothes and doing what she
## does there, with whatever she rides on. She is not solid.
##   □ beside her   they hug, on both screens
##   a snowball or a soft dart that hits her bursts, and she hops
##
## main.gd makes this and sets `space`.

const Pal := preload("res://scripts/pal.gd")
const Planet := preload("res://scripts/planet.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")
const Jetpack := preload("res://scripts/jetpack.gd")
const Wings := preload("res://scripts/wings.gd")
const Rover := preload("res://scripts/rover.gd")
const DirtBike := preload("res://scripts/dirt_bike.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const MagicDust := preload("res://scripts/magic_dust.gd")

const NAME := "Kaveri"
const COLOR := Color("ff8fb8")
## She is shown this much later than the news come, in seconds, so that there
## is always a next place to move her toward and she never jerks.
const LATE := 0.09
## A longer way than this between two messages is a jump to another place, in metres.
const LEAP := 6.0
const REACH := 1.7
## Nearer than this she has her name over her head, further away a sign shows where she is.
const NEAR := 9.0
## Her rocket is not shown when it stands in the same place as this player's own.
const SAME_PLACE := 4.5
## A hug cannot be given again for this long, in seconds.
const HUG_REST := 1.2
## How near a dart or a snowball must come to her middle.
const HIT := 0.65
## How strong her light is while she shines (the lollipop).
const LIGHT := 1.2

## Set by main.gd.
var space

## True while she can be seen on this planet.
var here := false

var _girl: Girl
## What the other child looks like (Look.pack()), and what is worn.
var _who := ""
var _name: Label3D
var _light: OmniLight3D
var _flames: Array[Node3D] = []
var _craft: Node3D
var _craft_kind := ""
var _rocket: Node3D
var _flame: Node3D
var _dust: MagicDust
var _seen: Array[Dictionary] = []  # the last few states, oldest first
var _clock := 0.0
var _time := 0.0
var _wear := {}
var _planet := -1
var _hug_rest := 0.0
var _shift := Vector3.ZERO  # where the planet she is on is, if that is the one next door
var _stone: Node3D
var _rolled := 0.0
var _tricks := 1000000  # how many tricks she had done when last seen


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("pointed_at")
	process_priority = 5
	visible = false
	_girl = Girl.new()
	_girl.look = Look.of()  # (until the first message tells)
	add_child(_girl)
	_name = Label3D.new()
	_name.text = NAME
	_name.font_size = 64
	_name.pixel_size = 0.0045
	_name.modulate = COLOR
	_name.outline_size = 20
	_name.outline_modulate = Pal.COFFEE
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.position = Vector3(0.0, 1.55, 0.0)
	_girl.add_child(_name)
	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.7, 0.0)
	_light.omni_range = 7.0
	_light.light_energy = LIGHT
	_light.shadow_enabled = false
	_light.visible = false
	_girl.add_child(_light)
	_flames = Jetpack.flames(_girl)
	_stone = Jetpack.stone(_girl)
	_stone.visible = false
	Twin.told.connect(_on_told)


func _process(delta: float) -> void:
	_time += delta
	_hug_rest = maxf(0.0, _hug_rest - delta)
	_take_news()
	var planet := int(Twin.their.get("planet", 0)) if Twin.is_playing() else 0
	if planet != _planet:
		_moved(planet)
	# (She can also be seen on the planet next door.)
	var next: Node3D = space.here.neighbour
	_shift = Vector3.ZERO
	if next != null and next.built and planet == space.lands.find(next) + 1:
		_shift = next.position
	elif planet != space.planet_number():
		_seen.clear()
	if _seen.is_empty():
		here = false
		visible = false
		return
	visible = true
	_clock += delta
	var goal := float(_seen[-1]["time"]) - LATE
	if absf(goal - _clock) > 0.4:
		_clock = goal
	else:
		_clock += (goal - _clock) * minf(1.0, 2.0 * delta)
	while _seen.size() > 2 and float(_seen[1]["time"]) <= _clock:
		_seen.pop_front()
	_show(_seen[0], _seen[mini(1, _seen.size() - 1)], delta)


## Keeps what the other copy has told since the last picture.
func _take_news() -> void:
	var news: Dictionary = Twin.their
	if int(news.get("planet", 0)) < 1:
		_seen.clear()
		return
	if not _seen.is_empty():
		if float(news["time"]) == float(_seen[-1]["time"]):
			return
		if news["planet"] != _seen[-1]["planet"] or (news["at"] as Vector3).distance_to(_seen[-1]["at"]) > LEAP * 4.0:
			_seen.clear()
	_seen.append(news)
	if _seen.size() > 12:
		_seen.pop_front()


## She has come to this planet, or gone to another one.
func _moved(planet: int) -> void:
	var was := _planet
	_planet = planet
	if was < 0 or planet == 0:
		return
	var pair: bool = was > 0 and was <= space.lands.size() and space.lands[was - 1].neighbour != null and planet == space.lands.find(space.lands[was - 1].neighbour) + 1
	if pair:
		return  # she has only jumped over to the planet next door
	if planet == space.planet_number():
		Game.toast.emit("Kaverisi on täällä samalla planeetalla!")
		Sfx.play("sparkle")
	elif planet <= space.lands.size():
		Game.toast.emit("Kaverisi on nyt toisella planeetalla: %s" % space.lands[planet - 1].title)


func _show(a: Dictionary, b: Dictionary, delta: float) -> void:
	var part := clampf((_clock - float(a["time"])) / maxf(0.001, float(b["time"]) - float(a["time"])), 0.0, 1.0)
	var from: Vector3 = a["at"]
	var to: Vector3 = b["at"]
	if from.distance_to(to) > LEAP:
		part = 1.0
	_girl.global_transform = Transform3D(Basis((a["turn"] as Quaternion).slerp(b["turn"], part)), from.lerp(to, part) + _shift)
	var kind: String = b["craft"]
	here = b["shown"] and kind != "rocket"
	_girl.visible = here
	_girl.speed = lerpf(a["speed"], b["speed"], part)
	_girl.on_floor = b["floor"]
	_girl.swim(b["swim"])
	_girl.sit(b["sit"])
	_girl.on_bike = kind == "bike"
	if b["cheer"] and not a["cheer"] and _girl._cheer <= 0.0:
		_girl.celebrate()
	if int(b["tricks"]) > _tricks and Girl.TRICKS.has(b["trick"]):
		_girl.trick(b["trick"])
	_tricks = int(b["tricks"])
	_girl.gliding = b.get("glide", false)
	var aim: Array = b.get("aim", [0.0, 0.0])
	_girl.raised = float(aim[0])
	_girl.aim_pitch = float(aim[1])
	_girl.roped = b.get("rope", [false])[0]
	if _girl.roped:
		_girl.rope_slope = float(b["rope"][1])
	_dress(b)
	_light.light_energy = LIGHT / space.player.dark
	Wings.pose(_girl, 0.5 + 0.12 * sin(_time * 2.2) if b["floor"] else 0.4 + 0.35 * sin(_time * 7.0))
	if _stone != null:
		_stone.visible = b.get("stone", false) and b["wear"].values().has("jetpack")
	for i in _flames.size():
		_flames[i].visible = b["jet"]
		_flames[i].scale = Vector3(1.0, 0.8 + 0.35 * absf(sin(_time * 31.0 + i * 1.7)), 1.0)
	_name.visible = here and space.player.global_position.distance_to(_girl.global_position) < NEAR + 1.0
	_show_craft(kind, (a["craft_at"] as Transform3D).interpolate_with(b["craft_at"], part) if a["craft"] == kind and part < 1.0 else b["craft_at"], delta)
	_show_rocket(a, b, part, delta)


func _dress(state: Dictionary) -> void:
	var glow: float = state["glow"]
	var who: String = state.get("look", "")
	if _who != who:
		_who = who
		_girl.set_look(Look.unpack(who))
	if _wear != state["wear"]:
		_wear = (state["wear"] as Dictionary).duplicate()
		_girl.set_outfit(_wear)
	if _girl._has_rod != state["rod"]:
		_girl.set_rod(state["rod"])
	if _girl._holding != state["fish"]:
		_girl.hold_rod(state["fish"])
		if state["fish"]:
			_girl.cast()
	_girl.hold_item(state["held"])
	if _girl._glow != glow or _girl._glow_tint != state["tint"]:
		_girl.set_glow(glow, state["tint"])
		_light.visible = glow > 0.5
		_light.light_color = space.player.PURPLE_LIGHT if state["tint"] != Color.WHITE else space.player.GOLD_LIGHT


# ------------------------------------------------------------ what she rides on

func _show_craft(kind: String, at: Transform3D, delta: float) -> void:
	if kind == "rocket":
		kind = ""  # (that one is always there, see _show_rocket)
	if kind != _craft_kind:
		_craft_kind = kind
		if _craft != null:
			_craft.queue_free()
		_craft = _make_craft(kind)
		if _craft != null:
			add_child(_craft)
	if _craft == null:
		return
	_craft.global_transform = at.translated(_shift)
	if kind == "rover":
		_rolled += _fast() * delta / Rover.WHEEL
		for k in 4:
			(_craft.get_node("Wheel%d/Spin" % k) as Node3D).rotation.x = -_rolled
	elif kind == "bike":
		_rolled += _fast() * delta / DirtBike.WHEEL
		for k in 2:
			(_craft.get_node("Wheel%d" % k) as Node3D).rotation.x = -_rolled
	elif kind == "cloud":
		_craft.position += at.basis.y * (sin(_time * 2.0) * 0.03)


## How fast she is moving along, in metres per second.
func _fast() -> float:
	if _seen.size() < 2:
		return 0.0
	var between := float(_seen[1]["time"]) - float(_seen[0]["time"])
	return (_seen[0]["at"] as Vector3).distance_to(_seen[1]["at"]) / maxf(0.01, between)


func _make_craft(kind: String) -> Node3D:
	if kind == "rover":
		return Rover.model()
	if kind == "bike":
		return DirtBike.model(Pal.ROSE, Pal.YELLOW)
	if kind == "cloud":
		var cloud := Node3D.new()
		for k in 7:
			var a := k * TAU / 6.0
			var out := 0.0 if k == 6 else 0.3
			Build.sphere(cloud, 0.24 if k < 6 else 0.34, Mat.pair(Pal.WHITE), Vector3(cos(a) * out, -0.17, sin(a) * out), Vector3(1.0, 0.7, 1.0), 10)
		Build.bake(cloud)
		return cloud
	if kind == "sled":
		for land in space.lands:
			if "sled" in land and land.sled != null:
				return _copy(land.sled._model)
	if kind.begins_with("boat "):
		var boats := get_tree().get_nodes_in_group("boat")  # (in the same order in both copies)
		var number := int(kind.trim_prefix("boat "))
		if number >= 0 and number < boats.size():
			return _copy(boats[number]._hull)
	return null


## Another one that looks the same, only to look at: not solid and not for use.
func _copy(thing: Node3D) -> Node3D:
	var copy: Node3D = thing.duplicate(0)
	for body in copy.find_children("*", "CollisionObject3D", true, false):
		body.free()
	copy.top_level = false
	copy.visible = true
	return copy


func _show_rocket(a: Dictionary, b: Dictionary, part: float, delta: float) -> void:
	var from: Transform3D = a["rocket"]
	var to: Transform3D = b["rocket"]
	var flies: bool = b["flies"]
	var at := to if from.origin.distance_to(to.origin) > LEAP * 3.0 else from.interpolate_with(to, part)
	at = at.translated(_shift)
	var apart: bool = flies or space.rocket.in_flight() or at.origin.distance_to(space.rocket.global_position) > SAME_PLACE
	if _rocket == null:
		if not apart:
			return
		_rocket = space.rocket.picture()
		_flame = _rocket.get_node("Flame")
		add_child(_rocket)
		_dust = MagicDust.new()
		add_child(_dust)
	_rocket.visible = apart
	_rocket.global_transform = at
	var power := lerpf(a["power"], b["power"], part)
	_flame.visible = flies and power > 0.05
	_flame.scale = Vector3(1.0, maxf(0.01, power * (1.0 + 0.15 * sin(_time * 40.0))), 1.0)
	var high: float = space.here.planet.high(at.origin)
	_dust.fly(delta, at, clampf(power, 0.1, 1.0) * smoothstep(space.SPACE_BEGINS, space.SPACE_FULL, high) if flies else 0.0)


# ------------------------------------------------------------ doing things together

func reach_distance(from: Vector3) -> float:
	if not here or _hug_rest > 0.0 or space.player.riding or _girl._sitting or Game.holding_tool():
		return INF
	var away := from.distance_to(_girl.global_position)
	return away + 0.2 if away < REACH else INF


func prompt() -> String:
	return "[E]  Halaa kaveria"


func interact(_who: Node) -> void:
	Twin.tell("hug")
	_hug()


func _hug() -> void:
	_hug_rest = HUG_REST
	var up: Vector3 = Planet.up(space.player.global_position)
	var middle: Vector3 = (space.player.global_position + _girl.global_position) * 0.5 + up * 1.2
	Sfx.play("chime")
	if here:
		space.player.face_toward(_girl.global_position)
	space.player.girl.celebrate()
	_girl.celebrate()
	for k in 3:
		Wildlife.heart(self, middle + space.rig.global_basis.x * (k - 1) * 0.35, up)


## Something the other player did: see tell() in twin.gd.
func _on_told(what: String, data: Variant) -> void:
	if not is_instance_valid(space):
		return
	# (What she shoots is seen from the planet next door, too.)
	var next_door: bool = space.here.neighbour != null and space.lands.find(space.here.neighbour) + 1 == _planet
	if _planet != space.planet_number() and not (what == "shot" and next_door):
		return
	if what == "hug":
		if space.player.riding or space.player.indoors:
			return
		_hug()
	elif what == "shot" and not get_tree().paused and typeof(data) == TYPE_ARRAY and data.size() == 3:
		_girl.shoot()
		space.blaster.their_shot(data[0] + _shift, data[1], str(data[2]))


## True if something flying from `from` to `to` hits her.
func is_hit(from: Vector3, to: Vector3) -> bool:
	if not here:
		return false
	var middle := _girl.global_position + Planet.up(_girl.global_position) * 0.65
	return Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) < HIT


func hop() -> void:
	_girl.celebrate()


## The sign that shows where she is (pointer.gd).
func pointer_info() -> Dictionary:
	if not visible or _seen.is_empty() or not _seen[-1]["shown"] or space.player.indoors:
		return {}
	var at := _girl.global_position
	if space.player.global_position.distance_to(at) < NEAR:
		return {}
	var flies: bool = _seen[-1]["flies"]
	return {"point": at + Planet.up(at) * (5.0 if flies else 1.9), "text": NAME, "color": COLOR, "on_ground": not flies}
