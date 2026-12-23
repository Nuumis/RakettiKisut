extends RefCounted
## The good things to eat (treats.gd): they share one place in the action bar, she
## eats them with real bites, and the button of the lures shows the others.

const TRY := ["bun", "apple", "juice"]


func run(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var hud = tree.root.find_child("Hud", true, false)
	var player = space.player
	for id in Game.Items.Treats.TREATS:
		Game.counts.erase(id)
	var before: int = Game.bar_items().size()
	Game.add("apple", 2)
	Game.add("bun", 2)
	Game.add("juice")
	Game.add("egg", 3)
	dev._check(Game.bar_items().size() == before + 1, "all treats share one place in the action bar (%d and %d)" % [before, Game.bar_items().size()])
	dev._check(Game.treat_now() == "apple", "the first one stays there when she gets others (%s)" % Game.treat_now())
	Game.set_treat("bun")
	dev._check(Game.bar_selected() == "bun", "she can take another one in her hand (%s)" % Game.bar_selected())
	await _press(tree, "eat")
	dev._check(Game.count("bun") == 1, "△ eats it (%d left)" % Game.count("bun"))
	dev._check(player.get_node_or_null(^"Eating") != null, "and it is seen")
	for i in 200:
		await tree.physics_frame
	dev._check(player.get_node_or_null(^"Eating") == null and not player.girl._posture.is_valid(), "and then it is gone and her hands are free")
	await _press(tree, "lures")
	dev._check(hud._page != null, "the button of the lures shows what else she has")
	if hud._page != null:
		for tile in hud._page.tiles:
			if tile.kind == "juice":
				tile.pressed.emit()
	for i in 10:
		await tree.process_frame
	dev._check(hud._page == null and Game.bar_selected() == "juice", "and she takes it from there (%s)" % Game.bar_selected())
	await _press(tree, "eat")
	dev._check(Game.count("juice") == 0 and Game.bar_selected() in ["apple", "bun"], "after the last one the next is there (%s)" % Game.bar_selected())
	for id in Game.Items.Treats.TREATS:
		var item: Dictionary = Game.Items.Treats.TREATS[id]
		if not item.has("name") or not item.has("desc") or not item.get("stack", false):
			dev._check(false, "%s has a name and a line about it" % id)
	for i in 200:
		await tree.physics_frame


func _press(tree: SceneTree, action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		for i in 3:
			await tree.physics_frame
			await tree.process_frame


## For pictures: stage=evaat:bun puts a bite on its way, stage=evaat:page the page.
func stage(dev: Node, space: Node, word: String) -> void:
	for id in ["bun", "cinnamon_bun", "apple", "juice", "strawberry_cake", "ice_cream", "cookie", "carrot", "honey"]:
		Game.add(id, 2)
	if word == "page":
		Game.set_treat("apple")
		dev.get_tree().root.find_child("Hud", true, false).open_page("res://scripts/ui_treats.gd")
		await dev.get_tree().create_timer(0.5).timeout
		return
	if word == "bag":
		Game.set_treat("cookie")
		await dev.get_tree().create_timer(0.5).timeout
		return
	Game.set_treat(word)
	Game.consume(word)
	load("res://scripts/eating.gd").start(space.player, word)
