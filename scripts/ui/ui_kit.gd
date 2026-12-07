## Ortak arayüz yardımcıları ve tema (doku tabanlı, parlak oyun görünümü).
class_name UIKit
extends RefCounted

const GREEN := Color("0f6b3c")
const GREEN_DARK := Color("0a4a2a")
const GOLD := Color("ffd34d")
const CREAM := Color("fbf4e2")
const RED := Color("e04a3a")
const BLUE := Color("2f6fd6")
const TEXT_DARK := Color("2a1a05")
const AVATAR_COLORS := [Color("e85d5d"), Color("f2a93b"), Color("4fb06d"), Color("4f8fe0"),
	Color("9b6ce0"), Color("e06cb8"), Color("3bb5b5"), Color("8c8c8c")]

const UI := "res://assets/ui/"

static var _theme: Theme = null
static var _tex_cache := {}
static var font_body: Font = null
static var font_bold: Font = null
static var font_black: Font = null


static func tex(file_name: String) -> Texture2D:
	if not _tex_cache.has(file_name):
		_tex_cache[file_name] = load(UI + file_name)
	return _tex_cache[file_name]


static func _load_fonts() -> void:
	if font_body != null:
		return
	font_body = load("res://assets/fonts/Inter-Bold.otf")
	font_bold = load("res://assets/fonts/InterDisplay-ExtraBold.otf")
	font_black = load("res://assets/fonts/InterDisplay-Black.otf")


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_load_fonts()
	var t := Theme.new()
	t.default_font = font_body
	t.default_font_size = 22
	# Düğmeler
	t.set_stylebox("normal", "Button", btn_style("green"))
	t.set_stylebox("hover", "Button", btn_style("green", 1.08))
	t.set_stylebox("pressed", "Button", btn_style("green", 0.85, 4))
	t.set_stylebox("disabled", "Button", btn_style("gray", 0.8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", font_bold)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.6))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.45))
	t.set_constant("outline_size", "Button", 6)
	t.set_constant("h_separation", "Button", 10)
	# Paneller
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	# Yazı alanları
	var le := box(Color(0, 0, 0, 0.35), 14, Color(1, 1, 1, 0.25), 2)
	le.content_margin_left = 14
	le.content_margin_right = 14
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0.45), 14, GOLD, 2))
	t.set_color("font_color", "LineEdit", Color.WHITE)
	t.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.45))
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.5))
	t.set_stylebox("normal", "OptionButton", box(Color(0, 0, 0, 0.35), 14, Color(1, 1, 1, 0.25), 2))
	t.set_stylebox("hover", "OptionButton", box(Color(0, 0, 0, 0.45), 14, Color(1, 1, 1, 0.4), 2))
	t.set_stylebox("pressed", "OptionButton", box(Color(0, 0, 0, 0.45), 14, GOLD, 2))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_constant("outline_size", "OptionButton", 0)
	t.set_stylebox("panel", "PopupMenu", box(Color("143d2a"), 12, GOLD, 2))
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_constant("v_separation", "PopupMenu", 14)
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		t.set_stylebox(s, "CheckButton", StyleBoxEmpty.new())
	t.set_constant("outline_size", "CheckButton", 0)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckButton", Color.WHITE)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.25), 6))
	t.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.3), 6))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color(1, 1, 1, 0.45), 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(Color(1, 1, 1, 0.55), 6))
	t.set_stylebox("scroll", "HScrollBar", box(Color(0, 0, 0, 0.0), 6))
	t.set_stylebox("grabber", "HScrollBar", box(Color(1, 1, 1, 0.25), 6))
	t.set_stylebox("grabber_highlight", "HScrollBar", box(Color(1, 1, 1, 0.4), 6))
	t.set_stylebox("grabber_pressed", "HScrollBar", box(Color(1, 1, 1, 0.5), 6))
	t.set_color("default_color", "RichTextLabel", Color.WHITE)
	t.set_font("normal_font", "RichTextLabel", font_body)
	t.set_font("bold_font", "RichTextLabel", font_black)
	_theme = t
	return t


