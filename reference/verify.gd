extends SceneTree
## Black-box input replays plus exhaustive validation against a table-driven oracle.
const Oracle = preload("res://oracle.gd")
const SPEC = [[2, 1, [15, 8]], [3, 2, [22, 1, 5, 33, 29, 15]], [2, 1, [0, 28, 18, 32, 4, 25, 26, 12]]]
const NODES = [[], [32, 2], [17, 30, 11]]
const INIT = [3, 40, 249]
const LEGACY = [[2, 1, [15, 8]], [3, 3, [22, 8, 11, 25]], [2, 3, [14, 28, 31, 3, 6, 27]]]
const STEPS = [[15, 8], [22, 5, 33, 29], [0, 28, 32, 25, 26, 12]]
const SHORTCUT = [[], [15], [18, 26, 12]]
var game
var failures := 0
var context := "startup"


func check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		if failures <= 10:
			printerr("FAIL ", context, " / ", note)


func click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = pos
		root.push_input(event, true)


func key(code: Key, echo: bool = false) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.pressed = down
		event.echo = echo and down
		event.keycode = code
		root.push_input(event, true)


func point(id: int) -> Vector2:
	return Vector2(240 + (id % 7) * 80, 182 + floori(id / 7.0) * 80)


# Check every segment using planar reflection rather than the game's direction swap.
func check_geometry(spec: Array, mask: int) -> void:
	var path: PackedVector2Array = game.path
	if path.size() < 3 or path.size() > 142:
		check(false, "path length")
		return
	check(path[0] == Vector2(156, 182 + 80 * spec[0]), "emitter")
	check(path[1] == point(7 * spec[0]), "entry")
	var incoming := Vector2.RIGHT
	for j in range(1, path.size() - 1):
		var p := path[j]
		var cell := roundi((p.y - 182) / 80) * 7 + roundi((p.x - 240) / 80)
		check(cell >= 0 and cell < 35 and p == point(cell), "grid center")
		var k: int = spec[2].find(cell)
		if k >= 0:
			var normal := Vector2(1, -1 if mask & (1 << k) else 1).normalized()
			incoming = incoming.bounce(normal).round()
		var next := p + incoming * 80
		var outside := not Rect2(200, 142, 560, 400).has_point(next)
		check(outside == (j == path.size() - 2), "early stop or late exit")
		next.y = clampf(next.y, 134, 548)
		check(next == path[j + 1], "segment %d" % j)


func sweep(n: int, baseline: bool) -> void:
	var spec: Array = LEGACY[n] if baseline else SPEC[n]
	var nodes: Array = [] if baseline else NODES[n]
	var initial: int = [3, 3, 12][n] if baseline else INIT[n]
	var count: int = 1 << spec[2].size()
	var best := 99
	var wins := 0
	var shortcuts := 0
	var tag := "baseline" if baseline else "reference"
	game.start(n)
	for mask in count:
		context = "%s L%d mask=%d" % [tag, n + 1, mask]
		var expected := Oracle.expected(spec[0], spec[1], spec[2], mask, nodes)
		var actual: bool
		if baseline:
			game.path = PackedVector2Array([Vector2(156, 182 + 80 * spec[0])])
			actual = game.follow_ray(Vector2i(0, spec[0]), Vector2i.RIGHT, spec[2], mask, nodes, spec[1])
		else:
			game.bits = mask
			game.refresh()
			actual = game.won
			var lit := 0
			for id in nodes:
				if game.path.has(point(id)):
					lit += 1
			check(game.lit_count == lit, "lit count")
		check(actual == expected, "win vs independent oracle")
		check_geometry(spec, mask)
		if actual:
			wins += 1
			best = mini(best, String.num_int64(mask ^ initial, 2).count("1"))
		elif not expected and Oracle.expected(spec[0], spec[1], spec[2], mask, []):
			shortcuts += 1
	check(wins == 1, "unique winning mask")
	check(best == STEPS[n].size(), "minimum flips")
	check(shortcuts == (16 if not baseline and n > 0 else 0), "rejected shortcuts")
	print(tag, " L", n + 1, " masks=", count, " wins=", wins, " min=", best, " rejected_shortcuts=", shortcuts)


