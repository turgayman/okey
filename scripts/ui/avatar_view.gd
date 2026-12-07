## Altın çerçeveli yuvarlak avatar (baş harf + renk), süre halkası ve seviye rozeti.
class_name AvatarView
extends Control

var color := Color.GRAY
var letter := "?"
var ring := -1.0  # 0..1 süre halkası, <0 gizli
var active := false
var level := 0  # >0 ise rozet çizilir
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if active:
		_pulse += delta * 4.0
		queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	if active:
		var a := 0.35 + 0.2 * sin(_pulse)
		draw_circle(c, r + 7.0, Color(UIKit.GOLD, a))
	# gövde: iki tonlu daire (ışıklı üst)
	draw_circle(c, r * 0.9, color.darkened(0.35))
	draw_circle(c + Vector2(0, -r * 0.05), r * 0.84, color)
	draw_circle(c + Vector2(-r * 0.2, -r * 0.3), r * 0.42, Color(1, 1, 1, 0.12))
	var font: Font = UIKit.font_black if UIKit.font_black else ThemeDB.fallback_font
	var fs := int(r * 0.95)
	var ts := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string_outline(font, Vector2(c.x - ts.x / 2.0, c.y + fs * 0.35), letter,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.35))
	draw_string(font, Vector2(c.x - ts.x / 2.0, c.y + fs * 0.35), letter,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_texture_rect(UIKit.tex("avatar_frame.png"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
	if ring >= 0.0:
		var col := Color("4cd964").lerp(Color("ff3b30"), 1.0 - ring)
		draw_arc(c, r + 4.0, -PI / 2.0, -PI / 2.0 + TAU * ring, 64, Color(0, 0, 0, 0.5), 9.0, true)
		draw_arc(c, r + 4.0, -PI / 2.0, -PI / 2.0 + TAU * ring, 64, col, 6.0, true)
	if level > 0:
		var bc := c + Vector2(r * 0.72, r * 0.72)
		var br := maxf(11.0, r * 0.32)
		draw_circle(bc, br + 2.0, Color("6b3f00"))
		draw_circle(bc, br, Color("2c6fdc"))
		var lt := str(level)
		var lfs := int(br * 1.15)
		var lts := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_CENTER, -1, lfs)
		draw_string(font, Vector2(bc.x - lts.x / 2.0, bc.y + lfs * 0.36), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs, Color.WHITE)


func set_ring(v: float) -> void:
	ring = v
	queue_redraw()


func set_active(v: bool) -> void:
	active = v
	queue_redraw()
