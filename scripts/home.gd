extends Node3D
## Her home from the inside: seven rooms and a tower, which she walks through without any
## loading. Every planet has the same house (house.gd), and every door leads here. The rooms are
## in scripts/home/: plan.gd has the map of them, room.gd what they are all made with.
##
## The rooms are not inside the house you see: they float far above it, so they can be roomy.
## While she is there, player.indoors is true.
##
## What is seen. A wall can only be seen from inside its room, so the camera may stand behind it
## and look in. Of the other rooms those are drawn that show through a doorway (_look_about());
## the one the camera is in, when she is not there, melts away unless she is seen through its
## doorway. Nothing here is drawn or run while she is outside.
##
## Light. At home it is always warm: the sun comes in through the windows of the front and the
## left side, whatever the planet, and at night the lamps are enough (_shine()).
##
## space.gd makes this and sets `space`.

const Pal := preload("res://scripts/pal.gd")
const Plan := preload("res://scripts/home/plan.gd")
const Room := preload("res://scripts/home/room.gd")
const Outside := preload("res://scripts/home/outside.gd")
const DARK := preload("res://shaders/home_dark.gdshader")

## Where the rooms are: this far from the middle of the planet she is on, straight above the
## house. So far that "up" is the same in all of them, and nothing else ever comes there.
const ROOM_HEIGHT := 1200.0
const FADE := 0.25
## What she sees first when she comes in: these rooms must be ready then.
const HALL := ["tupa", "vaatehuone"]
## Where she stands when she comes in, and which way the front door is from there.
const COME_IN := Vector3(1.0, 0.05, -2.35)
const FRONT_DOOR := Vector3(1.0, 0.0, -3.45)
## How far behind her the camera is at home at first, and at most; and how far outside the
## walls it may go (it comes closer to her then, but never closer than LEAST).
const NEAR := 3.5
const FAR := 4.6
const OUTSIDE := 1.5
const LEAST := 2.7
## At home the camera does not go under the floor.
const HIGHEST_PITCH := deg_to_rad(7.0)
## Which way the sun is, seen from the rooms: from the front left.
const SUN := Vector3(-0.52, 0.60, -0.61)
## While she is at home the sun is on this layer, which the mirrors do not see.
const SUN_LAYER := 1 << 17
## The rooms are built a little at a time, this many seconds after the game has started (or at
## once when she comes home), with so much work in each frame, in milliseconds.
const BEGIN_AFTER := 7.0
const WORK := 3.5

## Set by space.gd before this is added to it.
var space

## The rooms by their names on the plan.
var rooms := {}
## The room she is in now, when she is at home.
var now := "tupa"
var outside := Outside.new()
## The material of what is outside the rooms.
var darkness := ShaderMaterial.new()
## 1 by day and 0 at night on the planet outside.
var day := 1.0

## Rooms that are drawn although she does not see them from where she is: when she is shown
## from a place of its own (rig.show_from), these are the rooms that place looks into.
var also_seen := []

## How dark a lamp of hers wants the rooms, 0 to 1 (a mirror ball, a star lamp): told anew in every frame.
var dim := 0.0
var _dimmed := 0.0

var _room: Node3D  # all the rooms hang from this
var _furniture := {}  # item id -> its place in the rooms
var _fish_wall: Node3D      # one plaque for each kind of fish she has caught (kokoelmahuone.gd)
var _fade: ColorRect
var _busy := false
var _picturing := false  # just now the planet is drawn for the windows
var _first := []  # rooms that are wanted at once
var _building := false
var _slice := 0
var _age := 0.0
var _far_outside := 4.8  # how far the camera was from her outdoors
var _near_inside := NEAR  # how far she wants it at home
var _given := 0.0  # how far it was told to be the last time
var _eye := Transform3D.IDENTITY
var _half_view := Vector2.ONE
var _found := {}
var _peeped := 0
var _outdoors := {}


