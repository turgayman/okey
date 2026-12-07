## 101 Okey kuralları (saf mantık).
## - Per: aynı sayı, farklı renk, 3-4 taş.  Seri: aynı renk, ardışık en az 3 taş (12-13-1 geçerli).
## - Okey (joker) her taşın yerine geçer; sahte okey okeyin değerini alır.
## - El açmak için perlerin toplamı en az 101 puan ya da en az 5 çift olmalı.
## Per sözlüğü: {"type": "set"/"run"/"pair", "tiles": [id], "vals": [[renk, konum]]}
## Seride konum 1..14'tür; 14, 13'ten sonra gelen 1 demektir (değeri 1 puan).
class_name Rules101
extends RefCounted

const OPEN_POINTS := 101
const OPEN_PAIRS := 5
const KEYS := 52


static func pos_value(pos: int) -> int:
	return 1 if pos == 14 else pos


static func meld_points(m: Dictionary) -> int:
	var t := 0
	for v in m.vals:
		t += pos_value(int(v[1]))
	return t


static func groups_points(melds: Array) -> int:
	var t := 0
	for m in melds:
		t += meld_points(m)
	return t


## Taşlardan per/seri oluşturur. Geçersizse {} döner.
static func make_meld(ids: Array, okey: Vector2i) -> Dictionary:
	var n := ids.size()
	if n < 3 or n > 13:
		return {}
	var wilds: Array = []
	var reals: Array = []
	for id in ids:
		if Tiles.is_wild(int(id), okey):
			wilds.append(int(id))
		else:
			reals.append(int(id))
	if reals.is_empty():
		return {}
	var r_set := _try_set(reals, wilds, okey)
	if not r_set.is_empty():
		return r_set
	return _try_run(reals, wilds, okey)


static func _try_set(reals: Array, wilds: Array, okey: Vector2i) -> Dictionary:
	var n := reals.size() + wilds.size()
	if n > 4:
		return {}
	var num := Tiles.effective(reals[0], okey).y
	var by_color := {}
	for id in reals:
		var e := Tiles.effective(id, okey)
		if e.y != num or by_color.has(e.x):
			return {}
		by_color[e.x] = id
	var tiles: Array = []
	var vals: Array = []
	var w := wilds.duplicate()
	for c in 4:
		if by_color.has(c):
			tiles.append(by_color[c])
			vals.append([c, num])
		elif not w.is_empty():
			tiles.append(w.pop_back())
			vals.append([c, num])
	return {"type": "set", "tiles": tiles, "vals": vals}


static func _try_run(reals: Array, wilds: Array, okey: Vector2i) -> Dictionary:
	var n := reals.size() + wilds.size()
	var color := Tiles.effective(reals[0], okey).x
	for id in reals:
		if Tiles.effective(id, okey).x != color:
			return {}
	var best_start := -1
	var best_map := {}
	# Okeyler mümkün olan en yüksek değerleri alsın: büyük başlangıçtan dene
	for start in range(15 - n, 0, -1):
		var end := start + n - 1
		var pos_map := {}
		var ok := true
		for id in reals:
			var v := Tiles.effective(id, okey).y
			var pos := v
			if v == 1:
				if start == 1:
					pos = 1
				elif end == 14:
					pos = 14
				else:
					ok = false
					break
			if pos < start or pos > end or pos_map.has(pos):
				ok = false
				break
			pos_map[pos] = id
		if ok:
			best_start = start
			best_map = pos_map
			break
	if best_start < 0:
		return {}
	var tiles: Array = []
	var vals: Array = []
	var w := wilds.duplicate()
	for pos in range(best_start, best_start + n):
		tiles.append(best_map[pos] if best_map.has(pos) else w.pop_back())
		vals.append([color, pos])
	return {"type": "run", "tiles": tiles, "vals": vals}


## İki taş çift mi?
static func make_pair(ids: Array, okey: Vector2i) -> Dictionary:
	if ids.size() != 2:
		return {}
	var a := int(ids[0])
	var b := int(ids[1])
	var wa := Tiles.is_wild(a, okey)
	var wb := Tiles.is_wild(b, okey)
	var v: Vector2i
	if wa and wb:
		v = okey
	elif wa:
		v = Tiles.effective(b, okey)
	elif wb:
		v = Tiles.effective(a, okey)
	else:
		v = Tiles.effective(a, okey)
		if Tiles.effective(b, okey) != v:
			return {}
	return {"type": "pair", "tiles": [a, b], "vals": [[v.x, v.y], [v.x, v.y]]}


