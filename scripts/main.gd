extends Node2D
## Главный узел: фазы игры, волны, экономика, ввод, связка всех систем.

const BoardScript := preload("res://scripts/board.gd")
const PetScript := preload("res://scripts/pet.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const HudScript := preload("res://scripts/hud.gd")
const RollOverlayScript := preload("res://scripts/roll_overlay.gd")

const PREP_TIME := 30.0
const INTERMISSION := 8.0
const ROLL_COST := 50

var board
var pets_layer: Node2D
var enemies_layer: Node2D
var projectiles_layer: Node2D
var fx: FxLayer
var hud
var roll_overlay

var pets: Array = []
var enemies: Array = []
var projectiles: Array = []
var floaters: Array = []
var particles: Array = []

var rng := RandomNumberGenerator.new()
var placing_pet_id := ""
var selected_pet = null
var prep_left := 0.0
var intermission_left := 0.0
var wave_time := 0.0
var spawn_queue: Array = []
var spawned_total := 0

func _ready() -> void:
	GameState.reset()
	rng.randomize()

	board = BoardScript.new()
	board.main = self
	add_child(board)

	pets_layer = Node2D.new()
	pets_layer.z_index = 5
	add_child(pets_layer)
	enemies_layer = Node2D.new()
	enemies_layer.z_index = 6
	add_child(enemies_layer)
	projectiles_layer = Node2D.new()
	projectiles_layer.z_index = 7
	add_child(projectiles_layer)

	fx = FxLayer.new()
	fx.main = self
	fx.z_index = 12
	add_child(fx)

	hud = HudScript.new()
	hud.main = self
	add_child(hud)

	roll_overlay = RollOverlayScript.new()
	roll_overlay.main = self
	add_child(roll_overlay)

	hud.start_requested.connect(_on_start)
	hud.roll_requested.connect(_on_roll_pressed)
	hud.slot_pressed.connect(_on_slot_pressed)
	hud.upgrade_pressed.connect(_on_upgrade_pressed)
	hud.sell_pressed.connect(_on_sell_pressed)
	hud.restart_requested.connect(_on_restart)
	hud.skip_wave_pressed.connect(_on_skip_wave)
	GameState.game_over.connect(_on_game_over)
	roll_overlay.closed.connect(_on_roll_closed)

	if "--smoke" in OS.get_cmdline_user_args():
		_smoke_test()

# ------------------------------------------------------------------ цикл

func _process(delta: float) -> void:
	match GameState.phase:
		"prep":
			prep_left -= delta
			if prep_left <= 0.0:
				_begin_wave()
			else:
				hud.set_prep_time(prep_left)
				hud.set_status("Расстановка: бросай кости и ставь питомцев!")
		"wave":
			wave_time += delta
			while not spawn_queue.is_empty() and spawn_queue[0]["at"] <= wave_time:
				var e: Dictionary = spawn_queue.pop_front()
				_spawn_enemy(e["type"])
			hud.set_status("Волна %d · врагов: %d" % [GameState.wave, spawn_queue.size() + enemies.size()])
			if spawn_queue.is_empty() and enemies.is_empty():
				_wave_cleared()
		"intermission":
			intermission_left -= delta
			if intermission_left <= 0.0:
				_begin_wave()
			else:
				hud.set_status("Волна %d через %d сек" % [GameState.wave + 1, int(ceil(intermission_left))])

	_update_fx(delta)

func _update_fx(delta: float) -> void:
	for i in range(floaters.size() - 1, -1, -1):
		floaters[i]["t"] = floaters[i]["t"] + delta
		if floaters[i]["t"] > 1.1:
			floaters.remove_at(i)
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["t"] = p["t"] + delta
		p["pos"] = p["pos"] + p["vel"] * delta
		p["vel"] = p["vel"] * (1.0 - 2.4 * delta)
		if p["t"] > p["life"]:
			particles.remove_at(i)

func add_floater(pos: Vector2, text: String, color: Color, big: bool) -> void:
	floaters.append({"pos": pos, "text": text, "color": color, "t": 0.0, "big": big})
	if floaters.size() > 90:
		floaters.pop_front()

func spawn_burst(pos: Vector2, color: Color, n: int) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var sp := rng.randf_range(40.0, 170.0)
		particles.append({
			"pos": pos + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)),
			"vel": Vector2(cos(a), sin(a)) * sp,
			"color": color,
			"t": 0.0,
			"life": rng.randf_range(0.35, 0.7),
			"r": rng.randf_range(2.0, 5.0),
		})
	if particles.size() > 500:
		particles.resize(500)

# ------------------------------------------------------------------ фазы

func _on_start() -> void:
	if GameState.phase != "menu":
		return
	GameState.set_phase("prep")
	prep_left = PREP_TIME
	hud.set_menu_visible(false)
	hud.set_prep_visible(true)
	hud.set_prep_time(PREP_TIME)
	hud.banner("РАССТАНОВКА!", Color("#ffd76a"))
	Sfx.play("click")

