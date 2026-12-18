## Oyun masası ekranı.
extends Control

const QUICK_CHAT := ["Selamün aleyküm!", "Kolay gelsin", "Hadi bakalım!", "Tebrikler!",
	"Şansına küs!", "Çabuk oyna lütfen", "İyi oyunlar", "Teşekkürler"]

var state: Dictionary = {}
var my_seat := 0
var okey := Vector2i(-1, -1)
var rack: Rack
var panels: Array = []  # rel index -> PlayerPanel (0 = ben)
var spots: Array = []  # rel index -> Control (atılan taş yeri)
var spot_tiles: Array = []  # rel index -> TileView
var pile_view: Control
var pile_tile: TileView
var pile_label: Label
var indicator_view: TileView
var status_label: Label
var info_label: Label
var btn_sort: Button
var btn_pairs: Button
var btn_indicator: Button
var btn_finish: Button
var overlay_layer: Control
var _pending_slot := -1
var _finish_tile := -1
var _turn_left := -1.0
var _turn_total := 25.0
var _drag_source := ""
var _drag_ghost: TileView = null
var _drag_press := Vector2.ZERO
var _round_overlay: Control = null
var _round_countdown := -1.0
var _round_countdown_label: Label = null
var _game_over := false
var _rounds_played := 0
var _status_y := 400.0
var _cinematic: RoundCinematic = null
var _round_end_ms := 0
# 101
var is101 := false
var meld_area: MeldArea
var btn_open: Button
var open_hint: Label
var _open_groups: Array = []
var _open_action := ""
var _melds_sig := ""


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, "table")
	UIKit.apply_safe_area(self)
	_build()
	resized.connect(_layout)
	Session.message.connect(_on_message)
	Ads.hide_banner()
	_layout.call_deferred()
	if not Session.last_state.is_empty():
		_apply_state(Session.last_state.view, {"type": "deal"})


func _exit_tree() -> void:
	if Session.message.is_connected(_on_message):
		Session.message.disconnect(_on_message)


# ------------------------------------------------------------------ Kurulum
func _build() -> void:
	# Üst çubuk: menü (sol), el/okey bilgisi, sohbet (sağ)
	var menu_btn := UIKit.icon_button("menu", "wood", 58)
	menu_btn.name = "MenuBtn"
	menu_btn.pressed.connect(_on_menu)
	add_child(menu_btn)
	var chat_btn := UIKit.icon_button("chat", "blue", 58)
	chat_btn.name = "ChatBtn"
	chat_btn.pressed.connect(_on_chat)
	add_child(chat_btn)
	info_label = UIKit.label("", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	info_label.add_theme_font_override("font", UIKit.font_bold)
	var ib := UIKit.box(Color(0, 0, 0, 0.45), 18, Color(1, 0.85, 0.45, 0.35), 2)
	ib.content_margin_left = 16
	ib.content_margin_right = 16
	ib.content_margin_top = 4
	ib.content_margin_bottom = 4
	info_label.add_theme_stylebox_override("normal", ib)
	add_child(info_label)

	# Oyuncu panelleri
	for rel in 4:
		var p := PlayerPanel.new(rel == 0)
		add_child(p)
		panels.append(p)

	# Atılan taş yerleri
	for rel in 4:
		var s := Panel.new()
		s.add_theme_stylebox_override("panel", _spot_style(false))
		s.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(s)
		spots.append(s)
		var tv := TileView.new(-1, true)
		tv.visible = false
		s.add_child(tv)
		spot_tiles.append(tv)
	spots[3].gui_input.connect(_on_source_input.bind("take"))
	spots[0].gui_input.connect(_on_my_spot_input)

	# Deste ve gösterge
	pile_view = Control.new()
	pile_view.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pile_view)
	for i in 3:
		var back := TileView.new(-1, false)
		back.position = Vector2(-i * 2.5, -i * 3.0)
		pile_view.add_child(back)
		pile_tile = back
	pile_label = UIKit.shadowed(UIKit.label("", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER), 4)
	pile_view.add_child(pile_label)
	pile_view.gui_input.connect(_on_source_input.bind("draw"))
	indicator_view = TileView.new(-1, true)
	indicator_view.show_okey_mark = false
	add_child(indicator_view)
	var ind_label := UIKit.shadowed(UIKit.label("Gösterge", 16, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 4)
	ind_label.name = "IndLabel"
	add_child(ind_label)

	meld_area = MeldArea.new()
	meld_area.visible = false
	meld_area.meld_tapped.connect(_on_meld_tapped)
	add_child(meld_area)

	status_label = UIKit.shadowed(UIKit.label("", 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 5)
	status_label.add_theme_font_override("font", UIKit.font_bold)
	var sbx := UIKit.box(Color(0, 0, 0, 0.42), 22)
	sbx.content_margin_left = 22
	sbx.content_margin_right = 22
	sbx.content_margin_top = 4
	sbx.content_margin_bottom = 6
	status_label.add_theme_stylebox_override("normal", sbx)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_label)

	# Istaka
	rack = Rack.new()
	rack.highlight_okey = Profile.highlight_okey
	rack.drop_handler = _on_rack_drop
	rack.tile_double_tapped.connect(_on_tile_double_tapped)
	rack.layout_changed.connect(_update_finish_hint)
	rack.layout_changed.connect(func():
		if (is101 and rack.compact) != _compact_laid:
			_layout.call_deferred())
	rack.selection_changed.connect(_on_rack_selection)
	rack.drag_moved.connect(_on_rack_drag_moved)
	# panel yazısı uzayınca (ör. "• Açtı") kenar panelleri ekranın içinde kalsın
	for p in panels:
		p.resized.connect(_queue_layout)
	rack.drag_finished.connect(_on_rack_drag_finished)
	add_child(rack)

	btn_sort = UIKit.button("Seri Diz", "wood", 19, Vector2(110, 50))
	btn_sort.pressed.connect(_auto_sort)
	add_child(btn_sort)
	btn_pairs = UIKit.button("Çift Diz", "wood", 19, Vector2(110, 50))
	btn_pairs.pressed.connect(_auto_pairs)
	add_child(btn_pairs)
	btn_indicator = UIKit.button("Göstergeyi Göster", "gold", 19, Vector2(200, 64))
	btn_indicator.add_theme_color_override("font_color", Color("4a2300"))
	btn_indicator.add_theme_color_override("font_hover_color", Color("4a2300"))
	btn_indicator.add_theme_color_override("font_pressed_color", Color("4a2300"))
	btn_indicator.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.5))
	btn_indicator.add_theme_constant_override("outline_size", 3)
	btn_indicator.add_theme_constant_override("line_spacing", -4)
	btn_indicator.pressed.connect(func(): Session.send({"t": "indicator"}))
	btn_indicator.visible = false
	add_child(btn_indicator)
	btn_finish = UIKit.button("BİTİR!", "orange", 26, Vector2(200, 64))
	btn_finish.pressed.connect(_on_finish_pressed)
	btn_finish.visible = false
	add_child(btn_finish)
	btn_open = UIKit.button("EL AÇ", Color("2f8f57"), 24, Vector2(200, 64))
	btn_open.pressed.connect(_on_open_pressed)
	btn_open.visible = false
	add_child(btn_open)
	open_hint = UIKit.shadowed(UIKit.label("", 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER), 4)
	open_hint.add_theme_font_override("font", UIKit.font_bold)
	var ohb := UIKit.box(Color(0, 0, 0, 0.5), 14)
	ohb.content_margin_left = 10
	ohb.content_margin_right = 10
	ohb.content_margin_top = 3
	ohb.content_margin_bottom = 4
	open_hint.add_theme_stylebox_override("normal", ohb)
	open_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	open_hint.visible = false
	add_child(open_hint)

	overlay_layer = Control.new()
	overlay_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay_layer)


