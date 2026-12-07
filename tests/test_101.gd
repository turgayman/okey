## 101 kural testleri + 4 botluk maç simülasyonu:
## godot --headless --path . -s res://tests/test_101.gd
extends SceneTree

var failures := 0


func t(c: int, n: int, copy := 0) -> int:
	return copy * 52 + c * 13 + (n - 1)


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK  ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func _init() -> void:
	var R := Tiles.RED
	var Y := Tiles.YELLOW
	var B := Tiles.BLUE
	var K := Tiles.BLACK
	var okey := Vector2i(R, 5)
	var wild := t(R, 5)

	# --- Per / seri
	var m := Rules101.make_meld([t(Y, 10), t(B, 10), t(K, 10)], okey)
	check(m.type == "set" and Rules101.meld_points(m) == 30, "per 10-10-10 = 30")
	m = Rules101.make_meld([t(Y, 11), t(Y, 12), wild], okey)
	check(m.type == "run" and Rules101.meld_points(m) == 36, "seri 11-12-okey -> 11-12-13 = 36")
	check(Rules101.make_meld([t(Y, 12), t(Y, 13), t(Y, 1)], okey).is_empty(), "101'de 12-13-1 geçersiz")
	m = Rules101.make_meld([t(Y, 1), t(Y, 2), t(Y, 3)], okey)
	check(m.type == "run" and Rules101.meld_points(m) == 6, "seri 1-2-3 = 6")
	m = Rules101.make_meld([t(Y, 12), t(Y, 13), wild], okey)
	check(m.type == "run" and int(m.vals[0][1]) == 11, "12-13-okey -> 11-12-13 (okey 1 olmaz)")
	var top := Rules101.make_meld([t(K, 11), t(K, 12), t(K, 13)], okey)
	check(Rules101.can_add(top, t(K, 1), okey).is_empty(), "13'ün arkasına 1 işlenmez")
	check(not Rules101.can_add(top, t(K, 10), okey).is_empty(), "11-12-13'e 10 işlenir")
	check(Rules101.make_meld([t(Y, 13), t(Y, 1), t(Y, 2)], okey).is_empty(), "13-1-2 geçersiz")
	check(Rules101.make_meld([t(Y, 3), t(B, 3), t(Y, 3, 1)], okey).is_empty(), "aynı renk iki kez per olmaz")
	m = Rules101.make_meld([t(K, 4), wild, t(K, 6)], okey)
	check(m.type == "run" and int(m.vals[1][1]) == 5, "okey ortadaki boşluğu doldurur")
	m = Rules101.make_meld([Tiles.FAKE_A, t(R, 6), t(R, 7)], okey)
	check(m.type == "run" and Rules101.meld_points(m) == 18, "sahte okey = kırmızı 5")

	# --- İşleme
	var run := Rules101.make_meld([t(B, 4), t(B, 5), t(B, 6)], okey)
	check(not Rules101.can_add(run, t(B, 7), okey).is_empty(), "seriye 7 işlenir")
	check(not Rules101.can_add(run, t(B, 3), okey).is_empty(), "seriye 3 işlenir")
	check(Rules101.can_add(run, t(B, 9), okey).is_empty(), "seriye 9 işlenmez")
	var set := Rules101.make_meld([t(Y, 8), t(B, 8), wild], okey)
	var sw := Rules101.can_add(set, t(R, 8), okey)
	check(not sw.is_empty() and int(sw.swap) == wild, "per içindeki okey gerçek taşla alınır")

	# --- En iyi dizilim
	var hand := [t(Y, 10), t(B, 10), t(K, 10), t(R, 11), t(R, 12), t(R, 13), t(Y, 1), t(Y, 2)]
	var b := Rules101.best_melds(hand, okey)
	check(b.points == 66 and b.leftover.size() == 2, "best_melds 30 + 36 = 66")
	var hand2 := [t(B, 12), t(B, 13), t(B, 1), t(K, 12), t(K, 13), t(K, 1), t(R, 1), t(R, 2), t(R, 3)]
	var b2 := Rules101.best_melds(hand2, okey)
	check(b2.points == 6 and b2.groups.size() == 1, "best_melds 12-13-1 kullanmaz, yalnız 1-2-3")

	# --- Puan ve akış
	var g := Game101.new(42)
	g.start_match(0, 3)
	g.start_round()
	var total := g.pile.size()
	for h in g.hands:
		total += h.size()
	check(total == 105 and g.hands[g.dealer].size() == 22, "21/22 taş dağıtıldı, deste+eller = 105")

	_simulate()
	if failures > 0:
		printerr("101 TESTLERİ BAŞARISIZ: ", failures)
	else:
		print("101 testleri tamam.")
	quit(1 if failures > 0 else 0)


func _simulate() -> void:
	var start := Time.get_ticks_msec()
	var wins := [0, 0, 0, 0]
	var draws := 0
	var rounds := 0
	var opens := 0
	var pens := 0
	var levels := [BotAI.Level.HARD, BotAI.Level.NORMAL, BotAI.Level.EASY, BotAI.Level.NORMAL]
	for mt in 4:
		var g := Game101.new(500 + mt)
		g.start_match(0, 5)
		var bots: Array = []
		for s in 4:
			bots.append(Bot101.new(levels[s]))
		while g.phase != OkeyGame.Phase.GAME_OVER:
			g.start_round()
			rounds += 1
			var guard := 0
			while g.phase == OkeyGame.Phase.DRAW or g.phase == OkeyGame.Phase.DISCARD:
				guard += 1
				if guard > 1000:
					check(false, "el sonsuz döngüde")
					return
				var s: int = g.current
				if g.phase == OkeyGame.Phase.DRAW:
					var err := g.take_discard(s) if bots[s].choose_take_discard(g, s) else g.draw_from_pile(s)
					if err != "":
						check(false, "çekme hatası: " + err)
				bots[s].play_melds(g, s)
				var cnt := g.pile.size()
				for h in g.hands:
					cnt += h.size()
				for d in g.discards:
					cnt += d.size()
				for md in g.melds:
					cnt += md.tiles.size()
					if md.type != "pair" and Rules101.make_meld(md.tiles, g.okey).is_empty():
						check(false, "masada geçersiz per: %s" % [md.tiles])
				if cnt != 105:
					check(false, "taş sayısı bozuldu: %d" % cnt)
					return
				for e in g.events:
					if e.kind == "open":
						opens += 1
					elif e.kind == "penalty":
						pens += 1
				g.events.clear()
				var err2 := g.discard(s, bots[s].choose_discard(g, s))
				if err2 != "":
					check(false, "atma hatası: " + err2)
				for e in g.events:
					if e.kind == "penalty":
						pens += 1
				g.events.clear()
			if g.last_result.draw:
				draws += 1
			else:
				wins[g.last_result.winner] += 1
		print("101 maç %d: el=%d puanlar=%s sıralama=%s" % [mt, g.round_no, g.scores, g.standings()])
	check(wins[0] + wins[1] + wins[2] + wins[3] > 0, "botlar el bitirebiliyor")
	print("el kazanma (Z,O,K,O): ", wins, " berabere: ", draws, " açma: ", opens, " ceza: ", pens)
	print("toplam %d el, %d ms" % [rounds, Time.get_ticks_msec() - start])
