## Tek bir okey taşının çizimi.
class_name TileView
extends Control

const BASE_SIZE := Vector2(54, 76)

var tile_id := -1
var face_up := true
var okey := Vector2i(-1, -1)
var show_okey_mark := true
var selected := false
var dimmed := false
var glow := false


func _init(id: int = -1, up: bool = true) -> void:
	tile_id = id
	face_up = up
	size = BASE_SIZE
	custom_minimum_size = BASE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = BASE_SIZE / 2.0


func setup(id: int, up: bool, p_okey: Vector2i) -> TileView:
	tile_id = id
	face_up = up
	okey = p_okey
	queue_redraw()
	return self


func _draw() -> void:
	var w := size.x
	var h := size.y
	var rr := w * 0.14
	# gölge
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0, 0, 0, 0.35)
	sh.set_corner_radius_all(int(rr))
	draw_style_box(sh, Rect2(2, 4, w, h))
	# gövde
	var body := StyleBoxFlat.new()
	body.set_corner_radius_all(int(rr))
	body.anti_aliasing = true
	if not face_up:
		body.bg_color = Color("1f7a5a")
		body.border_color = Color("0f4a35")
		body.set_border_width_all(2)
		draw_style_box(body, Rect2(0, 0, w, h))
		var inner := StyleBoxFlat.new()
		inner.bg_color = Color("27936d")
		inner.set_corner_radius_all(int(rr * 0.7))
		inner.border_color = Color(1, 1, 1, 0.25)
		inner.set_border_width_all(1)
		draw_style_box(inner, Rect2(w * 0.14, h * 0.1, w * 0.72, h * 0.8))
		return
	body.bg_color = UIKit.CREAM if not selected else Color("fff2b8")
	body.border_color = Color("cbb98f") if not glow else UIKit.GOLD
	body.set_border_width_all(2 if not glow else 4)
	draw_style_box(body, Rect2(0, 0, w, h))
	# alt kalınlık
	draw_rect(Rect2(rr * 0.5, h - h * 0.1, w - rr, h * 0.05), Color(0, 0, 0, 0.06))
	if tile_id < 0:
		return
	var font := ThemeDB.fallback_font
	if Tiles.is_fake(tile_id):
		_draw_star(Vector2(w / 2.0, h * 0.45), w * 0.3, Tiles.COLOR_VALUES[Tiles.FAKE])
		var fs2 := int(h * 0.16)
		var txt := "OKEY"
		var ts2 := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs2)
		draw_string(font, Vector2((w - ts2.x) / 2.0, h * 0.86), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2,
			Tiles.COLOR_VALUES[Tiles.FAKE])
	else:
		var c: Color = Tiles.COLOR_VALUES[Tiles.color_of(tile_id)]
		var num := str(Tiles.number_of(tile_id))
		var fs := int(h * 0.46)
		var ts := font.get_string_size(num, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, Vector2((w - ts.x) / 2.0, h * 0.52), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
		draw_string(font, Vector2((w - ts.x) / 2.0 + 1, h * 0.52), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
		draw_circle(Vector2(w / 2.0, h * 0.72), w * 0.09, c)
		if show_okey_mark and Tiles.is_wild(tile_id, okey):
			# Okey işareti: köşede yıldız
			_draw_star(Vector2(w * 0.8, h * 0.13), w * 0.11, UIKit.GOLD.darkened(0.1))
	if dimmed:
		var d := StyleBoxFlat.new()
		d.bg_color = Color(0, 0, 0, 0.35)
		d.set_corner_radius_all(int(rr))
		draw_style_box(d, Rect2(0, 0, w, h))


func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts, col)


func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()
