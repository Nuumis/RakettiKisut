extends Node3D
## A named cat that sits in one place, turns to watch her, and has something
## to say when she presses □. A "!" or "?" floats above it when the story
## needs it. Set `cat_name`, `coat`, `talk` and `player` before adding it.
##
## It can be some other animal too: set `model` to it (critter.gd), how high its
## name floats and the sound it makes.

const Pal := preload("res://scripts/pal.gd")
const Planet := preload("res://scripts/planet.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
var cat_name := ""
var coat := {}
var talk: Callable
var player: Node3D
var model: Node3D
var name_height := 0.85
var voice := "meow"
## False while it cannot be talked to (it is walking about, say).
var listening := true
var _model: Node3D
var _mark: Label3D
var _time := 0.0

func _ready() -> void:
	add_to_group("interactable")
	if model != null:
		_model = model
		add_child(_model)
	else:
		_model = WalkingCat.new()
		for part in coat:
			_model.set(part, coat[part])
		add_child(_model)
		_model.set("sitting", true)
	var label := Label3D.new()
	label.text = cat_name
	label.font_size = 48
	label.pixel_size = 0.006
	label.modulate = Pal.COFFEE
	label.outline_size = 12
	label.outline_modulate = Pal.LEMON
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0, name_height, 0.0)
	add_child(label)
	_mark = Label3D.new()
	_mark.font_size = 120
	_mark.pixel_size = 0.008
	_mark.modulate = Pal.SCARLET
	_mark.outline_size = 28
	_mark.outline_modulate = Pal.LEMON
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.position = Vector3(0.0, name_height + 0.5, 0.0)
	add_child(_mark)

func set_mark(text: String) -> void:
	_mark.text = text
	_mark.visible = text != ""

func _process(delta: float) -> void:
	_time += delta
	_mark.position.y = name_height + 0.5 + sin(_time * 3.0) * 0.06
	if player != null:
		var near := global_position.distance_to(player.global_position) < 6.0
		_model.set("watching", near)
		_model.set("watch_point", player.global_position + Planet.up(player.global_position) * 0.8)

func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_position) - 0.3 if listening else INF

func prompt() -> String:
	return "[E]  Juttele (%s)" % cat_name

func interact(_who: Node) -> void:
	Sfx.play(voice, 0.0, randf_range(0.95, 1.2))
	talk.call()
