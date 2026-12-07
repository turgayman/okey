## Tek bir okey taşının çizimi (3B fildişi doku + kalın rakam).
class_name TileView
extends Control

const BASE_SIZE := Vector2(54, 74)
const FACE_RATIO := 164.0 / 176.0  # dokudaki ön yüz yüksekliği oranı
const NUM_COLORS := [Color("d3202b"), Color("ea8f00"), Color("1a5fcc"), Color("1b1b1b"), Color("1f8a3c")]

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
	# gölge
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0, 0, 0, 0.28)
	sh.set_corner_radius_all(int(w * 0.14))
	draw_style_box(sh, Rect2(w * 0.04, h * 0.06, w, h * 0.98))
	if not face_up:
		draw_texture_rect(UIKit.tex("tile_back.png"), Rect2(0, 0, w, h), false)
		return
	draw_texture_rect(UIKit.tex("tile_face.png"), Rect2(0, 0, w, h), false,
		Color(1, 0.96, 0.78) if selected else Color.WHITE)
	if glow:
		var g := StyleBoxFlat.new()
		g.draw_center = false
		g.border_color = UIKit.GOLD
		g.set_border_width_all(3)
		g.set_corner_radius_all(int(w * 0.14))
		draw_style_box(g, Rect2(0, 0, w, h * FACE_RATIO))
	if tile_id < 0:
		return
	var fh := h * FACE_RATIO
	var font: Font = UIKit.font_black if UIKit.font_black else ThemeDB.fallback_font
	if Tiles.is_fake(tile_id):
		_draw_star(Vector2(w / 2.0, fh * 0.42), w * 0.30, NUM_COLORS[4])
		var fs2 := int(fh * 0.17)
		var txt := "OKEY"
		var ts2 := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs2)
		draw_string(font, Vector2((w - ts2.x) / 2.0, fh * 0.86), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, NUM_COLORS[4])
	else:
		var c: Color = NUM_COLORS[Tiles.color_of(tile_id)]
		var num := str(Tiles.number_of(tile_id))
		var fs := int(fh * (0.50 if num.length() == 1 else 0.44))
		var ts := font.get_string_size(num, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		var base_y := fh * 0.56
		draw_string(font, Vector2((w - ts.x) / 2.0, base_y), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
		# alt sembol: damla/kalp yerine küçük dolu daire + parlama
		var cc := Vector2(w / 2.0, fh * 0.76)
		var rr := w * 0.10
		draw_circle(cc, rr, c)
		draw_circle(cc + Vector2(-rr * 0.3, -rr * 0.3), rr * 0.35, Color(1, 1, 1, 0.35))
		if show_okey_mark and Tiles.is_wild(tile_id, okey):
			_draw_star(Vector2(w * 0.80, fh * 0.13), w * 0.12, Color("f2a900"))
	if dimmed:
		var d := StyleBoxFlat.new()
		d.bg_color = Color(0, 0, 0, 0.35)
		d.set_corner_radius_all(int(w * 0.14))
		draw_style_box(d, Rect2(0, 0, w, h))


func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts, col.darkened(0.25))
	var pts2 := PackedVector2Array()
	for p in pts:
		pts2.append(c + (p - c) * 0.8)
	draw_colored_polygon(pts2, col)


func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()
