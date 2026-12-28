extends SceneTree
## Optional rendered playthrough. No OS-level input, no file writes.
var game
var failed := false


func press(pos: Vector2) -> void:
	# Window coordinates for the two tested 24:17 sizes.
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos * Vector2(root.size) / Vector2(960, 680)
		event.pressed = down
		event.button_index = MOUSE_BUTTON_LEFT
		root.push_input(event)


func hit(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.pressed = down
		event.keycode = code
		root.push_input(event)


func inspect_frame(label: String, level: int, moves: int, lit: int, won: bool) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if game.level != level or game.moves != moves or game.lit_count != lit or game.won != won:
		failed = true
		printerr("FAIL ", label)
	print(label, " L", game.level + 1, " moves=", game.moves, " nodes=", game.lit_count, " won=", game.won)
	if not OS.get_cmdline_user_args().has("--fast"):
		await create_timer(1.4).timeout


func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(2))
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
	game = scene.instantiate()
	root.add_child(game)
	await process_frame
	if DisplayServer.get_name() == "headless" or root.size.x * 17 != root.size.y * 24:
		printerr("Use a graphical window, --resolution 960x680 or 672x476")
		quit(2)
		return
	print("window=", root.size)
	await inspect_frame("start", 0, 0, 0, false)
	press(Vector2(320, 342))
	await inspect_frame("turn", 0, 1, 0, false)
	press(Vector2(320, 262))
	await inspect_frame("first", 0, 2, 0, true)
	press(Vector2(700, 585))
	press(Vector2(320, 342))
	await inspect_frame("shortcut", 1, 1, 0, false)
	hit(KEY_R)
	for pos in [Vector2(320, 422), Vector2(640, 182), Vector2(640, 502), Vector2(320, 502)]:
		press(pos)
	await inspect_frame("second", 1, 4, 2, true)
	hit(KEY_ENTER)
	hit(KEY_M)
	hit(KEY_RIGHT)
	await inspect_frame("focus", 2, 0, 2, false)
	press(Vector2(560, 342))
	await inspect_frame("node-drop", 2, 1, 1, false)
	hit(KEY_Z)
	await inspect_frame("node-undo", 2, 0, 2, false)
	hit(KEY_M)
	for pos in [Vector2(560, 342), Vector2(640, 422), Vector2(640, 262)]:
		press(pos)
	await inspect_frame("shortcut", 2, 3, 1, false)
	press(Vector2(355, 585))
	for pos in [Vector2(240, 182), Vector2(240, 502), Vector2(560, 502), Vector2(560, 422), Vector2(640, 422), Vector2(640, 262)]:
		press(pos)
	await inspect_frame("final", 2, 6, 3, true)
	press(Vector2(700, 585))
	await inspect_frame("replay", 0, 0, 0, false)
	print("FAIL rendered input" if failed else "PASS rendered input")
	quit(1 if failed else 0)
