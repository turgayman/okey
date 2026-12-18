## Ekran görüntüsü yardımcı sahnesi (geliştirme için).
## xvfb-run godot --path . res://tests/screenshot.tscn -- --shot=table --out=/tmp/x.png
extends Node

func _ready() -> void:
	# Sahne değişince silinmemek için kökte bağımsız düğüm ol
	if get_tree().current_scene == self:
		var dup := Node.new()
		dup.set_script(get_script())
		dup.name = "ShotRunner"
		get_tree().root.add_child.call_deferred(dup)
		return
	var shot := "menu"
	var out := "user://shot.png"
	var wait := 2.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--wait="):
			wait = float(a.get_slice("=", 1))
	match shot:
		"menu":
			OS.set_environment("OKEY_NO_POPUPS", "1")
			get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		"wheel":
			Profile.last_wheel_day = -1
			get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		"lobby":
			OnlineLobbyArgs.mode = "lan"
			get_tree().change_scene_to_file.call_deferred("res://scenes/online_lobby.tscn")
		"roundend", "gameover", "roundwin", "gamewin":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0, "bot_speed": 1.0}, 500)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
			await get_tree().create_timer(1.0).timeout
			var t := func(c, n): return c * 13 + n - 1
			var groups := [[t.call(1, 1), t.call(1, 2), t.call(1, 3)], [t.call(2, 7), t.call(2, 8), t.call(2, 9), t.call(2, 10)],
				[t.call(3, 11), t.call(1, 11), t.call(2, 11)], [t.call(3, 12), t.call(3, 13), t.call(3, 1), Tiles.FAKE_A]]
			var win := shot == "roundwin" or shot == "gamewin"
			Session.message.emit({"t": "round_end", "seat": 0, "round": 3, "game_over": shot.begins_with("game"),
				"result": {"winner": 0 if win else 2, "finish_tile": t.call(0, 9), "pairs": false, "okey_finish": true,
					"groups": groups, "penalty": 4, "deltas": [0, -4, -4, -4] if win else [-4, -4, 0, -4], "draw": false},
				"hands": [], "scores": [18, 8, 12, 14] if win else [12, 8, 18, 14],
				"standings": [0, 3, 2, 1] if win else [2, 3, 0, 1],
				"names": ["Sen", "Ahmet", "Zeynep", "Kemal"], "indicator": 5, "okey": [0, 7], "next_in": 9.0})
		"t101", "t101b":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 1 if shot == "t101" else 0,
				"bot_speed": 8.0, "mode": "101", "rounds": 5}, 0)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
		"t101open":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0,
				"bot_speed": 0.05, "mode": "101", "rounds": 5}, 0)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
			await get_tree().create_timer(0.8).timeout
			var room: Room = Session.local_room
			var g: Game101 = room.game
			var t2 := func(c, n, k = 0): return k * 52 + c * 13 + n - 1
			g.okey = Vector2i(3, 9)
			g.hands[0] = [t2.call(0, 10), t2.call(0, 11), t2.call(0, 12), t2.call(0, 13),
				t2.call(1, 9), t2.call(2, 9), t2.call(0, 9),
				t2.call(2, 11), t2.call(2, 12), t2.call(2, 13),
				t2.call(1, 2), t2.call(1, 5), t2.call(3, 3), t2.call(2, 4), t2.call(0, 1), t2.call(3, 7),
				t2.call(1, 7), t2.call(0, 6), t2.call(2, 1), t2.call(3, 12), t2.call(1, 13)]
			if OS.has_environment("OKEY_SHOT_WEAK"):
				# kullanıcının gönderdiği el: en iyi dizilişle 93 puan, açamaz
				g.okey = Vector2i(0, 5)
				g.hands[0] = [t2.call(0, 7), t2.call(1, 7), t2.call(3, 7), t2.call(1, 4), t2.call(1, 5), t2.call(1, 6),
					t2.call(1, 7, 1), t2.call(1, 8), t2.call(1, 9), t2.call(0, 3), t2.call(0, 7, 1), t2.call(0, 9),
					t2.call(0, 12), t2.call(1, 1), t2.call(1, 8, 1), t2.call(1, 11), t2.call(2, 3), t2.call(2, 11),
					t2.call(3, 2), t2.call(3, 4), t2.call(3, 6), t2.call(0, 5)]
			g.melds = [{"owner": 2, "type": "run", "tiles": [t2.call(1, 3, 1), t2.call(1, 4), t2.call(1, 5, 1), t2.call(1, 6)],
					"vals": [[1, 3], [1, 4], [1, 5], [1, 6]]},
				{"owner": 2, "type": "set", "tiles": [t2.call(0, 8), t2.call(2, 8), t2.call(3, 8)], "vals": [[0, 8], [2, 8], [3, 8]]}]
			g.opened[2] = true
			g.open_kind[2] = "sets"
			g.current = 0
			g.phase = OkeyGame.Phase.DISCARD
			room._send_state(0, {"type": "deal"})
			if OS.has_environment("OKEY_SHOT_OPEN"):
				# eli aç: 21 taştan 11'e iner, ıstaka tek sıraya geçmeli ve hiçbir taş kaybolmamalı
				await get_tree().create_timer(1.0).timeout
				var tb := get_tree().current_scene
				tb._on_open_pressed()
				await get_tree().create_timer(1.0).timeout
				var lost := 0
				for id in tb.rack.views:
					if not tb.rack.slots.has(id) or not Rect2(Vector2.ZERO, tb.rack.size).grow(4).encloses(Rect2(tb.rack.views[id].position, tb.rack.views[id].size)):
						lost += 1
				print("[shot] el=%d ıstaka_taş=%d tek_sıra=%s kayıp=%d" % [g.hands[0].size(), tb.rack.views.size(), tb.rack.compact, lost])
		"t101full":
			# Herkes açmış, bende 9 taş kaldı (tek sıra ıstaka), işlenebilir taş seçili
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0,
				"bot_speed": 0.05, "mode": "101", "rounds": 5}, 0)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
			await get_tree().create_timer(0.8).timeout
			var room2: Room = Session.local_room
			var g2: Game101 = room2.game
			var t3 := func(c, n, k = 0): return k * 52 + c * 13 + n - 1
			g2.okey = Vector2i(2, 6)
			var mk := func(owner, ids):
				var m: Dictionary = Rules101.make_meld(ids, g2.okey) if ids.size() > 2 else Rules101.make_pair(ids, g2.okey)
				m["owner"] = owner
				return m
			g2.melds = [mk.call(0, [t3.call(0, 10), t3.call(0, 11), t3.call(0, 12), t3.call(0, 13)]),
				mk.call(0, [t3.call(1, 9), t3.call(2, 9), t3.call(0, 9)]),
				mk.call(1, [t3.call(3, 1), t3.call(3, 2), t3.call(3, 3), t3.call(3, 4), t3.call(3, 5)]),
				mk.call(1, [t3.call(0, 7), t3.call(1, 7), t3.call(2, 7)]),
				mk.call(2, [t3.call(1, 3, 1), t3.call(1, 4), t3.call(1, 5, 1), t3.call(1, 6)]),
				mk.call(2, [t3.call(0, 8), t3.call(2, 8), t3.call(3, 8)]),
				mk.call(3, [t3.call(2, 5), t3.call(2, 5, 1)]), mk.call(3, [t3.call(3, 11), t3.call(3, 11, 1)]),
				mk.call(3, [t3.call(1, 12), t3.call(1, 12, 1)]), mk.call(3, [t3.call(0, 2), t3.call(0, 2, 1)]),
				mk.call(3, [t3.call(2, 2), t3.call(2, 2, 1)])]
			g2.hands[0] = [t3.call(3, 9), t3.call(3, 6), t3.call(2, 11), t3.call(2, 12), t3.call(2, 13),
				t3.call(1, 1), t3.call(0, 4), t3.call(2, 3, 1), t3.call(1, 10, 1)]
			if OS.has_environment("OKEY_SHOT_LAST"):
				g2.hands[0] = [t3.call(1, 1)]  # tek taş kaldı: desteye koyup bitirecek
			for s2 in 4:
				g2.opened[s2] = true
				g2.open_kind[s2] = "pairs" if s2 == 3 else "sets"
			g2.current = 0
			g2.phase = OkeyGame.Phase.DISCARD
			room2._send_state(0, {"type": "deal"})
			room2._send_state(0, {"type": "draw", "seat": 0})
			await get_tree().create_timer(0.6).timeout
			var tbl := get_tree().current_scene
			if not OS.has_environment("OKEY_SHOT_LAST"):
				tbl.rack.select(t3.call(3, 9))
			if OS.has_environment("OKEY_SHOT_PAIRS"):
				# çiftten açan: Seri Diz kilitli mi, Çift Diz kaç çift yazıyor mu
				g2.open_kind[0] = "pairs"
				room2._send_state(0, {"type": "sync"})
				await get_tree().create_timer(0.3).timeout
				var ids_before: Array = tbl.rack.slots.duplicate()
				tbl._auto_sort(true)
				var moved: bool = tbl.rack.slots != ids_before
				tbl._auto_pairs()
				await get_tree().create_timer(0.2).timeout
				var toasts: Array = []
				for c in tbl.get_children():
					if c.has_meta("toast_slot"):
						toasts.append((c.get_child(0) as Label).text)
				print("[shot] seri_diz_kilitli=%s seri_diz_dizdi_mi=%s bildirimler=%s" % [tbl.btn_sort.disabled, moved, toasts])
			if OS.has_environment("OKEY_SHOT_DRAW"):
				# rakip desteden çekiyor: taş onun önüne gitmeli
				g2.current = 1
				g2.phase = OkeyGame.Phase.DRAW
				g2.draw_from_pile(1)
				room2._broadcast_state({"type": "draw", "seat": 1})
			if OS.has_environment("OKEY_SHOT_FINISH"):
				# son taşı desteye koy: el bitmeli, taş yandakinin yerine gitmemeli
				var spot_before: int = int(tbl.state.tops[0])
				tbl._on_rack_drop(t3.call(1, 1), tbl.pile_view.global_position + Vector2(10, 10))
				await get_tree().create_timer(0.5).timeout
				print("[shot] bitti=%s kazanan=%s atma_yeri_önce=%d sonra=%d deste_üstü=%s" % [
					g2.phase == OkeyGame.Phase.ROUND_OVER or g2.phase == OkeyGame.Phase.GAME_OVER,
					g2.last_result.get("winner", -1), spot_before, g2.top_discard(0),
					tbl._finish_view != null and is_instance_valid(tbl._finish_view)])
			if OS.has_environment("OKEY_SHOT_HOVER"):
				var r: Rect2 = tbl.meld_area.meld_global_rect(1)
				tbl._on_rack_drag_moved(t3.call(3, 9), r.get_center())
		"pen_me", "pen_other":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0,
				"bot_speed": 0.05, "mode": "101", "rounds": 5}, 0)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
			await get_tree().create_timer(1.0).timeout
			Session.message.emit({"t": "penalty", "seat": 0 if shot == "pen_me" else 1, "why": "islek"})
		"menu101":
			OS.set_environment("OKEY_NO_POPUPS", "1")
			Profile.game_mode = "101"
			get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		"table", "table2":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0,
				"bot_speed": 6.0 if shot == "table2" else 1.0}, 0)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
	if OS.has_environment("OKEY_LOG_MELD"):
		Session.message.connect(func(m):
			if str(m.get("t", "")) == "state":
				var ev: Dictionary = m.get("event", {})
				var v: Dictionary = m.view
				print("[log] %d ms olay=%s koltuk=%s sıra=%s açtı=%s per=%d" % [Time.get_ticks_msec(), ev.get("type", ""),
					ev.get("seat", "-"), v.get("current", "-"), v.get("opened", []), (v.get("melds", []) as Array).size()])
			elif str(m.get("t", "")) == "chat":
				print("[log] %d ms sohbet: %s" % [Time.get_ticks_msec(), m.get("text", "")]))
	if OS.has_environment("OKEY_FAKE_BANNER"):
		_add_fake_banner()
	await get_tree().create_timer(wait).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	get_tree().quit()


## Telefondaki banner reklamı taklit eden beyaz şerit (yalnızca test görüntüsü için)
func _add_fake_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	get_tree().root.add_child.call_deferred(layer)
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.92)
	layer.add_child(r)
	var l := Label.new()
	l.text = "SAHTE BANNER (test)"
	l.add_theme_color_override("font_color", Color.BLACK)
	r.add_child(l)
	while is_inside_tree():
		var vs := get_viewport().get_visible_rect().size
		var h := UIKit.px_to_canvas(self, Ads.banner_pixels)
		r.position = Vector2(vs.x * 0.1, vs.y - h)
		r.size = Vector2(vs.x * 0.9, h)
		r.visible = Ads.banner_visible()
		await get_tree().process_frame