func _tile_size() -> Vector2:
	return rack.tile_size() if rack.size.x > 0 else TileView.BASE_SIZE


func _layout() -> void:
	var W := size.x
	var H := size.y
	# Istaka ekranın neredeyse tamamını kaplar; taşlar büyük ve rahat dokunulur.
	var rack_h := clampf(H * 0.335, 180.0, 260.0)
	var row_h := rack_h * 0.42
	_compact_laid = is101 and rack.compact
	if _compact_laid:
		rack_h = row_h / 0.8 + 6.0
	var tile_w := row_h / 1.375
	var rack_w := minf(W - 24.0, 15.0 * (tile_w + 5.0) / 0.94)
	rack.position = Vector2(12.0 + (W - 24.0 - rack_w) / 2.0, H - rack_h - 4.0)
	rack.size = Vector2(rack_w, rack_h)
	var ts := _tile_size()
	# Sağ alt (ıstakanın üstü): dizme düğmeleri; üstlerinde BİTİR / Gösterge
	var bw := 124.0
	var by0 := rack.position.y - 56.0
	btn_pairs.position = Vector2(W - 12.0 - bw, by0)
	btn_pairs.size = Vector2(bw, 50)
	btn_sort.position = Vector2(W - 12.0 - bw * 2.0 - 8.0, by0)
	btn_sort.size = Vector2(bw, 50)
	var colw := bw * 2.0 + 8.0
	btn_finish.position = Vector2(W - 12.0 - colw, by0 - 72.0)
	btn_finish.size = Vector2(colw, 64)
	btn_indicator.position = Vector2(W - 12.0 - colw, by0 - 72.0 - (72.0 if btn_finish.visible else 0.0))
	btn_indicator.size = Vector2(colw, 64)
	btn_open.position = Vector2(W - 12.0 - colw, by0 - 72.0)
	btn_open.size = Vector2(colw, 64)
	open_hint.size = Vector2(colw, 28)
	open_hint.position = Vector2(W - 12.0 - colw, by0 - 72.0 - 34.0)

	var menu_btn: Control = get_node("MenuBtn")
	var chat_btn: Control = get_node("ChatBtn")
	menu_btn.position = Vector2(12, 10)
	menu_btn.size = Vector2(58, 58)
	chat_btn.position = Vector2(W - 70, 10)
	chat_btn.size = Vector2(58, 58)
	info_label.reset_size()
	info_label.position = Vector2(82, 22)

	var play_top := 8.0
	var play_bottom := rack.position.y - 8.0
	var mid_y := (play_top + play_bottom) / 2.0 + 10.0
	var side_y := play_top + (play_bottom - play_top) * 0.42
	for p in panels:
		p.set_compact_avatar(is101)
		p.reset_size()
	# paneller: 0 ben (sol alt, ıstakanın üstü), 1 sağ, 2 üst, 3 sol
	var p0: Control = panels[0]
	p0.position = Vector2(14, rack.position.y - p0.size.y - 2.0)
	panels[1].position = Vector2(W - panels[1].size.x - 18, side_y - panels[1].size.y / 2.0)
	panels[2].position = Vector2((W - panels[2].size.x) / 2.0, play_top)
	panels[3].position = Vector2(18, side_y - panels[3].size.y / 2.0)
	# Taş yerleri: her oyuncunun attığı taş, sağındaki oyuncunun önüne düşer
	var spot_size := ts + Vector2(16, 16)
	var lx := W * 0.28 - spot_size.x / 2.0
	var rx := W * 0.72 - spot_size.x / 2.0
	var ty := play_top + 40.0
	var by := play_bottom - spot_size.y - 6.0
	var spot_pos := [Vector2(rx, by), Vector2(rx, ty), Vector2(lx, ty), Vector2(lx, by)]
	for rel in 4:
		spots[rel].position = spot_pos[rel]
		spots[rel].size = spot_size
		spots[rel].modulate = Color.WHITE
		spot_tiles[rel].size = ts
		spot_tiles[rel].position = Vector2(8, 8)
	# Deste + gösterge
	var cy := mid_y - ts.y / 2.0 - 16.0
	pile_view.position = Vector2(W / 2.0 - ts.x - 22.0, cy)
	pile_view.size = ts
	for c in pile_view.get_children():
		if c is TileView:
			c.size = ts
	pile_label.position = Vector2(-10, ts.y + 4)
	pile_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile_label.size = Vector2(ts.x + 20, 24)
	indicator_view.size = ts
	indicator_view.position = Vector2(W / 2.0 + 22.0, cy)
	var il: Label = get_node("IndLabel")
	il.position = indicator_view.position + Vector2(-20, ts.y + 4)
	il.size = Vector2(ts.x + 40, 24)
	_status_y = cy + ts.y + 40.0
	meld_area.visible = is101
	if is101:
		# 101: deste ve gösterge üst oyuncunun iki yanında; ortası açılan perlere ayrılır
		# Yan oyuncular yukarı çıkar; atılan taş yerleri onların altına (köşelere) toplanır,
		# böylece perler ekranın tüm genişliğini kullanır.
		var sts := (ts * 0.72).floor()
		var ssz := sts + Vector2(12, 12)
		var p2w: float = panels[2].size.x
		var ty2 := play_top + 6.0
		var side_top := play_top + 66.0
		panels[3].position = Vector2(18, side_top)
		panels[1].position = Vector2(W - panels[1].size.x - 18, side_top)
		var lcol := maxf(panels[3].size.x, ssz.x)
		var rcol := maxf(panels[1].size.x, ssz.x)
		var sy := side_top + maxf(panels[3].size.y, panels[1].size.y) + 8.0
		indicator_view.position = Vector2(W / 2.0 + p2w / 2.0 + 22.0, ty2)
		# Her atılan taş, atan ile alacak oyuncunun arasında durur:
		# sol oyuncunun altında: onun bana attığı (alacağım) • sağ oyuncunun altında: benim ona attığım
		# üstte solda: üsttekinin sol oyuncuya attığı • üstte sağda: sağ oyuncunun üsttekine attığı
		# üstteki ikisi beni ilgilendirmez: daha küçük ve soluk
		var sts_s := (sts * 0.78).floor()
		var ssz_s := sts_s + Vector2(10, 10)
		var spos101 := [Vector2(panels[1].position.x + panels[1].size.x / 2.0 - ssz.x / 2.0, sy),
			Vector2(indicator_view.position.x + sts.x + 44.0, ty2),
			Vector2(W / 2.0 - p2w / 2.0 - 30.0 - ssz_s.x, ty2),
			Vector2(panels[3].position.x + panels[3].size.x / 2.0 - ssz.x / 2.0, sy)]
		for rel in 4:
			var small := rel == 1 or rel == 2
			spots[rel].position = spos101[rel]
			spots[rel].size = ssz_s if small else ssz
			spots[rel].modulate = Color(1, 1, 1, 0.8) if small else Color.WHITE
			spot_tiles[rel].size = sts_s if small else sts
			spot_tiles[rel].position = Vector2(5, 5) if small else Vector2(6, 6)
		# kapalı deste: ıstakamın hemen önünde, ortada (bitirirken son taş da buraya konur)
		var pts := (ts * 0.86).floor()
		pile_view.position = Vector2(W / 2.0 - pts.x / 2.0, rack.position.y - pts.y - 6.0)
		pile_view.size = pts
		for c in pile_view.get_children():
			if c is TileView:
				c.size = pts
		# kalan taş sayısı destenin sağında
		pile_label.position = Vector2(pts.x + 6.0, pts.y / 2.0 - 12.0)
		pile_label.size = Vector2(44, 24)
		pile_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		indicator_view.size = sts
		il.position = indicator_view.position + Vector2(-20, sts.y + 2)
		il.size = Vector2(sts.x + 40, 24)
		var mx0 := 18.0 + lcol + 14.0
		var mx1 := minf(W - 18.0 - rcol, W - 12.0 - colw) - 14.0
		var my0 := maxf(ty2 + sts.y + 28.0, panels[2].position.y + panels[2].size.y + 8.0)
		_status_y = pile_view.position.y - 34.0
		var my1 := _status_y - 2.0
		meld_area.position = Vector2(mx0, my0)
		meld_area.size = Vector2(maxf(mx1 - mx0, 100.0), maxf(my1 - my0, 60.0))
	_place_labels()