func _on_skip_wave() -> void:
	if GameState.phase == "prep":
		prep_left = 0.001

func _begin_wave() -> void:
	GameState.set_wave(GameState.wave + 1)
	wave_time = 0.0
	spawn_queue = _build_wave(GameState.wave)
	GameState.set_phase("wave")
	hud.set_prep_visible(false)
	hud.banner("ВОЛНА %d" % GameState.wave, Color("#8fd0ff"))
	Sfx.play("wave")

func _build_wave(w: int) -> Array:
	var queue: Array = []
	var count := 6 + int(1.9 * float(w))
	var interval := maxf(0.35, 1.05 - 0.02 * float(w))
	var t := 0.6
	for i in count:
		var r := rng.randf()
		var etype := "slime"
		if w >= 2 and r < 0.30:
			etype = "rat"
		elif w >= 4 and r < 0.45:
			etype = "ogre"
		t += interval * rng.randf_range(0.55, 1.35)
		queue.append({"at": t, "type": etype})
	if w % 5 == 0:
		t += 1.5
		queue.append({"at": t, "type": "boss"})
		if w >= 15:
			t += 2.0
			queue.append({"at": t, "type": "boss"})
	queue.sort_custom(func(a, b) -> bool: return a["at"] < b["at"])
	return queue

func _spawn_enemy(etype: String) -> void:
	var e := EnemyScript.new()
	e.setup(etype, GameState.wave, self)
	enemies_layer.add_child(e)
	enemies.append(e)
	e.tree_exited.connect(_on_enemy_gone.bind(e))
	spawned_total += 1

func _on_enemy_gone(e) -> void:
	enemies.erase(e)

func _wave_cleared() -> void:
	var bonus := 25 + 12 * GameState.wave
	GameState.add_coins(bonus)
	Sfx.play("coin")
	hud.banner("Волна %d пройдена!  +%d" % [GameState.wave, bonus], Color("#7dff9b"))
	GameState.set_phase("intermission")
	intermission_left = INTERMISSION

func _on_game_over() -> void:
	hud.set_prep_visible(false)
	placing_pet_id = ""
	deselect_pet()
	hud.refresh_inventory()
	hud.set_status("Игра окончена")
	hud.show_gameover()
	Sfx.play("gameover")

func _on_restart() -> void:
	GameState.reset()
	get_tree().reload_current_scene()

# ------------------------------------------------------------------ кости

func _on_roll_pressed() -> void:
	if roll_overlay.visible:
		return
	if GameState.phase == "menu" or GameState.phase == "over":
		return
	if not GameState.try_spend(ROLL_COST):
		hud.toast("Не хватает монет: нужно %d!" % ROLL_COST)
		Sfx.play("click", 0.5, -6.0)
		return
	GameState.rolls += 1
	Sfx.play("pop")
	roll_overlay.open(PetsData.roll_pet(rng))

func _on_roll_closed(pet_id: String) -> void:
	GameState.add_to_inventory(pet_id)
	# Сразу предлагаем поставить новенького.
	placing_pet_id = pet_id
	hud.refresh_inventory()

# ------------------------------------------------------------------ установка

func _on_slot_pressed(id: String) -> void:
	if GameState.phase == "menu" or GameState.phase == "over":
		return
	if placing_pet_id == id:
		placing_pet_id = ""
	else:
		placing_pet_id = id
	deselect_pet()
	hud.refresh_inventory()

func _place_pet(id: String, cell: Vector2i) -> void:
	var data: Dictionary = PetsData.pet(id)
	if data.is_empty():
		return
	if not GameState.remove_from_inventory(id):
		return
	var pet := PetScript.new()
	pet.setup(data, self, cell)
	pets_layer.add_child(pet)
	pets.append(pet)
	board.occupied[cell] = pet
	Sfx.play("place")
	add_floater(board.cell_center(cell) + Vector2(0, -36), data["name"], PetsData.rarity_color(data["rarity"]), false)
	if not GameState.inventory.has(id):
		placing_pet_id = ""
	hud.refresh_inventory()

func deselect_pet() -> void:
	selected_pet = null
	hud.hide_pet_panel()

# ------------------------------------------------------------------ ввод

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			placing_pet_id = ""
			deselect_pet()
			hud.refresh_inventory()
		elif event.keycode == KEY_R:
			_on_roll_pressed()
		return
	if event is InputEventMouseButton and event.pressed:
		var mpos := get_global_mouse_position()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if placing_pet_id != "" or selected_pet != null:
				placing_pet_id = ""
				deselect_pet()
				hud.refresh_inventory()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if GameState.phase == "menu" or GameState.phase == "over":
				return
			if placing_pet_id != "":
				var cell := board.cell_at(mpos)
				if board.can_place(cell):
					_place_pet(placing_pet_id, cell)
				else:
					hud.toast("Здесь нельзя ставить!")
			else:
				var hit := _pet_at(mpos)
				if hit != null:
					selected_pet = hit
					hud.show_pet_panel(hit)
					Sfx.play("click", 1.2, -4.0)
				else:
					deselect_pet()

