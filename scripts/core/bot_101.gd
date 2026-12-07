## 101 bilgisayar oyuncusu.
class_name Bot101
extends RefCounted

var level: int = BotAI.Level.NORMAL
var rng := RandomNumberGenerator.new()


func _init(p_level: int = BotAI.Level.NORMAL) -> void:
	level = p_level
	rng.randomize()


## true = soldaki taşı al (yalnızca bu tur kullanabilecekse)
func choose_take_discard(game: Game101, seat: int) -> bool:
	var top := game.takeable_discard(seat)
	if top < 0:
		return false
	if level == BotAI.Level.EASY and rng.randf() < 0.5:
		return false
	return can_use_tile(game, seat, top)


func can_use_tile(game: Game101, seat: int, tile: int) -> bool:
	var okey := game.okey
	var hand: Array = (game.hands[seat] as Array).duplicate()
	hand.append(tile)
	if game.opened[seat]:
		if hand.size() >= 3 and game.is_islek(tile):
			return true
		if game.open_kind[seat] == "pairs":
			if Tiles.is_wild(tile, okey):
				return false
			var e := Tiles.effective(tile, okey)
			for id in game.hands[seat]:
				if not Tiles.is_wild(id, okey) and Tiles.effective(id, okey) == e:
					return hand.size() >= 3
			return false
		var b := Rules101.best_melds(hand, okey)
		return _in_groups(b.groups, tile) and b.leftover.size() >= 1
	# Açmamış: bu taşla bu tur açabilmeli
	var b2 := Rules101.best_melds(hand, okey)
	if b2.points >= Rules101.OPEN_POINTS and _in_groups(b2.groups, tile):
		var g := _keep_one(b2.groups, hand.size())
		return Rules101.groups_points(_to_melds(g, okey)) >= Rules101.OPEN_POINTS and _in_groups(g, tile)
	var p := Rules101.best_pairs(hand, okey, false)
	if p.pairs.size() >= 6 and _in_groups(p.pairs, tile):
		return true
	return false


func _in_groups(groups: Array, tile: int) -> bool:
	for g in groups:
		if (g as Array).has(tile):
			return true
	return false


func _to_melds(groups: Array, okey: Vector2i) -> Array:
	var out: Array = []
	for g in groups:
		var m := Rules101.make_meld(g, okey)
		if not m.is_empty():
			out.append(m)
	return out


## Elde en az bir taş kalacak şekilde grupları seçer (gerekirse en düşük puanlı grubu bırakır).
func _keep_one(groups: Array, hand_size: int) -> Array:
	var total := 0
	for g in groups:
		total += (g as Array).size()
	if hand_size - total >= 1:
		return groups
	var best: Array = groups.duplicate()
	# 4+ taşlı serinin bir ucunu bırak
	for i in best.size():
		var g: Array = best[i]
		if g.size() >= 4:
			var ng := g.duplicate()
			ng.pop_front()
			best[i] = ng
			return best
	# yoksa en kısa grubu bırak
	var min_i := 0
	for i in best.size():
		if (best[i] as Array).size() < (best[min_i] as Array).size():
			min_i = i
	best.remove_at(min_i)
	return best


## Atmadan önce: aç / per indir / işle. Hamleleri oyuna uygular, yapılan olay türlerini döner.
func play_melds(game: Game101, seat: int) -> Array:
	var acts: Array = []
	var okey := game.okey
	if not game.opened[seat]:
		var hand: Array = game.hands[seat]
		var b := Rules101.best_melds(hand, okey)
		var opened_now := false
		if b.points >= Rules101.OPEN_POINTS:
			var g := _keep_one(b.groups, hand.size())
			if Rules101.groups_points(_to_melds(g, okey)) >= Rules101.OPEN_POINTS:
				opened_now = game.open_hand(seat, g) == ""
		if not opened_now:
			var p := Rules101.best_pairs(hand, okey, false)
			var want := 6 if game.turn_count < 12 else 5
			if level == BotAI.Level.EASY:
				want = 6
			if p.pairs.size() >= want:
				var pairs: Array = p.pairs
				if pairs.size() * 2 >= hand.size():
					pairs = pairs.slice(0, pairs.size() - 1)
				opened_now = game.open_hand(seat, pairs) == ""
		if opened_now:
			acts.append("open")
	if not game.opened[seat]:
		return acts
	var hand2: Array = game.hands[seat]
	# Yeni perler / çiftler
	if game.open_kind[seat] == "pairs":
		var p2 := Rules101.best_pairs(hand2, okey, false)
		for pr in p2.pairs:
			if hand2.size() - 2 >= 1 and game.lay(seat, [pr]) == "":
				acts.append("lay")
	else:
		var b2 := Rules101.best_melds(hand2, okey)
		for g2 in b2.groups:
			if hand2.size() - (g2 as Array).size() >= 1 and game.lay(seat, [g2]) == "":
				acts.append("lay")
	# İşleme (okeyler elde tutulur; okeyle bitirmek iki kat yazdırır)
	var changed := true
	var guard := 0
	while changed and guard < 40:
		changed = false
		guard += 1
		for tile in (game.hands[seat] as Array).duplicate():
			if Tiles.is_wild(tile, okey):
				continue
			for mi in game.melds.size():
				var r := Rules101.can_add(game.melds[mi], tile, okey)
				if r.is_empty():
					continue
				if int(r.swap) < 0 and (game.hands[seat] as Array).size() < 2:
					continue
				if game.add_to_meld(seat, tile, mi) == "":
					acts.append("add")
					changed = true
					break
			if changed:
				break
	return acts


func choose_discard(game: Game101, seat: int) -> int:
	var hand: Array = game.hands[seat]
	var okey := game.okey
	if hand.size() == 1:
		return hand[0]
	var opened: bool = game.opened[seat]
	var keep := {}
	if not opened:
		for g in Rules101.best_melds(hand, okey).groups:
			for id in g:
				keep[id] = true
	elif game.open_kind[seat] == "pairs":
		for pr in Rules101.best_pairs(hand, okey, false).pairs:
			for id in pr:
				keep[id] = true
	var best := -1
	var best_score := INF
	for id in hand:
		if Tiles.is_wild(id, okey):
			continue
		var e := Tiles.effective(id, okey)
		var score := 0.0
		if keep.has(id):
			score += 40.0
		if game.is_islek(id):
			score += 200.0
		if id == game.taken[seat]:
			score += 150.0
		# komşuluk: seri/per potansiyeli
		for other in hand:
			if other == id or Tiles.is_wild(other, okey):
				continue
			var o := Tiles.effective(other, okey)
			if o.x == e.x and o.y != e.y:
				var d := absi(o.y - e.y)
				if d == 1:
					score += 4.0
				elif d == 2:
					score += 2.0
			elif o.y == e.y and o.x != e.x:
				score += 3.5
			elif o == e and game.open_kind[seat] != "sets":
				score += 3.0
		# açtıysa büyük taşı elden çıkar (ceza düşük kalsın); açmadıysa küçük taşı
		if opened:
			score -= e.y * 0.6
		else:
			score += e.y * 0.25
		# sağdaki oyuncu bu taşı işleyebilir/kullanabilir mi? (zor modda)
		if level == BotAI.Level.HARD and game.opened[game.next_seat(seat)]:
			score += 1.0
		if level == BotAI.Level.EASY:
			score += rng.randf() * 6.0
		else:
			score += rng.randf() * 0.5
		if score < best_score:
			best_score = score
			best = id
	if best < 0:
		best = hand[0]
	return best