## Açma için grupları doğrular. Döner: {"ok", "kind": "sets"/"pairs", "melds", "points", "error"}
static func validate_groups(groups: Array, okey: Vector2i, kind: String = "") -> Dictionary:
	var melds: Array = []
	if groups.is_empty():
		return {"ok": false, "error": "Açılacak per yok."}
	var all_pairs := true
	for g in groups:
		if (g as Array).size() != 2:
			all_pairs = false
	var use_pairs := kind == "pairs" or (kind == "" and all_pairs)
	for g in groups:
		var m := make_pair(g, okey) if use_pairs else make_meld(g, okey)
		if m.is_empty():
			return {"ok": false, "error": "Geçersiz %s var." % ("çift" if use_pairs else "per")}
		melds.append(m)
	return {"ok": true, "kind": "pairs" if use_pairs else "sets", "melds": melds,
		"points": groups_points(melds) if not use_pairs else 0, "error": ""}


## Taşı perin içine işler. Olmazsa {} döner; olursa {"meld": yeni per, "swap": eldeki okeyle değişen okey id ya da -1}
static func can_add(meld: Dictionary, tile: int, okey: Vector2i) -> Dictionary:
	var mtype := str(meld.type)
	if mtype == "pair":
		return {}
	var tiles: Array = (meld.tiles as Array).duplicate()
	var vals: Array = (meld.vals as Array).duplicate(true)
	var wild := Tiles.is_wild(tile, okey)
	var e := Tiles.effective(tile, okey)
	# Okeyin yerine gerçek taşı koyup okeyi almak
	if not wild:
		for i in tiles.size():
			if Tiles.is_wild(int(tiles[i]), okey):
				var vc := int(vals[i][0])
				var vp := int(vals[i][1])
				if vc == e.x and pos_value(vp) == e.y:
					var sw := int(tiles[i])
					tiles[i] = tile
					return {"meld": {"type": mtype, "tiles": tiles, "vals": vals}, "swap": sw}
	if mtype == "set":
		if tiles.size() >= 4:
			return {}
		var num := int(vals[0][1])
		var used := {}
		for v in vals:
			used[int(v[0])] = true
		if wild:
			for c in 4:
				if not used.has(c):
					tiles.append(tile)
					vals.append([c, num])
					return {"meld": {"type": mtype, "tiles": tiles, "vals": vals}, "swap": -1}
			return {}
		if e.y == num and not used.has(e.x):
			tiles.append(tile)
			vals.append([e.x, num])
			return {"meld": {"type": mtype, "tiles": tiles, "vals": vals}, "swap": -1}
		return {}
	# seri
	var c := int(vals[0][0])
	var s := int(vals[0][1])
	var en := int(vals[-1][1])
	if wild:
		if en < 14:
			tiles.append(tile)
			vals.append([c, en + 1])
		elif s > 1:
			tiles.push_front(tile)
			vals.push_front([c, s - 1])
		else:
			return {}
		return {"meld": {"type": mtype, "tiles": tiles, "vals": vals}, "swap": -1}
	if e.x != c:
		return {}
	if s > 1 and e.y == s - 1:
		tiles.push_front(tile)
		vals.push_front([c, s - 1])
	elif en < 13 and e.y == en + 1:
		tiles.append(tile)
		vals.append([c, en + 1])
	elif en == 13 and e.y == 1:
		tiles.append(tile)
		vals.append([c, 14])
	else:
		return {}
	return {"meld": {"type": mtype, "tiles": tiles, "vals": vals}, "swap": -1}


## Eldeki taşın ceza/değer puanı (okey elde kalırsa 101).
static func hand_value(hand: Array, okey: Vector2i) -> int:
	var t := 0
	for id in hand:
		if Tiles.is_wild(int(id), okey):
			t += 101
		else:
			t += Tiles.effective(int(id), okey).y
	return t


# ------------------------------------------------------------------ En yüksek puanlı dizilim
static func _analyze(hand: Array, okey: Vector2i) -> Dictionary:
	return OkeyRules.analyze(hand, okey)


