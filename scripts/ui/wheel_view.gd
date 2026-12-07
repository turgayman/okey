## Günlük şans çarkı: 8 dilim, üstte sabit ok. spin(k) k. dilimde durur.
class_name WheelView
extends Control

signal finished(index: int)

const PRIZES := [500, 1000, 250, 2000, 750, 5000, 300, 1500]
const WEIGHTS := [22, 12, 24, 6, 16, 2, 22, 8]

var angle := 0.0  # derece, saat yönünde
var spinning := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func pick_index() -> int:
	var total := 0
	for w in WEIGHTS:
		total += w
	var r := randi() % total
	for i in WEIGHTS.size():
		r -= WEIGHTS[i]
		if r < 0:
			return i
	return 0


func spin(k: int) -> void:
	if spinning:
		return
	spinning = true
	var base := fmod(angle, 360.0)
	angle = base
	var target := 1800.0 + float((360 - 45 * k) % 360)
	var tw := create_tween()
	tw.tween_method(func(a: float):
		var prev := int(angle / 22.5)
		angle = a
		if int(angle / 22.5) != prev:
			Sfx.play("tick")
		queue_redraw(), base, target, 4.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		spinning = false
		finished.emit(k))


func _draw() -> void:
	var d := minf(size.x, size.y)
	var c := size / 2.0
	var rot := deg_to_rad(angle)
	draw_set_transform(c, rot)
	draw_texture_rect(UIKit.tex("wheel.png"), Rect2(-d / 2.0, -d / 2.0, d, d), false)
	var font: Font = UIKit.font_black if UIKit.font_black else ThemeDB.fallback_font
	var fs := int(d * 0.065)
	for i in PRIZES.size():
		var a := deg_to_rad(-90.0 + 45.0 * i)
		draw_set_transform(c, rot + a + PI / 2.0)
		var txt := UIKit.short(PRIZES[i])
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pos := Vector2(-ts.x / 2.0, -d * 0.30)
		draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.45))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var cs := d * 0.07
		draw_texture_rect(UIKit.tex("ic_coin.png"), Rect2(-cs / 2.0, -d * 0.27, cs, cs), false)
	draw_set_transform(Vector2.ZERO, 0.0)
	var pw := d * 0.14
	draw_texture_rect(UIKit.tex("wheel_pointer.png"), Rect2(c.x - pw / 2.0, c.y - d / 2.0 - pw * 0.35, pw, pw * 1.2), false)