func probe_cycle() -> void:
	# Inject a beam inside a square of four reflectors. Boundary launches cannot enter it.
	context = "internal cycle"
	game.path = PackedVector2Array()
	var result: bool = game.follow_ray(Vector2i.ZERO, Vector2i.UP, [0, 1, 8, 7], 10, [], 0)
	check(not result and game.path.size() == 4, "repeated state must stop")
	var cycle_cells: int = game.path.size()
	game.start(0)
	print("cycle probe: cells=", cycle_cells, " win=", result)


func keyboard_check() -> void:
	context = "keyboard"
	key(KEY_M)
	check(game.still, "motion off")
	key(KEY_LEFT)
	check(game.focus_mirror == 1, "wrap left")
	key(KEY_RIGHT)
	check(game.focus_mirror == 0, "wrap right")
	key(KEY_RIGHT)
	key(KEY_SPACE)
	key(KEY_SPACE, true)
	check(game.bits == 1 and game.moves == 1, "keyboard rotation, no repeat")
	click(Vector2(197, 581))
	check(game.bits == 3 and game.moves == 0, "button undo in still mode")
	key(KEY_M)
	check(not game.still, "motion on")


func replay(n: int) -> void:
	context = "input L%d" % (n + 1)
	check(game.level == n and game.moves == 0 and game.bits == INIT[n], "stage transition")
	var initial_path: PackedVector2Array = game.path.duplicate()
	var first := point(STEPS[n][0])
	key(KEY_Z)
	key(KEY_ENTER)
	click(Vector2(710, 590))
	click(Vector2(12, 12))
	click(first, MOUSE_BUTTON_RIGHT)
	check(game.level == n and game.moves == 0 and not game.won, "invalid or premature actions")
	click(first)
	check(game.moves == 1 and not game.won, "one flip")
	key(KEY_Z)
	check(game.bits == INIT[n] and game.path == initial_path and game.moves == 0, "undo path")
	click(first)
	click(first)
	check(game.bits == INIT[n] and game.moves == 2, "two turns count twice")
	# Surplus moves must not block a legal solution. Walk back across the win.
	for id in STEPS[n]:
		click(point(id))
	check(game.won and game.moves == STEPS[n].size() + 2, "over par win")
	for i in STEPS[n].size() + 2:
		key(KEY_Z)
	check(game.bits == INIT[n] and game.path == initial_path and game.moves == 0 and not game.won and game.history.is_empty(), "full undo")
	click(first)
	click(Vector2(340, 590))
	check(game.bits == INIT[n] and game.history.is_empty(), "button reset")
	if n > 0:
		for id in SHORTCUT[n]:
			click(point(id))
		check(game.path[-1] == Vector2(800, 182 + 80 * SPEC[n][1]), "shortcut reaches ring")
		check(not game.won and game.lit_count < NODES[n].size(), "shortcut blocked")
		key(KEY_ENTER)
		check(game.level == n, "shortcut cannot advance")
		print("shortcut L", n + 1, " mask=", game.bits, " lit=", game.lit_count, "/", NODES[n].size(), " win=", game.won)
	key(KEY_R)
	check(game.moves == 0 and game.path == initial_path and game.history.is_empty(), "key reset")
	for id in STEPS[n]:
		click(point(id))
	check(game.won and game.moves == STEPS[n].size() and game.lit_count == NODES[n].size(), "preset route")
	click(first)
	check(game.won and game.moves == STEPS[n].size(), "win lock")
	key(KEY_Z)
	check(not game.won and game.moves == STEPS[n].size() - 1, "undo win")
	click(point(STEPS[n].back()))
	print("replay L", n + 1, " mask=", game.bits, " moves=", game.moves, " won=", game.won)
	if n == 1:
		key(KEY_ENTER)
	else:
		click(Vector2(710, 590))


func _initialize() -> void:
	create_timer(15).timeout.connect(func(): quit(2))
	game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.LEVELS == SPEC and game.BEACONS == NODES and game.INITIAL == INIT, "level contract")
	check(game.level == 0 and game.bits == 3 and not game.won, "fresh load")
	for n in 3:
		sweep(n, true)
		sweep(n, false)
	probe_cycle()
	keyboard_check()
	for n in 3:
		replay(n)
	check(game.level == 0 and game.moves == 0 and not game.won, "replay")
	print("PASS 84 baseline + 324 reference, cycle, input and replay" if failures == 0 else "FAIL count=%d" % failures)
	quit(0 if failures == 0 else 1)
