## Oyuncunun ıstakası: 2 sıra x 15 yuva, sürükle-bırak, çift dokunma ile atma.
class_name Rack
extends Control

signal tile_double_tapped(tile_id: int)
signal selection_changed(tile_id: int)
signal layout_changed
signal drag_moved(tile_id: int, global_pos: Vector2)
signal drag_finished

const COLS := 15
const ROWS := 2
const DRAG_THRESHOLD := 10.0

var slots: Array = []
var views := {}  # tile_id -> TileView
var okey := Vector2i(-1, -1)
var highlight_okey := true
## (tile_id, global_pos) -> bool ; ıstaka dışına bırakılan taş için
var drop_handler: Callable
var selected_id := -1
var interactive := true
## Tek sıra (az taş kalınca): yalnızca ilk sıra kullanılır, ıstaka yarı yüksekliktedir.
var compact := false

var _drag_id := -1
var _drag_offset := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _dragging := false
var _last_tap_id := -1
var _last_tap_ms := 0
var _hover_slot := -1


func _init() -> void:
	slots.resize(COLS * ROWS)
	slots.fill(-1)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	resized.connect(_relayout.bind(false))


# ------------------------------------------------------------------ Geometri
func _geom() -> Dictionary:
	# Istaka dokusu: iki raf; raf çizgileri yüksekliğin %47 ve %93'ünde
	var pad := size.x * 0.03
	var cw := (size.x - pad * 2.0) / COLS
	var shelf := [size.y * 0.47, size.y * 0.93]
	var row_h := size.y * 0.42
	if compact:
		shelf = [size.y * 0.86, size.y * 0.86]
		row_h = size.y * 0.8
	var tw := minf(cw - 3.0, row_h / 1.375)
	return {"pad": pad, "cw": cw, "shelf": shelf, "ts": Vector2(tw, tw * 1.375)}


func tile_size() -> Vector2:
	return _geom().ts


func slot_rect(i: int) -> Rect2:
	var g := _geom()
	var ts: Vector2 = g.ts
	var col := i % COLS
	var row := i / COLS
	var x: float = g.pad + col * g.cw + (g.cw - ts.x) / 2.0
	var y: float = g.shelf[row] - ts.y - 2.0
	return Rect2(Vector2(x, y), ts)


func slot_at(local: Vector2) -> int:
	var g := _geom()
	var col := clampi(int((local.x - g.pad) / g.cw), 0, COLS - 1)
	var row := 0 if compact or local.y < g.shelf[0] + 4.0 else 1
	return row * COLS + col


func _draw() -> void:
	var rt := UIKit.tex("rack.png")
	if compact:
		var ts := rt.get_size()
		draw_texture_rect_region(rt, Rect2(Vector2.ZERO, size), Rect2(0, ts.y * 0.5, ts.x, ts.y * 0.5))
	else:
		draw_texture_rect(rt, Rect2(Vector2.ZERO, size), false)
	if _dragging and _hover_slot >= 0:
		var hr := slot_rect(_hover_slot)
		var hs := StyleBoxFlat.new()
		hs.bg_color = Color(1, 1, 1, 0.15)
		hs.border_color = Color(UIKit.GOLD, 0.9)
		hs.set_border_width_all(3)
		hs.set_corner_radius_all(8)
		draw_style_box(hs, hr.grow(2))


# ------------------------------------------------------------------ El yönetimi
func clear() -> void:
	for v in views.values():
		v.queue_free()
	views.clear()
	slots.fill(-1)
	selected_id = -1


func hand_ids() -> Array:
	return views.keys()


## Eli sunucudaki durumla eşitler. preferred_slot: yeni gelen taş için tercih edilen yuva.
func set_hand(ids: Array, preferred_slot: int = -1, from_global: Vector2 = Vector2.INF) -> void:
	var idset := {}
	for id in ids:
		idset[id] = true
	for id in views.keys():
		if not idset.has(id):
			_remove_view(id)
	var incremental := not views.is_empty()
	for id in ids:
		if views.has(id):
			continue
		var slot := -1
		if preferred_slot >= 0 and slots[preferred_slot] == -1:
			slot = preferred_slot
			preferred_slot = -1
		if slot < 0:
			slot = _isolated_empty() if incremental else _first_empty()
		if slot < 0 and compact:
			# tek sıra doldu: iki sıraya dön
			compact = false
			queue_redraw()
			slot = _first_empty()
		if slot < 0:
			continue
		slots[slot] = id
		var v := TileView.new(id, true)
		v.okey = okey
		v.show_okey_mark = highlight_okey
		add_child(v)
		views[id] = v
		if from_global != Vector2.INF:
			v.size = tile_size()
			v.global_position = from_global
			_place(id, true)
		else:
			_place(id, false)
	_repair()
	if not views.has(selected_id):
		selected_id = -1
	layout_changed.emit()