func _ready() -> void:
	darkness.shader = DARK
	_room = Node3D.new()
	_room.name = "Rooms"
	add_child(_room)
	add_child(outside)
	for id: String in Plan.ROOMS:
		var room: Room = load(Plan.ROOMS[id]).new()
		room.home = self
		room.id = id
		room.name = id.capitalize()
		room.ground = Plan.FLOORS[id]
		rooms[id] = room
		_room.add_child(room)
	for id: String in rooms:
		rooms[id].lay_out(Plan.DOORS)
		rooms[id].come(false)
	_build_dark()
	_room.visible = false  # it floats out in space, where the rocket flies
	_room.process_mode = Node.PROCESS_MODE_DISABLED

	var screen := CanvasLayer.new()
	screen.layer = 9  # under the messages and the pause menu (hud.gd is on 10)
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_fade = ColorRect.new()
	_fade.color = Pal.LEMON
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.size = Vector2(4000.0, 3000.0)
	screen.add_child(_fade)


## Which way is up in the rooms.
func up() -> Vector3:
	return _room.global_basis.y


## Puts the rooms above the house on the planet she is on now.
func settle() -> void:
	var house: Node3D = space.here.house
	var up: Vector3 = space.here.planet.up_at(house.global_position)
	_room.global_transform = Transform3D(house.global_basis.orthonormalized(), house.global_position + up * (ROOM_HEIGHT - space.here.planet.ground_radius))


## Takes her inside (true) or back outside (false), with a short fade.
func go(inside: bool) -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("open")
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, FADE)
	await tween.finished
	if inside and not space.player.riding:
		_take_pictures()
		_build_rooms(HALL)
		while HALL.any(func(id: String) -> bool: return not rooms[id].done):
			await get_tree().process_frame
		await get_tree().process_frame
	_move(inside)
	await get_tree().process_frame
	tween = create_tween()
	tween.tween_property(_fade, "modulate:a", 0.0, FADE)
	await tween.finished
	_busy = false


## Two or three cats come to see her, each time others and in other rooms.
func _invite() -> void:
	var where := rooms.keys()
	where.erase("portaat")
	where.shuffle()
	for k in where.size():
		rooms[where[k]].invite(k < 3)


func _move(inside: bool) -> void:
	if inside:
		_invite()
	var player: CharacterBody3D = space.player
	if player.riding:
		return  # she climbed into the rocket while the door was opening
	if inside:
		if not rooms["tupa"].done:
			_build_rooms(HALL)
			_take_pictures()
		if not player.indoors:
			_far_outside = space.rig.distance
		player.indoors = true
		player.global_transform = _room.global_transform * Transform3D(Basis(Vector3.UP, PI), COME_IN)
		player.facing = _room.global_basis.z
		player.velocity = Vector3.ZERO
		now = "tupa"
		_dress_world(true)
		space.rig.pitch = deg_to_rad(-15.0)
		_given = _near_inside
		space.rig.set_distance(_near_inside)
		space.rig.snap_to(player)
		_look_about(0.0, true)
	else:
		_leave()
		player.place(space.here.house.way_out(), space.here.house.view_out())


## She is not at home any more, however that happened.
func _leave() -> void:
	space.player.indoors = false
	Sfx.music.give_back()
	space.rig.set_distance(_far_outside)
	_dress_world(false)
	for id: String in rooms:
		rooms[id].come(false)


## While she is at home the camera sees no further than the darkness round the rooms: nothing
## of the planet is drawn.
func _dress_world(inside: bool) -> void:
	_room.visible = inside
	_room.process_mode = Node.PROCESS_MODE_INHERIT if inside else Node.PROCESS_MODE_DISABLED
	space._sky_dome.visible = not inside or _picturing
	space._motes.visible = not inside
	var sun: DirectionalLight3D = space._sun
	var moon: DirectionalLight3D = space._moon
	# (The walls keep the sun out nearly everywhere: mirrors do without it, and without its shadows.)
	sun.layers = SUN_LAYER if inside else 1
	if inside and _outdoors.is_empty():
		_outdoors = {"split": sun.directional_shadow_mode, "far": space.rig.camera.far, "sun": sun.light_energy, "shadows": sun.directional_shadow_max_distance, "moon": moon.light_energy, "moon_color": moon.light_color}
		space.rig.camera.far = 140.0
		sun.directional_shadow_max_distance = 18.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	elif not inside and not _outdoors.is_empty():
		space.rig.camera.far = _outdoors["far"]
		sun.light_energy = _outdoors["sun"]
		sun.directional_shadow_max_distance = _outdoors["shadows"]
		sun.directional_shadow_mode = _outdoors["split"]
		moon.light_energy = _outdoors["moon"]
		moon.light_color = _outdoors["moon_color"]
		_outdoors.clear()


