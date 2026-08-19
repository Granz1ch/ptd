extends Control
## Оверлей броска костей: карусель карт питомцев в стиле кейс-опенинга.

signal closed(pet_id: String)

const CARD_W := 150.0
const CARD_H := 210.0
const GAP := 10.0
const STEP := CARD_W + GAP
const N_CARDS := 46
const RESULT_INDEX := 40
const STRIP_W := 880.0
const STRIP_TOP := -175.0  # относительно центра экрана
const STRIP_BOTTOM := 35.0

var main
var rolling := false
var result_pet := {}
var rng := RandomNumberGenerator.new()

var strip: Control
var strip_inner: Control
var flash_rect: ColorRect
var info_lbl: Label
var sub_lbl: Label
var skip_btn: Button
var rays: Rays

var _tw: Tween
var _close_tw: Tween
var _last_tick_idx := -99999

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rng.randomize()

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var title := Label.new()
	title.text = "БРОСОК КОСТЕЙ"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#ffd76a"))
	_anchor_center(title, -440, -335, 440, -285, true)

	sub_lbl = Label.new()
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.add_theme_color_override("font_color", Color("#93a4bb"))
	_anchor_center(sub_lbl, -440, -285, 440, -255, true)
	add_child(sub_lbl)

	strip = Control.new()
	strip.clip_contents = true
	_anchor_center(strip, -STRIP_W / 2.0, STRIP_TOP, STRIP_W / 2.0, STRIP_BOTTOM, false)
	add_child(strip)

	strip_inner = Control.new()
	strip.add_child(strip_inner)

	flash_rect = ColorRect.new()
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	_anchor_center(flash_rect, -STRIP_W / 2.0, STRIP_TOP, STRIP_W / 2.0, STRIP_BOTTOM, false)
	add_child(flash_rect)

	var marker := Marker.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_center(marker, -STRIP_W / 2.0, STRIP_TOP - 8.0, STRIP_W / 2.0, STRIP_BOTTOM + 8.0, false)
	add_child(marker)

	rays = Rays.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.visible = false
	_anchor_center(rays, -170.0, STRIP_TOP - 155.0, 170.0, STRIP_BOTTOM + 155.0, false)
	add_child(rays)

	info_lbl = Label.new()
	info_lbl.add_theme_font_size_override("font_size", 26)
	info_lbl.add_theme_color_override("font_color", Color.WHITE)
	info_lbl.add_theme_constant_override("outline_size", 8)
	info_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_anchor_center(info_lbl, -440, 48, 440, 92, true)
	add_child(info_lbl)

	skip_btn = Button.new()
	skip_btn.text = "Пропустить"
	skip_btn.add_theme_font_size_override("font_size", 15)
	_style_skip(skip_btn)
	skip_btn.pressed.connect(func() -> void: skip())
	_anchor_center(skip_btn, 300, 100, 436, 142, false)
	add_child(skip_btn)