func _place_labels() -> void:
	info_label.reset_size()
	status_label.reset_size()
	status_label.position = Vector2((size.x - status_label.size.x) / 2.0, _status_y)
	status_label.visible = status_label.text != ""


func _spot_style(highlight: bool) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UIKit.tex("slot.png")
	sb.texture_margin_left = 24
	sb.texture_margin_right = 24
	sb.texture_margin_top = 24
	sb.texture_margin_bottom = 24
	sb.modulate_color = Color(1.6, 1.35, 0.5) if highlight else Color.WHITE
	return sb


func _panel_center(rel: int) -> Vector2:
	var p: Control = panels[rel]
	return p.global_position + p.size / 2.0


func _rel(seat: int) -> int:
	return (seat - my_seat + 4) % 4


func _seat(rel: int) -> int:
	return (rel + my_seat) % 4


# ------------------------------------------------------------------ Mesajlar
func _on_message(msg: Dictionary) -> void:
	match str(msg.get("t", "")):
		"state":
			_apply_state(msg.view, msg.get("event", {}))
		"round_end":
			_on_round_end(msg)
		"error":
			Sfx.play("error")
			UIKit.toast(self, str(msg.get("text", "Hata")), Color("ff8a80"))
			rack._relayout(true)
		"toast":
			UIKit.toast(self, str(msg.get("text", "")))
		"penalty":
			_on_penalty(int(msg.get("seat", -1)), str(msg.get("why", "")))
		"chat":
			_on_chat_message(msg)
		"disconnected":
			UIKit.toast(self, "Sunucu bağlantısı koptu.", Color("ff8a80"))
			await get_tree().create_timer(1.5).timeout
			Session.leave()
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		"left_room":
			if not _game_over:
				get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")


func _apply_state(view: Dictionary, event: Dictionary) -> void:
	var first := state.is_empty()
	state = view
	my_seat = int(view.seat)
	var was101 := is101
	is101 = str(view.get("mode", "okey")) == "101"
	if is101 != was101:
		_layout()
	okey = Vector2i(int(view.okey[0]), int(view.okey[1]))
	var etype := str(event.get("type", ""))
	if etype == "deal" or first:
		_sync_compact(0, true)
	var eseat := int(event.get("seat", -1))
	if etype == "deal" or first:
		_close_round_overlay()
		rack.clear()
		meld_area.reset()
		if _finish_view and is_instance_valid(_finish_view):
			_finish_view.queue_free()
		_finish_view = null
		_melds_sig = ""
		rack.set_okey(okey)
		rack.set_hand(view.hand)
		_auto_sort.call_deferred(false)
		_animate_deal()
		Sfx.play("shuffle")
	elif eseat == my_seat and (etype == "draw" or etype == "take"):
		var from: Vector2 = pile_view.global_position if etype == "draw" else spots[3].global_position + Vector2(7, 7)
		rack.set_hand(view.hand, _pending_slot, from)
		_pending_slot = -1
		Sfx.play("draw")
	else:
		rack.set_hand(view.hand)
	# el güncellendikten sonra: az taş kaldıysa ıstaka tek sıraya iner
	_sync_compact((view.hand as Array).size(), etype == "deal" or first)
	_turn_total = float(view.get("turn_total", 25))
	_turn_left = float(view.get("turn_left", -1.0))
	# Diğer oyuncuların hamle animasyonları
	var defer_spot := -1
	if eseat >= 0 and eseat != my_seat:
		var rel := _rel(eseat)
		match etype:
			"discard":
				if bool(event.get("finish", false)):
					var ft := int(event.get("tile", -1))
					_fly(ft, true, _panel_center(rel) - _tile_size() / 2.0, pile_view.global_position,
						func(): _show_finish_tile(ft))
					Sfx.play("slam")
				else:
					defer_spot = rel
					_fly(int(event.get("tile", -1)), true, _panel_center(rel) - _tile_size() / 2.0,
						spots[rel].global_position + Vector2(7, 7), func(): _update_spot(rel))
					Sfx.play("discard")
			"take":
				var from_rel := (rel + 3) % 4
				_fly(int(event.get("tile", -1)), true, spots[from_rel].global_position + Vector2(7, 7),
					_panel_center(rel) - _tile_size() / 2.0, Callable())
				Sfx.play("draw")
			"draw":
				if is101:
					_fly_draw(rel)
					Sfx.play("draw")
				else:
					_fly(-1, false, pile_view.global_position, _panel_center(rel) - _tile_size() / 2.0, Callable())
			"indicator":
				_show_indicator_flash(rel)
			"meld":
				Sfx.play("tile")
				var acts: Array = event.get("acts", [])
				if acts.has("open"):
					(panels[rel] as PlayerPanel).show_bubble("Elimi açtım!")
	elif eseat == my_seat and etype == "discard":
		if bool(event.get("finish", false)):
			_show_finish_tile(int(event.get("tile", -1)))
			Sfx.play("slam")
		else:
			Sfx.play("discard")
	elif eseat == my_seat and etype == "indicator":
		_show_indicator_flash(0)
	elif eseat == my_seat and etype == "meld":
		Sfx.play("tile")
		rack.select(-1)
	_refresh(defer_spot)
	var my_turn_now := int(view.current) == my_seat and etype != "sync" and (
		(int(view.phase) == OkeyGame.Phase.DRAW and etype != "deal" and eseat != my_seat)
		or (etype == "deal" and int(view.phase) == OkeyGame.Phase.DISCARD))
	if my_turn_now and (is101 or etype != "deal"):
		Sfx.play("turn")
		Sfx.vibrate(350 if is101 else 40)


