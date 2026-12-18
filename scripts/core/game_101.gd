## 101 Okey el/maç durumu. OkeyGame'in akışını (çekme, atma, sıra) kullanır;
## açma, işleme, cezalar ve puanlama 101 kurallarına göredir. Puan cezadır: en düşük puan kazanır.
class_name Game101
extends OkeyGame

const HAND_101 := 21
const PENALTY := 101
const DEFAULT_ROUNDS := 7

var melds: Array = []  # {"owner", "type", "tiles", "vals"}
var opened: Array[bool] = [false, false, false, false]
var open_kind: Array = ["", "", "", ""]  # "sets" / "pairs"
var open_points: Array = [0, 0, 0, 0]
var opened_at: Array[int] = [-1, -1, -1, -1]  # açtığı andaki turn_count
var taken: Array[int] = [-1, -1, -1, -1]  # yandan alınıp henüz kullanılmayan taş
var round_pen: Array[int] = [0, 0, 0, 0]
var events: Array = []  # oda tarafından okunup temizlenir: {"seat", "kind", ...}


func start_match(_points: int = 0, rounds: int = 0) -> void:
	max_rounds = rounds if rounds > 0 else DEFAULT_ROUNDS
	start_points = 0
	for i in SEATS:
		scores[i] = 0
	round_no = 0
	dealer = rng.randi_range(0, SEATS - 1)
	phase = Phase.WAITING


func start_round() -> void:
	round_no += 1
	dealer = next_seat(dealer) if round_no > 1 else dealer
	var deck := Tiles.new_shuffled_deck(rng)
	var ind_index := 0
	while Tiles.is_fake(deck[ind_index]):
		ind_index += 1
	indicator = deck[ind_index]
	deck.remove_at(ind_index)
	okey = Tiles.okey_from_indicator(indicator)
	hands = [[], [], [], []]
	discards = [[], [], [], []]
	for s in SEATS:
		var count := HAND_101 + (1 if s == dealer else 0)
		for _i in count:
			hands[s].append(deck.pop_back())
	pile = deck
	current = dealer
	phase = Phase.DISCARD
	turn_count = 0
	played_first_turn = [false, false, false, false]
	indicator_shown = [false, false, false, false]
	last_drawn = [-1, -1, -1, -1]
	last_result = {}
	history.clear()
	melds = []
	opened = [false, false, false, false]
	open_kind = ["", "", "", ""]
	open_points = [0, 0, 0, 0]
	opened_at = [-1, -1, -1, -1]
	taken = [-1, -1, -1, -1]
	round_pen = [0, 0, 0, 0]
	events = []


func can_show_indicator(_seat: int) -> bool:
	return false


func show_indicator(_seat: int) -> String:
	return "101'de gösterge gösterilmez."


func take_discard(seat: int) -> String:
	var err := super.take_discard(seat)
	if err == "":
		taken[seat] = last_drawn[seat]
	return err


func draw_from_pile(seat: int) -> String:
	var err := super.draw_from_pile(seat)
	if err == "":
		taken[seat] = -1
	return err


func finish(_seat: int, _id: int) -> String:
	return "101'de son taşını atarak bitirirsin."


func _check_turn(seat: int) -> String:
	if phase != Phase.DISCARD or seat != current:
		return "Sıra sende değil."
	return ""


func _ids_in_hand(seat: int, groups: Array) -> String:
	var hand: Array = hands[seat]
	var seen := {}
	for g in groups:
		for id in g:
			var i := int(id)
			if seen.has(i) or hand.find(i) < 0:
				return "Bu taşlar elinde yok."
			seen[i] = true
	if hand.size() - seen.size() < 1:
		return "Atacak en az bir taşın kalmalı."
	return ""


func _place_melds(seat: int, new_melds: Array) -> void:
	var hand: Array = hands[seat]
	for m in new_melds:
		for id in m.tiles:
			hand.erase(int(id))
			if int(id) == taken[seat]:
				taken[seat] = -1
		var mm: Dictionary = m.duplicate(true)
		mm["owner"] = seat
		melds.append(mm)


