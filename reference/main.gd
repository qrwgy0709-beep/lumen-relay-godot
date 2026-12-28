extends Node2D
## Lumen Relay. Cell IDs are row-major. Bits follow the listed mirror order.
const LEVELS = [ # source row, target row, mirror IDs
	[2, 1, [15, 8]],
	[3, 2, [22, 1, 5, 33, 29, 15]],
	[2, 1, [0, 28, 18, 32, 4, 25, 26, 12]],
]
const INITIAL = [3, 40, 249]
const BEACONS = [[], [32, 2], [17, 30, 11]]
const PAR = [2, 4, 6]
const TITLES = ["First light", "Switchback", "High orbit"]
const GRID = Rect2i(0, 0, 7, 5)
const ORIGIN = Vector2(240, 182)
const PITCH = 80
const MIRROR_RADIUS := 33.0
const UNDO_BOX = Rect2(154, 560, 130, 50)
const RESET_BOX = Rect2(295, 560, 145, 50)
const NEXT_BOX = Rect2(610, 560, 202, 50)
const TEAL = Color("60f3cd")
const SUN = Color("ffc474")
const INK = Color("0b1524")
const SOFT = Color("bfcee2")
const BUTTON = Color("213953")

var level := 0
var bits := 0
var moves := 0
var history: Array[int] = []
var path := PackedVector2Array()
var lit_count := 0
var won := false
var focus_mirror := 0
var keyboard_mode := false
var still := false
var clock := 0.0


func center(id: int) -> Vector2:
	return ORIGIN + PITCH * Vector2(id % 7, floori(id / 7.0))


func target() -> Vector2:
	return Vector2(800, center(LEVELS[level][1] * 7).y)


func trace() -> bool:
	var row: int = LEVELS[level][0]
	path = PackedVector2Array([Vector2(156, center(row * 7).y)])
	return follow_ray(Vector2i(0, row), Vector2i.RIGHT, LEVELS[level][2],
			bits, BEACONS[level], LEVELS[level][1])


func follow_ray(cell: Vector2i, direction: Vector2i, mirrors: Array,
		mask: int, nodes: Array, goal_row: int) -> bool:
	# A cell may be crossed twice. Only a repeated directed state forms a loop.
	var seen := {}
	while GRID.has_point(cell):
		var state := Vector4i(cell.x, cell.y, direction.x, direction.y)
		if seen.has(state):
			return false
		seen[state] = true
		var id := cell.y * GRID.size.x + cell.x
		path.append(center(id))
		var k := mirrors.find(id)
		if k >= 0:
			var sign_xy := 1 if (mask & (1 << k)) != 0 else -1
			direction = Vector2i(direction.y, direction.x) * sign_xy
		cell += direction

	# Clip the two vertical exits before the HUD and the controls.
	var exit_point := ORIGIN + Vector2(cell) * PITCH
	exit_point.y = clampf(exit_point.y, 134, 548)
	path.append(exit_point)
	if cell != Vector2i(GRID.size.x, goal_row):
		return false
	for id in nodes:
		if not path.has(center(id)):
			return false
	return true


func refresh() -> void:
	won = trace()
	lit_count = 0
	for id in BEACONS[level]:
		if path.has(center(id)):
			lit_count += 1
	queue_redraw()


func start(n: int) -> void:
	level = n
	focus_mirror = 0
	bits = INITIAL[n]
	history.clear()
	moves = 0
	refresh()


func _ready() -> void:
	start(0)


func flip(k: int) -> void:
	if won or k < 0 or k >= LEVELS[level][2].size():
		return
	history.append(bits)
	bits ^= 1 << k
	moves = history.size()
	refresh()


func undo() -> void:
	if history.is_empty():
		return
	bits = history.pop_back()
	moves = history.size()
	refresh()


func advance() -> void:
	if won:
		start((level + 1) % LEVELS.size())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				advance()
			KEY_R:
				start(level)
			KEY_Z:
				undo()
			KEY_M:
				still = not still
			KEY_LEFT, KEY_RIGHT:
				keyboard_mode = true
				var step := 1 if event.keycode == KEY_RIGHT else -1
				focus_mirror = posmod(focus_mirror + step, LEVELS[level][2].size())
			KEY_SPACE:
				keyboard_mode = true
				flip(focus_mirror)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		keyboard_mode = false
		click_at(event.position)
	else:
		return
	queue_redraw()


func click_at(point: Vector2) -> void:
	if UNDO_BOX.has_point(point):
		undo()
	elif RESET_BOX.has_point(point):
		start(level)
	elif NEXT_BOX.has_point(point):
		advance()
	else:
		for k in LEVELS[level][2].size():
			if point.distance_to(center(LEVELS[level][2][k])) <= MIRROR_RADIUS:
				focus_mirror = k
				flip(k)
				return


