extends Node2D
## Питомец-башня на карте.

const MAX_LEVEL := 10
const DPS_MULT := 1.45      # множитель урона за уровень
const RANGE_PER_LVL := 4.0  # прирост дальности за уровень
const UP_COST_MULT := 1.6   # рост цены улучшения

var main
var data := {}
var cell := Vector2i.ZERO
var level := 1
var kills := 0
var spent_coins := 0
var cooldown := 0.0
var flash := 0.0
var bob_t := 0.0

func setup(pdata: Dictionary, main_ref, pcell: Vector2i) -> void:
	data = pdata
	main = main_ref
	cell = pcell
	position = main.board.cell_center(pcell)
	bob_t = randf() * 10.0

func tint() -> Color:
	return PetsData.rarity_color(data["rarity"])

func dmg_per_shot() -> float:
	return float(data["dmg"]) * pow(DPS_MULT, level - 1)

func dps() -> float:
	return dmg_per_shot() * float(data["rate"])

func range_px() -> float:
	return float(data["range"]) + RANGE_PER_LVL * float(level - 1)

func upgrade_cost() -> int:
	return int(round(float(data["up_base"]) * pow(UP_COST_MULT, level - 1)))

func is_max_level() -> bool:
	return level >= MAX_LEVEL

func sell_value() -> int:
	return 15 + int(round(spent_coins * 0.6))

func level_up() -> void:
	level += 1

func _process(delta: float) -> void:
	bob_t += delta
	flash = maxf(flash - delta * 5.0, 0.0)
	cooldown -= delta
	if cooldown <= 0.0 and GameState.phase != "over":
		var target := _find_target()
		if target != null:
			cooldown = 1.0 / float(data["rate"])
			flash = 1.0
			main.spawn_projectile(self, target, dmg_per_shot())
	queue_redraw()

func _find_target():
	var best = null
	var best_prog := -1.0
	var r := range_px()
	for e in main.enemies:
		if is_instance_valid(e) and e.alive and e.progress > best_prog:
			if e.position.distance_squared_to(position) <= r * r:
				best_prog = e.progress
				best = e
	return best

func _draw() -> void:
	var bob := sin(bob_t * 2.6 + float(cell.x)) * 2.0
	var c := Vector2(0, bob)
	var rc := tint()
	var tier: int = PetsData.rarity_tier(data["rarity"])

	# Подсветка выбранного.
	if main != null and main.selected_pet == self:
		draw_arc(c, 33.0, 0, TAU, 40, Color(1, 1, 1, 0.9), 2.0, true)

	# Аура редкости.
	if tier >= 4:
		var pulse := 0.5 + 0.5 * sin(bob_t * 3.0)
		draw_circle(c, 30.0 + pulse * 3.0, Color(rc.r, rc.g, rc.b, 0.10 + 0.08 * pulse))
		draw_arc(c, 31.0 + pulse * 3.0, 0, TAU, 40, Color(rc.r, rc.g, rc.b, 0.35 + 0.2 * pulse), 2.0, true)

	# Токен с портретом.
	draw_circle(c, 27.0, Color(0.04, 0.06, 0.09, 0.85))
	var icon: Texture2D = PetsData.icon(data["id"])
	draw_texture_rect(icon, Rect2(c.x - 23, c.y - 23, 46, 46))
	draw_arc(c, 27.0, 0, TAU, 48, rc, 3.0, true)

	# Вспышка выстрела.
	if flash > 0.0:
		draw_arc(c, 30.0, 0, TAU, 32, Color(1, 1, 1, flash * 0.7), 3.0, true)

	# Бейдж уровня.
	if level > 1:
		var p := c + Vector2(19, 19)
		draw_rect(Rect2(p.x - 10, p.y - 9, 20, 16), Color(0.05, 0.07, 0.1, 0.92))
		draw_rect(Rect2(p.x - 10, p.y - 9, 20, 16), rc, false, 1.0)
		draw_string(PetsData.font, p + Vector2(-10, 4), str(level), HORIZONTAL_ALIGNMENT_CENTER, 20, 11, Color.WHITE)
