extends Label3D
## A number that hops up over something and is gone by itself.
##
##   ScorePop.show_at(world, point, "7")

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")


static func show_at(near: Node, point: Vector3, words: String, size := 1.0, seconds := 1.1) -> void:
	var one: Label3D = load("res://scripts/games/score_pop.gd").new()
	one.text = words
	one.font = Style.NAME
	one.font_size = 96
	one.outline_size = 34
	one.pixel_size = 0.0030 * size
	one.modulate = Pal.COFFEE
	one.outline_modulate = Pal.LEMON
	one.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	one.no_depth_test = true
	one.render_priority = 4
	one.outline_render_priority = 3
	near.add_child(one)
	one.global_position = point
	one.scale = Vector3.ONE * 0.3
	var up := point.normalized()
	var way := one.create_tween().set_parallel()
	way.tween_property(one, "global_position", point + up * 0.34 * size, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.tween_property(one, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.chain().tween_interval(seconds)
	way.chain().tween_property(one, "scale", Vector3.ONE * 0.05, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	way.chain().tween_callback(one.queue_free)