func _refresh(defer_spot: int = -1) -> void:
	if state.is_empty():
		return
	var names: Array = state.names
	var cur := int(state.current)
	var phase := int(state.phase)
	for rel in 4:
		var s := _seat(rel)
		var p: PlayerPanel = panels[rel]
		p.set_player(names[s], int(state.avatars[s]), bool(state.bots[s]))
		p.set_info(int(state.scores[s]), int(state.counts[s]) if rel != 0 else -1, s == int(state.dealer), is101)
		if is101 and bool(state.opened[s]):
			p.info_label.text += " • Açtı" if p.info_label.text != "" else "Açtı"
			p.info_label.visible = true
		if not is101:
			p.set_hand_text("")
		elif bool(state.opened[s]):
			p.set_hand_text("Bu el: " + _table_points_text(s))
		elif rel != 0:
			p.set_hand_text("Açmadı", Color(1, 1, 1, 0.6))
		p.set_active(s == cur and (phase == OkeyGame.Phase.DRAW or phase == OkeyGame.Phase.DISCARD))
		if rel != defer_spot:
			_update_spot(rel)
	# çiftten açan seri dizemez
	var po := _pairs_opener()
	btn_sort.disabled = po
	btn_sort.modulate = Color(1, 1, 1, 0.4) if po else Color.WHITE
	# deste
	pile_label.text = "%d" % int(state.pile)
	for c in pile_view.get_children():
		if c is TileView:
			c.visible = int(state.pile) > 0
	indicator_view.setup(int(state.indicator), true, okey)
	var okey_name := Tiles.tile_name(Tiles.key_of(okey.x, okey.y))
	var round_txt := "El %d" % int(state.round)
	if int(state.get("max_rounds", 0)) > 0:
		round_txt += "/%d" % int(state.max_rounds)
	info_label.text = "%s   •   Okey: %s" % [round_txt, okey_name]
	# durum metni
	var my_turn := cur == my_seat
	if is101:
		var sig := var_to_str(state.melds)
		if sig != _melds_sig:
			_melds_sig = sig
			meld_area.set_data(state.melds, names, my_seat, okey)
	if is101 and phase == OkeyGame.Phase.DISCARD and my_turn:
		if not bool(state.opened[my_seat]):
			status_label.text = "Açmak için 101 puan ya da 5 çift gerek • Bir taş at"
		else:
			status_label.text = "Per indir, taş işle ya da taş at"
	elif phase == OkeyGame.Phase.DRAW and my_turn:
		status_label.text = "Sıra sende: Ortadan veya soldan taş çek"
	elif phase == OkeyGame.Phase.DISCARD and my_turn:
		status_label.text = "Bir taş at (sağdaki yere sürükle)"
	elif phase == OkeyGame.Phase.DRAW or phase == OkeyGame.Phase.DISCARD:
		status_label.text = "%s oynuyor..." % names[cur]
	else:
		status_label.text = ""
	_place_labels()
	btn_indicator.visible = bool(state.get("can_show_indicator", false))
	var take_ok := my_turn and phase == OkeyGame.Phase.DRAW
	spots[3].add_theme_stylebox_override("panel", _spot_style(take_ok and int(state.tops[_seat(3)]) >= 0))
	var disc_ok := my_turn and phase == OkeyGame.Phase.DISCARD
	spots[0].add_theme_stylebox_override("panel", _spot_style(disc_ok))
	pile_view.modulate = Color(1.15, 1.15, 0.9) if take_ok else Color.WHITE
	_update_finish_hint()


func _update_spot(rel: int) -> void:
	if state.is_empty():
		return
	var top := int(state.tops[_seat(rel)])
	var tv: TileView = spot_tiles[rel]
	tv.visible = top >= 0
	if top >= 0:
		tv.setup(top, true, okey)
		tv.show_okey_mark = Profile.highlight_okey


func _process(delta: float) -> void:
	if _turn_left > 0.0 and not state.is_empty():
		_turn_left -= delta
		var rel := _rel(int(state.current))
		var frac := clampf(_turn_left / maxf(_turn_total, 1.0), 0.0, 1.0)
		(panels[rel] as PlayerPanel).avatar_view.set_ring(frac)
	if _round_countdown > 0.0:
		_round_countdown -= delta
		if _round_countdown_label:
			_round_countdown_label.text = "Sonraki el %d sn içinde başlayacak" % ceili(maxf(_round_countdown, 0.0))


