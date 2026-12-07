## 101 ceza gösterisi: ceza yiyene masa güler.
## Kendin yersen büyük "CEZA!" damgası, kahkaha suratları ve "womp womp";
## başkası yerse onun panelinin üstüne küçük damga ve kahkaha.
class_name PenaltyFx
extends Control

signal finished

var data: Dictionary
var _done := false
var _shake_target: Control = null

const JOKES := ["Yuh!", "Geçmiş olsun :)", "Hahaha!", "Gözlüğünü tak!", "Bedava 101!", "Kolay gelsin :)",
	"Dikkat et biraz!", "Oh olsun :)"]


## data: me (bool), name, why ("islek"/"taken"), target_pos (Vector2, ebeveyne göre), shake_target
static func play(parent: Control, p_data: Dictionary) -> PenaltyFx:
	var fx := PenaltyFx.new()
	fx.data = p_data
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.z_index = 50
	fx.mouse_filter = Control.MOUSE_FILTER_STOP if p_data.get("me", false) else Control.MOUSE_FILTER_IGNORE
	parent.add_child(fx)
	fx._run()
	return fx


func finish() -> void:
	if _done:
		return
	_done = true
	if _shake_target and is_instance_valid(_shake_target):
		_shake_target.position = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		finished.emit()
		queue_free())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		finish()


func _wait(t: float) -> bool:
	await get_tree().create_timer(t).timeout
	return is_inside_tree() and not _done


func _run() -> void:
	_shake_target = data.get("shake_target")
	if data.get("me", false):
		await _run_big()
	else:
		await _run_small()
	finish()


func _reason() -> String:
	return "İşlek taş attın!" if str(data.get("why", "")) == "islek" else "Aldığın taşı kullanmadın!"


# ------------------------------------------------------------------ Kendi cezam
func _run_big() -> void:
	var W := size.x
	var H := size.y
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.0, 0.0, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.5, 0.2)
	Sfx.play("womp")

	# Damga
	var center := Vector2(W / 2.0, H * 0.4)
	var stamp := _make_stamp("CEZA!", 110, Vector2(520, 180))
	stamp.position = center - stamp.size / 2.0
	stamp.rotation_degrees = -14.0
	stamp.scale = Vector2(3.2, 3.2)
	stamp.modulate.a = 0.0
	add_child(stamp)
	var st := create_tween().set_parallel()
	st.tween_property(stamp, "scale", Vector2.ONE, 0.22).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	st.tween_property(stamp, "modulate:a", 1.0, 0.1).set_delay(0.12)
	if not await _wait(0.32):
		return
	Sfx.play("slam")
	Sfx.vibrate(150)
	_shake(12.0, 0.4)

	var pts := UIKit.title("+101", 72, Color("ffdf6b"))
	pts.size = Vector2(400, 90)
	pts.position = Vector2(W / 2.0 - 200, center.y + 100)
	pts.pivot_offset = Vector2(200, 45)
	pts.scale = Vector2(0.3, 0.3)
	add_child(pts)
	var pt := create_tween()
	pt.tween_property(pts, "scale", Vector2(1.25, 1.25), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pt.tween_property(pts, "scale", Vector2.ONE, 0.12)
	var why := UIKit.title(_reason(), 30, Color.WHITE)
	why.size = Vector2(700, 44)
	why.position = Vector2(W / 2.0 - 350, center.y + 186)
	why.modulate.a = 0.0
	add_child(why)
	create_tween().tween_property(why, "modulate:a", 1.0, 0.25).set_delay(0.15)

	# Masa güler: üç farklı kahkaha üst üste
	for i in 3:
		get_tree().create_timer(0.1 + i * 0.28).timeout.connect(func(): Sfx.play("laugh", i))
	# Kahkaha suratları etrafa saçılır
	for i in 9:
		var ang := TAU * i / 9.0 + randf() * 0.4
		var r := Vector2(cos(ang) * W * 0.36, sin(ang) * H * 0.34)
		_pop_face(center + r * randf_range(0.75, 1.05), randf_range(58, 96), i * 0.07)
	# Damga hafifçe sallanır
	var wob := stamp.create_tween().set_loops(3)
	wob.tween_property(stamp, "rotation_degrees", -10.0, 0.18).set_trans(Tween.TRANS_SINE)
	wob.tween_property(stamp, "rotation_degrees", -16.0, 0.18).set_trans(Tween.TRANS_SINE)
	await _wait(2.3)


# ------------------------------------------------------------------ Başkasının cezası
func _run_small() -> void:
	var tp: Vector2 = data.get("target_pos", size / 2.0)
	# kenardaki paneller için damgayı ekranın içine çek
	tp.x = clampf(tp.x, 150.0, size.x - 150.0)
	tp.y = clampf(tp.y, 70.0, size.y - 70.0)
	var stamp := _make_stamp("CEZA +101", 34, Vector2(230, 64))
	stamp.position = tp - stamp.size / 2.0
	stamp.rotation_degrees = -12.0
	stamp.scale = Vector2(2.5, 2.5)
	stamp.modulate.a = 0.0
	add_child(stamp)
	var st := create_tween().set_parallel()
	st.tween_property(stamp, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	st.tween_property(stamp, "modulate:a", 1.0, 0.08)
	Sfx.play("womp")
	if not await _wait(0.22):
		return
	Sfx.play("slam")
	Sfx.play("laugh", randi() % 3)
	for i in 3:
		_pop_face(tp + Vector2(randf_range(-120, 120), randf_range(-90, 40)), randf_range(40, 56), i * 0.1)
	await _wait(1.7)


# ------------------------------------------------------------------ Parçalar
func _make_stamp(text: String, font_size: int, box: Vector2) -> Control:
	var c := Panel.new()
	c.size = box
	c.pivot_offset = box / 2.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.08)
	sb.border_color = Color("e0262b")
	sb.set_border_width_all(maxi(4, font_size / 9))
	sb.set_corner_radius_all(maxi(8, font_size / 6))
	c.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UIKit.font_black)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("ff3b3b"))
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", maxi(4, font_size / 8))
	c.add_child(l)
	return c


