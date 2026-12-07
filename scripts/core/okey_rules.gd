## Okey el değerlendirme kuralları.
## - Per (grup): aynı sayı, farklı renk, 3-4 taş.
## - Seri: aynı renk, ardışık en az 3 taş (12-13-1 geçerli, 13-1-2 geçersiz).
## - Okey (joker) her taşın yerine geçer; sahte okey, okey taşının değerini alır.
## - Çift: 7 çift aynı taş.
class_name OkeyRules
extends RefCounted

const KEYS := 52


static func analyze(hand: Array, okey: Vector2i) -> Dictionary:
	var counts := PackedInt32Array()
	counts.resize(KEYS)
	var by_key: Array = []
	for i in KEYS:
		by_key.append([])
	var wild_ids: Array = []
	for id in hand:
		if Tiles.is_wild(id, okey):
			wild_ids.append(id)
			continue
		var e := Tiles.effective(id, okey)
		var k := Tiles.key_of(e.x, e.y)
		counts[k] += 1
		by_key[k].append(id)
	return {"counts": counts, "by_key": by_key, "wilds": wild_ids}


static func _first_index(counts: PackedInt32Array) -> int:
	for i in KEYS:
		if counts[i] > 0:
			return i
	return -1


## Verilen en düşük taşı (c, n) içeren olası perleri üretir.
## Her per: {"keys": Array (-1 = okey), "wild": int}
static func _melds_for(counts: PackedInt32Array, w: int, c: int, n: int) -> Array:
	var result: Array = []
	var k0 := Tiles.key_of(c, n)
	# --- Gruplar
	var others: Array = []
	for cc in 4:
		if cc != c and counts[Tiles.key_of(cc, n)] > 0:
			others.append(Tiles.key_of(cc, n))
	var subsets := 1 << others.size()
	for mask in subsets:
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
				result.append({"keys": mk, "wild": extra})
	# --- Seriler (n en düşük gerçek taş; önünde okey olabilir)
	var p_min := maxi(1, n - w)
	for p in range(p_min, n + 1):
		var used := n - p
		var keys: Array = []
		for _i in used:
			keys.append(-1)
		keys.append(k0)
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
			if keys.size() >= 3:
				result.append({"keys": keys.duplicate(), "wild": used})
			if keys.size() >= 13:
				break
	# --- 1, 13'ten sonra (…-12-13-1)
	if n == 1:
		for p in range(12, 1, -1):
			var used2 := 0
			var keys2: Array = []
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
			if not ok:
				break
			keys2.append(k0)
			result.append({"keys": keys2, "wild": used2})
	return result


static func _apply(counts: PackedInt32Array, keys: Array, delta: int) -> void:
	for k in keys:
		if k >= 0:
			counts[k] += delta


static func _state_key(counts: PackedInt32Array, w: int) -> String:
	var a := 0
	var b := 0
	for i in 26:
		a = a * 3 + counts[i]
		b = b * 3 + counts[i + 26]
	return "%d:%d:%d" % [a, b, w]


# ------------------------------------------------------------------ Bitirme (seri)
static func _win_dfs(counts: PackedInt32Array, w: int, out: Array, failed: Dictionary) -> bool:
	var i := _first_index(counts)
	if i == -1:
		return w == 0
	var sk := _state_key(counts, w)
	if failed.has(sk):
		return false
	for meld in _melds_for(counts, w, i / 13, i % 13 + 1):
		_apply(counts, meld.keys, -1)
		if _win_dfs(counts, w - meld.wild, out, failed):
			_apply(counts, meld.keys, 1)
			out.push_front(meld.keys)
			return true
		_apply(counts, meld.keys, 1)
	failed[sk] = true
	return false


## 14 taşlık el per/seri ile bitmiş mi? Bitmişse per listesini (taş id'leri) döner, değilse [].
static func find_set_win(hand: Array, okey: Vector2i) -> Array:
	if hand.size() != 14:
		return []
	var an := analyze(hand, okey)
	var counts: PackedInt32Array = an.counts
	var out: Array = []
	if not _win_dfs(counts, an.wilds.size(), out, {}):
		return []
	return _materialize(out, an)


static func can_win_sets(hand: Array, okey: Vector2i) -> bool:
	return not find_set_win(hand, okey).is_empty()


# ------------------------------------------------------------------ Çift
static func find_pairs_win(hand: Array, okey: Vector2i) -> Array:
	if hand.size() != 14:
		return []
	var r := best_pairs(hand, okey)
	if r.pairs.size() == 7:
		return r.pairs
	return []