# ------------------------------------------------------------------ Stiller
static func btn_style(style: String, modulate_v: float = 1.0, press_offset: int = 0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex("btn_%s.png" % style)
	s.texture_margin_left = 30
	s.texture_margin_right = 30
	s.texture_margin_top = 30
	s.texture_margin_bottom = 36
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8 + press_offset
	s.content_margin_bottom = 16 - press_offset
	s.modulate_color = Color(modulate_v, modulate_v, modulate_v)
	return s


static func panel_style(dark: bool = false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	if dark:
		s.texture = tex("panel_dark.png")
		s.texture_margin_left = 26
		s.texture_margin_right = 26
		s.texture_margin_top = 26
		s.texture_margin_bottom = 26
		s.content_margin_left = 14
		s.content_margin_right = 14
		s.content_margin_top = 8
		s.content_margin_bottom = 8
	else:
		s.texture = tex("panel.png")
		s.texture_margin_left = 40
		s.texture_margin_right = 40
		s.texture_margin_top = 40
		s.texture_margin_bottom = 40
		s.content_margin_left = 24
		s.content_margin_right = 24
		s.content_margin_top = 20
		s.content_margin_bottom = 22
	return s


static func box(c: Color, r: int = 14, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = true
	return s


static func _style_name(style: Variant) -> String:
	if style is String:
		return style
	# Eski renk tabanlı çağrılar için en yakın stil
	var c: Color = style
	if c.s < 0.25:
		return "gray"
	var h := c.h * 360.0
	if h < 15.0 or h >= 340.0:
		return "red"
	if h < 32.0:
		return "wood" if c.v < 0.6 else "orange"
	if h < 60.0:
		return "gold"
	if h < 160.0:
		return "green"
	if h < 195.0:
		return "teal"
	if h < 250.0:
		return "blue"
	return "purple"


# ------------------------------------------------------------------ Düğmeler
static func button(text: String, style: Variant = "green", font_size: int = 22,
		min_size := Vector2(0, 60), icon: String = "") -> Button:
	theme()
	var st := _style_name(style)
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", btn_style(st))
	b.add_theme_stylebox_override("hover", btn_style(st, 1.08))
	b.add_theme_stylebox_override("pressed", btn_style(st, 0.82, 4))
	b.add_theme_stylebox_override("hover_pressed", btn_style(st, 0.82, 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if icon != "":
		b.icon = tex("ic_%s.png" % icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(font_size * 1.5))
	b.pressed.connect(func():
		Sfx.play("click")
		Sfx.vibrate(15))
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.06))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	return b


## Yuvarlak ikon düğmesi (ayarlar, sohbet vb.)
static func icon_button(icon: String, style: String = "wood", diameter: float = 64.0) -> Button:
	var b := button("", style, 20, Vector2(diameter, diameter))
	b.icon = tex("ic_%s.png" % icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb: StyleBoxTexture = b.get_theme_stylebox(s)
		sb.content_margin_left = diameter * 0.2
		sb.content_margin_right = diameter * 0.2
		sb.content_margin_top = diameter * 0.14 + (3 if s.begins_with("p") or s == "hover_pressed" else 0)
		sb.content_margin_bottom = diameter * 0.24
	return b


static func label(text: String, font_size: int = 22, color: Color = Color.WHITE,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	theme()
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Kalın oyun başlığı (Inter Display Black + kontur)
static func title(text: String, font_size: int = 32, color: Color = GOLD,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := label(text, font_size, color, align)
	l.add_theme_font_override("font", font_black)
	l.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.0, 0.95))
	l.add_theme_constant_override("outline_size", maxi(6, font_size / 4))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


static func shadowed(l: Label, outline: int = 6) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", outline)
	return l


# ------------------------------------------------------------------ Ekran alanı
## Ekran pikselini arayüz (canvas) birimine çevirir.
static func px_to_canvas(node: Node, px: float) -> float:
	var win_h := float(DisplayServer.window_get_size().y)
	if win_h <= 0.0:
		return px
	return px * node.get_viewport().get_visible_rect().size.y / win_h


## Kamera çentiği / yuvarlak köşeler için güvenli alan payları (canvas biriminde).
static func safe_insets(node: Node) -> Dictionary:
	var out := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		return out
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0:
		return out
	var k := node.get_viewport().get_visible_rect().size.y / float(win.y)
	out.left = maxf(0.0, safe.position.x) * k
	out.top = maxf(0.0, safe.position.y) * k
	out.right = maxf(0.0, win.x - safe.end.x) * k
	out.bottom = maxf(0.0, win.y - safe.end.y) * k
	return out


## Tam ekran bir sahne kökünü güvenli alana çeker; arka plan ("Bg") yine tüm ekranı kaplar.
static func apply_safe_area(root: Control) -> void:
	var ins := safe_insets(root)
	root.offset_left = ins.left
	root.offset_top = ins.top
	root.offset_right = -ins.right
	root.offset_bottom = -ins.bottom
	root.set_meta("safe_insets", ins)
	var bg := root.get_node_or_null("Bg")
	if bg is Control:
		_cover_insets(bg, ins)


static func _cover_insets(c: Control, ins: Dictionary) -> void:
	c.offset_left = -ins.left
	c.offset_top = -ins.top
	c.offset_right = ins.right
	c.offset_bottom = ins.bottom


static func background(parent: Control, kind: String = "menu") -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("table_bg.jpg" if kind == "table" else "menu_bg.jpg")
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.name = "Bg"
	parent.add_child(r)
	return r


static func icon_rect(icon: String, s: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("ic_%s.png" % icon)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(s, s)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Çip göstergesi (koyu hap + para ikonu + miktar)
static func coin_pill(amount_text: String, font_size: int = 24) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(Color(0, 0, 0, 0.5), 30, Color(1, 0.85, 0.4, 0.5), 2)
	sb.content_margin_left = 6
	sb.content_margin_right = 18
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	h.add_child(icon_rect("coin", font_size * 1.6))
	var l := title(amount_text, font_size, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	l.name = "Amount"
	h.add_child(l)
	return p


# ------------------------------------------------------------------ Pencereler
## Ekranı karartan modal pencere. İçeriği eklemek için dönen VBoxContainer kullanılır.
static func modal(parent: Control, title_text: String, width: float = 560.0, closable: bool = true) -> VBoxContainer:
	theme()
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.65)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.name = "Modal"
	overlay.z_index = 60
	parent.add_child(overlay)
	if parent.has_meta("safe_insets"):
		_cover_insets(overlay, parent.get_meta("safe_insets"))
	# Pencere açıkken banner reklamı gizle (reklam içeriğin üstüne binmesin)
	Ads.suspend_banner()
	overlay.tree_exiting.connect(func(): Ads.resume_banner())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var holder := Control.new()
	center.add_child(holder)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", panel_style())
	holder.add_child(panel)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 40 if title_text != "" else 6)
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_right", 6)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	# Başlık şeridi
	var rib: TextureRect = null
	if title_text != "":
		rib = TextureRect.new()
		rib.texture = tex("ribbon.png")
		rib.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rib.stretch_mode = TextureRect.STRETCH_SCALE
		rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(rib)
		var tl := title(title_text, 30, Color.WHITE)
		tl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tl.offset_bottom = -22
		tl.add_theme_color_override("font_outline_color", Color("6e1208"))
		rib.add_child(tl)
	var close_btn: Button = null
	if closable:
		close_btn = icon_button("plus", "red", 54)
		close_btn.rotation = deg_to_rad(45)
		close_btn.pressed.connect(func(): overlay.queue_free())
		holder.add_child(close_btn)
	# Boyut değişince yerleşim
	var relayout := func():
		holder.custom_minimum_size = panel.size
		# Ekrana sığmayan pencereyi küçült (şerit üstte ~%45 taşar)
		var avail := center.size.y - 24.0
		var need := panel.size.y + 60.0
		var f := minf(1.0, avail / need) if need > 0.0 else 1.0
		center.pivot_offset = center.size / 2.0
		center.scale = Vector2(f, f)
		if rib:
			var rw := minf(width * 0.85, 520.0)
			rib.size = Vector2(rw, rw * 120.0 / 640.0)
			rib.position = Vector2((panel.size.x - rw) / 2.0, -rib.size.y * 0.45)
		if close_btn:
			close_btn.pivot_offset = close_btn.size / 2.0
			close_btn.position = Vector2(panel.size.x - close_btn.size.x * 0.75, -close_btn.size.y * 0.25)
	panel.resized.connect(relayout)
	relayout.call_deferred()
	panel.pivot_offset = Vector2(width / 2.0, 150)
	holder.modulate.a = 0.0
	holder.scale = Vector2(0.85, 0.85)
	var tw := holder.create_tween().set_parallel()
	holder.pivot_offset = Vector2(width / 2.0, 150)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 1.0, 0.15)
	return v


static func close_modal(node: Node) -> void:
	var n := node
	while n != null and n.name != "Modal":
		n = n.get_parent()
	if n != null:
		n.queue_free()


static func toast(parent: Control, text: String, color: Color = Color.WHITE, seconds: float = 2.2) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(true))
	var l := label(text, 23, color, HORIZONTAL_ALIGNMENT_CENTER)
	shadowed(l, 4)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 100
	parent.add_child(p)
	await parent.get_tree().process_frame
	if not is_instance_valid(p):
		return
	var vs := parent.get_viewport_rect().size
	# aynı anda birden çok bildirim varsa üst üste binmesin, alt alta dizilsin
	var slot := 0
	var taken := {}
	for c in parent.get_children():
		if c != p and c.has_meta("toast_slot") and is_instance_valid(c):
			taken[int(c.get_meta("toast_slot"))] = true
	while taken.has(slot):
		slot += 1
	p.set_meta("toast_slot", slot)
	p.position = Vector2((vs.x - p.size.x) / 2.0, vs.y * 0.30 + slot * (p.size.y + 8.0))
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	tw.tween_interval(seconds)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


static func avatar(index: int, player_name: String, diameter: float = 56.0) -> Control:
	var a := AvatarView.new()
	a.color = AVATAR_COLORS[index % AVATAR_COLORS.size()]
	a.letter = player_name.left(1).to_upper() if player_name != "" else "?"
	a.custom_minimum_size = Vector2(diameter, diameter)
	return a


static func option(items: Array, selected: int = 0) -> OptionButton:
	theme()
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.selected = selected
	o.custom_minimum_size = Vector2(0, 52)
	return o


static func row(label_text: String, control: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := label(label_text, 22)
	l.custom_minimum_size = Vector2(200, 0)
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	return h


static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if n < 0 else "") + out


## Kısa çip gösterimi: 1.500 -> 1,5B ; 250.000 -> 250B ; 2.000.000 -> 2M
static func short(n: int) -> String:
	if n >= 1000000:
		return ("%.1fM" % (n / 1000000.0)).replace(".0M", "M").replace(".", ",")
	if n >= 10000:
		return "%dB" % (n / 1000)
	return fmt(n)
