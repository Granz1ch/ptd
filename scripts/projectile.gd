extends Node2D
## Снаряд питомца (самонаводящийся).

const SPEED := 640.0
const LIFE := 3.0

var main
var target  # Enemy
var from_pet
var dmg := 1.0
var color := Color.WHITE
var dir := Vector2.RIGHT
var life := LIFE

func setup(main_ref, ptarget, pfrom, pdmg: float, pcolor: Color) -> void:
	main = main_ref
	target = ptarget
	from_pet = pfrom
	dmg = pdmg
	color = pcolor
	dir = (ptarget.position - position).normalized()
	rotation = dir.angle()
	z_index = 7

func _process(delta: float) -> void:
	life -= delta
	var done := life <= 0.0
	if is_instance_valid(target) and target.alive:
		var to_t := target.position - position
		if to_t.length() < SPEED * delta + 10.0 + float(target.cfg["radius"]) * 0.4:
			target.take_damage(dmg, from_pet)
			queue_free()
			return
		dir = to_t.normalized()
	position += dir * SPEED * delta
	rotation = dir.angle()
	if done or position.x < -60 or position.x > 1340 or position.y < -60 or position.y > 780:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	# Хвост.
	for i in 3:
		var t := (i + 1) * 9.0
		draw_circle(-dir * t, 4.5 - i * 1.2, Color(color.r, color.g, color.b, 0.22 - 0.06 * i))
	# Ядро.
	draw_circle(Vector2.ZERO, 5.5, Color(color.r, color.g, color.b, 0.35))
	draw_circle(Vector2.ZERO, 3.5, color)
	draw_circle(Vector2.ZERO, 1.6, Color(1, 1, 1, 0.85))
