extends CanvasLayer
## Overlay: title and quote in the sky top-left, three pill buttons bottom-right, a short hint bottom-left.

signal log_pressed
signal storm_toggled(on: bool)
signal sound_toggled(on: bool)

const QUOTES := [
	["Смерть — единственный мудрый советчик, который у нас есть.", "дон Хуан, «Путешествие в Икстлан»"],
	["Воин воспринимает всё как вызов, а обычный человек — как благословение или проклятие.", "дон Хуан"],
	["Все пути одинаковы: они никуда не ведут. Вопрос лишь в том, есть ли у пути сердце.", "дон Хуан, «Учение дона Хуана»"],
	["Я никогда не дойду до Икстлана. И всё же иногда мне кажется, что я в одном шаге от него.", "дон Хенаро"],
	["Из всего существующего одно в нашей власти, другое — нет.", "Эпиктет, «Энхиридион»"],
	["У кого есть зачем жить, тот вынесет почти любое как.", "Ницше, «Сумерки идолов»"],
	["Этот мир был, есть и будет вечно живым огнём, мерами разгорающимся и мерами угасающим.", "Гераклит"],
	["Не бывает плохой погоды, бывает плохая одежда.", "норвежская поговорка"],
	["Человек не уступает ни ангелам, ни смерти, иначе как по слабости своей немощной воли.", "эпиграф к «Лигейе» По, приписывается Гленвиллу"],
]
const INK := Color("f4ead8")
const SOFT := Color("aeb7cb")
const FIRE := Color("ffb066")

var qi := 0
var quote_box := VBoxContainer.new()
var quote_text := Label.new()
var quote_author := Label.new()
var toast := Label.new()
var storm_btn: Button
var snd_btn: Button
var storm_on := true
var sound_on := false
var serif: FontVariation
var serif_it: FontVariation
var sans: Font
var sans_bold: Font


func _font(path: String, weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


func _label(text: String, font: Font, size: int, color: Color, shadow := 0.85) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, shadow * 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 9)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _pill(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(26)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.anti_aliasing = true
	return s


func _button(text: String, tint: Color, border: Color, fg: Color, bg_a: float, min_h: int, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.add_theme_font_override("font", sans_bold)
	b.add_theme_font_size_override("font_size", size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_stylebox_override("normal", _pill(Color(tint, bg_a), border, 1))
	b.add_theme_stylebox_override("hover", _pill(Color(tint, bg_a + 0.14), border, 1))
	b.add_theme_stylebox_override("pressed", _pill(Color(tint, bg_a + 0.22), border, 1))
	b.add_theme_stylebox_override("hover_pressed", _pill(Color(tint, bg_a + 0.22), border, 1))
	var focus := _pill(Color(0, 0, 0, 0), Color("ffd08a"), 2)
	focus.draw_center = false
	focus.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus", focus)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func _ready() -> void:
	layer = 2
	serif = _font("res://fonts/Cormorant.ttf", 600)
	serif_it = _font("res://fonts/CormorantItalic.ttf", 500)
	sans = load("res://fonts/PTSans.ttf")
	sans_bold = load("res://fonts/PTSansBold.ttf")

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top := VBoxContainer.new()
	top.position = Vector2(80, 44)
	top.custom_minimum_size = Vector2(560, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 0)
	root.add_child(top)
	var title := _label("Костёр", serif, 54, INK)
	top.add_child(title)
	var sub := _label("Ночь, лес, огонь. Можно ничего не говорить.", sans, 16, SOFT)
	top.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	quote_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quote_box.add_theme_constant_override("separation", 6)
	top.add_child(quote_box)
	quote_text = _label(QUOTES[0][0], serif_it, 27, INK)
	quote_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_text.custom_minimum_size = Vector2(470, 0)
	quote_text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	quote_box.add_child(quote_text)
	quote_author = _label(QUOTES[0][1], sans, 15, FIRE)
	quote_box.add_child(quote_author)

	var hint := _label("Мышь — крутить, колесо — ближе и дальше  ·  F11 — во весь экран  ·  F12 — снимок", sans, 14, SOFT)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(80, -70)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -66
	hint.offset_bottom = -44
	root.add_child(hint)

	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.anchor_left = 1.0
	btns.anchor_right = 1.0
	btns.anchor_top = 1.0
	btns.anchor_bottom = 1.0
	btns.offset_left = -420
	btns.offset_right = -80
	btns.offset_top = -260
	btns.offset_bottom = -44
	btns.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btns.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(btns)
	var blue := Color(120 / 255.0, 150 / 255.0, 1.0)
	snd_btn = _button("Гром: выкл", blue, Color(165 / 255.0, 185 / 255.0, 1.0, 0.35), Color("c9d2f0"), 0.08, 40, 15)
	storm_btn = _button("Гроза: вкл", blue, Color(165 / 255.0, 185 / 255.0, 1.0, 0.5), Color("e2e8ff"), 0.14, 48, 17)
	var log_btn := _button("Подкинуть полено", Color(1.0, 130 / 255.0, 50 / 255.0), Color(1.0, 170 / 255.0, 100 / 255.0, 0.55), Color("ffe2c4"), 0.16, 48, 17)
	for b in [snd_btn, storm_btn, log_btn]:
		btns.add_child(b)
	snd_btn.pressed.connect(_on_sound)
	storm_btn.pressed.connect(_on_storm)
	log_btn.pressed.connect(func() -> void:
		log_pressed.emit()
		next_quote())

	toast = _label("", sans, 14, SOFT)
	toast.position = Vector2(80, 820)
	toast.modulate.a = 0.0
	root.add_child(toast)


func _on_sound() -> void:
	sound_on = not sound_on
	snd_btn.text = "Гром: вкл" if sound_on else "Гром: выкл"
	sound_toggled.emit(sound_on)


func _on_storm() -> void:
	storm_on = not storm_on
	storm_btn.text = "Гроза: вкл" if storm_on else "Гроза: выкл"
	storm_toggled.emit(storm_on)


func next_quote() -> void:
	qi = (qi + 1) % QUOTES.size()
	var tw := create_tween()
	tw.tween_property(quote_box, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		quote_text.text = QUOTES[qi][0]
		quote_author.text = QUOTES[qi][1])
	tw.tween_property(quote_box, "modulate:a", 1.0, 0.35)


func show_toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.5)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)
