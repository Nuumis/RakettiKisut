extends Node
## Small pictures of the guests for the album, each drawn once from the real animal or cat.
##
##   var stickers := Stickers.new()      (a node: it must be in the tree)
##   stickers.of("duck")                 a Texture2D, or null: not yet; `drawn` tells when there is a new one

signal drawn(id: String)

const Guest := preload("res://scripts/picnic/guest.gd")
const Girl := preload("res://scripts/girl.gd")

const DOTS := 200
const SETTLES := 0.55

static var _done := {}

var _queue: Array[String] = []
var _room: SubViewport
var _lens: Camera3D
var _guest: Node3D
var _time := 0.0


func of(id: String) -> Texture2D:
	if _done.has(id):
		return _done[id]
	if not id in _queue and DisplayServer.get_name() != "headless":
		_queue.append(id)
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_room = SubViewport.new()
	_room.size = Vector2i(DOTS, DOTS)
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.msaa_3d = Viewport.MSAA_4X
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	_room.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 158.0, 0.0)
	_room.add_child(sun)
	_lens = Camera3D.new()
	_lens.fov = 20.0
	_room.add_child(_lens)
	add_child(_room)


func _process(delta: float) -> void:
	if _guest == null:
		if _queue.is_empty():
			return
		_guest = Guest.new(_queue[0])
		_room.add_child(_guest)
		_guest.set_process(false)
		for shine: Node in _guest.find_children("*", "MeshInstance3D", true, false):
			if shine.has_meta("keep") and (shine as MeshInstance3D).mesh is QuadMesh:
				(shine as Node3D).visible = false  # (the glow round an antler is a dark square on an empty sky)
		_guest.position = Vector3(0.0, 0.0, 0.0)
		if _guest.is_cat:
			_guest.body.always = true
			_guest.body.sitting = true
			_guest.body.rest = "sit"
		else:
			_guest.body.mood = "alert"
		_guest.body.watching = true
		_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_time = 0.0
	_time += delta
	# It is turned a little to one side, and looks at whoever looks at it.
	var tall: float = _guest.top()
	var middle := Vector3(0.0, tall * 0.47, 0.0)
	var away := maxf(tall, 0.42) * 4.3
	_lens.look_at_from_position(middle + Vector3(-0.55, 0.16, -0.85).normalized() * away, middle)
	_guest.body.watch_point = _lens.global_position
	if _time < SETTLES:
		return
	var image := _room.get_texture().get_image()
	if image != null and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		# (Only as much of it as there is.)
		var used := image.get_used_rect()
		if used.size.x > 8:
			var side := mini(maxi(used.size.x, used.size.y) + 8, DOTS)
			var at := Vector2i(clampi(used.get_center().x - side / 2, 0, DOTS - side), clampi(used.get_center().y - side / 2, 0, DOTS - side))
			image = image.get_region(Rect2i(at, Vector2i(side, side)))
		image.generate_mipmaps()
		_done[_queue[0]] = ImageTexture.create_from_image(image)
	var id: String = _queue.pop_front()
	_guest.queue_free()
	_guest = null
	if _queue.is_empty():
		_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	drawn.emit(id)