func _anchor_center(c: Control, l: float, t: float, r: float, b: float, center_text: bool) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b
	if c is Label and center_text:
		(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(c)

func _style_skip(btn: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#22304a")
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color("#2e4166")
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#e8eef7"))

# ------------------------------------------------------------------ запуск

func open(pet: Dictionary) -> void:
	result_pet = pet
	visible = true
	rolling = true
	_last_tick_idx = -99999
	info_lbl.text = ""
	sub_lbl.text = "Кость катится… удачи!"
	rays.visible = false
	flash_rect.color = Color(1, 1, 1, 0)
	skip_btn.visible = true

	for c in strip_inner.get_children():
		c.queue_free()

	var cards_arr: Array[Card] = []
	for i in N_CARDS:
		var p: Dictionary
		if i == RESULT_INDEX:
			p = pet
		elif i == RESULT_INDEX - 1 or i == RESULT_INDEX + 1:
			p = _tease_pet()
		else:
			p = PetsData.roll_pet(rng)
		var card := Card.new(p)
		card.position = Vector2(float(i) * STEP, 0.0)
		card.size = Vector2(CARD_W, CARD_H)
		strip_inner.add_child(card)
		cards_arr.append(card)
	_cards = cards_arr

	# Стартовая и конечная позиции карусели.
	var center_x := STRIP_W / 2.0
	strip_inner.position.x = center_x - (2.0 * STEP + CARD_W / 2.0)
	var jitter := rng.randf_range(-56.0, 56.0)
	var final_x := center_x - (float(RESULT_INDEX) * STEP + CARD_W / 2.0) + jitter

	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(strip_inner, "position:x", final_x, 4.4).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_tw.finished.connect(_on_landed)

func skip() -> void:
	if not visible:
		return
	if rolling:
		if _tw != null and _tw.is_valid():
			_tw.kill()
		strip_inner.position.x = STRIP_W / 2.0 - (float(RESULT_INDEX) * STEP + CARD_W / 2.0)
		_on_landed()
	elif _close_tw != null and _close_tw.is_valid():
		_close_tw.kill()
		_close()

func _tease_pet() -> Dictionary:
	## Соседние с результатом карты — всегда высокие редкости (драйв!).
	var hi: Array = ["legendary", "mythic", "galactic", "plasma", "transcendent", "god"]
	var rid: String = hi[rng.randi_range(0, hi.size() - 1)]
	return PetsData.random_pet_of_rarity(rid, rng)

var _cards: Array[Card] = []

func _process(_delta: float) -> void:
	if rolling:
		var center_coord := STRIP_W / 2.0 - strip_inner.position.x
		var idx := int(floor(center_coord / STEP))
		if idx != _last_tick_idx:
			_last_tick_idx = idx
			Sfx.play("tick", randf_range(0.95, 1.05), -8.0)

func _on_landed() -> void:
	var exact := STRIP_W / 2.0 - (float(RESULT_INDEX) * STEP + CARD_W / 2.0)
	_tw = create_tween()
	_tw.tween_property(strip_inner, "position:x", exact, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.finished.connect(_reveal)

func _reveal() -> void:
	rolling = false
	skip_btn.text = "Забрать"
	var rid: String = result_pet["rarity"]
	var rc: Color = PetsData.rarity_color(rid)
	var tier: int = PetsData.rarity_tier(rid)

	for i in _cards.size():
		var c: Card = _cards[i]
		if i == RESULT_INDEX:
			c.landed = true
		else:
			c.dimmed = true
		c.queue_redraw()

	var card: Card = _cards[RESULT_INDEX]
	card.pivot_offset = card.size / 2.0
	var pop := create_tween()
	pop.tween_property(card, "scale", Vector2(1.16, 1.16), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(card, "scale", Vector2(1.0, 1.0), 0.12)

	flash_rect.color = Color(rc.r, rc.g, rc.b, 0.0)
	var fl := create_tween()
	fl.tween_property(flash_rect, "color:a", 0.55, 0.10)
	fl.tween_property(flash_rect, "color:a", 0.0, 0.55)

	if tier >= 3:
		rays.ray_color = rc
		rays.visible = true

	Sfx.win_for_tier(tier)
	info_lbl.text = "%s  ·  %s" % [result_pet["name"], PetsData.rarity_ru(rid)]
	info_lbl.add_theme_color_override("font_color", rc)
	sub_lbl.text = "ПОЛУЧЕНО!  Шанс был 1 из %d" % PetsData.rarity_one_in(rid)

	var wait := 1.0 if tier < 3 else 1.6
	if _close_tw != null and _close_tw.is_valid():
		_close_tw.kill()
	_close_tw = create_tween()
	_close_tw.tween_interval(wait)
	_close_tw.tween_callback(_close)

func _close() -> void:
	visible = false
	skip_btn.text = "Пропустить"
	closed.emit(result_pet["id"])

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			skip()
			get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ элементы

class Card extends Control:
	var pet: Dictionary
	var landed := false
	var dimmed := false

	func _init(p: Dictionary) -> void:
		pet = p

	func _draw() -> void:
		var rid: String = pet["rarity"]
		var rc: Color = PetsData.rarity_color(rid)
		var r := Rect2(Vector2.ZERO, size)
		var bg := Color(0.05, 0.075, 0.12, 0.98)
		if landed:
			bg = Color(0.09, 0.13, 0.21, 0.98)
		draw_rect(r, bg)
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(rc.r, rc.g, rc.b, 0.05))
		draw_rect(r, rc, false, 2.5)

		# Редкость сверху (draw_string центрует внутри [pos.x, pos.x + width]).
		draw_string(PetsData.font, Vector2(0, 26.0), PetsData.rarity_ru(rid), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, rc)
		# Портрет.
		var pc := Vector2(size.x / 2.0, 92.0)
		var icon: Texture2D = PetsData.icon(pet["id"])
		draw_circle(pc, 48.0, Color(0.03, 0.05, 0.08, 0.9))
		draw_texture_rect(icon, Rect2(pc.x - 44, pc.y - 44, 88, 88))
		draw_arc(pc, 48.0, 0, TAU, 48, rc, 2.5, true)
		if landed:
			draw_arc(pc, 53.0, 0, TAU, 48, Color(1, 1, 1, 0.85), 2.0, true)
			draw_arc(pc, 57.0, 0, TAU, 48, Color(rc.r, rc.g, rc.b, 0.4), 2.0, true)
		# Имя и шанс.
		draw_string(PetsData.font, Vector2(4, 168.0), pet["name"], HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 15, Color.WHITE)
		draw_string(PetsData.font, Vector2(0, 188.0), "1 из %d" % PetsData.rarity_one_in(rid), HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(0.6, 0.67, 0.78))
		# DPS мелко.
		draw_string(PetsData.font, Vector2(0, 205.0), "DPS %.0f" % (float(pet["dmg"]) * float(pet["rate"])), HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.45, 0.52, 0.63))
		if dimmed:
			draw_rect(r, Color(0, 0, 0, 0.45))

class Marker extends Control:
	func _draw() -> void:
		var cx := size.x / 2.0
		draw_line(Vector2(cx, 0), Vector2(cx, size.y), Color(1, 0.85, 0.35, 0.95), 3.0)
		var gold := Color("#ffd76a")
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 10, 0), Vector2(cx + 10, 0), Vector2(cx, 14),
		]), gold)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 10, size.y), Vector2(cx + 10, size.y), Vector2(cx, size.y - 14),
		]), gold)

class Rays extends Control:
	var ray_color := Color.WHITE
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var n := 14
		var alpha := 0.10 + 0.06 * sin(t * 4.0)
		for i in n:
			var a := TAU * float(i) / float(n) + t * 0.7
			var w := 0.24
			var r1 := 58.0
			var r2 := 165.0
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(cos(a - w), sin(a - w)) * r1,
				c + Vector2(cos(a + w), sin(a + w)) * r1,
				c + Vector2(cos(a + w), sin(a + w)) * r2,
				c + Vector2(cos(a - w), sin(a - w)) * r2,
			]), Color(ray_color.r, ray_color.g, ray_color.b, alpha))
