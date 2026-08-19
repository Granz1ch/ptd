extends Node2D
## Враг, идущий по пути.

const TYPES := {
	"slime": {"hp": 1.0,  "speed": 60.0,  "dmg": 8,  "reward": 1.0,  "radius": 15.0, "color": Color("#59c135")},
	"rat":   {"hp": 0.55, "speed": 116.0, "dmg": 4,  "reward": 0.8,  "radius": 12.0, "color": Color("#b08a55")},
	"ogre":  {"hp": 3.2,  "speed": 40.0,  "dmg": 16, "reward": 2.4,  "radius": 20.0, "color": Color("#7b4fd1")},
	"boss":  {"hp": 16.0, "speed": 36.0,  "dmg": 35, "reward": 14.0, "radius": 26.0, "color": Color("#e33b4e")},
}

const BASE_HP := 42.0
const HP_GROWTH := 1.27

var main
var type_id := "slime"
var cfg := {}
var hp := 1.0
var hp_max := 1.0
var speed := 60.0
var reward := 5
var alive := true
var progress := 0.0
var seg := 0
var squish := 0.0
var facing := Vector2(1, 0)
var wobble := 0.0

func setup(etype: String, wave_num: int, main_ref) -> void:
	main = main_ref
	type_id = etype
	cfg = TYPES[etype]
	hp_max = BASE_HP * pow(HP_GROWTH, wave_num - 1) * float(cfg["hp"])
	hp = hp_max
	speed = float(cfg["speed"]) * (1.0 + 0.008 * float(wave_num))
	reward = int(round((5.0 + 1.4 * float(wave_num)) * float(cfg["reward"])))
	position = main.board.WAYPOINTS[0]
	wobble = randf() * 10.0
	z_index = 6

func _process(delta: float) -> void:
	if GameState.phase == "over":
		return
	var waypoints: Array = main.board.WAYPOINTS
	var move := speed * delta
	while move > 0.0 and seg < waypoints.size() - 1:
		var target: Vector2 = waypoints[seg + 1]
		var d := position.distance_to(target)
		if d <= move:
			position = target
			move -= d
			seg += 1
		else:
			var dir := (target - position) / d
			facing = dir
			position += dir * move
			move = 0.0
	progress += speed * delta
	squish = maxf(squish - delta * 3.5, 0.0)
	wobble += delta * (6.0 + speed * 0.05)
	if seg >= waypoints.size() - 1:
		reach_end()
		return
	queue_redraw()

func reach_end() -> void:
	if not alive:
		return
	alive = false
	GameState.damage_base(int(cfg["dmg"]))
	Sfx.play("leak", 1.0, -4.0)
	main.on_enemy_leak(self)
	queue_free()

func take_damage(dmg: float, from_pet) -> void:
	if not alive:
		return
	hp -= dmg
	squish = 0.6
	main.add_floater(position + Vector2(randf_range(-8, 8), -float(cfg["radius"]) - 8), str(int(round(dmg))), Color(1, 1, 1, 0.9), false)
	if hp <= 0.0:
		die(from_pet)
	else:
		Sfx.play("hit", randf_range(1.1, 1.3), -8.0)

func die(from_pet) -> void:
	alive = false
	GameState.kills += 1
	GameState.add_coins(reward)
	main.add_floater(position, "+%d" % reward, Color("#ffd76a"), true)
	main.spawn_burst(position, cfg["color"], int(cfg["radius"]))
	Sfx.play("kill", randf_range(0.95, 1.1), -6.0)
	if from_pet != null and is_instance_valid(from_pet):
		from_pet.kills += 1
	main.on_enemy_died(self)
	queue_free()

func _draw() -> void:
	var r: float = cfg["radius"]
	var col: Color = cfg["color"]
	# Приплюснутость при ударе + шаг.
	var sq := 0.18 * squish + 0.06 * sin(wobble)
	var sx := 1.0 + sq
	var sy := 1.0 - sq
	var hop := absf(sin(wobble)) * 2.0

	# Тень.
	draw_set_transform(Vector2(0, r * 0.8), 0.0, Vector2(sx * 1.05, 0.45))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.3))
	# Тело.
	draw_set_transform(Vector2(0, -hop), 0.0, Vector2(sx, sy))
	draw_circle(Vector2.ZERO, r, Color(col.r * 0.55, col.g * 0.55, col.b * 0.55))
	draw_circle(Vector2(0, -2), r * 0.92, col)
	draw_circle(Vector2(-r * 0.3, -r * 0.35), r * 0.28, Color(1, 1, 1, 0.25))

	# Детали по типам.
	match type_id:
		"rat":
			draw_circle(Vector2(-r * 0.5, -r * 0.8), r * 0.35, Color(col.r * 0.8, col.g * 0.7, col.b * 0.5))
			draw_circle(Vector2(r * 0.5, -r * 0.8), r * 0.35, Color(col.r * 0.8, col.g * 0.7, col.b * 0.5))
		"ogre":
			var horn := Color("#e8e0c8")
			draw_colored_polygon(PackedVector2Array([
				Vector2(-r * 0.7, -r * 0.55), Vector2(-r * 0.45, -r * 1.15), Vector2(-r * 0.25, -r * 0.6),
			]), horn)
			draw_colored_polygon(PackedVector2Array([
				Vector2(r * 0.7, -r * 0.55), Vector2(r * 0.45, -r * 1.15), Vector2(r * 0.25, -r * 0.6),
			]), horn)
		"boss":
			var gold := Color("#ffd24a")
			for i in 3:
				var cx := float(i - 1) * r * 0.45
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx - r * 0.18, -r * 0.85), Vector2(cx, -r * 1.4), Vector2(cx + r * 0.18, -r * 0.85),
				]), gold)
			draw_rect(Rect2(-r * 0.55, -r * 1.0, r * 1.1, r * 0.2), gold)

	# Глаза (смотрят по направлению движения).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var eye_off := facing * r * 0.25 + Vector2(0, -hop - r * 0.2)
	var eye_r := r * 0.22
	for s in [-1.0, 1.0]:
		var ep := eye_off + Vector2(s * r * 0.32, 0)
		draw_circle(ep, eye_r, Color.WHITE)
		draw_circle(ep + facing * eye_r * 0.4, eye_r * 0.55, Color(0.05, 0.06, 0.1))

	# Полоска HP.
	if hp < hp_max:
		var bw := r * 2.2
		var top := Vector2(-bw / 2, -hop - r - 12)
		draw_rect(Rect2(top.x, top.y, bw, 5), Color(0, 0, 0, 0.6))
		var pct := clampf(hp / hp_max, 0.0, 1.0)
		var hc := Color("#4ade67") if pct > 0.5 else (Color("#ffb020") if pct > 0.25 else Color("#ff4040"))
		draw_rect(Rect2(top.x + 1, top.y + 1, (bw - 2) * pct, 3), hc)