func label_at(text: String, x: float, y: float, size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func panel(rect: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	draw_style_box(style, rect)


func _process(dt: float) -> void:
	if not still:
		clock += dt
		queue_redraw()


func _draw() -> void:
	draw_backdrop()
	draw_board()
	draw_controls()


func draw_backdrop() -> void:
	draw_rect(Rect2(0, 0, 960, 680), INK)
	for side in 2:
		var hub := Vector2(50 + 860 * side, 370)
		for ring in 4:
			var radius := 60 + ring * 27
			draw_arc(hub, radius, 0, TAU, 100, Color("1b3046"), 1, true)
			var angle := clock * (0.2 + ring * 0.08) + ring * 2 + side
			draw_circle(hub + Vector2.from_angle(angle) * radius, 3 + ring, Color("365475"))
	for i in 100:
		draw_circle(Vector2(i * 347 % 959, i * i * 13 % 679), 1, Color("263851"))
	label_at("L U M E N    /    R E L A Y", 152, 58, 17, TEAL)
	label_at(TITLES[level], 152, 103, 34, Color.WHITE)
	var status := "PAR %d" % PAR[level]
	if not BEACONS[level].is_empty():
		status += "     /     NODES %d of %d" % [lit_count, BEACONS[level].size()]
	label_at(status, 587, 59, 15, TEAL)
	label_at("0%d   /   03     +     %02d MOVES" % [level + 1, moves], 587, 96, 16, SUN)


func draw_board() -> void:
	for i in 35:
		var p := center(i)
		panel(Rect2(p.x - 37, p.y - 37, 74, 74), Color("16263b"))
		draw_circle(p, 2, Color("334761"))
	for width in [22, 11, 4]:
		draw_polyline(path, Color(TEAL, 0.09 if width > 4 else 1.0), width, true)
	if not still:
		var segments := path.size() - 1
		for j in 4:
			var f := fmod(clock * 3.0 + j * segments / 4.0, float(segments))
			var pulse := path[int(f)].lerp(path[int(f) + 1], f - int(f))
			draw_circle(pulse, 9, Color(TEAL, 0.19))
			draw_circle(pulse, 3, Color.WHITE)
	draw_circle(path[0], 12, TEAL)
	draw_arc(target(), 19, 0, TAU, 64, TEAL if won else SUN, 4, true)
	if won:
		draw_circle(target(), 11, TEAL)
		draw_arc(target(), 26, 0, TAU, 64, Color(TEAL, 0.45), 2, true)
	for k in LEVELS[level][2].size():
		var p := center(LEVELS[level][2][k])
		var v := Vector2(21, 21 if bits & (1 << k) else -21)
		if keyboard_mode and focus_mirror == k:
			draw_arc(p, 36, 0, TAU, 48, SUN, 3, true)
		draw_circle(p, MIRROR_RADIUS, Color("244660"))
		draw_arc(p, MIRROR_RADIUS - 1, 0, TAU, 48, Color("447798"), 2, true)
		draw_line(p - v, p + v, Color.WHITE, 6, true)
		draw_circle(p + v, 4, SUN)
	for id in BEACONS[level]:
		var p := center(id)
		var lit := path.has(p)
		draw_circle(p, 14, Color(SUN, 0.18) if lit else INK)
		for j in 4:
			var a := Vector2.from_angle(j * PI / 2) * 12
			var b := Vector2.from_angle((j + 1) * PI / 2) * 12
			draw_line(p + a, p + b, SUN if lit else Color("90a8c4"), 2, true)
		if lit:
			draw_circle(p, 4, SUN)


func hint_text() -> String:
	if won:
		if level == LEVELS.size() - 1:
			return "All relays online!   Enter to replay."
		return "Signal received!   Enter for next relay."
	if path[-1].is_equal_approx(target()):
		return "Ring reached. Route through every diamond to unlock it."
	if not BEACONS[level].is_empty():
		return "Light every diamond and reach the gold ring in one beam."
	return "Click a mirror to turn the beam. Reach the gold ring."


func draw_controls() -> void:
	panel(UNDO_BOX, BUTTON)
	panel(RESET_BOX, BUTTON)
	label_at("Z   Undo", 180, 591, 17, SOFT if history.is_empty() else Color.WHITE)
	label_at("R   Reset", 325, 591, 17, Color.WHITE)
	if won:
		panel(NEXT_BOX, TEAL)
		var action := "Next relay   >" if level < 2 else "Replay   >"
		label_at(action, 651, 592, 18, INK)
	else:
		var mode := "M  Motion on" if still else "M  Motion off"
		label_at("Left/Right + Space    /    " + mode, 485, 591, 16, SOFT)
	label_at(hint_text(), 155, 649, 17, TEAL)
