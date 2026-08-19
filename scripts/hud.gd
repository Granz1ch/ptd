extends CanvasLayer
## Весь UI: верхняя панель, нижняя панель с костью и инвентарём,
## панель питомца, баннеры, меню и экран поражения.

signal start_requested
signal roll_requested
signal slot_pressed(id: String)
signal upgrade_pressed
signal sell_pressed
signal restart_pressed
signal skip_wave_pressed
signal mute_toggled(muted_on: bool)

const GOLD := Color("#ffd76a")
const TEXT := Color("#e8eef7")
const DIM := Color("#93a4bb")
const PANEL_BG := Color(0.055, 0.075, 0.12, 0.96)
const PANEL_BORDER := Color("#2a3a55")

var main

var root: Control
var coins_lbl: Label
var hp_bar: ProgressBar
var hp_lbl: Label
var wave_lbl: Label
var status_lbl: Label
var mute_btn: Button
var dice_btn: Button
var inv_box: HBoxContainer
var prep_box: Control
var prep_time_lbl: Label
var banner_lbl: Label
var pet_panel: Control
var pp_portrait: TextureRect
var pp_name: Label
var pp_rarity: Label
var pp_stats: Label
var pp_up_btn: Button
var pp_sell_btn: Button
var menu: Control
var gameover: Control
var go_stats: Label
var toast_lbl: Label

var _status_cache := ""
var _toast_tw: Tween
var _banner_tw: Tween

func _ready() -> void:
	layer = 10
	var font: Font = PetsData.font
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 15

	root = Control.new()
	root.theme = theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_bar()
	_build_bottom_bar()
	_build_prep_banner()
	_build_banner()
	_build_pet_panel()
	_build_menu()
	_build_gameover()
	_build_toast()

	GameState.coins_changed.connect(_on_coins)
	GameState.base_hp_changed.connect(_on_hp)
	GameState.wave_changed.connect(_on_wave)
	GameState.inventory_changed.connect(refresh_inventory)

	refresh_all()

# ------------------------------------------------------------------ каркас

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _panel_style(border: Color = PANEL_BORDER, bg: Color = PANEL_BG, radius := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

func _style_button(btn: Button, kind: String) -> void:
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	match kind:
		"primary":
			normal = _make_btn_box(Color("#f7c948"), Color("#3a2c07"))
			hover = _make_btn_box(Color("#ffe07a"), Color("#3a2c07"))
			pressed = _make_btn_box(Color("#d9a92f"), Color("#3a2c07"))
			btn.add_theme_color_override("font_color", Color("#3a2c07"))
			btn.add_theme_color_override("font_hover_color", Color("#241a02"))
			btn.add_theme_color_override("font_pressed_color", Color("#241a02"))
			btn.add_theme_color_override("font_disabled_color", Color("#6b5a2a"))
		"danger":
			normal = _make_btn_box(Color("#c0392b"), Color.WHITE)
			hover = _make_btn_box(Color("#e74c3c"), Color.WHITE)
			pressed = _make_btn_box(Color("#96281b"), Color.WHITE)
		_:
			normal = _make_btn_box(Color("#22304a"), TEXT)
			hover = _make_btn_box(Color("#2e4166"), TEXT)
			pressed = _make_btn_box(Color("#182338"), TEXT)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", _make_btn_box(Color("#1a2233"), Color("#5c6b80")))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _make_btn_box(bg: Color, _fg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb

# ------------------------------------------------------------------ верхняя панель

func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_top = 6
	panel.offset_bottom = 54
	root.add_child(panel)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)

	var coin_box := HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 7)
	coin_box.add_child(CoinIcon.new())
	coins_lbl = _label("0", 19, GOLD)
	coins_lbl.custom_minimum_size = Vector2(74, 0)
	coin_box.add_child(coins_lbl)
	box.add_child(coin_box)

	var hp_box := HBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 7)
	hp_box.add_child(HeartIcon.new())
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(150, 16)
	hp_bar.min_value = 0
	hp_bar.max_value = GameState.BASE_HP
	hp_bar.value = GameState.BASE_HP
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", _bar_bg())
	hp_bar.add_theme_stylebox_override("fill", _bar_fill(Color("#4ade67")))
	hp_box.add_child(hp_bar)
	hp_lbl = _label("100", 16, TEXT)
	hp_lbl.custom_minimum_size = Vector2(60, 0)
	hp_box.add_child(hp_lbl)
	box.add_child(hp_box)

	wave_lbl = _label("Волна 0", 19, Color("#8fd0ff"))
	box.add_child(wave_lbl)

	status_lbl = _label("", 15, DIM)
	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status_lbl)

	mute_btn = Button.new()
	mute_btn.text = "Звук: вкл"
	_style_button(mute_btn, "dark")
	mute_btn.pressed.connect(func() -> void:
		Sfx.muted = not Sfx.muted
		mute_btn.text = "Звук: вкл" if not Sfx.muted else "Звук: выкл"
		if not Sfx.muted:
			Sfx.play("click")
	)
	box.add_child(mute_btn)

