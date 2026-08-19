extends Node
## Автозагрузка PetsData: редкости, питомцы, иконки, рандом костей.

## Редкости и их шансы (номинальные "1 из N").
var RARITIES := {
	"common":       {"name": "Common",       "ru": "Обычный",         "one_in": 2,     "tier": 0, "color": Color("#9aa5b1")},
	"rare":         {"name": "Rare",         "ru": "Редкий",          "one_in": 4,     "tier": 1, "color": Color("#4d9fff")},
	"epic":         {"name": "Epic",         "ru": "Эпический",       "one_in": 10,    "tier": 2, "color": Color("#b153ff")},
	"legendary":    {"name": "Legendary",    "ru": "Легендарный",     "one_in": 20,    "tier": 3, "color": Color("#ffaa2b")},
	"mythic":       {"name": "Mythic",       "ru": "Мифический",      "one_in": 50,    "tier": 4, "color": Color("#ff3b5c")},
	"galactic":     {"name": "Galactic",     "ru": "Галактический",   "one_in": 125,   "tier": 5, "color": Color("#35d6ff")},
	"plasma":       {"name": "Plasma",       "ru": "Плазменный",      "one_in": 350,   "tier": 6, "color": Color("#ff5ef0")},
	"transcendent": {"name": "Transcendent", "ru": "Трансцендентный", "one_in": 1000,  "tier": 7, "color": Color("#f2f7ff")},
	"god":          {"name": "GOD OF PETS",  "ru": "БОГ ПИТОМЦЕВ",   "one_in": 10000, "tier": 8, "color": Color("#ffd24a")},
}

## Порядок редкостей от низкой к высокой.
var RARITY_ORDER: Array[String] = [
	"common", "rare", "epic", "legendary", "mythic",
	"galactic", "plasma", "transcendent", "god",
]

## Все питомцы: урон за выстрел, скорость атаки (выстр./сек), дальность (px),
## база стоимости улучшения. Арт: res://assets/pets/<id>.png
var PETS := [
	# --- Common (1 из 2) ---
	{"id": "hamster",   "name": "Хомяк",   "rarity": "common",  "dmg": 5.0,   "rate": 2.0,  "range": 115.0, "up_base": 45},
	{"id": "chick",     "name": "Цыпа",    "rarity": "common",  "dmg": 7.0,   "rate": 1.6,  "range": 105.0, "up_base": 45},
	{"id": "snail",     "name": "Улитка",  "rarity": "common",  "dmg": 16.0,  "rate": 0.55, "range": 100.0, "up_base": 50},
	{"id": "goldfish",  "name": "Рыбка",   "rarity": "common",  "dmg": 6.0,   "rate": 2.2,  "range": 135.0, "up_base": 50},
	# --- Rare (1 из 4) ---
	{"id": "cat",       "name": "Котик",   "rarity": "rare",    "dmg": 10.0,  "rate": 2.2,  "range": 120.0, "up_base": 95},
	{"id": "puppy",     "name": "Пёсик",   "rarity": "rare",    "dmg": 14.0,  "rate": 1.7,  "range": 112.0, "up_base": 100},
	{"id": "bunny",     "name": "Зайка",   "rarity": "rare",    "dmg": 8.0,   "rate": 3.4,  "range": 108.0, "up_base": 100},
	# --- Epic (1 из 10) ---
	{"id": "fox",       "name": "Лис",     "rarity": "epic",    "dmg": 18.0,  "rate": 2.5,  "range": 125.0, "up_base": 175},
	{"id": "bear",      "name": "Медведь", "rarity": "epic",    "dmg": 45.0,  "rate": 1.0,  "range": 100.0, "up_base": 185},
	{"id": "owl",       "name": "Сова",    "rarity": "epic",    "dmg": 15.0,  "rate": 3.5,  "range": 155.0, "up_base": 185},
	# --- Legendary (1 из 20) ---
	{"id": "lion",      "name": "Лев",     "rarity": "legendary", "dmg": 34.0, "rate": 2.6, "range": 120.0, "up_base": 330},
	{"id": "panda",     "name": "Панда",   "rarity": "legendary", "dmg": 80.0, "rate": 1.15, "range": 112.0, "up_base": 345},
	# --- Mythic (1 из 50) ---
	{"id": "unicorn",   "name": "Единорог", "rarity": "mythic", "dmg": 60.0,  "rate": 2.8,  "range": 140.0, "up_base": 620},
	{"id": "dragon",    "name": "Дракончик", "rarity": "mythic", "dmg": 55.0, "rate": 3.0,  "range": 125.0, "up_base": 640},
	# --- Galactic (1 из 125) ---
	{"id": "alien",     "name": "Галактик", "rarity": "galactic", "dmg": 110.0, "rate": 2.8, "range": 150.0, "up_base": 1100},
	{"id": "starwhale", "name": "Звёздный кит", "rarity": "galactic", "dmg": 95.0, "rate": 3.4, "range": 165.0, "up_base": 1150},
	# --- Plasma (1 из 350) ---
	{"id": "plasmadog", "name": "Плазмик", "rarity": "plasma",  "dmg": 205.0, "rate": 2.8,  "range": 150.0, "up_base": 2000},
	{"id": "cometfox",  "name": "Комета",  "rarity": "plasma",  "dmg": 430.0, "rate": 1.4,  "range": 135.0, "up_base": 2100},
	# --- Transcendent (1 из 1000) ---
	{"id": "trex",      "name": "Ти-Рекс", "rarity": "transcendent", "dmg": 385.0, "rate": 2.8, "range": 140.0, "up_base": 3800},
	{"id": "kraken",    "name": "Кракен",  "rarity": "transcendent", "dmg": 300.0, "rate": 3.6, "range": 160.0, "up_base": 4000},
	# --- GOD OF PETS (1 из 10000) ---
	{"id": "godpet",    "name": "БОГ ПИТОМЦЕВ", "rarity": "god", "dmg": 800.0, "rate": 2.9, "range": 175.0, "up_base": 7500},
]