## The view from the windows. (The house itself would be in the way.)
func _take_pictures() -> void:
	var house: Node3D = space.here.house
	house.visible = false
	_picturing = true
	outside.take(house.global_transform.orthonormalized())
	await get_tree().process_frame
	await get_tree().process_frame
	_picturing = false
	house.visible = true
	space._sky_dome.visible = not space.player.indoors


## The view closes for a moment, like an eye, and `then` happens in the dark.
func blink(then: Callable) -> void:
	_fade.color = Color("1c2140")
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.22)
	tween.tween_callback(then)
	tween.tween_interval(0.10)
	tween.tween_property(_fade, "modulate:a", 0.0, 0.30)
	tween.tween_callback(func() -> void: _fade.color = Pal.LEMON)


## Night falls, the game is saved, and it is morning. (She lies in her bed: see makuuhuone.gd.)
func sleep() -> void:
	if _busy:
		return
	_busy = true
	var saved := Game.save_game()
	_fade.color = Color("1c2140")
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 1.1)
	tween.tween_callback(func() -> void:
		if saved:
			Game.toast.emit("Hyvää yötä! Peli on tallennettu."))
	tween.tween_interval(1.3)
	tween.tween_property(_fade, "color", Color("ffd88f"), 0.7)
	tween.tween_property(_fade, "modulate:a", 0.0, 1.0)
	await tween.finished
	Sfx.play("sparkle", -8.0)
	_fade.color = Pal.LEMON
	_busy = false


# ------------------------------------------------------------ building the rooms

## Builds the rooms one after another, a little in each frame: those in `first` at once.
func _build_rooms(first := []) -> void:
	_first = first
	if _building:
		return
	_building = true
	_slice = Time.get_ticks_usec()
	while true:
		var next := ""
		for id: String in _first + rooms.keys():
			if not rooms[id].done:
				next = id
				break
		if next == "":
			break
		var began := Time.get_ticks_usec()
		await rooms[next].build()
		if Controls.testing:
			print("home: %s built in %.0f ms, %d triangles" % [next, (Time.get_ticks_usec() - began) / 1000.0, rooms[next].paint.triangles()])
	_building = false


## Rooms call this between the things they build: when enough has been done in this frame, the
## rest waits for the next one. (Not when she is waiting behind the door.)
func breathe() -> void:
	if _first.any(func(id: String) -> bool: return not rooms[id].done) or Time.get_ticks_usec() - _slice < WORK * 1000.0:
		return
	await get_tree().process_frame
	_slice = Time.get_ticks_usec()


func _build_dark() -> void:
	var ball := SphereMesh.new()
	ball.radius = 60.0
	ball.height = 120.0
	ball.radial_segments = 24
	ball.rings = 12
	ball.flip_faces = true
	var far := MeshInstance3D.new()
	far.mesh = ball
	far.material_override = darkness
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(far)


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if not space.player.indoors:
		_age += delta
		if _age > BEGIN_AFTER and not Controls.testing:
			_age = -INF
			_build_rooms()
		return
	var at: Vector3 = _room.global_transform.affine_inverse() * space.player.global_position
	if at.length() > 40.0:
		_leave()  # something has taken her away
		return
	if _picturing:
		space._sky_dome.global_position = space.here.house.global_position
	else:
		_shine(delta)
	_look_about(delta)