func _bar_bg() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.set_corner_radius_all(5)
	return sb

func _bar_fill(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(5)
	return sb

# ------------------------------------------------------------------ нижняя панель

func _build_bottom_bar() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_top = -96
	panel.offset_bottom = -8
	root.add_child(panel)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	dice_btn = Button.new()
	dice_btn.text = "  Бросить кости — 50"
	dice_btn.add_theme_font_size_override("font_size", 18)
	_style_button(dice_btn, "primary")
	dice_btn.custom_minimum_size = Vector2(252, 64)
	dice_btn.pressed.connect(func() -> void: roll_requested.emit())
	var dice_icon := DiceIcon.new()
	dice_icon.position = Vector2(12, 18)
	dice_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dice_btn.add_child(dice_icon)
	box.add_child(dice_btn)

	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.08)
	sep.custom_minimum_size = Vector2(2, 56)
	box.add_child(sep)

	var inv_title := _label("Питомцы:", 15, DIM)
	inv_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(inv_title)

	inv_box = HBoxContainer.new()
	inv_box.add_theme_constant_override("separation", 8)
	inv_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(inv_box)

	var hint := _label("R — кости · клик по питомцу — прокачка", 13, Color(0.55, 0.62, 0.74))
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(170, 0)
	box.add_child(hint)

# ------------------------------------------------------------------ баннеры

