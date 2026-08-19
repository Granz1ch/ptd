extends Node2D
## Карта: сетка 20x11 по 64px, путь врагов, декор, подсветка установки.

const CELL := 64
const COLS := 20
const ROWS := 11

const GRASS := Color("#1e3d2a")
const GRASS_DARK := Color("#193524")
const PATH_FILL := Color("#d8caa4")
const PATH_EDGE := Color("#b3a17a")

## Путь врагов (px). Змейка слева направо.
const WAYPOINTS := [
	Vector2(-48, 96),
	Vector2(1152, 96),
	Vector2(1152, 352),
	Vector2(192, 352),
	Vector2(192, 544),
	Vector2(1330, 544),
]

var main  # main.gd
var path_cells := {}   # Vector2i -> true
var occupied := {}     # Vector2i -> Pet
var decor: Array = []  # [{cell, variant, scale}]
var _time := 0.0

func _ready() -> void:
	_build_path_cells()
	_build_decor()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / float(CELL))), int(floor(pos.y / float(CELL))))

func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x * CELL + CELL / 2), float(cell.y * CELL + CELL / 2))

func in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLS and cell.y >= 1 and cell.y <= 8

func can_place(cell: Vector2i) -> bool:
	if not in_grid(cell):
		return false
	if path_cells.has(cell):
		return false
	if occupied.has(cell):
		return false
	for d in decor:
		if d["cell"] == cell:
			return false
	return true

## Клетки для установки, подсвеченные как доступные (когда тащим питомца).
func _build_path_cells() -> void:
	for x in COLS:
		for y in ROWS:
			var cell := Vector2i(x, y)
			var c := cell_center(cell)
			var dist := _dist_to_polyline(c)
			if dist <= float(CELL) * 0.72:
				path_cells[cell] = true

func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240819
	var tries := 0
	while decor.size() < 12 and tries < 400:
		tries += 1
		var cell := Vector2i(rng.randi_range(0, COLS - 1), rng.randi_range(1, 8))
		if path_cells.has(cell):
			continue
		var c := cell_center(cell)
		var ok := true
		for w in WAYPOINTS:
			if c.distance_to(w) < 110.0:
				ok = false
				break
		if not ok:
			continue
		decor.append({
			"cell": cell,
			"variant": rng.randi_range(0, 2),
			"scale": rng.randf_range(0.85, 1.2),
			"off": Vector2(rng.randf_range(-14, 14), rng.randf_range(-14, 14)),
		})

static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _dist_to_polyline(p: Vector2) -> float:
	var best := 1e9
	for i in WAYPOINTS.size() - 1:
		best = minf(best, _dist_to_segment(p, WAYPOINTS[i], WAYPOINTS[i + 1]))
	return best

# ---------------------------------------------------------------- отрисовка

func _draw() -> void:
	# Трава.
	draw_rect(Rect2(-4, -4, 1288, 728), GRASS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in 46:
		var p := Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720))
		draw_circle(p, rng.randf_range(14, 44), Color(GRASS_DARK, 0.55))
	# Сетка.
	var line_c := Color(1, 1, 1, 0.035)
	for x in COLS + 1:
		draw_line(Vector2(x * CELL, 0), Vector2(x * CELL, ROWS * CELL), line_c, 1.0)
	for y in ROWS + 1:
		draw_line(Vector2(0, y * CELL), Vector2(COLS * CELL, y * CELL), line_c, 1.0)

	# Путь.
	var pts := PackedVector2Array(WAYPOINTS)
	draw_polyline(pts, Color(0, 0, 0, 0.35), 78)
	draw_polyline(pts, PATH_EDGE, 68)
	draw_polyline(pts, PATH_FILL, 60)
	# Пунктир по центру.
	var dash_len := 16.0
	for i in WAYPOINTS.size() - 1:
		var a: Vector2 = WAYPOINTS[i]
		var b: Vector2 = WAYPOINTS[i + 1]
		var seg_len := a.distance_to(b)
		var dir := (b - a) / seg_len
		var t := 0.0
		while t < seg_len:
			var from := a + dir * (t + 3.0)
			var to := a + dir * minf(t + dash_len, seg_len - 2.0)
			draw_line(from, to, Color(1, 1, 1, 0.22), 3.0)
			t += dash_len * 2.0

	_draw_portal()
	_draw_base()
	for d in decor:
		_draw_tree(d)

	# Подсветка при установке.
	if main != null and main.placing_pet_id != "":
		_draw_placement()
	# Радиус выбранного питомца.
	if main != null and main.selected_pet != null and is_instance_valid(main.selected_pet):
		var pet = main.selected_pet
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		_draw_range_circle(pet.position, pet.range_px(), Color(pet.tint(), 0.55 + 0.15 * pulse))