func _physics_process(_delta: float) -> void:
	if not space.player.indoors:
		return
	var rig: Node3D = space.rig
	if rig.aim <= 0.0:
		rig.pitch = minf(rig.pitch, HIGHEST_PITCH)
	if rig.distance != _given:
		_near_inside = clampf(rig.distance, rig.MIN_DISTANCE, FAR)  # she turned the wheel
	if now == "portaat" and rig.aim <= 0.0:
		_under_ceiling(rig)
	# The camera may go through the walls, but not far: there would be much darkness round her.
	var her: Vector3 = _room.global_transform.affine_inverse() * space.player.global_position
	var way: Vector3 = _room.global_basis.inverse() * rig.global_basis.z
	var to_wall := INF
	for i in rooms[now].walls.size():
		var inward: Vector3 = rooms[now].walls[i]["frame"].basis.z
		var speed := -way.dot(inward) * cos(rig.pitch)
		if speed > 0.05:
			to_wall = minf(to_wall, maxf(-rooms[now].behind(i, her), 0.0) / speed)
	_given = clampf(to_wall + OUTSIDE, minf(LEAST, _near_inside), _near_inside)
	rig.distance = _given


## On the stairs of the tower the camera stays under the ceiling as long as her head is there: over it there
## is only the dark between the storeys.
func _under_ceiling(rig: Node3D) -> void:
	var up: float = (_room.global_transform.affine_inverse() * space.player.global_position).y - Plan.FLOORS["portaat"]
	if up < 2.75:
		rig.pitch = maxf(rig.pitch, -asin(clampf((3.45 - up - 0.95) / rig.distance, -0.1, 1.0)))


## The light at home. (This comes after space.gd has set the light of the planet.)
func _shine(delta: float) -> void:
	_dimmed = move_toward(_dimmed, dim, delta * 1.2)
	dim = 0.0
	day = get_meta("day", space.here.day)  # (a picture may ask for another time of day)
	var toward := (_room.global_basis * SUN).normalized()
	var up := _room.global_basis.y
	space._sun.global_basis = Basis.looking_at(-toward, up)
	space._sun.light_energy = lerpf(0.34, 1.12, smoothstep(0.15, 0.85, day)) * (1.0 - 0.75 * _dimmed)
	space._moon.global_basis = Basis.looking_at(-(_room.global_basis * Vector3(0.55, 0.7, 0.42)).normalized(), up)
	space._moon.light_color = Color(1.0, 0.93, 0.8)
	space._moon.light_energy = 0.42
	var tint := Vector3(1.0, 0.9, 0.79).lerp(Vector3(1.0, 0.985, 0.95), clampf(day * 2.0 - 1.0, 0.0, 1.0))
	if day < 0.5:
		tint = Vector3(0.78, 0.66, 0.68).lerp(Vector3(1.0, 0.9, 0.79), day * 2.0)
	tint = tint.lerp(Vector3(0.44, 0.42, 0.62), _dimmed)
	RenderingServer.global_shader_parameter_set(&"world_tint", tint)


# ------------------------------------------------------------ what is seen

## The room a place (measured as on the plan) is in.
func room_at(at: Vector3) -> String:
	var best := now
	var nearest := INF
	for id: String in rooms:
		if id == "tornihuone" and at.y < Plan.FLOORS[id] - 0.8:
			continue
		if id == "portaat" and at.y > Plan.FLOORS["tornihuone"] - 0.75:
			continue
		var off := -INF
		for i in rooms[id].walls.size():
			off = maxf(off, rooms[id].behind(i, at))
		if off < nearest - 0.001:
			nearest = off
			best = id
	return best