## El açma: perlerin toplamı >= 101 ya da >= 5 çift.
func open_hand(seat: int, groups: Array) -> String:
	var err := _check_turn(seat)
	if err != "":
		return err
	if opened[seat]:
		return "Elini zaten açtın."
	err = _ids_in_hand(seat, groups)
	if err != "":
		return err
	var r := Rules101.validate_groups(groups, okey)
	if not r.ok:
		return r.error
	if r.kind == "pairs":
		if r.melds.size() < Rules101.OPEN_PAIRS:
			return "Çiftten açmak için en az %d çift gerekir." % Rules101.OPEN_PAIRS
	elif int(r.points) < Rules101.OPEN_POINTS:
		return "Açmak için en az 101 puan gerekir (%d)." % int(r.points)
	_place_melds(seat, r.melds)
	opened[seat] = true
	open_kind[seat] = r.kind
	open_points[seat] = int(r.points) if r.kind == "sets" else r.melds.size()
	opened_at[seat] = turn_count
	events.append({"seat": seat, "kind": "open", "pairs": r.kind == "pairs", "value": open_points[seat]})
	return ""


## Açtıktan sonra yeni per (ya da çift) indirme.
func lay(seat: int, groups: Array) -> String:
	var err := _check_turn(seat)
	if err != "":
		return err
	if not opened[seat]:
		return "Önce elini açmalısın."
	err = _ids_in_hand(seat, groups)
	if err != "":
		return err
	var r := Rules101.validate_groups(groups, okey, open_kind[seat])
	if not r.ok:
		return r.error
	_place_melds(seat, r.melds)
	events.append({"seat": seat, "kind": "lay"})
	return ""


## Masadaki pere taş işleme (okeyin yerine gerçek taşı koyunca okey ele geçer).
func add_to_meld(seat: int, tile: int, meld_index: int) -> String:
	var err := _check_turn(seat)
	if err != "":
		return err
	if not opened[seat]:
		return "İşlemek için önce elini açmalısın."
	var hand: Array = hands[seat]
	if hand.find(tile) < 0:
		return "Bu taş elinde yok."
	if meld_index < 0 or meld_index >= melds.size():
		return "Per bulunamadı."
	var r := Rules101.can_add(melds[meld_index], tile, okey)
	if r.is_empty():
		return "Bu taş bu pere işlenmez."
	if int(r.swap) < 0 and hand.size() < 2:
		return "Atacak en az bir taşın kalmalı."
	var nm: Dictionary = r.meld
	nm["owner"] = melds[meld_index].owner
	melds[meld_index] = nm
	hand.erase(tile)
	if tile == taken[seat]:
		taken[seat] = -1
	if int(r.swap) >= 0:
		hand.append(int(r.swap))
	events.append({"seat": seat, "kind": "add", "tile": tile, "meld": meld_index, "swap": int(r.swap)})
	return ""


## Bu taş masadaki herhangi bir pere işlenebilir mi?
func is_islek(tile: int) -> bool:
	for m in melds:
		if not Rules101.can_add(m, tile, okey).is_empty():
			return true
	return false


func _penalize(seat: int, why: String) -> void:
	scores[seat] += PENALTY
	round_pen[seat] += PENALTY
	events.append({"seat": seat, "kind": "penalty", "why": why})


func discard(seat: int, id: int) -> String:
	if phase != Phase.DISCARD or seat != current:
		return "Şu an taş atamazsın."
	var hand: Array = hands[seat]
	var idx: int = hand.find(id)
	if idx < 0:
		return "Bu taş elinde yok."
	var finishing := hand.size() == 1
	if taken[seat] >= 0 and hand.has(taken[seat]):
		_penalize(seat, "taken")
	elif not finishing and is_islek(id):
		_penalize(seat, "islek")
	taken[seat] = -1
	var elden := opened_at[seat] == turn_count
	hand.remove_at(idx)
	if not finishing:
		discards[seat].append(id)  # bitiren taş yandakine değil, ortadaki desteye konur
	played_first_turn[seat] = true
	history.append([seat, "discard", id])
	turn_count += 1
	if finishing:
		_finish_round(seat, id, elden)
		return ""
	if pile.is_empty():
		_end_round_draw()
		return ""
	current = next_seat(seat)
	phase = Phase.DRAW
	return ""