func _pet_at(mpos: Vector2):
	var best = null
	var best_d := 34.0
	for p in pets:
		if is_instance_valid(p):
			var d := (p.position as Vector2).distance_to(mpos)
			if d < best_d:
				best_d = d
				best = p
	return best

# ------------------------------------------------------------------ апгрейд/продажа

func _on_upgrade_pressed() -> void:
	if selected_pet == null or not is_instance_valid(selected_pet):
		return
	var pet = selected_pet
	if pet.is_max_level():
		return
	var cost: int = pet.upgrade_cost()
	if GameState.try_spend(cost):
		pet.spent_coins += cost
		pet.level_up()
		Sfx.play("upgrade")
		add_floater(pet.position + Vector2(0, -42), "LVL %d!" % pet.level, Color("#7dff9b"), true)
		hud.update_pet_panel(pet)
	else:
		hud.toast("Не хватает монет!")

func _on_sell_pressed() -> void:
	if selected_pet == null or not is_instance_valid(selected_pet):
		return
	var pet = selected_pet
	var refund: int = pet.sell_value()
	board.occupied.erase(pet.cell)
	pets.erase(pet)
	pet.queue_free()
	deselect_pet()
	GameState.add_coins(refund)
	Sfx.play("coin")
	add_floater(pet.position, "+%d" % refund, Color("#ffd76a"), true)

# ------------------------------------------------------------------ снаряды

func spawn_projectile(from_pet, target, dmg: float) -> void:
	var pr := ProjectileScript.new()
	var dir: Vector2 = (target.position - from_pet.position).normalized()
	pr.position = from_pet.position + dir * 26.0
	pr.setup(self, target, from_pet, dmg, PetsData.rarity_color(from_pet.data["rarity"]))
	projectiles_layer.add_child(pr)
	projectiles.append(pr)
	pr.tree_exited.connect(_on_projectile_gone.bind(pr))
	Sfx.shoot()

func _on_projectile_gone(pr) -> void:
	projectiles.erase(pr)

func on_enemy_leak(e) -> void:
	add_floater(Vector2(1236, 500), "-%d" % int(e.cfg["dmg"]), Color("#ff5a5a"), true)

func on_enemy_died(e) -> void:
	pass

# ------------------------------------------------------------------ смоук-тест

func _first_free_cell() -> Vector2i:
	for x in board.COLS:
		for y in 10:
			var cell := Vector2i(x, y)
			if board.can_place(cell):
				return cell
	return Vector2i(-1, -1)

func _smoke_test() -> void:
	print("SMOKE: begin")
	await get_tree().create_timer(0.5).timeout
	_on_start()
	await get_tree().create_timer(0.3).timeout
	GameState.add_coins(100000)
	for rid in PetsData.RARITY_ORDER:
		var p: Dictionary = PetsData.random_pet_of_rarity(rid, rng)
		print("SMOKE: roll ", rid, " -> ", p["id"])
		roll_overlay.open(p)
		await get_tree().create_timer(1.0).timeout
		roll_overlay.skip()
		await roll_overlay.closed
	await get_tree().create_timer(0.2).timeout
	for id in GameState.inventory.duplicate():
		var cell := _first_free_cell()
		if cell == Vector2i(-1, -1):
			break
		_place_pet(id, cell)
	print("SMOKE: placed pets=", pets.size())
	prep_left = 0.01
	await get_tree().create_timer(12.0).timeout
	print("SMOKE: wave=", GameState.wave, " spawned=", spawned_total, " hp=", GameState.base_hp, " coins=", GameState.coins, " kills=", GameState.kills, " floaters=", floaters.size(), " particles=", particles.size())
	if pets.size() > 0:
		selected_pet = pets[0]
		hud.show_pet_panel(pets[0])
		_on_upgrade_pressed()
		_on_sell_pressed()
	await get_tree().create_timer(0.5).timeout
	print("SMOKE OK")
	get_tree().quit()

# ------------------------------------------------------------------ слой эффектов

class FxLayer extends Node2D:
	var main
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var font: Font = PetsData.font
		for f in main.floaters:
			var t: float = f["t"]
			var a := clampf(1.0 - t / 1.1, 0.0, 1.0)
			var p: Vector2 = f["pos"] + Vector2(0, -36.0 * t)
			var sz := 20 if bool(f["big"]) else 14
			var c: Color = f["color"]
			draw_string(font, p - Vector2(70, 0), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 140, sz, Color(c.r, c.g, c.b, a))
		for pt in main.particles:
			var k: float = float(pt["t"]) / float(pt["life"])
			var c: Color = pt["color"]
			draw_circle(pt["pos"] as Vector2, maxf(float(pt["r"]) * (1.0 - k), 0.5), Color(c.r, c.g, c.b, clampf(1.0 - k, 0.0, 1.0)))
