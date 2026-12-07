## Çalıştırma: godot --headless --path . -s res://tests/test_rules.gd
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
	var okey := Vector2i(Tiles.RED, 5)  # gösterge kırmızı 4
	var R := Tiles.RED
	var Y := Tiles.YELLOW
	var B := Tiles.BLUE
	var K := Tiles.BLACK

	check(Tiles.okey_from_indicator(t(R, 4)) == Vector2i(R, 5), "okey from indicator")
	check(Tiles.okey_from_indicator(t(B, 13)) == Vector2i(B, 1), "13 -> 1 okey")

	# Basit kazanan el: 3 seri + 1 per + ...
	var hand := [t(Y, 1), t(Y, 2), t(Y, 3), t(B, 7), t(B, 8), t(B, 9), t(B, 10),
		t(K, 11), t(Y, 11), t(B, 11), t(K, 12), t(K, 13), t(K, 1), t(R, 11)]
	# K11 hem seride hem perde olamaz: K11,K12,K13,K1 seri; Y11 B11 R11 per
	check(OkeyRules.can_win_sets(hand, okey), "sets win with 12-13-1 wrap")

	var bad := hand.duplicate()
	bad[13] = t(R, 9)
	check(not OkeyRules.can_win_sets(bad, okey), "non-winning hand")

	# Okey ile tamamlama: R5 okey
	var w := bad.duplicate()
	w[13] = t(R, 5)
	check(OkeyRules.can_win_sets(w, okey), "okey completes group")

	# Sahte okey R5 değerinde
	var f := [t(R, 3), t(R, 4), Tiles.FAKE_A, t(R, 6),
		t(Y, 9), t(B, 9), t(K, 9),
		t(K, 1), t(K, 2), t(K, 3),
		t(B, 4), t(B, 5), t(B, 6), t(B, 7)]
	check(OkeyRules.can_win_sets(f, okey), "fake okey acts as R5")

	# 13-1-2 geçersiz
	var wrapbad := [t(Y, 13), t(Y, 1), t(Y, 2),
		t(B, 1), t(B, 2), t(B, 3), t(B, 4), t(B, 5), t(B, 6), t(B, 7), t(B, 8),
		t(K, 3), t(K, 4), t(K, 5)]
	check(not OkeyRules.can_win_sets(wrapbad, okey), "13-1-2 invalid")

	# Çift
	var pairs := []
	for n in [1, 3, 6, 9, 10, 12]:
		pairs.append(t(B, n, 0))
		pairs.append(t(B, n, 1))
	pairs.append(t(K, 2))
	pairs.append(t(R, 5))  # okey
	check(OkeyRules.can_win_pairs(pairs, okey), "7 pairs with okey")
	var res := OkeyRules.check_win(pairs, okey)
	check(res.won and res.pairs, "check_win pairs")

	# Okey başta (W, 2, 3)
	var lead := [t(R, 5), t(Y, 12), t(Y, 13),
		t(B, 1), t(B, 2), t(B, 3), t(K, 4), t(K, 5), t(K, 6), t(K, 7),
		t(R, 8), t(R, 9), t(R, 10), t(R, 11)]
	check(OkeyRules.can_win_sets(lead, okey), "okey before 12-13")

	# Arrangement performance
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var start := Time.get_ticks_msec()
	var total_cov := 0
	for i in 30:
		var deck := Tiles.new_shuffled_deck(rng)
		var h := deck.slice(0, 15)
		var arr := OkeyRules.best_arrangement(h, okey)
		total_cov += arr.covered
		var cnt: int = arr.leftover.size()
		for g in arr.groups:
			cnt += g.size()
		if cnt != 15: check(false, "arrangement keeps all tiles %d" % i)
	var dt := Time.get_ticks_msec() - start
	print("30 arrangements in %d ms, avg covered %.1f" % [dt, total_cov / 30.0])
	var start2 := Time.get_ticks_msec()
	for i in 200:
		var deck := Tiles.new_shuffled_deck(rng)
		OkeyRules.check_win(deck.slice(0, 14), okey)
	print("200 win checks in %d ms" % (Time.get_ticks_msec() - start2))

	var arr2 := OkeyRules.best_arrangement(hand, okey)
	check(arr2.covered == 14 and arr2.leftover.is_empty(), "arrangement of winning hand covers all")

	print("FAILURES: ", failures)
	quit(1 if failures > 0 else 0)