const ICON_SIZE := 160

var font: Font
var _by_id := {}
var _icons := {}

func _ready() -> void:
	font = load("res://assets/fonts/RussoOne-Regular.ttf")
	for p in PETS:
		_by_id[p["id"]] = p
	# Строим все иконки сразу, чтобы не лагало на первом броске костей.
	for p in PETS:
		icon(p["id"])

## Иконка питомца (круглая, с мягким краем), строется один раз.
func icon(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	var tex: Texture2D = load("res://assets/pets/%s.png" % id)
	var img := tex.get_image()
	var side: int = mini(img.get_width(), img.get_height())
	var ox: int = (img.get_width() - side) / 2
	var oy: int = (img.get_height() - side) / 2
	img = img.get_region(Rect2i(ox, oy, side, side))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
	# Круглая маска с мягким краем.
	var c := ICON_SIZE / 2.0
	for y in ICON_SIZE:
		for x in ICON_SIZE:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length() / (c - 2.0)
			if d > 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d > 0.94:
				var px := img.get_pixel(x, y)
				px.a = clampf((1.0 - d) / 0.06, 0.0, 1.0)
				img.set_pixel(x, y, px)
	var it := ImageTexture.create_from_image(img)
	_icons[id] = it
	return it

func pet(id: String) -> Dictionary:
	return _by_id.get(id, {})

func pets_of_rarity(rarity: String) -> Array:
	var res: Array = []
	for p in PETS:
		if p["rarity"] == rarity:
			res.append(p)
	return res

func rarity(rarity_id: String) -> Dictionary:
	return RARITIES[rarity_id]

func rarity_color(rarity_id: String) -> Color:
	return RARITIES[rarity_id]["color"]

func rarity_tier(rarity_id: String) -> int:
	return RARITIES[rarity_id]["tier"]

func rarity_ru(rarity_id: String) -> String:
	return RARITIES[rarity_id]["ru"]

func rarity_one_in(rarity_id: String) -> int:
	return RARITIES[rarity_id]["one_in"]

## Бросок кости: взвешенный выбор редкости (вес = 1 / "1 из N").
func roll_rarity(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	var weights := {}
	for rid in RARITY_ORDER:
		var w := 1.0 / float(RARITIES[rid]["one_in"])
		weights[rid] = w
		total += w
	var pick := rng.randf() * total
	for rid in RARITY_ORDER:
		pick -= weights[rid]
		if pick <= 0.0:
			return rid
	return "common"

## Полный результат броска: конкретный питомец.
func roll_pet(rng: RandomNumberGenerator) -> Dictionary:
	var rid := roll_rarity(rng)
	var pool := pets_of_rarity(rid)
	return pool[rng.randi_range(0, pool.size() - 1)]

## Случайный питомец заданной редкости (для смоук-теста).
func random_pet_of_rarity(rarity_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var pool := pets_of_rarity(rarity_id)
	return pool[rng.randi_range(0, pool.size() - 1)]
