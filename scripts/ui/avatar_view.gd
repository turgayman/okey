## Yuvarlak avatar (baş harf + renk) ve isteğe bağlı süre halkası.
class_name AvatarView
extends Control

var color := Color.GRAY
var letter := "?"
var ring := -1.0  # 0..1 süre halkası, <0 gizli
var active := false


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	if active:
		draw_circle(c, r + 4.0, Color(UIKit.GOLD, 0.35))
	draw_circle(c, r, color.darkened(0.3))
	draw_circle(c, r - 3.0, color)
	var font := ThemeDB.fallback_font
	var fs := int(r * 1.1)
	var ts := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(font, Vector2(c.x - ts.x / 2.0, c.y + fs * 0.36), letter,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if ring >= 0.0:
		var col := Color("4cd964").lerp(Color("ff3b30"), 1.0 - ring)
		draw_arc(c, r + 3.0, -PI / 2.0, -PI / 2.0 + TAU * ring, 48, col, 5.0, true)


func set_ring(v: float) -> void:
	ring = v
	queue_redraw()


func set_active(v: bool) -> void:
	active = v
	queue_redraw()
