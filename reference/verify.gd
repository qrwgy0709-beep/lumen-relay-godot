extends SceneTree
## Black-box input replays plus exhaustive validation against a table-driven oracle.
const Oracle = preload("res://oracle.gd")
const SPEC = [[2, 1, [15, 8]], [3, 2, [22, 1, 5, 33, 29, 15]], [2, 1, [0, 28, 18, 32, 4, 25, 26, 12]]]
const NODES = [[], [32, 2], [17, 30, 11]]
const INIT = [3, 40, 249]
const LEGACY = [[2, 1, [15, 8]], [3, 3, [22, 8, 11, 25]], [2, 3, [14, 28, 31, 3, 6, 27]]]
const BASELINE_CASES = {
	"tag": "baseline", "boards": LEGACY, "nodes": [[], [], []],
	"initial": [3, 3, 12], "shortcuts": [0, 0, 0], "live": false,
}
const GAME_CASES = {
	"tag": "reference", "boards": SPEC, "nodes": NODES,
	"initial": INIT, "shortcuts": [0, 16, 16], "live": true,
}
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


func sweep(n: int, cases: Dictionary) -> void:
	var spec: Array = cases.boards[n]
	var nodes: Array = cases.nodes[n]
	var initial: int = cases.initial[n]
	var count: int = 1 << spec[2].size()
	var best := 99
	var wins := 0
	var shortcuts := 0
	var tag: String = cases.tag
	game.start(n)
	for mask in count:
		context = "%s L%d mask=%d" % [tag, n + 1, mask]
		var expected := Oracle.expected(spec[0], spec[1], spec[2], mask, nodes)
		var actual: bool
		var expected_bits: int = game.bits
		if not cases.live:
			game.path = PackedVector2Array([Vector2(156, 182 + 80 * spec[0])])
			actual = game.follow_ray(Vector2i(0, spec[0]), Vector2i.RIGHT, spec[2], mask, nodes, spec[1])
		else:
			expected_bits = mask
			game.bits = mask
			game.refresh()
			actual = game.won
			var lit := 0
			for id in nodes:
				if game.path.has(point(id)):
					lit += 1
			check(game.lit_count == lit, "lit count")
		check(game.bits == expected_bits and game.moves == 0 and game.history.is_empty(), "trace must preserve the puzzle")
		check(actual == expected, "win vs independent oracle")
		check_geometry(spec, mask)
		if actual:
			wins += 1
			best = mini(best, String.num_int64(mask ^ initial, 2).count("1"))
		elif not expected and Oracle.expected(spec[0], spec[1], spec[2], mask, []):
			shortcuts += 1
	check(wins == 1, "unique winning mask")
	check(best == STEPS[n].size(), "minimum flips")
	if cases.live:
		check(game.PAR[n] == best, "displayed par")
	check(shortcuts == cases.shortcuts[n], "rejected shortcuts")
	print(tag, " L", n + 1, " masks=", count, " wins=", wins, " min=", best, " rejected_shortcuts=", shortcuts)


func probe_cycle() -> void:
	# Inject a beam inside a square of four reflectors. Boundary launches cannot enter it.
	context = "internal cycle"
	var source := Vector2(240, 222)
	game.path = PackedVector2Array([source])
	var result: bool = game.follow_ray(Vector2i.ZERO, Vector2i.UP, [0, 1, 8, 7], 10, [], 0)
	var cycle := PackedVector2Array([source, point(0), point(1), point(8), point(7)])
	check(not result and game.path == cycle, "preserve prefix and stop on repeated state")
	var cycle_cells: int = game.path.size() - 1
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


func snapshot() -> Dictionary:
	return {
		"level": game.level, "bits": game.bits, "moves": game.moves,
		"path": game.path.duplicate(), "lit": game.lit_count,
		"won": game.won, "history": game.history.duplicate()
	}


func check_transitions(n: int) -> void:
	# Compare each click to a fresh evaluation of its destination, then reverse it.
	var mirrors: Array = SPEC[n][2]
	var states := []
	game.start(n)
	for mask in (1 << mirrors.size()):
		game.bits = mask
		game.refresh()
		states.append([game.path.duplicate(), game.lit_count, game.won])
	var turns := 0
	var locked := 0
	for mask in states.size():
		game.bits = mask
		game.refresh()
		var before := snapshot()
		for k in mirrors.size():
			context = "L%d mask=%d mirror=%d" % [n + 1, mask, k]
			click(point(mirrors[k]))
			if states[mask][2]:
				check(snapshot() == before, "solved state must stay locked")
				locked += 1
				continue
			var dest := mask ^ (1 << k)
			check(game.bits == dest and game.moves == 1, "wrong mirror or step")
			check([game.path, game.lit_count, game.won] == states[dest], "post-turn signal")
			key(KEY_Z)
			check(snapshot() == before, "undo transition")
			turns += 1
	print("transitions L", n + 1, " flip_undo=", turns, " locked=", locked)


func hit_test() -> void:
	context = "mirror hit test"
	var pos := point(15)
	var before := snapshot()
	click(pos + Vector2(35, 0))
	check(snapshot() == before, "outside mirror must not flip")
	game.start(0)
	click(pos + Vector2(32, 0))
	check(game.moves == 1 and game.bits == 2, "inside mirror must flip")
	click(pos + Vector2(33, 0))
	check(game.moves == 2 and game.bits == 3, "mirror edge must flip")
	game.start(0)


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
	# Keep a snapshot before every input, including repeated turns and the win.
	var prior: Array[Dictionary] = []
	for id in [STEPS[n][0], STEPS[n][0]] + STEPS[n]:
		prior.append(snapshot())
		click(point(id))
		if prior.size() == 2:
			check(game.bits == INIT[n] and game.moves == 2, "two turns count twice")
	check(game.won and game.moves == STEPS[n].size() + 2, "over par win")
	while not prior.is_empty():
		key(KEY_Z)
		check(snapshot() == prior.pop_back(), "undo must restore every intermediate state")
	check(game.bits == INIT[n] and game.path == initial_path and game.moves == 0 and not game.won and game.history.is_empty(), "full undo")
	click(first)
	click(Vector2(340, 590))
	check(game.bits == INIT[n] and game.history.is_empty(), "button reset")
	if n > 0:
		var opening := snapshot()
		click(point(SHORTCUT[n][0]))
		if n == 2:
			check(opening.lit == 2 and game.lit_count == 1, "L3 node drop")
		key(KEY_Z)
		check(snapshot() == opening, "restore nodes on undo")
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
	check(game.LEVELS == SPEC and game.BEACONS == NODES and game.INITIAL == INIT, "level contract")
	check(game.level == 0 and game.bits == 3 and not game.won, "fresh load")
	for n in 3:
		sweep(n, BASELINE_CASES)
		sweep(n, GAME_CASES)
		check_transitions(n)
	probe_cycle()
	keyboard_check()
	hit_test()
	for n in 3:
		replay(n)
	check(game.level == 0 and game.moves == 0 and not game.won, "replay")
	if failures == 0:
		print("PASS project entry, mirror boundary, PAR, solver isolation and undo snapshots")
	print("PASS 84 baseline + 324 reference, cycle, input and replay" if failures == 0 else "FAIL count=%d" % failures)
	quit(0 if failures == 0 else 1)