func _pop_face(pos: Vector2, d: float, delay: float) -> void:
	var f := _LaughFace.new()
	f.size = Vector2(d, d)
	f.pivot_offset = f.size / 2.0
	f.position = pos - f.size / 2.0
	f.scale = Vector2.ZERO
	f.rotation = randf_range(-0.5, 0.5)
	add_child(f)
	var tw := f.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(f, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# kahkahayla sallanma
	var sh := f.create_tween().set_loops(6)
	sh.tween_property(f, "rotation", f.rotation + 0.25, 0.12)
	sh.tween_property(f, "rotation", f.rotation - 0.25, 0.12)
	tw.tween_property(f, "position:y", f.position.y - 30.0, 1.4).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(f, "modulate:a", 0.0, 0.5).set_delay(0.9)


func _shake(strength: float, dur: float) -> void:
	if _shake_target == null or not is_instance_valid(_shake_target):
		return
	var tw := create_tween()
	var steps := 8
	for i in steps:
		var f := strength * (1.0 - float(i) / steps)
		tw.tween_property(_shake_target, "position", Vector2(randf_range(-f, f), randf_range(-f, f)), dur / steps)
	tw.tween_property(_shake_target, "position", Vector2.ZERO, 0.05)


## Gözyaşlı kahkaha suratı (emoji yazı tipi gerekmeden çizilir)
class _LaughFace:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := size.x / 2.0
		var c := size / 2.0
		draw_circle(c + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.25))
		draw_circle(c, r, Color("ffcc33"))
		draw_circle(c - Vector2(r * 0.25, r * 0.3), r * 0.55, Color(1, 0.9, 0.5, 0.35))
		draw_arc(c, r - 1.0, 0, TAU, 48, Color("d18a00"), maxf(1.5, r * 0.06), true)
		# kapalı, kısılmış gözler ^ ^
		var ew := r * 0.26
		var lw := maxf(2.0, r * 0.1)
		for sx in [-1.0, 1.0]:
			var e := c + Vector2(sx * r * 0.36, -r * 0.18)
			draw_polyline(PackedVector2Array([e + Vector2(-ew, ew * 0.45), e + Vector2(0, -ew * 0.35),
				e + Vector2(ew, ew * 0.45)]), Color("5a3200"), lw, true)
		# kocaman gülen ağız
		var m := PackedVector2Array()
		var mc := c + Vector2(0, r * 0.12)
		m.append(mc + Vector2(-r * 0.6, 0))
		for i in 17:
			var a := PI * i / 16.0
			m.append(mc + Vector2(-cos(a) * r * 0.6, sin(a) * r * 0.62))
		draw_colored_polygon(m, Color("7a2a00"))
		draw_colored_polygon(PackedVector2Array([mc + Vector2(-r * 0.5, r * 0.02), mc + Vector2(r * 0.5, r * 0.02),
			mc + Vector2(r * 0.44, r * 0.14), mc + Vector2(-r * 0.44, r * 0.14)]), Color.WHITE)
		draw_circle(mc + Vector2(0, r * 0.45), r * 0.2, Color("ff6b6b"))
		# gözyaşları
		for sx in [-1.0, 1.0]:
			var t := c + Vector2(sx * r * 0.78, -r * 0.02)
			draw_colored_polygon(PackedVector2Array([t + Vector2(0, -r * 0.2), t + Vector2(r * 0.13, r * 0.08),
				t + Vector2(0, r * 0.2), t + Vector2(-r * 0.13, r * 0.08)]), Color("5ec8ff"))
			draw_circle(t + Vector2(0, r * 0.08), r * 0.13, Color("5ec8ff"))