func _remove_view(id: int) -> void:
	var i := slots.find(id)
	if i >= 0:
		slots[i] = -1
	if views.has(id):
		views[id].queue_free()
		views.erase(id)
	if selected_id == id:
		selected_id = -1


## Grupları birleştirmeyen (iki yanı da boş) bir yuva; sağ alttan başlayarak.
func _limit() -> int:
	return COLS * (1 if compact else ROWS)


## Tek sıra moduna geç/çık; ikinci sıradaki taşlar ilk sıraya taşınır.
func set_compact(on: bool) -> void:
	if on and views.size() > COLS:
		on = false  # tek sıraya sığmaz
	if on == compact:
		return
	compact = on
	if on:
		var moved: Array = []
		for i in range(COLS, slots.size()):
			if slots[i] != -1:
				moved.append(slots[i])
				slots[i] = -1
		for id in moved:
			var slot := _isolated_empty()
			if slot < 0:
				slot = _first_empty()
			if slot >= 0:
				slots[slot] = id
	_repair()
	_relayout(false)
	layout_changed.emit()


## Yuvası olmayan taş kalmasın (görünmez olur): boş yere koy, sığmazsa iki sıraya dön.
func _repair() -> void:
	for id in views:
		if slots.has(id):
			continue
		var slot := _first_empty()
		if slot < 0 and compact:
			compact = false
			queue_redraw()
			slot = _first_empty()
		if slot >= 0:
			slots[slot] = id
			_place(id, false)


func _isolated_empty() -> int:
	for i in range(_limit() - 1, -1, -1):
		if slots[i] != -1:
			continue
		var col := i % COLS
		var l_ok: bool = col == 0 or slots[i - 1] == -1
		var r_ok: bool = col == COLS - 1 or slots[i + 1] == -1
		if l_ok and r_ok:
			return i
	return _first_empty()


func _first_empty() -> int:
	for i in _limit():
		if slots[i] == -1:
			return i
	return -1


func set_okey(p_okey: Vector2i) -> void:
	okey = p_okey
	for v in views.values():
		v.okey = okey
		v.show_okey_mark = highlight_okey
		v.queue_redraw()


