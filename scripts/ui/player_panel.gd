## Masadaki oyuncu kartı: avatar, isim, puan, taş sayısı, sohbet balonu.
class_name PlayerPanel
extends PanelContainer

var avatar_view: AvatarView
var name_label: Label
var info_label: Label
var _bubble: PanelContainer = null


func _init(vertical: bool = false) -> void:
	add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.45), 16, Color(1, 1, 1, 0.12), 2))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	h.add_theme_constant_override("separation", 4 if vertical else 10)
	add_child(h)
	avatar_view = AvatarView.new()
	avatar_view.custom_minimum_size = Vector2(52, 52)
	avatar_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.add_child(avatar_view)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var align := HORIZONTAL_ALIGNMENT_CENTER if vertical else HORIZONTAL_ALIGNMENT_LEFT
	name_label = UIKit.label("", 19 if vertical else 20, Color.WHITE, align)
	name_label.custom_minimum_size = Vector2(110, 0)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_label)
	info_label = UIKit.label("", 16 if vertical else 17, Color(1, 1, 1, 0.75), align)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if vertical else TextServer.AUTOWRAP_OFF
	v.add_child(info_label)


func set_player(player_name: String, avatar_index: int, is_bot: bool) -> void:
	name_label.text = player_name
	avatar_view.color = UIKit.AVATAR_COLORS[avatar_index % UIKit.AVATAR_COLORS.size()]
	avatar_view.letter = player_name.left(1).to_upper()
	avatar_view.queue_redraw()
	tooltip_text = player_name + (" (Bilgisayar)" if is_bot else "")


func set_info(score: int, tiles: int, is_dealer: bool) -> void:
	var t := "Puan: %d" % score
	if tiles >= 0:
		t += "  •  %d taş" % tiles
	if is_dealer:
		t += "  •  D"
	info_label.text = t


func set_active(active: bool) -> void:
	avatar_view.set_active(active)
	var sb := UIKit.box(Color(0, 0, 0, 0.45) if not active else Color(0.35, 0.28, 0.02, 0.7), 16,
		UIKit.GOLD if active else Color(1, 1, 1, 0.12), 3 if active else 2)
	add_theme_stylebox_override("panel", sb)
	if not active:
		avatar_view.set_ring(-1.0)


func show_bubble(text: String) -> void:
	if _bubble and is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = PanelContainer.new()
	_bubble.add_theme_stylebox_override("panel", UIKit.box(Color.WHITE, 14, Color(0, 0, 0, 0.2), 2))
	var l := UIKit.label(text, 19, Color("1b1b1b"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(0, 0)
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
