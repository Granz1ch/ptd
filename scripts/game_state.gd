extends Node
## Автозагрузка GameState: монеты, база, волна, фаза, инвентарь.

signal coins_changed(coins: int)
signal base_hp_changed(hp: int, max_hp: int)
signal wave_changed(wave: int)
signal phase_changed(phase: String)
signal inventory_changed
signal game_over

const START_COINS := 260
const BASE_HP := 100

var coins := 0
var wave := 0
var base_hp := BASE_HP
var kills := 0
var rolls := 0
var phase := "menu"  # menu | prep | wave | intermission | over
var inventory: Array[String] = []  # id питомцев (могут повторяться)

var _max_wave_reached := 0

func reset() -> void:
	coins = START_COINS
	wave = 0
	base_hp = BASE_HP
	kills = 0
	rolls = 0
	_max_wave_reached = 0
	inventory.clear()
	set_phase("menu")
	coins_changed.emit(coins)
	base_hp_changed.emit(base_hp, BASE_HP)
	wave_changed.emit(0)
	inventory_changed.emit()

func set_phase(p: String) -> void:
	if phase == p:
		return
	phase = p
	phase_changed.emit(p)

func set_wave(w: int) -> void:
	wave = w
	_max_wave_reached = maxi(_max_wave_reached, w)
	wave_changed.emit(w)

func add_coins(v: int) -> void:
	coins += v
	if v != 0:
		coins_changed.emit(coins)

func try_spend(v: int) -> bool:
	if coins < v:
		return false
	coins -= v
	coins_changed.emit(coins)
	return true

func damage_base(v: int) -> void:
	if phase == "over":
		return
	base_hp = maxi(base_hp - v, 0)
	base_hp_changed.emit(base_hp, BASE_HP)
	if base_hp <= 0:
		set_phase("over")
		game_over.emit()

func add_to_inventory(id: String) -> void:
	inventory.append(id)
	inventory_changed.emit()

func remove_from_inventory(id: String) -> bool:
	var idx := inventory.find(id)
	if idx == -1:
		return false
	inventory.remove_at(idx)
	inventory_changed.emit()
	return true

func inventory_counts() -> Array:
	## Возвращает [{id, count}] в порядке появления.
	var order: Array[String] = []
	var counts := {}
	for id in inventory:
		if not counts.has(id):
			order.append(id)
			counts[id] = 0
		counts[id] = int(counts[id]) + 1
	var res: Array = []
	for id in order:
		res.append({"id": id, "count": int(counts[id])})
	return res