## Decides which rooms are drawn, and which walls have nothing on them just now.
func _look_about(delta: float, at_once := false) -> void:
	var to_rooms := _room.global_transform.affine_inverse()
	var her: Vector3 = to_rooms * space.player.global_position
	now = room_at(her)
	var camera: Camera3D = space.rig.camera
	_eye = to_rooms * camera.global_transform
	var screen := camera.get_viewport().get_visible_rect().size
	var tall := tan(deg_to_rad(camera.fov) * 0.5)
	_half_view = Vector2(tall * screen.x / maxf(screen.y, 1.0), tall)
	_found.clear()
	for id: String in also_seen + rooms[now].looks_into():
		if not rooms[id].is_inside(_eye.origin, 0.4):
			_visit(id, Rect2(-1.0, -1.0, 2.0, 2.0), her, 1)
	_visit(now, Rect2(-1.0, -1.0, 2.0, 2.0), her, 0)
	for id: String in rooms:
		var room: Room = rooms[id]
		if _found.has(id) and room.done:
			if not room.seen:
				room.come(true)
				room.melt(9.0, 0.0)
			# (At the top of the stairs the camera looks into the tower room from behind its wall.)
			room.plug(id != now and not (id == "tornihuone" and now == "portaat" and _eye.origin.y > Plan.FLOORS[id] - 0.1), _found)
			if id != now:
				room.close_sides(_eye.origin, false)
			_clear_walls(room, id == now and not at_once)
			if id == now or room.hides_her:
				var feet: Vector3 = space.player.global_position
				room.look_past(camera.global_position, feet + space.player.global_basis.y * 0.2, feet + space.player.global_basis.y * 0.85)
			room.melt(delta, 0.0 if at_once else move_toward(room.washed, 0.0, delta / Room.MELT))
		elif room.seen:
			# The camera is in there and she is not: it melts away. Any other is just out of sight.
			if not at_once and room.is_inside(_eye.origin, 0.4) and room.washed < 1.0:
				room.melt(delta, move_toward(room.washed, 1.0, delta / Room.MELT))
			else:
				room.come(false)
	# What stands in the next rooms but not behind their doorways need not be drawn: one room in each frame.
	_peeped = (_peeped + 1) % rooms.size()
	for k in (range(rooms.size()) if at_once else [_peeped]):
		var peeped: Room = rooms.values()[k]
		if peeped.seen and peeped.done:
			var whole: bool = peeped.id == now or peeped.id in also_seen or peeped.is_inside(_eye.origin, 0.4)
			peeped.peep(_room.global_transform * _eye, _half_view, Rect2() if whole else (_found.get(peeped.id, Rect2()) as Rect2).grow(0.16))


## `id` is seen in the part `through` of the picture: so are the rooms behind its doorways there.
func _visit(id: String, through: Rect2, her: Vector3, deep: int) -> void:
	if _found.has(id) and (_found[id] as Rect2).encloses(through):
		return
	_found[id] = through if not _found.has(id) else (_found[id] as Rect2).merge(through)
	if deep > 4:
		return
	for door: Dictionary in Plan.DOORS:
		if door["from"] != id and door["to"] != id:
			continue
		var other: String = door["to"] if door["from"] == id else door["from"]
		var way := Vector3(door["way"].x, 0.0, door["way"].y) * (1.0 if door["from"] == id else -1.0)
		var middle := Vector3(door["at"].x, 0.0, door["at"].y)
		var camera_there: bool = rooms[other].is_inside(_eye.origin)
		if (_eye.origin - middle).dot(way) < -0.05 and not camera_there:
			var part := _on_screen(door, middle, way).intersection(through)
			if part.size.x > 0.0 and part.size.y > 0.0:
				_visit(other, part, her, deep + 1)
		elif deep == 0 and not door.has("low") and _through(door, middle, way, her, rooms[other].seen and rooms[other].washed < 1.0):
			_visit(other, through, her, deep + 1)
	if id == "portaat" and (_eye.origin.y < Plan.FLOORS["tornihuone"] - 0.1 or her.y > Plan.FLOORS["tornihuone"] - 1.5):
		_visit("tornihuone", through, her, deep + 1)
	elif id == "tornihuone":
		_visit("portaat", through, her, deep + 1)


