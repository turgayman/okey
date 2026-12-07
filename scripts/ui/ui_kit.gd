## Ortak arayüz yardımcıları ve tema.
class_name UIKit
extends RefCounted

const GREEN := Color("0f6b3c")
const GREEN_DARK := Color("0a4a2a")
const GOLD := Color("f2c14e")
const CREAM := Color("fbf4e2")
const RED := Color("d64545")
const BLUE := Color("2f6fd6")
const PANEL := Color(0.05, 0.12, 0.08, 0.88)
const AVATAR_COLORS := [Color("e85d5d"), Color("f2a93b"), Color("4fb06d"), Color("4f8fe0"),
	Color("9b6ce0"), Color("e06cb8"), Color("3bb5b5"), Color("8c8c8c")]

static var _theme: Theme = null


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 22
	t.set_stylebox("normal", "Button", _box(Color("2f8f57"), 14, Color("1d5e38")))
	t.set_stylebox("hover", "Button", _box(Color("38a565"), 14, Color("1d5e38")))
	t.set_stylebox("pressed", "Button", _box(Color("247447"), 14, Color("1d5e38")))
	t.set_stylebox("disabled", "Button", _box(Color("4a5a50"), 14, Color("333d37")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.45))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(1, 1, 1, 0.85))
	t.set_constant("outline_size", "Button", 0)
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, 18, Color(1, 1, 1, 0.08)))
	t.set_stylebox("panel", "Panel", _box(PANEL, 18, Color(1, 1, 1, 0.08)))
	var le := _box(Color(0, 0, 0, 0.35), 10, Color(1, 1, 1, 0.25))
	le.content_margin_left = 12
	le.content_margin_right = 12
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0.45), 10, GOLD))
	t.set_color("font_color", "LineEdit", Color.WHITE)
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_stylebox("normal", "OptionButton", _box(Color(0, 0, 0, 0.35), 10, Color(1, 1, 1, 0.25)))
	t.set_stylebox("hover", "OptionButton", _box(Color(0, 0, 0, 0.45), 10, Color(1, 1, 1, 0.4)))
	t.set_stylebox("pressed", "OptionButton", _box(Color(0, 0, 0, 0.45), 10, GOLD))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PopupMenu", _box(Color("163d28"), 10, Color(1, 1, 1, 0.2)))
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckButton", Color.WHITE)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", Color.WHITE)
	var sb_bg := _box(Color(0, 0, 0, 0.25), 6, Color(0, 0, 0, 0))
	t.set_stylebox("scroll", "VScrollBar", sb_bg)
	t.set_stylebox("grabber", "VScrollBar", _box(Color(1, 1, 1, 0.3), 6, Color(0, 0, 0, 0)))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(Color(1, 1, 1, 0.45), 6, Color(0, 0, 0, 0)))
	t.set_stylebox("grabber_pressed", "VScrollBar", _box(Color(1, 1, 1, 0.55), 6, Color(0, 0, 0, 0)))
	_theme = t
	return t


static func _box(c: Color, r: int, border: Color, bw: int = 2) -> StyleBoxFlat:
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


static func box(c: Color, r: int = 14, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	return _box(c, r, border, bw)


static func button(text: String, color: Color = Color("2f8f57"), font_size: int = 22,
		min_size := Vector2(0, 56)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", _box(color, 14, color.darkened(0.35)))
	b.add_theme_stylebox_override("hover", _box(color.lightened(0.12), 14, color.darkened(0.35)))
	b.add_theme_stylebox_override("pressed", _box(color.darkened(0.15), 14, color.darkened(0.4)))
	b.pressed.connect(func(): Sfx.play("tile"))
	return b


static func label(text: String, font_size: int = 22, color: Color = Color.WHITE,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func shadowed(l: Label, outline: int = 6) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", outline)
	return l


static func background(parent: Control) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color("17894d"))
	g.set_color(1, Color("063a20"))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(1.1, 1.1)
	tex.width = 256
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


## Ekranı karartan modal pencere. İçeriği eklemek için dönen VBoxContainer kullanılır.
static func modal(parent: Control, title: String, width: float = 560.0) -> VBoxContainer:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.name = "Modal"
	parent.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", _box(Color("12402a"), 22, GOLD, 3))
	center.add_child(panel)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	if title != "":
		v.add_child(shadowed(label(title, 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)))
	panel.scale = Vector2(0.9, 0.9)
	panel.pivot_offset = Vector2(width / 2.0, 150)
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel()
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)
	return v


static func close_modal(node: Node) -> void:
	var n := node
	while n != null and n.name != "Modal":
		n = n.get_parent()
	if n != null:
		n.queue_free()


static func toast(parent: Control, text: String, color: Color = Color.WHITE, seconds: float = 2.2) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.78), 16, Color(1, 1, 1, 0.15)))
	var l := label(text, 22, color, HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 100
	parent.add_child(p)
	await parent.get_tree().process_frame
	if not is_instance_valid(p):
		return
	var vs := parent.get_viewport_rect().size
	p.position = Vector2((vs.x - p.size.x) / 2.0, vs.y * 0.36)
	var tw := p.create_tween()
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
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.selected = selected
	o.custom_minimum_size = Vector2(0, 48)
	return o


static func row(label_text: String, control: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := label(label_text, 22)
	l.custom_minimum_size = Vector2(190, 0)
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	return h