func _finish_round(w: int, id: int, elden: bool) -> void:
	var okf := Tiles.is_wild(id, okey)
	var mult := 1
	if okf:
		mult *= 2
	if elden:
		mult *= 2
	var deltas: Array[int] = [0, 0, 0, 0]
	for s in SEATS:
		if s == w:
			deltas[s] = -PENALTY * mult
		elif not opened[s]:
			deltas[s] = 2 * PENALTY * mult
		else:
			var v := Rules101.hand_value(hands[s], okey)
			if open_kind[s] == "pairs":
				v *= 2
			deltas[s] = v * mult
		scores[s] += deltas[s]
	var groups: Array = []
	for m in melds:
		if int(m.owner) == w:
			groups.append(m.tiles)
	last_result = {
		"mode": "101",
		"winner": w,
		"finish_tile": id,
		"pairs": open_kind[w] == "pairs",
		"okey_finish": okf,
		"elden": elden,
		"mult": mult,
		"groups": groups,
		"penalty": PENALTY * mult,
		"deltas": deltas,
		"penalties": round_pen.duplicate(),
		"opened": opened.duplicate(),
		"draw": false,
	}
	_after_round()


func _end_round_draw() -> void:
	var deltas: Array[int] = [0, 0, 0, 0]
	for s in SEATS:
		if not opened[s]:
			deltas[s] = 2 * PENALTY
		else:
			var v := Rules101.hand_value(hands[s], okey)
			deltas[s] = v * (2 if open_kind[s] == "pairs" else 1)
		scores[s] += deltas[s]
	last_result = {
		"mode": "101", "winner": -1, "finish_tile": -1, "pairs": false, "okey_finish": false,
		"elden": false, "mult": 1, "groups": [], "penalty": 0, "deltas": deltas,
		"penalties": round_pen.duplicate(), "opened": opened.duplicate(), "draw": true,
	}
	_after_round()


func is_match_over() -> bool:
	return max_rounds > 0 and round_no >= max_rounds


## Sıralama: puanı (cezası) düşük olan önde.
func standings() -> Array:
	var order: Array = [0, 1, 2, 3]
	order.sort_custom(func(a, b): return scores[a] < scores[b])
	return order


## Süre dolunca: desteden çek, işlek olmayan en yüksek boştaki taşı at.
func auto_play(seat: int) -> void:
	if seat != current:
		return
	if phase == Phase.DRAW:
		if draw_from_pile(seat) != "":
			return
	if phase == Phase.DISCARD:
		discard(seat, pick_safe_discard(seat))


func pick_safe_discard(seat: int) -> int:
	var hand: Array = hands[seat]
	if hand.size() == 1:
		return hand[0]
	var pool: Array = Rules101.best_melds(hand, okey).leftover
	if pool.is_empty():
		pool = hand.duplicate()
	var best := -1
	var best_v := -999
	for id in pool:
		if Tiles.is_wild(id, okey):
			continue
		var v := Tiles.effective(id, okey).y
		if is_islek(id):
			v -= 100
		if v > best_v:
			best_v = v
			best = id
	if best < 0:
		best = hand[0]
	return best


func view_for(seat: int) -> Dictionary:
	var v := super.view_for(seat)
	v["mode"] = "101"
	v["melds"] = melds.duplicate(true)
	v["opened"] = opened.duplicate()
	v["open_kind"] = open_kind.duplicate()
	v["open_points"] = open_points.duplicate()
	v["taken"] = taken[seat] if seat >= 0 else -1
	v["can_show_indicator"] = false
	return v
