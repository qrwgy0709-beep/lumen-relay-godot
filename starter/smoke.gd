extends SceneTree
## The starter must be interactive even before TODO A and TODO B are solved.


func click_at(pos: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		root.push_input(event, true)


func reset_level() -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_R
		event.pressed = down
		root.push_input(event, true)


func _initialize() -> void:
	create_timer(10).timeout.connect(func(): quit(2))
	var entry: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if entry.is_empty() or not ResourceLoader.exists(entry, "PackedScene"):
		printerr("FAIL missing project entry scene")
		quit(1)
		return
	var scene := load(entry) as PackedScene
	if scene == null or scene.resource_path != "res://main.tscn":
		printerr("FAIL expected main.tscn as project entry scene")
		quit(1)
		return
	var game = scene.instantiate()
	root.add_child(game)
	await process_frame
	for n in 3:
		game.start(n)
		var initial: int = [3, 40, 249][n]
		var first: int = [15, 22, 0][n]
		click_at(game.center(first))
		if game.bits != (initial ^ 1) or game.moves != 1 or game.history.size() != 1:
			printerr("FAIL starter flip L", n + 1)
			quit(1)
			return
		reset_level()
		if game.bits != initial or game.moves != 0 or not game.history.is_empty() or game.won or game.path.size() < 2:
			printerr("FAIL starter reset L", n + 1)
			quit(1)
			return
		print("starter L", n + 1, " click + reset OK")
	print("PASS starter input and reset (not a solution test)")
	quit(0)
