extends Node
## Small pictures of children for the shelves of ui_maker.gd. Each is drawn once, from the real models: the
## child that is being made, only with other hair, other ears, other clothes. A few are made in each frame,
## so that a page opens at once and its pictures pop up one after another.
##
##   var pictures := Pictures.new()        (a node: it must be in the tree)
##   var one := pictures.make("head", Vector2i(200, 200))
##   pictures.ask(one, look)               it is drawn soon: one.drawn
##   ... draw_texture_rect(one.get_texture(), rect, false)
##   pictures.drop(one)

const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")

## What each kind of picture shows: the middle of it (metres right and up), how high it is, how she is turned
## (180: to the one who looks), whether she is only a head, and what it depends on besides its own choice:
## everything else is left out, so that nothing is drawn again for no reason.
const KINDS := {
	"hair": {"at": Vector2(0.0, 0.845), "high": 0.62, "turn": 158.0, "head": true, "needs": ["hair", "hair_color", "skin", "eyes", "brows", "ears", "extra"]},
	"face": {"at": Vector2(0.0, 0.790), "high": 0.420, "turn": 180.0, "head": true, "needs": ["hair", "hair_color", "skin", "eyes", "brows", "ears"]},
	"near": {"at": Vector2(0.0, 0.783), "high": 0.335, "turn": 180.0, "head": true, "needs": ["hair", "hair_color", "skin", "eyes", "brows", "ears", "extra"]},
	"eyes": {"at": Vector2(0.0, 0.797), "high": 0.172, "turn": 180.0, "head": true, "bald": true, "needs": ["skin", "eyes", "brows", "hair_color"]},
	"brows": {"at": Vector2(0.0, 0.846), "high": 0.138, "turn": 180.0, "head": true, "bald": true, "needs": ["skin", "eyes", "brows", "hair_color"]},
	"ears": {"at": Vector2(0.0, 0.925), "high": 0.58, "turn": 172.0, "head": true, "needs": ["hair", "hair_color", "skin", "eyes", "brows", "ears"]},
	"tail": {"at": Vector2(0.045, 0.400), "high": 0.86, "turn": 28.0, "head": false, "needs": ["skin", "tail", "hair_color", "own"]},
	"whole": {"at": Vector2(0.0, 0.590), "high": 1.24, "turn": 166.0, "head": false, "needs": []},
}
## Hair that reaches further than a plain head: its picture shows more.
const ROOMY := {"long": [0.765, 0.80, 150.0], "braids": [0.775, 0.78, 165.0], "braid": [0.755, 0.82, 128.0], "ponytail": [0.835, 0.68, 122.0], "side_tail": [0.825, 0.66, 196.0],
	"bunches": [0.835, 0.64, 162.0], "buns": [0.845, 0.62, 165.0], "puffs": [0.865, 0.66, 165.0], "afro": [0.860, 0.70, 162.0], "lion": [0.840, 0.68, 162.0], "topknot": [0.900, 0.68, 158.0]}
## The camera is far away, so that nothing is distorted.
const AWAY := 6.0

var _air := Environment.new()
var _queue: Array[Picture] = []


class Picture extends SubViewport:
	## It has been drawn (again).
	signal drawn

	var kind := ""
	var wanted := {}
	var shown := {}
	var girl: Girl
	var camera: Camera3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color("8a80b4")
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = Color.BLACK


func make(kind: String, dots: Vector2i) -> Picture:
	var one := Picture.new()
	one.kind = kind
	one.own_world_3d = true
	one.transparent_bg = true
	one.msaa_3d = Viewport.MSAA_4X
	one.size = dots.clampi(16, 640)
	one.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(one)
	one.camera = Camera3D.new()
	one.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	one.camera.far = 20.0
	one.camera.environment = _air
	one.add_child(one.camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, -26.0, 0.0)
	# (Not quite white: in the browser a white lamp from afar must cast shadows, see cel.gdshaderinc.)
	sun.light_color = Color(1.0, 0.995, 0.985)
	one.add_child(sun)
	return one


## The child of this look is wanted in the picture. Nothing happens if it would be the same picture.
func ask(one: Picture, look: Dictionary) -> void:
	var needs: Array = KINDS[one.kind]["needs"]
	var plain := look.duplicate()
	if not needs.is_empty():
		var usual := Look.of({"kind": look["kind"]})
		for part: String in plain:
			if part != "kind" and not needs.has(part):
				plain[part] = usual[part]
	if plain == one.wanted:
		return
	one.wanted = plain
	if not _queue.has(one):
		_queue.append(one)


func drop(one: Picture) -> void:
	_queue.erase(one)
	one.queue_free()


func waiting() -> int:
	return _queue.size()


func _process(_delta: float) -> void:
	# (About this many milliseconds in each frame, but always one.)
	var until := Time.get_ticks_usec() + (5000 if not Controls.light else 7000)
	while not _queue.is_empty():
		_draw(_queue.pop_front())
		if Time.get_ticks_usec() > until:
			break


func _draw(one: Picture) -> void:
	var how: Dictionary = KINDS[one.kind]
	one.shown = one.wanted
	if one.girl == null:
		one.girl = Girl.new()
		one.girl.only_head = how["head"]
		one.girl.only_rod = ""
		one.girl.on_floor = true
		one.girl.look = one.wanted
		one.add_child(one.girl)
		if not how["head"]:
			one.girl.set_outfit({})
	else:
		one.girl.set_look(one.wanted)
	if how.get("bald", false):
		one.girl.show_hair(false)
	var middle: Vector2 = how["at"]
	var high: float = how["high"]
	var turn: float = how["turn"]
	if one.kind == "hair" and ROOMY.has(one.wanted["hair"]):
		var roomy: Array = ROOMY[one.wanted["hair"]]
		middle.y = roomy[0]
		high = roomy[1]
		turn = roomy[2]
	one.girl.rotation_degrees.y = turn
	one.girl.process_mode = Node.PROCESS_MODE_DISABLED
	if not how["head"]:
		# Her hair, her skirt and her hands find their places.
		for k in 8:
			one.girl._process(0.09)
	one.camera.position = Vector3(middle.x, middle.y, AWAY)
	one.camera.size = high
	one.render_target_update_mode = SubViewport.UPDATE_ONCE
	one.drawn.emit()