static func can_win_pairs(hand: Array, okey: Vector2i) -> bool:
	return not find_pairs_win(hand, okey).is_empty()


## Çiftleri bulur: {"pairs": [[a,b],...], "leftover": [...]} (okeyler tekleri tamamlar)
static func best_pairs(hand: Array, okey: Vector2i) -> Dictionary:
	var an := analyze(hand, okey)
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
	for s in singles:
		if not wilds.is_empty() and pairs.size() < 7:
			pairs.append([s, wilds.pop_back()])
		else:
			leftover.append(s)
	while wilds.size() >= 2 and pairs.size() < 7:
		pairs.append([wilds.pop_back(), wilds.pop_back()])
	leftover.append_array(wilds)
	return {"pairs": pairs, "leftover": leftover}


## Toplam bitirme kontrolü: {"won": bool, "pairs": bool, "groups": Array}
static func check_win(hand: Array, okey: Vector2i) -> Dictionary:
	var g := find_set_win(hand, okey)
	if not g.is_empty():
		return {"won": true, "pairs": false, "groups": g}
	var p := find_pairs_win(hand, okey)
	if not p.is_empty():
		return {"won": true, "pairs": true, "groups": p}
	return {"won": false, "pairs": false, "groups": []}


# ------------------------------------------------------------------ En iyi dizilim
static func _best_dfs(counts: PackedInt32Array, w: int, memo: Dictionary) -> int:
	var i := _first_index(counts)
	if i == -1:
		return 0
	var sk := _state_key(counts, w)
	if memo.has(sk):
		return memo[sk][0]
	# Seçenek 1: bu taşı açıkta bırak
	counts[i] -= 1
	var best := _best_dfs(counts, w, memo)
	counts[i] += 1
	var choice = null
	for meld in _melds_for(counts, w, i / 13, i % 13 + 1):
		var real: int = meld.keys.size() - meld.wild
		_apply(counts, meld.keys, -1)
		var v := real + _best_dfs(counts, w - meld.wild, memo)
		_apply(counts, meld.keys, 1)
		if v > best or (v == best and choice != null and meld.wild < choice.wild):
			best = v
			choice = meld
	memo[sk] = [best, choice]
	return best


## Eli en çok taşı pere sokacak şekilde düzenler.
## Döner: {"groups": [[ids]], "leftover": [ids], "covered": int (gerçek taş)}
static func best_arrangement(hand: Array, okey: Vector2i) -> Dictionary:
	var an := analyze(hand, okey)
	var counts: PackedInt32Array = an.counts.duplicate()
	var memo := {}
	var w: int = an.wilds.size()
	var covered := _best_dfs(counts, w, memo)
	var melds: Array = []
	var skipped_keys: Array = []
	while true:
		var i := _first_index(counts)
		if i == -1:
			break
		var entry = memo.get(_state_key(counts, w))
		if entry == null:
			_best_dfs(counts, w, memo)
			entry = memo[_state_key(counts, w)]
		var choice = entry[1]
		if choice == null:
			counts[i] -= 1
			skipped_keys.append(i)
		else:
			_apply(counts, choice.keys, -1)
			w -= choice.wild
			melds.append(choice.keys)
	var groups := _materialize(melds, an)
	var used := {}
	for g in groups:
		for id in g:
			used[id] = true
	var leftover: Array = []
	for id in hand:
		if not used.has(id):
			leftover.append(id)
	return {"groups": groups, "leftover": leftover, "covered": covered}


## Anahtar listelerini gerçek taş id'lerine çevirir.
static func _materialize(melds: Array, an: Dictionary) -> Array:
	var pools: Array = []
	for ids in an.by_key:
		pools.append((ids as Array).duplicate())
	var wilds: Array = (an.wilds as Array).duplicate()
	var groups: Array = []
	for keys in melds:
		var g: Array = []
		for k in keys:
			if k < 0:
				g.append(wilds.pop_back())
			else:
				g.append(pools[k].pop_back())
		groups.append(g)
	return groups


## Bir grubun seri mi per mi olduğunu söyler (görüntüleme için).
static func describe_group(group: Array, okey: Vector2i) -> String:
	var colors := {}
	for id in group:
		if not Tiles.is_wild(id, okey):
			colors[Tiles.effective(id, okey).x] = true
	return "Seri" if colors.size() <= 1 else "Per"