func _draw_portal() -> void:
	var p: Vector2 = WAYPOINTS[0] + Vector2(28, 0)
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	draw_circle(p, 26.0 + pulse * 3.0, Color(0.5, 0.2, 0.9, 0.25))
	draw_circle(p, 18.0, Color("#8a4fff"))
	draw_arc(p, 22.0, 0, TAU, 40, Color("#c9a6ff"), 2.0, true)

func _draw_base() -> void:
	var p := Vector2(1236, 544)
	# Тень и стена.
	draw_rect(Rect2(p.x - 40, p.y - 34, 76, 68), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(p.x - 44, p.y - 38, 76, 68), Color("#8d99a8"))
	draw_rect(Rect2(p.x - 44, p.y - 38, 76, 68), Color("#5d6979"), false, 2.0)
	# Зубцы.
	for i in 4:
		draw_rect(Rect2(p.x - 42 + i * 20, p.y - 50, 12, 14), Color("#8d99a8"))
	# Ворота.
	draw_rect(Rect2(p.x - 12, p.y + 6, 24, 24), Color("#4a3b2a"))
	draw_rect(Rect2(p.x - 12, p.y + 6, 24, 24), Color("#2f2519"), false, 2.0)
	# Флажок.
	draw_line(Vector2(p.x + 30, p.y - 50), Vector2(p.x + 30, p.y - 78), Color("#5d6979"), 3.0)
	var fl := Color("#ff5a5a")
	draw_colored_polygon(PackedVector2Array([
		Vector2(p.x + 30, p.y - 78), Vector2(p.x + 56, p.y - 70), Vector2(p.x + 30, p.y - 62),
	]), fl)

func _draw_tree(d: Dictionary) -> void:
	var c: Vector2 = cell_center(d["cell"]) + d["off"]
	var s: float = d["scale"]
	var dark := Color("#16331f")
	var mid := Color("#255c33")
	var light := Color("#2f7a41")
	draw_circle(c + Vector2(0, 8 * s), 16 * s, dark)
	draw_circle(c + Vector2(-7 * s, 2 * s), 13 * s, mid)
	draw_circle(c + Vector2(8 * s, 3 * s), 12 * s, mid)
	draw_circle(c + Vector2(0, -7 * s), 14 * s, light)
	if d["variant"] == 1:  # ягоды
		draw_circle(c + Vector2(-6 * s, -6 * s), 2.5 * s, Color("#e05a5a"))
		draw_circle(c + Vector2(7 * s, 0), 2.5 * s, Color("#e05a5a"))
		draw_circle(c + Vector2(1 * s, 6 * s), 2.5 * s, Color("#e05a5a"))

func _draw_range_circle(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, Color(color.r, color.g, color.b, 0.05))
	var segs := 48
	for i in segs / 2:
		var a0 := TAU * float(i * 2) / float(segs)
		var a1 := TAU * float(i * 2 + 1) / float(segs)
		draw_arc(center, radius, a0, a1, 4, Color(color.r, color.g, color.b, 0.6), 2.0, true)

func _draw_placement() -> void:
	var mpos := get_global_mouse_position()
	var cell := cell_at(mpos)
	var ok := can_place(cell)
	# Все доступные клетки.
	for x in COLS:
		for y in ROWS:
			var cc := Vector2i(x, y)
			if y < 1 or y > 8:
				continue
			if can_place(cc):
				draw_rect(Rect2(cc.x * CELL + 3, cc.y * CELL + 3, CELL - 6, CELL - 6), Color(0.4, 1.0, 0.5, 0.05))
	# Клетка под курсором.
	var rect := Rect2(cell.x * CELL + 2, cell.y * CELL + 2, CELL - 4, CELL - 4)
	if ok:
		draw_rect(rect, Color(0.4, 1.0, 0.5, 0.28))
		draw_rect(rect, Color(0.5, 1.0, 0.6, 0.9), false, 2.0)
		var center := cell_center(cell)
		var id: String = main.placing_pet_id
		var data: Dictionary = PetsData.pet(id)
		_draw_range_circle(center, float(data["range"]), Color("#7dff9b"))
		var icon: Texture2D = PetsData.icon(id)
		draw_set_transform(center, 0.0, Vector2(0.85, 0.85))
		draw_texture_rect(icon, Rect2(-27, -27, 54, 54), false, Color(1, 1, 1, 0.75))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		if in_grid(cell):
			draw_rect(rect, Color(1.0, 0.35, 0.35, 0.3))
			draw_rect(rect, Color(1.0, 0.4, 0.4, 0.8), false, 2.0)
		var icon2: Texture2D = PetsData.icon(main.placing_pet_id)
		draw_texture_rect(icon2, Rect2(mpos.x - 27, mpos.y - 27, 54, 54), false, Color(1, 1, 1, 0.55))