## (c, n) en düşük gerçek taşı içeren olası perler: {"keys", "wild", "points"}
static func _melds_for(counts: PackedInt32Array, w: int, c: int, n: int) -> Array:
	var result: Array = []
	var k0 := Tiles.key_of(c, n)
	var others: Array = []
	for cc in 4:
		if cc != c and counts[Tiles.key_of(cc, n)] > 0:
			others.append(Tiles.key_of(cc, n))
	for mask in (1 << others.size()):
		var keys: Array = [k0]
		for b in others.size():
			if mask & (1 << b):
				keys.append(others[b])
		for extra in range(0, w + 1):
			var size := keys.size() + extra
			if size > 4:
				break
			if size >= 3:
				var mk := keys.duplicate()
				for _i in extra:
					mk.append(-1)
				result.append({"keys": mk, "wild": extra, "points": n * size})
	# seriler: n en düşük gerçek taş, önünde okey olabilir
	for p in range(maxi(1, n - w), n + 1):
		var used := n - p
		var keys: Array = []
		var pts := 0
		for q in range(p, n):
			keys.append(-1)
			pts += q
		keys.append(k0)
		pts += n
		var taken := {k0: 1}
		for pos in range(n + 1, 15):
			var real := 1 if pos == 14 else pos
			var kk := Tiles.key_of(c, real)
			var avail := counts[kk] - int(taken.get(kk, 0))
			if avail > 0:
				keys.append(kk)
				taken[kk] = int(taken.get(kk, 0)) + 1
			elif used < w:
				used += 1
				keys.append(-1)
			else:
				break
			pts += pos_value(pos)
			if keys.size() >= 3:
				result.append({"keys": keys.duplicate(), "wild": used, "points": pts})
	# 1, 13'ten sonra
	if n == 1:
		for p in range(12, 1, -1):
			var used2 := 0
			var keys2: Array = []
			var pts2 := 1
			var ok := true
			for pos in range(p, 14):
				var kk2 := Tiles.key_of(c, pos)
				if counts[kk2] > 0:
					keys2.append(kk2)
				elif used2 < w:
					used2 += 1
					keys2.append(-1)
				else:
					ok = false
					break
				pts2 += pos
			if not ok:
				break
			keys2.append(k0)
			result.append({"keys": keys2, "wild": used2, "points": pts2})
	return result


static func _first_index(counts: PackedInt32Array) -> int:
	for i in KEYS:
		if counts[i] > 0:
			return i
	return -1


static func _best_dfs(counts: PackedInt32Array, w: int, memo: Dictionary) -> int:
	var i := _first_index(counts)
	if i == -1:
		return 0
	var sk := OkeyRules._state_key(counts, w)
	if memo.has(sk):
		return memo[sk][0]
	counts[i] -= 1
	var best := _best_dfs(counts, w, memo)
	counts[i] += 1
	var choice = null
	for meld in _melds_for(counts, w, i / 13, i % 13 + 1):
		OkeyRules._apply(counts, meld.keys, -1)
		var v: int = meld.points + _best_dfs(counts, w - meld.wild, memo)
		OkeyRules._apply(counts, meld.keys, 1)
		if v > best:
			best = v
			choice = meld
	memo[sk] = [best, choice]
	return best


## Eli en yüksek puanlı perlere ayırır. Döner: {"groups": [[ids]], "leftover": [ids], "points": int}
static func best_melds(hand: Array, okey: Vector2i) -> Dictionary:
	var an := _analyze(hand, okey)
	var counts: PackedInt32Array = an.counts.duplicate()
	var memo := {}
	var w: int = an.wilds.size()
	var points := _best_dfs(counts, w, memo)
	var melds: Array = []
	while true:
		var i := _first_index(counts)
		if i == -1:
			break
		var entry = memo.get(OkeyRules._state_key(counts, w))
		if entry == null:
			_best_dfs(counts, w, memo)
			entry = memo[OkeyRules._state_key(counts, w)]
		var choice = entry[1]
		if choice == null:
			counts[i] -= 1
		else:
			OkeyRules._apply(counts, choice.keys, -1)
			w -= choice.wild
			melds.append(choice.keys)
	var groups := OkeyRules._materialize(melds, an)
	var used := {}
	for g in groups:
		for id in g:
			used[id] = true
	var leftover: Array = []
	for id in hand:
		if not used.has(id):
			leftover.append(id)
	return {"groups": groups, "leftover": leftover, "points": points}


## Çiftler: aynı taşlar; okeyler en büyük teklere eşlenir.
static func best_pairs(hand: Array, okey: Vector2i, use_wilds: bool = true) -> Dictionary:
	var an := _analyze(hand, okey)
	var pairs: Array = []
	var singles: Array = []
	for k in KEYS:
		var ids: Array = an.by_key[k]
		var j := 0
		while j + 1 < ids.size():
			pairs.append([ids[j], ids[j + 1]])
			j += 2
		if j < ids.size():
			singles.append(ids[j])
	var wilds: Array = an.wilds.duplicate()
	var leftover: Array = []
	singles.sort_custom(func(a, b): return Tiles.effective(a, okey).y > Tiles.effective(b, okey).y)
	for s in singles:
		if use_wilds and not wilds.is_empty():
			pairs.append([s, wilds.pop_back()])
		else:
			leftover.append(s)
	leftover.append_array(wilds)
	return {"pairs": pairs, "leftover": leftover}