func _place(id: int, animate: bool) -> void:
	var i := slots.find(id)
	if i < 0 or not views.has(id):
		return
	var v: TileView = views[id]
	var r := slot_rect(i)
	v.size = r.size
	v.pivot_offset = r.size / 2.0
	v.z_index = 0
	_kill_tween(v)
	if animate and is_visible_in_tree():
		var tw := v.create_tween()
		tw.tween_property(v, "position", r.position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		v.set_meta("tw", tw)
	else:
		v.position = r.position


func _kill_tween(v: Node) -> void:
	if v.has_meta("tw"):
		var old: Tween = v.get_meta("tw")
		if old and old.is_valid():
			old.kill()
		v.remove_meta("tw")


func _relayout(animate: bool) -> void:
	for id in views:
		_place(id, animate)
	queue_redraw()


func move_tile(id: int, slot: int) -> void:
	var from := slots.find(id)
	if from < 0 or slot < 0:
		return
	if slot != from:
		if slots[slot] == -1:
			slots[from] = -1
			slots[slot] = id
		else:
			slots[from] = -1
			var row_start := (slot / COLS) * COLS
			var row_end := row_start + COLS
			var right := -1
			for j in range(slot + 1, row_end):
				if slots[j] == -1:
					right = j
					break
			if right >= 0:
				for j in range(right, slot, -1):
					slots[j] = slots[j - 1]
				slots[slot] = id
			else:
				var left := -1
				for j in range(slot - 1, row_start - 1, -1):
					if slots[j] == -1:
						left = j
						break
				if left >= 0:
					for j in range(left, slot):
						slots[j] = slots[j + 1]
					slots[slot] = id
				else:
					slots[from] = slots[slot]
					slots[slot] = id
	_relayout(true)
	layout_changed.emit()


## Grupları sırayla, aralarında boşluk bırakarak dizer.
func arrange(groups: Array, leftover: Array) -> void:
	var new_slots: Array = []
	new_slots.resize(COLS * ROWS)
	new_slots.fill(-1)
	var pos := 0
	var placed := {}
	var all_groups := groups.duplicate()
	for g in all_groups:
		var n: int = g.size()
		var col := pos % COLS
		if col + n > COLS and n <= COLS:
			pos = (pos / COLS + 1) * COLS
		if pos + n > _limit():
			break
		for id in g:
			new_slots[pos] = id
			placed[id] = true
			pos += 1
		if pos % COLS != 0:
			pos += 1
	# kalanlar: sona doğru
	var rest: Array = []
	for id in leftover:
		if not placed.has(id):
			rest.append(id)
	for id in views.keys():
		if not placed.has(id) and not rest.has(id):
			rest.append(id)
	rest.sort_custom(func(a, b):
		var ca := Tiles.color_of(a) * 20 + Tiles.number_of(a)
		var cb := Tiles.color_of(b) * 20 + Tiles.number_of(b)
		return ca < cb)
	var free_slots: Array = []
	for i in _limit():
		if new_slots[i] == -1:
			free_slots.append(i)
	# Kalanları ikinci sıranın sonundan geriye doğru yerleştir
	free_slots.reverse()
	var take := free_slots.slice(0, rest.size())
	take.sort()
	for k in rest.size():
		if k < take.size():
			new_slots[take[k]] = rest[k]
	slots = new_slots
	_repair()
	_relayout(true)
	layout_changed.emit()


## Istakadaki bitişik taş grupları (sıra sıra, boşlukla ayrılmış).
func groups() -> Array:
	var out: Array = []
	for row in ROWS:
		var cur: Array = []
		for col in COLS:
			var id: int = slots[row * COLS + col]
			if id >= 0:
				cur.append(id)
			elif not cur.is_empty():
				out.append(cur)
				cur = []
		if not cur.is_empty():
			out.append(cur)
	return out


func set_dimmed_except(ids: Array) -> void:
	for id in views:
		views[id].dimmed = not ids.is_empty() and not ids.has(id)
		views[id].queue_redraw()


# ------------------------------------------------------------------ Girdi
func tile_at(local: Vector2) -> int:
	for id in views:
		var v: TileView = views[id]
		if Rect2(v.position, v.size).has_point(local):
			return id
	return -1


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var id := tile_at(event.position)
			if id >= 0:
				_drag_id = id
				_press_pos = event.position
				_drag_offset = event.position - views[id].position
				_dragging = false
				accept_event()
		elif _drag_id >= 0:
			var id2 := _drag_id
			_drag_id = -1
			if _dragging:
				_dragging = false
				_hover_slot = -1
				queue_redraw()
				drag_finished.emit()
				_end_drag(id2, event.position)
			else:
				_on_tap(id2)
			accept_event()
	elif event is InputEventMouseMotion and _drag_id >= 0:
		if not _dragging and event.position.distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragging = true
			Sfx.play("tile")
			if views.has(_drag_id):
				views[_drag_id].z_index = 20
				views[_drag_id].scale = Vector2(1.08, 1.08)
		if _dragging and views.has(_drag_id):
			_kill_tween(views[_drag_id])
			views[_drag_id].position = event.position - _drag_offset
			var inside := Rect2(Vector2(0, -20), size + Vector2(0, 40)).has_point(event.position)
			_hover_slot = slot_at(event.position) if inside else -1
			queue_redraw()
			drag_moved.emit(_drag_id, get_global_transform() * event.position)
		accept_event()


func _end_drag(id: int, local: Vector2) -> void:
	if not views.has(id):
		return
	views[id].scale = Vector2.ONE
	var inside := Rect2(Vector2(0, -20), size + Vector2(0, 40)).has_point(local)
	if inside:
		Sfx.play("tile")
		move_tile(id, slot_at(local))
		return
	var handled := false
	if drop_handler.is_valid():
		handled = drop_handler.call(id, get_global_transform() * local)
	if not handled:
		_place(id, true)


func _on_tap(id: int) -> void:
	var now := Time.get_ticks_msec()
	if id == _last_tap_id and now - _last_tap_ms < 350:
		_last_tap_id = -1
		tile_double_tapped.emit(id)
		return
	_last_tap_id = id
	_last_tap_ms = now
	select(id if selected_id != id else -1)


func select(id: int) -> void:
	if selected_id >= 0 and views.has(selected_id):
		views[selected_id].set_selected(false)
		_place(selected_id, true)
	selected_id = id
	if id >= 0 and views.has(id):
		views[id].set_selected(true)
		_kill_tween(views[id])
		var tw: Tween = views[id].create_tween()
		tw.tween_property(views[id], "position:y", slot_rect(slots.find(id)).position.y - 10.0, 0.1)
		views[id].set_meta("tw", tw)
	Sfx.play("tile")
	selection_changed.emit(selected_id)


func view_global_pos(id: int) -> Vector2:
	if views.has(id):
		return views[id].global_position
	return global_position + size / 2.0
