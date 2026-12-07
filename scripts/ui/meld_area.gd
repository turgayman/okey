## 101: masaya açılmış perler. Oyuncu oyuncu satırlar halinde gösterilir; taş işlemek için
## pere dokunulur ya da taş perin üstüne sürüklenir.
class_name MeldArea
extends Control

signal meld_tapped(index: int)

var melds: Array = []
var names: Array = []
var my_seat := 0
var okey := Vector2i(-1, -1)
var highlight := {}  # per index -> true
var _rects: Array = []  # per index -> Rect2
var _headers: Array = []  # [Rect2, text, owner_rel]
var _known := {}  # daha önce gösterilen taşlar (yeni gelenler canlanır)
var _tile_w := 30.0
var hover := -1  # sürüklenen taşın üstünde durduğu per
var _pulse := 0.0

const MAX_TILE_W := 52.0

const OWNER_COLORS := [Color("ffd23f"), Color("7fd1ff"), Color("ff9b8a"), Color("a6f08a")]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false


func _ready() -> void:
	resized.connect(_rebuild)


func set_data(p_melds: Array, p_names: Array, p_my_seat: int, p_okey: Vector2i) -> void:
	melds = p_melds
	names = p_names
	my_seat = p_my_seat
	okey = p_okey
	_rebuild()


func reset() -> void:
	melds = []
	_known.clear()
	highlight.clear()
	_rebuild()


func set_highlight(indices: Array) -> void:
	highlight.clear()
	for i in indices:
		highlight[int(i)] = true
	if highlight.is_empty():
		hover = -1
	queue_redraw()


func set_hover(i: int) -> void:
	if i != hover:
		hover = i
		queue_redraw()


## Perin ekrandaki dikdörtgeni (taş uçurma animasyonu için)
func meld_global_rect(i: int) -> Rect2:
	if i < 0 or i >= _rects.size():
		return Rect2()
	var r: Rect2 = _rects[i]
	return Rect2(get_global_transform() * r.position, r.size * get_global_transform().get_scale())


func tile_size() -> Vector2:
	return Vector2(_tile_w, _tile_w * 1.375)


func _process(delta: float) -> void:
	if highlight.is_empty():
		return
	_pulse += delta
	queue_redraw()


func meld_at_global(gp: Vector2) -> int:
	var lp := get_global_transform().affine_inverse() * gp
	for i in _rects.size():
		if (_rects[i] as Rect2).grow(10).has_point(lp):
			return i
	return -1


func _layout(tw: float) -> Dictionary:
	var th := tw * 1.375
	var gap_x := tw * 0.35
	var line_h := th + tw * 0.32
	var head_w := tw * 2.9
	var rects: Array = []
	rects.resize(melds.size())
	var headers: Array = []
	var y := 0.0
	var any := false
	for rel in 4:
		var seat := (my_seat + rel) % 4
		var idx: Array = []
		for i in melds.size():
			if int(melds[i].owner) == seat:
				idx.append(i)
		if idx.is_empty():
			continue
		if any:
			y += tw * 0.25
		any = true
		var nm: String = "Sen" if rel == 0 else str(names[seat]) if seat < names.size() else "?"
		headers.append([Rect2(0, y, head_w - 6.0, th), nm, rel])
		var x := head_w
		for i in idx:
			var n: int = (melds[i].tiles as Array).size()
			var w := n * tw + (n - 1) * 1.0 + 8.0
			if x + w > size.x and x > head_w:
				x = head_w
				y += line_h
			rects[i] = Rect2(x, y, w, th + 8.0)
			x += w + gap_x
		y += line_h
	return {"rects": rects, "headers": headers, "height": y}


func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_rects = []
	_headers = []
	if melds.is_empty() or size.x <= 0:
		queue_redraw()
		return
	var tw := MAX_TILE_W
	var lay := _layout(tw)
	while lay.height > size.y and tw > 14.0:
		tw -= 1.0
		lay = _layout(tw)
	_tile_w = tw
	_rects = lay.rects
	_headers = lay.headers
	var th := tw * 1.375
	for i in melds.size():
		var r: Rect2 = _rects[i]
		var tiles: Array = melds[i].tiles
		for k in tiles.size():
			var id := int(tiles[k])
			var tv := TileView.new(id, true)
			tv.okey = okey
			tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tv.custom_minimum_size = Vector2(tw, th)
			tv.size = Vector2(tw, th)
			tv.position = r.position + Vector2(4.0 + k * (tw + 1.0), 4.0)
			add_child(tv)
			if not _known.has(id):
				_known[id] = true
				tv.pivot_offset = tv.size / 2.0
				tv.scale = Vector2(1.5, 1.5)
				tv.modulate.a = 0.0
				var tw2 := tv.create_tween().set_parallel()
				tw2.tween_property(tv, "scale", Vector2.ONE, 0.25).set_delay(k * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw2.tween_property(tv, "modulate:a", 1.0, 0.15).set_delay(k * 0.03)
	queue_redraw()


func _draw() -> void:
	var font := UIKit.font_bold
	for h in _headers:
		var r: Rect2 = h[0]
		var col: Color = OWNER_COLORS[int(h[2])]
		var fs := int(clampf(_tile_w * 0.48, 11.0, 18.0))
		var txt: String = str(h[1])
		if txt.length() > 8:
			txt = txt.left(7) + "."
		draw_string_outline(font, Vector2(r.position.x, r.position.y + r.size.y * 0.62), txt,
			HORIZONTAL_ALIGNMENT_LEFT, r.size.x, fs, 4, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.62), txt,
			HORIZONTAL_ALIGNMENT_LEFT, r.size.x, fs, col)
	for i in _rects.size():
		var r2: Rect2 = _rects[i]
		var sb := StyleBoxFlat.new()
		var lit := highlight.has(i)
		var hov := lit and i == hover
		var pulse := 0.5 + 0.5 * sin(_pulse * 6.0)
		if hov:
			sb.bg_color = Color(0.4, 1.0, 0.45, 0.42)
			sb.border_color = Color("7dff8a")
			sb.set_border_width_all(4)
		elif lit:
			sb.bg_color = Color(1, 0.85, 0.3, 0.18 + 0.18 * pulse)
			sb.border_color = UIKit.GOLD.lerp(Color.WHITE, pulse * 0.5)
			sb.set_border_width_all(3)
		else:
			sb.bg_color = Color(0, 0, 0, 0.22)
			sb.border_color = Color(1, 1, 1, 0.12)
			sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		var rr := r2.grow(3) if hov else r2
		draw_style_box(sb, rr)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := meld_at_global(get_global_transform() * event.position)
		if i >= 0:
			meld_tapped.emit(i)
			accept_event()