func _build_prep_banner() -> void:
	prep_box = PanelContainer.new()
	prep_box.add_theme_stylebox_override("panel", _panel_style(Color("#3d5a80")))
	prep_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	prep_box.offset_top = 70
	prep_box.offset_left = -210
	prep_box.offset_right = 210
	prep_box.visible = false
	root.add_child(prep_box)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	prep_box.add_child(box)

	var title := _label("РАССТАНОВКА", 20, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	prep_time_lbl = _label("30", 34, TEXT)
	prep_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(prep_time_lbl)

	var hint := _label("Бросай кости, выбивай питомцев и ставь их на карту!\nКликни по питомцу в инвентаре, затем — по свободной клетке.", 13, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	var skip := Button.new()
	skip.text = "Начать волну сейчас"
	_style_button(skip, "dark")
	skip.pressed.connect(func() -> void: skip_wave_pressed.emit())
	box.add_child(skip)

func _build_banner() -> void:
	banner_lbl = _label("", 46, TEXT)
	banner_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_lbl.add_theme_constant_override("outline_size", 10)
	banner_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	banner_lbl.modulate = Color(1, 1, 1, 0)
	root.add_child(banner_lbl)

func _build_toast() -> void:
	toast_lbl = _label("", 17, Color("#ff9c74"))
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_lbl.offset_left = -260
	toast_lbl.offset_right = 260
	toast_lbl.offset_top = -130
	toast_lbl.offset_bottom = -104
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl.modulate = Color(1, 1, 1, 0)
	toast_lbl.add_theme_constant_override("outline_size", 6)
	toast_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	root.add_child(toast_lbl)

func banner(text: String, color: Color) -> void:
	banner_lbl.text = text
	banner_lbl.add_theme_color_override("font_color", color)
	banner_lbl.modulate = Color(1, 1, 1, 1)
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	_banner_tw = create_tween()
	_banner_tw.tween_interval(1.1)
	_banner_tw.tween_property(banner_lbl, "modulate:a", 0.0, 0.7)

func toast(text: String) -> void:
	toast_lbl.text = text
	toast_lbl.modulate = Color(1, 1, 1, 1)
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.0)
	_toast_tw.tween_property(toast_lbl, "modulate:a", 0.0, 0.6)

# ------------------------------------------------------------------ панель питомца

func _build_pet_panel() -> void:
	pet_panel = PanelContainer.new()
	pet_panel.add_theme_stylebox_override("panel", _panel_style())
	pet_panel.anchor_left = 1.0
	pet_panel.anchor_right = 1.0
	pet_panel.anchor_top = 0.5
	pet_panel.anchor_bottom = 0.5
	pet_panel.offset_left = -330
	pet_panel.offset_right = -12
	pet_panel.offset_top = -160
	pet_panel.offset_bottom = 160
	pet_panel.visible = false
	root.add_child(pet_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	pet_panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)

	pp_portrait = TextureRect.new()
	pp_portrait.custom_minimum_size = Vector2(84, 84)
	pp_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pp_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	head.add_child(pp_portrait)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_theme_constant_override("separation", 2)
	head.add_child(name_col)

	pp_name = _label("", 21, TEXT)
	name_col.add_child(pp_name)

	pp_rarity = _label("", 15, GOLD)
	name_col.add_child(pp_rarity)

	pp_stats = _label("", 14, DIM)
	pp_stats.add_theme_constant_override("line_separation", 4)
	box.add_child(pp_stats)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	box.add_child(btns)

	pp_up_btn = Button.new()
	_style_button(pp_up_btn, "primary")
	pp_up_btn.custom_minimum_size = Vector2(170, 42)
	pp_up_btn.pressed.connect(func() -> void: upgrade_pressed.emit())
	btns.add_child(pp_up_btn)

	pp_sell_btn = Button.new()
	_style_button(pp_sell_btn, "danger")
	pp_sell_btn.custom_minimum_size = Vector2(120, 42)
	pp_sell_btn.pressed.connect(func() -> void: sell_pressed.emit())
	btns.add_child(pp_sell_btn)

	var close_btn := Button.new()
	close_btn.text = "✕"
	_style_button(close_btn, "dark")
	close_btn.pressed.connect(func() -> void:
		if main != null:
			main.deselect_pet()
	)
	btns.add_child(close_btn)

func show_pet_panel(pet) -> void:
	if pet == null:
		hide_pet_panel()
		return
	pet_panel.visible = true
	update_pet_panel(pet)

func update_pet_panel(pet) -> void:
	if pet == null or not is_instance_valid(pet):
		hide_pet_panel()
		return
	var data: Dictionary = pet.data
	pp_portrait.texture = PetsData.icon(data["id"])
	pp_name.text = data["name"]
	var rid: String = data["rarity"]
	pp_rarity.text = "%s · %s" % [PetsData.rarity_ru(rid), PetsData.rarity(rid)["name"]]
	pp_rarity.add_theme_color_override("font_color", PetsData.rarity_color(rid))
	pp_stats.text = "Уровень %d / %d\nDPS: %.1f\nУрон: %.1f × %.1f/сек\nДальность: %d\nУбийств: %d" % [
		pet.level, pet.MAX_LEVEL, pet.dps(), pet.dmg_per_shot(), float(data["rate"]), int(pet.range_px()), pet.kills,
	]
	if pet.is_max_level():
		pp_up_btn.text = "МАКС. УРОВЕНЬ"
		pp_up_btn.disabled = true
	else:
		var cost: int = pet.upgrade_cost()
		pp_up_btn.text = "Улучшить · %d" % cost
		pp_up_btn.disabled = GameState.coins < cost
	pp_sell_btn.text = "Продать · +%d" % pet.sell_value()

func hide_pet_panel() -> void:
	pet_panel.visible = false

# ------------------------------------------------------------------ инвентарь

func refresh_inventory() -> void:
	for c in inv_box.get_children():
		c.queue_free()
	var groups: Array = GameState.inventory_counts()
	if groups.is_empty():
		var empty := _label("пусто — брось кости!", 14, Color(0.5, 0.58, 0.7))
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		inv_box.add_child(empty)
		return
	for g in groups:
		var id: String = g["id"]
		var data: Dictionary = PetsData.pet(id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(60, 60)
		btn.icon = PetsData.icon(id)
		btn.expand_icon = true
		btn.tooltip_text = "%s · %s\nDPS %.1f · Дальность %d\n%s" % [
			data["name"], PetsData.rarity_ru(data["rarity"]),
			float(data["dmg"]) * float(data["rate"]), int(data["range"]),
			"Шанс: 1 из %d" % PetsData.rarity_one_in(data["rarity"]),
		]
		_style_button(btn, "dark")
		var border := _make_btn_box(Color("#22304a"), TEXT)
		border.border_color = PetsData.rarity_color(data["rarity"])
		border.set_border_width_all(2)
		btn.add_theme_stylebox_override("normal", border)
		var border_h := _make_btn_box(Color("#2e4166"), TEXT)
		border_h.border_color = PetsData.rarity_color(data["rarity"])
		border_h.set_border_width_all(2)
		btn.add_theme_stylebox_override("hover", border_h)
		btn.add_theme_stylebox_override("pressed", _make_btn_box(Color("#182338"), TEXT))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.pressed.connect(func() -> void: slot_pressed.emit(id))
		if g["count"] > 1:
			var count := _label("×%d" % int(g["count"]), 13, TEXT)
			count.position = Vector2(30, 1)
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count.add_theme_constant_override("outline_size", 5)
			count.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			btn.add_child(count)
		if main != null and main.placing_pet_id == id:
			btn.modulate = Color(1.2, 1.4, 0.9)
		inv_box.add_child(btn)

# ------------------------------------------------------------------ меню и гейм-овер

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(menu)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.94)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	var title := _label("PET TOWER DEFENSE", 46, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	box.add_child(title)

	var subtitle := _label("Выбивай питомцев костью, расставляй их и защити базу от волн!", 16, DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	box.add_child(HSeparator.new())

	var howto := _label("30 секунд на расстановку · Кости: 50 монет\nКаждый питомец — свой DPS и дальность · Улучшай прямо в бою", 15, TEXT)
	howto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(howto)

	var legend_title := _label("РЕДКОСТИ И ШАНСЫ", 17, Color("#8fd0ff"))
	legend_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(legend_title)

	for rid in PetsData.RARITY_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var chip := Panel.new()
		chip.custom_minimum_size = Vector2(18, 18)
		var chip_style := StyleBoxFlat.new()
		chip_style.bg_color = PetsData.rarity_color(rid)
		chip_style.set_corner_radius_all(5)
		chip.add_theme_stylebox_override("panel", chip_style)
		row.add_child(chip)
		var lname := _label("%s · %s" % [PetsData.rarity_ru(rid), PetsData.rarity(rid)["name"]], 16, TEXT)
		lname.custom_minimum_size = Vector2(300, 0)
		row.add_child(lname)
		row.add_child(_label("1 из %d" % PetsData.rarity_one_in(rid), 16, PetsData.rarity_color(rid)))
		box.add_child(row)

	box.add_child(HSeparator.new())

	var start := Button.new()
	start.text = "НАЧАТЬ ИГРУ"
	start.add_theme_font_size_override("font_size", 24)
	_style_button(start, "primary")
	start.custom_minimum_size = Vector2(320, 66)
	start.pressed.connect(func() -> void:
		Sfx.play("click")
		start_requested.emit()
	)
	var start_wrap := CenterContainer.new()
	start_wrap.add_child(start)
	box.add_child(start_wrap)

func _build_gameover() -> void:
	gameover = Control.new()
	gameover.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameover.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover.visible = false
	root.add_child(gameover)

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.02, 0.05, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameover.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameover.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := _label("БАЗА ПАЛА", 44, Color("#ff5a5a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	box.add_child(title)

	go_stats = _label("", 17, TEXT)
	go_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(go_stats)

	var again := Button.new()
	again.text = "ИГРАТЬ СНОВА"
	again.add_theme_font_size_override("font_size", 22)
	_style_button(again, "primary")
	again.custom_minimum_size = Vector2(300, 62)
	again.pressed.connect(func() -> void:
		Sfx.play("click")
		restart_requested.emit()
	)
	var again_wrap := CenterContainer.new()
	again_wrap.add_child(again)
	box.add_child(again_wrap)

func show_gameover() -> void:
	go_stats.text = "Волна: %d\nУбито врагов: %d\nБрошено костей: %d\nОсталось монет: %d" % [
		GameState.wave, GameState.kills, GameState.rolls, GameState.coins,
	]
	gameover.visible = true

func set_menu_visible(v: bool) -> void:
	menu.visible = v

# ------------------------------------------------------------------ обновления

func refresh_all() -> void:
	_on_coins(GameState.coins)
	_on_hp(GameState.base_hp, GameState.BASE_HP)
	_on_wave(GameState.wave)
	refresh_inventory()

func _on_coins(v: int) -> void:
	coins_lbl.text = str(v)
	dice_btn.disabled = v < 50 or GameState.phase == "menu" or GameState.phase == "over"
	if main != null and main.selected_pet != null:
		update_pet_panel(main.selected_pet)

func _on_hp(hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_lbl.text = "%d/%d" % [hp, max_hp]
	var pct := float(hp) / float(max_hp)
	hp_bar.add_theme_stylebox_override("fill", _bar_fill(Color("#4ade67") if pct > 0.5 else (Color("#ffb020") if pct > 0.25 else Color("#ff4040"))))

func _on_wave(w: int) -> void:
	wave_lbl.text = "Волна %d" % w

func set_status(text: String) -> void:
	if text == _status_cache:
		return
	_status_cache = text
	status_lbl.text = text

func set_prep_visible(v: bool) -> void:
	prep_box.visible = v

func set_prep_time(t: float) -> void:
	prep_time_lbl.text = "%d сек" % maxi(int(ceil(t)), 0)

# ------------------------------------------------------------------ иконки

class CoinIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(24, 24)
		size = custom_minimum_size

	func _draw() -> void:
		draw_circle(Vector2(12, 12), 10.0, Color("#c9971f"))
		draw_circle(Vector2(12, 12), 8.2, Color("#ffd76a"))
		draw_arc(Vector2(12, 12), 5.6, 0, TAU, 24, Color("#e2ac2e"), 2.4, true)
		draw_circle(Vector2(9, 8), 2.0, Color(1, 1, 1, 0.5))

class HeartIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(24, 24)
		size = custom_minimum_size

	func _draw() -> void:
		var c := Color("#ff5a6e")
		draw_circle(Vector2(8, 8), 5.5, c)
		draw_circle(Vector2(16, 8), 5.5, c)
		draw_colored_polygon(PackedVector2Array([Vector2(3, 10), Vector2(21, 10), Vector2(12, 20)]), c)
		draw_circle(Vector2(8, 7), 1.8, Color(1, 1, 1, 0.55))

class DiceIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(28, 28)
		size = custom_minimum_size

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#f4f7ff")
		sb.set_corner_radius_all(7)
		sb.border_color = Color("#c6cede")
		sb.set_border_width_all(2)
		draw_style_box(sb, Rect2(1, 1, 26, 26))
		var c := Color("#3b4a66")
		for p in [Vector2(8, 8), Vector2(20, 8), Vector2(14, 14), Vector2(8, 20), Vector2(20, 20)]:
			draw_circle(p, 2.4, c)
