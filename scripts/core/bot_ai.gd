## Bilgisayar oyuncusu. Kolay / Orta / Zor.
class_name BotAI
extends RefCounted

enum Level { EASY, NORMAL, HARD }

var level: int = Level.NORMAL
var rng := RandomNumberGenerator.new()


func _init(p_level: int = Level.NORMAL) -> void:
	level = p_level
	rng.randomize()


## Çekme kararı: true = soldaki taşı al, false = desteden çek
func choose_take_discard(game: OkeyGame, seat: int) -> bool:
	var top := game.takeable_discard(seat)
	if top < 0:
		return false
	if game.pile.is_empty():
		return true
	var okey := game.okey
	if Tiles.is_wild(top, okey):
		return true
	var hand: Array = game.hands[seat]
	if level == Level.EASY and rng.randf() < 0.5:
		return false
	var with_top := hand.duplicate()
	with_top.append(top)
	# Bu taşla bitebiliyor muyum?
	if _find_finish(with_top, okey) >= 0:
		return true
	if _going_pairs(hand, okey):
		var an := OkeyRules.analyze(hand, okey)
		var e := Tiles.effective(top, okey)
		return an.counts[Tiles.key_of(e.x, e.y)] == 1
	var before: int = OkeyRules.best_arrangement(hand, okey).covered
	var after: int = OkeyRules.best_arrangement(with_top, okey).covered
	var gain := after - before
	# Taş seriye/pere 2+ taş katıyorsa veya zor modda 1+ ve potansiyel artıyorsa al
	if gain >= 2:
		return true
	if gain >= 1 and level != Level.EASY:
		return true
	return false


## Atma kararı: {"action": "finish"/"discard", "tile": id}
func choose_discard(game: OkeyGame, seat: int) -> Dictionary:
	var hand: Array = game.hands[seat]
	var okey := game.okey
	var fin := _find_finish(hand, okey)
	if fin >= 0 and not (level == Level.EASY and rng.randf() < 0.15):
		return {"action": "finish", "tile": fin}
	var tile := -1
	if _going_pairs(hand, okey):
		tile = _pairs_discard(hand, okey)
	if tile < 0:
		var arr := OkeyRules.best_arrangement(hand, okey)
		var candidates: Array = arr.leftover.filter(func(x): return not Tiles.is_wild(x, okey))
		if candidates.is_empty():
			# Hepsi perde: en büyük perden/seriden bir uç taşı ver
			candidates = _edge_tiles(arr.groups, okey)
		if candidates.is_empty():
			candidates = hand.filter(func(x): return not Tiles.is_wild(x, okey))
		tile = _least_useful(candidates, hand, game, seat)
	return {"action": "discard", "tile": tile}


func _find_finish(hand15: Array, okey: Vector2i) -> int:
	# Önce okeyle bitirmeyi dene (daha çok puan)
	var tried := {}
	var order := hand15.duplicate()
	order.sort_custom(func(a, b): return int(Tiles.is_wild(a, okey)) > int(Tiles.is_wild(b, okey)))
	for id in order:
		var e := Tiles.effective(id, okey)
		var key := "w" if Tiles.is_wild(id, okey) else str(Tiles.key_of(e.x, e.y))
		if tried.has(key):
			continue
		tried[key] = true
		var rest := hand15.duplicate()
		rest.erase(id)
		if rest.size() == 14 and OkeyRules.check_win(rest, okey).won:
			return id
	return -1


func _going_pairs(hand: Array, okey: Vector2i) -> bool:
	if level == Level.EASY:
		return false
	var an := OkeyRules.analyze(hand, okey)
	var pairs := 0
	for k in OkeyRules.KEYS:
		if an.counts[k] >= 2:
			pairs += 1
	return pairs + an.wilds.size() >= 5


func _pairs_discard(hand: Array, okey: Vector2i) -> int:
	var an := OkeyRules.analyze(hand, okey)
	for k in OkeyRules.KEYS:
		if an.counts[k] == 1:
			return an.by_key[k][0]
	return -1


func _edge_tiles(groups: Array, okey: Vector2i) -> Array:
	var res: Array = []
	for g in groups:
		if g.size() >= 4:
			for id in [g[0], g[-1]]:
				if not Tiles.is_wild(id, okey):
					res.append(id)
	return res


## En az işe yarayan taşı seçer.
func _least_useful(candidates: Array, hand: Array, game: OkeyGame, seat: int) -> int:
	var okey := game.okey
	if level == Level.EASY and rng.randf() < 0.4:
		return candidates[rng.randi_range(0, candidates.size() - 1)]
	var next := game.next_seat(seat)
	var best_id: int = candidates[0]
	var best_score := INF
	for id in candidates:
		var e := Tiles.effective(id, okey)
		var score := 0.0
		for other in hand:
			if other == id or Tiles.is_wild(other, okey):
				continue
			var o := Tiles.effective(other, okey)
			if o.x == e.x and o.y != e.y:
				var d := absi(o.y - e.y)
				if d == 1:
					score += 3.0
				elif d == 2:
					score += 1.5
				elif (e.y == 1 and o.y >= 12) or (o.y == 1 and e.y >= 12):
					score += 1.5
			elif o.y == e.y and o.x != e.x:
				score += 2.5
			elif o.y == e.y and o.x == e.x:
				score += 1.0
		# Ortada atılmış aynı taşlar varsa potansiyel düşer
		score -= 0.5 * _seen_count(game, e)
		if level == Level.HARD:
			score += _danger_for_next(game, next, e)
		score += rng.randf() * 0.3
		if score < best_score:
			best_score = score
			best_id = id
	return best_id


func _seen_count(game: OkeyGame, e: Vector2i) -> int:
	var n := 0
	for s in OkeyGame.SEATS:
		for id in game.discards[s]:
			if Tiles.effective(id, game.okey) == e:
				n += 1
	return n


## Sağdaki oyuncu bu renge/sayıya yakın taş topluyorsa vermemeye çalış.
func _danger_for_next(game: OkeyGame, next: int, e: Vector2i) -> float:
	var danger := 0.0
	for h in game.history:
		if h[0] != next or h[1] != "take":
			continue
		var t := Tiles.effective(h[2], game.okey)
		if t.x == e.x and absi(t.y - e.y) <= 2:
			danger += 2.0
		elif t.y == e.y:
			danger += 2.0
	# Sağdaki oyuncunun attığı taşlara benzer taşlar güvenlidir
	for id in game.discards[next]:
		var t2 := Tiles.effective(id, game.okey)
		if t2.y == e.y or (t2.x == e.x and absi(t2.y - e.y) <= 1):
			danger -= 0.7
	return danger