## The part of the picture a doorway takes, from -1 to 1 both ways. Empty when it is behind the camera.
func _on_screen(door: Dictionary, middle: Vector3, way: Vector3) -> Rect2:
	var side := way.cross(Vector3.UP) * (float(door["wide"]) * 0.5 + 0.05)
	var low := float(door.get("low", -0.35))
	var out := Rect2()
	var first := true
	var behind := 0
	for off: float in [-0.3, 0.3]:
		for corner: Vector3 in [side + Vector3.UP * low, -side + Vector3.UP * low, side + Vector3.UP * float(door["top"]), -side + Vector3.UP * float(door["top"])]:
			var p := (middle + way * off + corner) * _eye
			if p.z > -0.15:
				behind += 1
				continue
			var at := Vector2(p.x / -p.z / _half_view.x, p.y / -p.z / _half_view.y)
			if first:
				out = Rect2(at, Vector2.ZERO)
				first = false
			else:
				out = out.expand(at)
	if behind == 8:
		return Rect2()
	return Rect2(-1.0, -1.0, 2.0, 2.0) if behind > 0 else out


## Is she seen from the camera through this doorway? (`already`: she was a moment ago.)
func _through(door: Dictionary, middle: Vector3, way: Vector3, her: Vector3, already: bool) -> bool:
	var side := way.cross(Vector3.UP)
	var room := float(door["wide"]) * 0.5 + (-0.12 if already else -0.3)
	for up: float in [0.45, 0.95]:
		var to := her + Vector3.UP * up
		for off: float in [-float(door["deep"]) * 0.5, float(door["deep"]) * 0.5]:
			var from_eye := (_eye.origin - middle).dot(way) - off
			var from_her := (to - middle).dot(way) - off
			if from_eye * from_her >= 0.0:
				continue
			var cross := _eye.origin.lerp(to, from_eye / (from_eye - from_her))
			if absf((cross - middle).dot(side)) > room or cross.y > float(door["top"]) - 0.1:
				return false
	return true


## What stands against a wall is gone while the camera is behind that wall, or nearly.
func _clear_walls(room: Room, softly: bool) -> void:
	var eye := _eye.origin
	var ahead := -_eye.basis.z
	for i in room.walls.size():
		var inward: Vector3 = room.walls[i]["frame"].basis.z
		var near := lerpf(0.1, 0.85, clampf(ahead.dot(inward) * 1.3, 0.0, 1.0)) + (0.1 if room.is_gone(i) else 0.0)
		for bulge: Vector4 in room.bulges:
			# Where a chimney comes out of the wall the camera must not be in that either.
			var there: Vector3 = room.walls[i]["frame"].affine_inverse() * eye
			if int(bulge.x) == i and absf(there.x - bulge.y) < bulge.z + (0.15 if room.is_gone(i) else 0.05):
				near = maxf(near, bulge.w + (0.2 if room.is_gone(i) else 0.1))
		room.want_gone(i, room.behind(i, eye) > -near, not softly)
	for k in room.doorways.size():
		room.want_gone(Room.DOORWAYS + k, _stands_out(room.doorways[k]), not softly)
	if room.id == now:
		room.close_sides(eye, not rooms.values().any(func(other: Room) -> bool: return other != room and _found.has(other.id) and other.is_inside(eye)))
	room.want_gone(Room.CEILING, eye.y - room.ground > room.ceiling_at(eye.x, eye.z) - (0.95 if room.is_gone(Room.CEILING) else 0.8), not softly)


## Would the inside of this doorway stand out of the wall toward the camera? That is when the camera
## has gone behind that wall of the room she is in, and she is not seen through the doorway.
func _stands_out(door: Dictionary) -> bool:
	if door["from"] != now and door["to"] != now:
		return not (_found.has(door["from"]) and _found.has(door["to"]))
	var other: String = door["to"] if door["from"] == now else door["from"]
	var way := Vector3(door["way"].x, 0.0, door["way"].y) * (1.0 if door["from"] == now else -1.0)
	var past := (_eye.origin - Vector3(door["at"].x, 0.0, door["at"].y)).dot(way) + float(door["deep"]) * 0.5
	return past > 0.0 and not _found.has(other)
