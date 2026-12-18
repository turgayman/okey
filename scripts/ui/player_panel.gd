## Masadaki oyuncu kartı: büyük avatar, altında isim plakası (isim + puan/taş), sohbet balonu.
class_name PlayerPanel
extends BoxContainer

var avatar_view: AvatarView
var name_label: Label
var info_label: Label
var score_label: Label  # toplam puan (büyük)
var hand_label: Label  # 101: bu eldeki puan (büyük)
var plate: PanelContainer
var _bubble: PanelContainer = null
var _avatar_d := 72.0
var _avatar_base := 72.0


func _init(is_me: bool = false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vertical = true
	add_theme_constant_override("separation", -10)
	_avatar_d = 78.0 if is_me else 72.0
	_avatar_base = _avatar_d
	avatar_view = AvatarView.new()
	avatar_view.custom_minimum_size = Vector2(_avatar_d, _avatar_d)
	avatar_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	avatar_view.z_index = 1
	add_child(avatar_view)
	plate = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(plate)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	plate.add_child(v)
	name_label = UIKit.label("", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	name_label.add_theme_font_override("font", UIKit.font_bold)
	name_label.custom_minimum_size = Vector2(124, 0)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_label)
	score_label = UIKit.label("", 26, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	score_label.add_theme_font_override("font", UIKit.font_black)
	UIKit.shadowed(score_label, 4)
	v.add_child(score_label)
	hand_label = UIKit.label("", 21, Color("a6f08a"), HORIZONTAL_ALIGNMENT_CENTER)
	hand_label.add_theme_font_override("font", UIKit.font_bold)
	UIKit.shadowed(hand_label, 4)
	hand_label.visible = false
	v.add_child(hand_label)
	info_label = UIKit.label("", 15, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(info_label)
	set_active(false)


## 101: masada yer açmak için avatar küçülür (compact=false: normal boyut)
func set_compact_avatar(compact: bool) -> void:
	var d := 50.0 if compact else _avatar_base
	if is_equal_approx(d, _avatar_d):
		return
	_avatar_d = d
	avatar_view.custom_minimum_size = Vector2(d, d)
	avatar_view.size = Vector2(d, d)
	avatar_view.queue_redraw()


## 101'de benim kartım: avatar solda, bilgiler sağda (yatay); el satırı daha büyük
func set_horizontal(on: bool) -> void:
	if vertical == (not on):
		return
	vertical = not on
	add_theme_constant_override("separation", 6 if on else -10)
	hand_label.add_theme_font_size_override("font_size", 25 if on else 21)
	avatar_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER if on else Control.SIZE_FILL
	reset_size()


func set_player(player_name: String, avatar_index: int, is_bot: bool) -> void:
	name_label.text = player_name
	avatar_view.color = UIKit.AVATAR_COLORS[avatar_index % UIKit.AVATAR_COLORS.size()]
	avatar_view.letter = player_name.left(1).to_upper()
	avatar_view.queue_redraw()
	tooltip_text = player_name + (" (Bilgisayar)" if is_bot else "")


## big: 101'de toplam puan büyük yazılır; normal okeyde eski tek satırlık görünüm
func set_info(score: int, tiles: int, is_dealer: bool, big: bool = false) -> void:
	score_label.visible = big
	score_label.text = "%d puan" % score
	var parts: Array = []
	if not big:
		parts.append("%d puan" % score)
	if tiles >= 0:
		parts.append("%d taş" % tiles)
	if is_dealer:
		parts.append("D")
	info_label.text = " • ".join(parts)
	info_label.visible = info_label.text != ""


## 101: bu eldeki puan (ör. "Bu el: 135"); boşsa gizlenir
func set_hand_text(text: String, color: Color = Color("a6f08a")) -> void:
	hand_label.text = text
	hand_label.add_theme_color_override("font_color", color)
	hand_label.visible = text != ""


func set_active(active: bool) -> void:
	avatar_view.set_active(active)
	var sb := UIKit.box(Color(0.32, 0.2, 0.0, 0.92) if active else Color(0.03, 0.08, 0.05, 0.78), 14,
		UIKit.GOLD if active else Color(1, 0.85, 0.45, 0.35), 3 if active else 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 5
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	plate.add_theme_stylebox_override("panel", sb)
	if not active:
		avatar_view.set_ring(-1.0)


func show_bubble(text: String) -> void:
	if _bubble and is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = PanelContainer.new()
	var bs := UIKit.box(Color.WHITE, 16, Color(0, 0, 0, 0.25), 2)
	bs.content_margin_left = 12
	bs.content_margin_right = 12
	bs.content_margin_top = 6
	bs.content_margin_bottom = 6
	_bubble.add_theme_stylebox_override("panel", bs)
	var l := UIKit.label(text, 19, Color("1b1b1b"))
	if text.length() > 24:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(230, 0)
	_bubble.add_child(l)
	_bubble.top_level = true
	_bubble.z_index = 50
	add_child(_bubble)
	_bubble.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(_bubble):
		return
	_bubble.size.x = minf(_bubble.size.x, 260)
	var gp := global_position + Vector2(size.x * 0.5 - _bubble.size.x * 0.5, -_bubble.size.y - 6)
	if gp.y < 4:
		gp.y = global_position.y + size.y + 6
	gp.x = clampf(gp.x, 4, get_viewport_rect().size.x - _bubble.size.x - 4)
	_bubble.global_position = gp
	var b := _bubble
	var tw := b.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(b, "modulate:a", 0.0, 0.4)
	tw.tween_callback(b.queue_free)