# ------------------------------------------------------------------ Animasyon
## Rakip desteden çekince: taş desteden kalkar, oyuncunun önüne gidip kısa bir an orada durur
func _fly_draw(rel: int) -> void:
	var tv := TileView.new(-1, false)
	var sz := pile_view.size if pile_view.size.x > 0 else _tile_size()
	tv.size = sz
	tv.pivot_offset = sz / 2.0
	tv.top_level = true
	tv.z_index = 30
	overlay_layer.add_child(tv)
	tv.global_position = pile_view.global_position
	var dest := _panel_center(rel) - sz / 2.0
	# panelin masaya bakan tarafı (sol oyuncu: sağına, sağ oyuncu: soluna, üst: altına)
	var p: Control = panels[rel]
	match rel:
		1:
			dest = Vector2(p.global_position.x - sz.x - 12.0, p.global_position.y + 10.0)
		2:
			dest = Vector2(p.global_position.x + p.size.x + 12.0, p.global_position.y + 10.0)
		3:
			dest = Vector2(p.global_position.x + p.size.x + 12.0, p.global_position.y + 10.0)
	var tw := tv.create_tween()
	tw.tween_property(tv, "scale", Vector2(1.15, 1.15), 0.1)
	tw.tween_property(tv, "global_position", dest, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(tv, "scale", Vector2.ONE, 0.45)
	tw.tween_interval(0.45)
	tw.tween_property(tv, "modulate:a", 0.0, 0.25)
	tw.tween_callback(tv.queue_free)


## 101: eli bitiren taş ortadaki destenin üstünde açık durur (yeni elde kalkar)
var _finish_view: TileView = null


func _show_finish_tile(tile: int) -> void:
	if tile < 0:
		return
	if _finish_view and is_instance_valid(_finish_view):
		_finish_view.queue_free()
	_finish_view = TileView.new(tile, true)
	_finish_view.okey = okey
	_finish_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finish_view.size = pile_view.size
	_finish_view.position = Vector2(4, -4)
	_finish_view.rotation_degrees = -8.0
	pile_view.add_child(_finish_view)


func _fly(tile: int, up: bool, from: Vector2, to: Vector2, done: Callable) -> void:
	var tv := TileView.new(tile, up)
	tv.okey = okey
	tv.size = _tile_size()
	tv.top_level = true
	tv.z_index = 30
	overlay_layer.add_child(tv)
	tv.global_position = from
	var tw := tv.create_tween()
	tw.tween_property(tv, "global_position", to, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		tv.queue_free()
		if done.is_valid():
			done.call())


func _animate_deal() -> void:
	for id in rack.views:
		var v: TileView = rack.views[id]
		v.modulate.a = 0.0
		var tw := v.create_tween()
		tw.tween_interval(randf() * 0.35)
		tw.tween_property(v, "modulate:a", 1.0, 0.2)


func _show_indicator_flash(rel: int) -> void:
	var p: PlayerPanel = panels[rel]
	p.show_bubble("Gösterge!")
	var tw := indicator_view.create_tween()
	indicator_view.pivot_offset = indicator_view.size / 2.0
	tw.tween_property(indicator_view, "scale", Vector2(1.3, 1.3), 0.15)
	tw.tween_property(indicator_view, "scale", Vector2.ONE, 0.2)


# ------------------------------------------------------------------ Etkileşim
func _is_my_turn(phase: int) -> bool:
	return not state.is_empty() and int(state.current) == my_seat and int(state.phase) == phase


## Desteye / sol taşa dokunma veya sürükleme
func _on_source_input(event: InputEvent, source: String) -> void:
	if not _is_my_turn(OkeyGame.Phase.DRAW):
		if event is InputEventMouseButton and event.pressed and source == "draw" \
				and _is_my_turn(OkeyGame.Phase.DISCARD):
			if _is_101_finishing():
				_discard(rack.hand_ids()[0])
			elif rack.selected_id >= 0 and not is101:
				_try_finish(rack.selected_id)
		return
	if source == "take" and int(state.tops[_seat(3)]) < 0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_source = source
			_drag_press = event.global_position
		elif _drag_source == source:
			_drag_source = ""
			var gp: Vector2 = event.global_position
			if _drag_ghost:
				var ghost_pos := _drag_ghost.global_position + _drag_ghost.size / 2.0
				_drag_ghost.queue_free()
				_drag_ghost = null
				if rack.get_global_rect().grow(20).has_point(ghost_pos):
					var slot := rack.slot_at(rack.get_global_transform().affine_inverse() * ghost_pos)
					_pending_slot = slot if rack.slots[slot] == -1 else -1
					Session.send({"t": source})
			else:
				Session.send({"t": source})
	elif event is InputEventMouseMotion and _drag_source == source:
		var gp2: Vector2 = event.global_position
		if _drag_ghost == null and gp2.distance_to(_drag_press) > 10.0:
			var tid := -1 if source == "draw" else int(state.tops[_seat(3)])
			_drag_ghost = TileView.new(tid, source == "take")
			_drag_ghost.okey = okey
			_drag_ghost.size = _tile_size()
			_drag_ghost.top_level = true
			_drag_ghost.z_index = 40
			overlay_layer.add_child(_drag_ghost)
		if _drag_ghost:
			_drag_ghost.global_position = gp2 - _drag_ghost.size / 2.0


## Benim atma yerime dokunma: seçili taşı at
func _on_my_spot_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _is_my_turn(OkeyGame.Phase.DISCARD) and rack.selected_id >= 0:
			if _is_101_finishing():
				_finish_hint_toast()
				return
			_discard(rack.selected_id)


## Istaka dışına bırakılan taş
func _on_rack_drop(tile_id: int, gpos: Vector2) -> bool:
	if not _is_my_turn(OkeyGame.Phase.DISCARD):
		return false
	if is101 and _is_101_finishing():
		# Son taş yandakine atılmaz; ortadaki desteye konup el bitirilir
		if Rect2(pile_view.global_position, pile_view.size).grow(40).has_point(gpos):
			_discard(tile_id)
			return true
		if spots[0].get_global_rect().grow(30).has_point(gpos):
			_finish_hint_toast()
			return false
	if spots[0].get_global_rect().grow(30).has_point(gpos):
		_discard(tile_id)
		return true
	if is101:
		var mi := meld_area.meld_at_global(gpos)
		if mi >= 0:
			return _try_add(tile_id, mi)
		return false
	var pile_rect := Rect2(pile_view.global_position, _tile_size()).grow(30)
	if pile_rect.has_point(gpos):
		return _try_finish(tile_id)
	return false


func _is_101_finishing() -> bool:
	return is101 and _is_my_turn(OkeyGame.Phase.DISCARD) and rack.hand_ids().size() == 1


func _finish_hint_toast() -> void:
	UIKit.toast(self, "Eli bitirmek için son taşını önündeki kapalı desteye koy!", UIKit.GOLD)
	Sfx.play("error")


func _on_tile_double_tapped(tile_id: int) -> void:
	if _is_my_turn(OkeyGame.Phase.DISCARD):
		_discard(tile_id)


func _discard(tile_id: int) -> void:
	if rack.views.has(tile_id):
		var v: TileView = rack.views[tile_id]
		var to: Vector2 = spots[0].global_position + Vector2(7, 7)
		if _is_101_finishing():
			to = pile_view.global_position
		var tw := v.create_tween()
		tw.tween_property(v, "global_position", to, 0.18)
	Session.send({"t": "discard", "tile": tile_id})


func _try_finish(tile_id: int) -> bool:
	var hand: Array = rack.hand_ids()
	var rest := hand.duplicate()
	rest.erase(tile_id)
	if not OkeyRules.check_win(rest, okey).won:
		UIKit.toast(self, "Bu taşla elin bitmiyor!", Color("ff8a80"))
		Sfx.play("error")
		return false
	Session.send({"t": "finish", "tile": tile_id})
	return true


func _on_finish_pressed() -> void:
	if _finish_tile >= 0:
		_try_finish(_finish_tile)


func _update_finish_hint() -> void:
	_finish_tile = -1
	if is101:
		_update_open_ui()
		return
	btn_open.visible = false
	open_hint.visible = false
	if not _is_my_turn(OkeyGame.Phase.DISCARD) or not Profile.auto_finish_hint:
		btn_finish.visible = false
		return
	var hand: Array = rack.hand_ids()
	if hand.size() != 15:
		btn_finish.visible = false
		return
	# Seçili taşla bitiyorsa onu, yoksa herhangi bir taşı (önce okey)
	var order: Array = []
	if rack.selected_id >= 0:
		order.append(rack.selected_id)
	for id in hand:
		if Tiles.is_wild(id, okey) and not order.has(id):
			order.append(id)
	for id in hand:
		if not order.has(id):
			order.append(id)
	var tried := {}
	for id in order:
		var e := Tiles.effective(id, okey)
		var key := "w" if Tiles.is_wild(id, okey) else str(Tiles.key_of(e.x, e.y))
		if tried.has(key):
			continue
		tried[key] = true
		var rest := hand.duplicate()
		rest.erase(id)
		if OkeyRules.check_win(rest, okey).won:
			_finish_tile = id
			break
	btn_finish.visible = _finish_tile >= 0
	if _finish_tile >= 0:
		btn_finish.text = "BİTİR! (%s)" % Tiles.tile_name(_finish_tile)
		btn_finish.add_theme_font_size_override("font_size", 20)
	btn_indicator.position.y = btn_finish.position.y - (72.0 if btn_finish.visible else 0.0)


func _auto_sort(sound: bool = true) -> void:
	var ids := rack.hand_ids()
	if ids.is_empty():
		return
	if sound and _pairs_opener():
		UIKit.toast(self, "Çiftten açtın; seri dizemezsin, yalnızca çift indirebilirsin.", Color("ff8a80"))
		Sfx.play("error")
		return
	if is101:
		var b := Rules101.best_melds(ids, okey)
		rack.arrange(b.groups, b.leftover)
		if sound:
			Sfx.play("tile")
		return
	var arr := OkeyRules.best_arrangement(ids, okey)
	# Kullanılmayan okeyleri en sona koy
	rack.arrange(arr.groups, arr.leftover)
	if sound:
		Sfx.play("tile")


func _auto_pairs() -> void:
	var ids := rack.hand_ids()
	if ids.is_empty():
		return
	var r := Rules101.best_pairs(ids, okey) if is101 else OkeyRules.best_pairs(ids, okey)
	# Çiftleri yan yana, aralarında boşlukla diz
	rack.arrange(r.pairs, r.leftover)
	Sfx.play("tile")
	if is101:
		var n: int = (r.pairs as Array).size()
		UIKit.toast(self, "%d çift var%s" % [n, " — açabilirsin!" if n >= 5 else ""],
			UIKit.GOLD if n >= 5 else Color.WHITE)


# ------------------------------------------------------------------ 101
## Ceza yiyene masa güler 😂
func _on_penalty(ps: int, why: String) -> void:
	if ps < 0 or state.is_empty():
		return
	var rel := _rel(ps)
	var p: PlayerPanel = panels[rel]
	var others: Array = [0, 1, 2, 3].filter(func(r): return r != rel)
	others.shuffle()
	if ps == my_seat:
		PenaltyFx.play(self, {"me": true, "why": why, "shake_target": self})
		# diğerleri dalga geçer
		for i in others.size():
			var other: PlayerPanel = panels[others[i]]
			get_tree().create_timer(0.5 + i * 0.35).timeout.connect(func():
				if is_instance_valid(other):
					other.show_bubble(PenaltyFx.JOKES[randi() % PenaltyFx.JOKES.size()]))
	else:
		var tp := p.position + p.size / 2.0
		PenaltyFx.play(self, {"me": false, "why": why, "target_pos": tp})
		p.show_bubble("Eyvah! +101")
		var other2: PlayerPanel = panels[others[0]]
		get_tree().create_timer(0.6).timeout.connect(func():
			if is_instance_valid(other2):
				other2.show_bubble(PenaltyFx.JOKES[randi() % PenaltyFx.JOKES.size()]))


func _update_open_ui() -> void:
	btn_finish.visible = false
	_open_groups = []
	_open_action = ""
	if state.is_empty() or not state.has("opened"):
		btn_open.visible = false
		open_hint.visible = false
		return
	var opened := bool(state.opened[my_seat])
	var kind := str(state.open_kind[my_seat])
	var hand_n := rack.hand_ids().size()
	var sets: Array = []
	var pairs: Array = []
	var pts := 0
	var used := 0
	var pused := 0
	for g in rack.groups():
		if g.size() >= 3:
			var m := Rules101.make_meld(g, okey)
			if not m.is_empty():
				sets.append(g)
				pts += Rules101.meld_points(m)
				used += g.size()
		elif g.size() == 2 and not Rules101.make_pair(g, okey).is_empty():
			pairs.append(g)
			pused += 2
	var my_turn := _is_my_turn(OkeyGame.Phase.DISCARD)
	var phase := int(state.phase)
	var playing := phase == OkeyGame.Phase.DRAW or phase == OkeyGame.Phase.DISCARD
	if not opened:
		var t := "Per: %d / 101  •  Çift: %d / 5" % [pts, pairs.size()]
		var best := _best_points()
		if pts < 101 and best > pts:
			t = "Per: %d / 101  (Seri Diz: %d)" % [pts, best]
		if (pts >= 101 and hand_n - used < 1) or (pairs.size() >= 5 and hand_n - pused < 1):
			t = "Atmak için 1 taş boşta bırak"
		open_hint.text = t
		open_hint.visible = playing
		open_hint.add_theme_color_override("font_color", UIKit.GOLD if pts >= 101 or pairs.size() >= 5 else Color.WHITE)
		if my_turn and pts >= 101 and hand_n - used >= 1:
			_open_action = "open"
			_open_groups = sets
			btn_open.text = "EL AÇ (%d)" % pts
		elif my_turn and pairs.size() >= 5 and hand_n - pused >= 1:
			_open_action = "open"
			_open_groups = pairs
			btn_open.text = "ÇİFT AÇ (%d)" % pairs.size()
	else:
		open_hint.text = "İşlemek için taşı pere sürükle"
		open_hint.add_theme_color_override("font_color", Color.WHITE)
		open_hint.visible = playing and my_turn
		if my_turn and kind == "pairs" and not pairs.is_empty():
			var keep: Array = pairs
			if hand_n - pused < 1:
				keep = pairs.slice(0, pairs.size() - 1)
			if not keep.is_empty():
				_open_action = "lay"
				_open_groups = keep
				btn_open.text = "ÇİFT İNDİR (%d)" % keep.size()
		elif my_turn and kind == "sets" and not sets.is_empty():
			var keep2: Array = sets
			if hand_n - used < 1:
				keep2 = sets.slice(0, sets.size() - 1)
			if not keep2.is_empty():
				_open_action = "lay"
				_open_groups = keep2
				btn_open.text = "PER İNDİR (%d)" % keep2.size()
	btn_open.visible = _open_action != ""
	# Benim panelim: açmadıysam ıstakadaki per puanım
	if not opened:
		(panels[0] as PlayerPanel).set_hand_text("Elim: %d / 101" % pts if pts < 101 else "Elim: %d ✓" % pts,
			Color("a6f08a") if pts >= 101 else Color(1, 1, 1, 0.85))
	# Son taş kaldıysa: desteye koyup bitir
	var finishing := my_turn and opened and hand_n == 1
	pile_view.modulate = Color(1.25, 1.15, 0.6) if finishing else Color.WHITE
	if finishing:
		status_label.text = "Son taşını önündeki kapalı desteye koy, eli bitir!"
		open_hint.visible = false
		_place_labels()
	# Durum yazısı gerçek duruma göre: açılamıyorsa "elini aç" denmez
	if my_turn and not opened:
		if _open_action == "open":
			status_label.text = "Elin açılmaya hazır! %s düğmesine bas ya da taş at" % btn_open.text.get_slice(" (", 0)
		elif pts >= 101 or pairs.size() >= 5:
			status_label.text = "Açmak için atacak 1 taşı ayrı bırak"
		else:
			status_label.text = "Açmak için 101 puan ya da 5 çift gerek • Bir taş at"
		_place_labels()


var _best_key := ""
var _best_pts := 0


func _pairs_opener() -> bool:
	return is101 and not state.is_empty() and state.has("opened") and bool(state.opened[my_seat]) \
		and str(state.open_kind[my_seat]) == "pairs"


## Oyuncunun masadaki perlerinin puanı (çiftten açtıysa çift sayısı)
func _table_points_text(seat: int) -> String:
	var pts := 0
	var pairs := 0
	for m in state.get("melds", []):
		if int(m.owner) != seat:
			continue
		if str(m.type) == "pair":
			pairs += 1
		else:
			pts += Rules101.meld_points(m)
	if str(state.open_kind[seat]) == "pairs":
		return "%d çift" % pairs
	return "%d puan" % pts


## Elin en iyi dizilişle kaç puanlık per açabileceği (aynı el için önbellekte tutulur)
func _best_points() -> int:
	var ids := rack.hand_ids()
	ids.sort()
	var key := str(ids) + str(okey)
	if key != _best_key:
		_best_key = key
		_best_pts = int(Rules101.best_melds(ids, okey).points)
	return _best_pts


func _on_open_pressed() -> void:
	if _open_action == "" or _open_groups.is_empty():
		return
	Session.send({"t": _open_action, "groups": _open_groups})


func _on_rack_selection(id: int) -> void:
	if not is101 or state.is_empty() or not state.has("melds"):
		return
	var idx: Array = []
	if id >= 0 and bool(state.opened[my_seat]) and _is_my_turn(OkeyGame.Phase.DISCARD):
		for i in (state.melds as Array).size():
			if not Rules101.can_add(state.melds[i], id, okey).is_empty():
				idx.append(i)
	meld_area.set_highlight(idx)


## 101'de az taş kalınca ıstaka tek sıraya iner, perlere daha çok yer kalır.
func _sync_compact(hand_n: int, reset: bool) -> void:
	var want := false
	if is101 and not reset:
		want = hand_n <= 12 or (rack.compact and hand_n <= 14)
	if want != rack.compact:
		rack.set_compact(want)
	if (is101 and rack.compact) != _compact_laid:
		_layout()


var _drag_hl := false
var _compact_laid := false
var _layout_queued := false


func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	(func():
		_layout_queued = false
		_layout()).call_deferred()


## Taş sürüklenirken işlenebileceği perler parlar, üstünde durulan per yeşillenir.
func _on_rack_drag_moved(tile_id: int, gp: Vector2) -> void:
	if not is101 or state.is_empty() or not state.has("melds"):
		return
	if not _drag_hl:
		_drag_hl = true
		_on_rack_selection(tile_id)
	var mi := meld_area.meld_at_global(gp)
	meld_area.set_hover(mi if meld_area.highlight.has(mi) else -1)


func _on_rack_drag_finished() -> void:
	if not _drag_hl:
		return
	_drag_hl = false
	meld_area.set_hover(-1)
	_on_rack_selection(rack.selected_id)


func _on_meld_tapped(i: int) -> void:
	if _is_my_turn(OkeyGame.Phase.DISCARD) and rack.selected_id >= 0:
		_try_add(rack.selected_id, i)


func _try_add(tile: int, mi: int) -> bool:
	if not bool(state.opened[my_seat]):
		UIKit.toast(self, "İşlemek için önce elini açmalısın.", Color("ff8a80"))
		Sfx.play("error")
		return false
	if mi >= (state.melds as Array).size() or Rules101.can_add(state.melds[mi], tile, okey).is_empty():
		UIKit.toast(self, "Bu taş bu pere işlenmez.", Color("ff8a80"))
		Sfx.play("error")
		return false
	_fly_to_meld(tile, mi)
	Session.send({"t": "add", "tile": tile, "meld": mi})
	return true


## İşlenen taş ıstakadan pere doğru uçar (sunucu cevabı gelince per yeniden çizilir).
func _fly_to_meld(tile: int, mi: int) -> void:
	var r := meld_area.meld_global_rect(mi)
	if r.size == Vector2.ZERO:
		return
	var ghost := TileView.new(tile, true)
	ghost.okey = okey
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.size = _tile_size()
	ghost.z_index = 20
	add_child(ghost)
	ghost.global_position = rack.view_global_pos(tile)
	var target_size := meld_area.tile_size()
	var dest := r.position + Vector2(r.size.x + 2.0, 4.0)
	var tw := ghost.create_tween().set_parallel()
	tw.tween_property(ghost, "global_position", dest, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "size", target_size, 0.28)
	tw.chain().tween_property(ghost, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(ghost.queue_free)


# ------------------------------------------------------------------ El sonu
func _on_round_end(msg: Dictionary) -> void:
	_turn_left = -1.0
	for p in panels:
		p.set_active(false)
	var res: Dictionary = msg.result
	var me := int(msg.get("seat", my_seat))
	var winner := int(res.get("winner", -1))
	_rounds_played += 1
	Profile.add_stat("rounds")
	Profile.add_xp(40 if winner == me else 10)
	if winner == me:
		Profile.add_stat("rounds_won")
		if res.get("okey_finish", false):
			Profile.add_stat("okey_finishes")
		if res.get("pairs", false):
			Profile.add_stat("pairs_finishes")
		Sfx.vibrate(120)
	_game_over = bool(msg.get("game_over", false))
	if _game_over:
		_on_game_over(msg)
	Profile.save_profile()
	_play_cinematic(msg)


## El sonu sinematiği; bitince (ya da dokununca) sonuç penceresi açılır.
func _play_cinematic(msg: Dictionary) -> void:
	_close_round_overlay()
	_round_end_ms = Time.get_ticks_msec()
	status_label.text = ""
	status_label.visible = false
	var res: Dictionary = msg.result
	var names: Array = msg.names
	var me := int(msg.get("seat", my_seat))
	var winner := int(res.get("winner", -1))
	var d := {"winner": winner >= 0, "i_won": winner == me, "shake_target": self,
		"game_over": _game_over, "rank": int(msg.get("rank", 3)), "reward": int(msg.get("reward", 0))}
	var m101 := str(res.get("mode", "")) == "101"
	d.low_good = m101
	if winner < 0:
		d.title = "DESTE BİTTİ"
		d.subtitle = "Açamayanlar 202 yazdı" if m101 else "El berabere"
	else:
		var pairs: bool = res.get("pairs", false)
		var okf: bool = res.get("okey_finish", false)
		d.title = "ÇİFTTEN OKEYLE BİTTİ!" if pairs and okf else ("ÇİFTTEN BİTTİ!" if pairs else ("OKEY ATARAK BİTTİ!" if okf else "EL BİTTİ!"))
		if m101:
			var elden: bool = res.get("elden", false)
			d.title = "ELDEN OKEYLE BİTTİ!" if elden and okf else ("ELDEN BİTTİ!" if elden else ("OKEY ATARAK BİTTİ!" if okf else ("ÇİFTTEN BİTTİ!" if pairs else "EL BİTTİ!")))
		d.subtitle = "Tebrikler, kazandın!" if winner == me else "%s kazandı" % names[winner]
		var wp: PlayerPanel = panels[_rel(winner)]
		d.from_pos = wp.position + wp.avatar_view.position + wp.avatar_view.size / 2.0
		d.avatar_color = wp.avatar_view.color
		d.avatar_letter = wp.avatar_view.letter
		d.winner_name = "Sen" if winner == me else str(names[winner])
		d.groups = res.get("groups", [])
		d.finish_tile = int(res.get("finish_tile", -1))
		d.okey = Vector2i(int(msg.okey[0]), int(msg.okey[1]))
		var fl: Array = []
		if res.has("deltas"):
			for s in 4:
				var dl := int(res.deltas[s])
				if dl != 0:
					var p: PlayerPanel = panels[_rel(s)]
					fl.append({"pos": p.position + Vector2(p.size.x / 2.0, -10.0), "delta": dl})
		d.floaters = fl
	_cinematic = RoundCinematic.play(self, d)
	var token := _round_end_ms
	_cinematic.finished.connect(func():
		_cinematic = null
		if token == _round_end_ms and is_inside_tree():
			_show_round_overlay(msg))


func _on_game_over(msg: Dictionary) -> void:
	var me := int(msg.get("seat", my_seat))
	var standings: Array = msg.standings
	var rank := standings.find(me)
	Profile.add_stat("games")
	if not Session.is_offline():
		Profile.add_stat("online_games")
	var reward := 0
	if Session.is_offline():
		var bet := Session.offline_bet
		if rank == 0:
			reward = bet * 4
		elif rank == 1:
			reward = bet
	else:
		reward = [400, 150, 50, 0][rank]
	Profile.add_xp([100, 40, 20, 10][clampi(rank, 0, 3)])
	if rank == 0:
		Profile.add_stat("games_won")
	if reward > 0:
		Profile.add_coins(reward)
		Profile.add_stat("coins_won", reward)
	msg["reward"] = reward
	msg["rank"] = rank


func _close_round_overlay() -> void:
	if _cinematic and is_instance_valid(_cinematic):
		_round_end_ms = -1  # sinematik bitince pencere açılmasın
		_cinematic.queue_free()
	_cinematic = null
	if _round_overlay and is_instance_valid(_round_overlay):
		UIKit.close_modal(_round_overlay)
	_round_overlay = null
	_round_countdown = -1.0
	_round_countdown_label = null


func _show_round_overlay(msg: Dictionary) -> void:
	_close_round_overlay()
	var res: Dictionary = msg.result
	var names: Array = msg.names
	var me := int(msg.get("seat", my_seat))
	var winner := int(res.get("winner", -1))
	var title := "El Bitti"
	if _game_over:
		title = "Oyun Bitti!"
	var v := UIKit.modal(self, title, 820)
	_round_overlay = v
	var head := ""
	var m101 := str(res.get("mode", "")) == "101"
	if m101:
		if winner < 0:
			head = "Deste bitti. Açanlar elindeki taşları, açamayanlar 202 yazdı."
		else:
			var how2 := "eli bitirdi"
			if res.get("elden", false):
				how2 = "elden bitirdi"
			if res.get("okey_finish", false):
				how2 += ", okey atarak"
			head = "%s %s! (%+d)" % ["Sen" if winner == me else names[winner], how2, int(res.deltas[winner])]
	elif winner < 0:
		head = "Deste bitti, el berabere."
	else:
		var how := "eli bitirdi"
		if res.get("pairs", false) and res.get("okey_finish", false):
			how = "çiftten okey atarak bitirdi"
		elif res.get("pairs", false):
			how = "çiftten bitirdi"
		elif res.get("okey_finish", false):
			how = "okey atarak bitirdi"
		head = "%s %s! (Diğerleri -%d)" % ["Sen" if winner == me else names[winner], how, int(res.penalty)]
	v.add_child(UIKit.label(head, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	# Kazananın eli
	if winner >= 0:
		var hand_box := HFlowContainer.new()
		hand_box.add_theme_constant_override("h_separation", 14)
		hand_box.add_theme_constant_override("v_separation", 8)
		var ok := Vector2i(int(msg.okey[0]), int(msg.okey[1]))
		for g in res.groups:
			var gb := HBoxContainer.new()
			gb.add_theme_constant_override("separation", 2)
			for id in g:
				var tv := TileView.new(int(id), true)
				tv.okey = ok
				tv.custom_minimum_size = Vector2(36, 50)
				tv.size = Vector2(36, 50)
				gb.add_child(tv)
			hand_box.add_child(gb)
		var fin := int(res.get("finish_tile", -1))
		if fin >= 0:
			var fb := HBoxContainer.new()
			fb.add_child(UIKit.label("Bitiren taş:", 18, UIKit.GOLD))
			var ft := TileView.new(fin, true)
			ft.okey = ok
			ft.custom_minimum_size = Vector2(36, 50)
			fb.add_child(ft)
			hand_box.add_child(fb)
		v.add_child(hand_box)
	# Puan tablosu
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	var order: Array = msg.standings if _game_over else [0, 1, 2, 3]
	for s in order:
		var nm: String = names[s] + (" (Sen)" if s == me else "")
		var col := UIKit.GOLD if s == me else Color.WHITE
		grid.add_child(UIKit.label(nm, 22, col))
		grid.add_child(UIKit.label("%d puan" % int(msg.scores[s]), 22, col))
		var d := int(res.deltas[s]) if res.has("deltas") else 0
		var bad := d > 0 if m101 else d < 0
		grid.add_child(UIKit.label(("%+d" % d) if d != 0 else "", 22, Color("ff8a80") if bad else Color("9be7a0")))
	var cc := CenterContainer.new()
	cc.add_child(grid)
	v.add_child(cc)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	if _game_over:
		var rank := int(msg.get("rank", 3))
		var rtxt: String = ["Tebrikler, birinci oldun!", "İkinci oldun.", "Üçüncü oldun.", "Dördüncü oldun."][rank]
		var reward := int(msg.get("reward", 0))
		if reward > 0:
			rtxt += "  +%d çip" % reward
		v.add_child(UIKit.shadowed(UIKit.label(rtxt, 26, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)))
		if Session.is_offline():
			var again := UIKit.button("Tekrar Oyna", Color("2f8f57"), 22, Vector2(200, 56))
			again.pressed.connect(_play_again)
			buttons.add_child(again)
		else:
			var lobby := UIKit.button("Masaya Dön", Color("2f8f57"), 22, Vector2(200, 56))
			lobby.pressed.connect(func(): _after_ad(func(): get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")))
			buttons.add_child(lobby)
		var menu := UIKit.button("Ana Menü", Color("6b2f2f"), 22, Vector2(200, 56))
		menu.pressed.connect(func(): _after_ad(_go_menu))
		buttons.add_child(menu)
	else:
		_round_countdown = float(msg.get("next_in", 9.0)) - (Time.get_ticks_msec() - _round_end_ms) / 1000.0
		_round_countdown_label = UIKit.label("", 19, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(_round_countdown_label)
		var ready_btn := UIKit.button("Hazırım", Color("2f8f57"), 22, Vector2(200, 56))
		ready_btn.pressed.connect(func():
			ready_btn.disabled = true
			ready_btn.text = "Bekleniyor..."
			Session.send({"t": "ready_next"}))
		buttons.add_child(ready_btn)
		# Çevrimdışında her 4 elde bir geçiş reklamı
		if Session.is_offline() and _rounds_played % 4 == 0:
			Ads.try_show_interstitial()
	v.add_child(buttons)


func _after_ad(next: Callable) -> void:
	if Ads.try_show_interstitial():
		await Ads.interstitial_closed
	next.call()


func _play_again() -> void:
	var bet := Session.offline_bet
	if bet > 0 and not Profile.spend_coins(bet):
		UIKit.toast(self, "Yeterli çipin yok!", Color("ff8a80"))
		return
	var settings := Session.local_room.settings.duplicate() if Session.local_room else {}
	_after_ad(func():
		_game_over = false
		_rounds_played = 0
		state = {}
		Session.start_offline(settings, bet))


func _go_menu() -> void:
	Session.leave()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ------------------------------------------------------------------ Menü / sohbet
func _on_menu() -> void:
	var v := UIKit.modal(self, "Oyun Menüsü", 460)
	var t := "Oyundan çıkarsan yerine bilgisayar oynar." if not Session.is_offline() else \
		"Oyundan çıkarsan masadaki bahsi kaybedersin."
	var l := UIKit.label(t, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var hl := CheckButton.new()
	hl.text = "Okey taşını işaretle"
	hl.button_pressed = Profile.highlight_okey
	hl.toggled.connect(func(on):
		Profile.highlight_okey = on
		Profile.save_profile()
		rack.highlight_okey = on
		rack.set_okey(okey))
	v.add_child(hl)
	var snd := CheckButton.new()
	snd.text = "Ses"
	snd.button_pressed = Profile.sound
	snd.toggled.connect(func(on):
		Profile.sound = on
		Profile.save_profile())
	v.add_child(snd)
	var rules := UIKit.button("Kurallar", Color("2f5e8f"))
	rules.pressed.connect(func():
		UIKit.close_modal(v)
		HelpDialog.show_rules(self))
	v.add_child(rules)
	var leave := UIKit.button("Oyundan Çık", Color("a33b3b"))
	leave.pressed.connect(func():
		_game_over = true
		Session.leave_table()
		if Session.mode == Session.Mode.ONLINE:
			get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")
		else:
			_go_menu())
	v.add_child(leave)
	var back := UIKit.button("Devam Et", Color("2f8f57"))
	back.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(back)


func _on_chat() -> void:
	var v := UIKit.modal(self, "Sohbet", 560)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for phrase in QUICK_CHAT:
		var b := UIKit.button(phrase, Color("2f5e8f"), 19, Vector2(250, 48))
		b.pressed.connect(func():
			_send_chat(phrase)
			UIKit.close_modal(v))
		grid.add_child(b)
	v.add_child(grid)
	if not Session.is_offline():
		var h := HBoxContainer.new()
		var le := LineEdit.new()
		le.placeholder_text = "Mesaj yaz..."
		le.max_length = 120
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(le)
		var send := UIKit.button("Gönder", Color("2f8f57"), 20, Vector2(120, 48))
		var do_send := func():
			if le.text.strip_edges() != "":
				_send_chat(le.text)
			UIKit.close_modal(v)
		send.pressed.connect(do_send)
		le.text_submitted.connect(func(_t): do_send.call())
		h.add_child(send)
		v.add_child(h)
	var close := UIKit.button("Kapat", Color("6b2f2f"))
	close.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(close)


func _send_chat(text: String) -> void:
	Session.send({"t": "chat", "text": text})


func _on_chat_message(msg: Dictionary) -> void:
	var seat := int(msg.get("seat", -1))
	if seat < 0:
		UIKit.toast(self, str(msg.text), UIKit.GOLD)
		return
	if state.is_empty():
		return
	Sfx.play("chat")
	(panels[_rel(seat)] as PlayerPanel).show_bubble(str(msg.text))
	# Çevrimdışında botlar bazen cevap verir
	if Session.is_offline() and seat == my_seat and randf() < 0.6:
		var replies := ["Sana da!", "Eyvallah", "Bakalım...", "Hadi hadi", "Sağ ol", "Göreceğiz!"]
		var bot_rel := randi_range(1, 3)
		await get_tree().create_timer(randf_range(0.8, 2.0)).timeout
		if is_instance_valid(self) and not state.is_empty():
			(panels[bot_rel] as PlayerPanel).show_bubble(replies[randi() % replies.size()])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if find_child("Modal", false, false) == null:
			_on_menu()
