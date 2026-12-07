## Yetkili (authoritative) okey el/maç durumu. Ağdan bağımsız saf mantık.
class_name OkeyGame
extends RefCounted

enum Phase { WAITING, DRAW, DISCARD, ROUND_OVER, GAME_OVER }

const SEATS := 4
const HAND_SIZE := 14

# Puanlama (klasik 20 puan sistemi: puanı 0'a düşen oyunu bitirir)
const PENALTY_NORMAL := 2
const PENALTY_OKEY_FINISH := 4
const PENALTY_PAIRS := 4
const PENALTY_PAIRS_OKEY := 8
const PENALTY_INDICATOR := 1

var rng := RandomNumberGenerator.new()

# Maç ayarları
var start_points := 20
var max_rounds := 0  # 0 = puan biten kadar

# Maç durumu
var scores: Array[int] = [0, 0, 0, 0]
var round_no := 0
var dealer := -1

# El durumu
var hands: Array = [[], [], [], []]
var discards: Array = [[], [], [], []]  # her oyuncunun attığı taşlar (önündeki yığın)
var pile: Array[int] = []
var indicator := -1
var okey := Vector2i(-1, -1)
var current := 0
var phase: int = Phase.WAITING
var turn_count := 0  # elde oynanan toplam hamle sayısı
var played_first_turn: Array[bool] = [false, false, false, false]
var indicator_shown: Array[bool] = [false, false, false, false]
var last_drawn: Array[int] = [-1, -1, -1, -1]
var last_result: Dictionary = {}
var history: Array = []  # [seat, "take"/"discard", tile] botlar için


func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func start_match(points: int = 20, rounds: int = 0) -> void:
	start_points = points
	max_rounds = rounds
	for i in SEATS:
		scores[i] = start_points
	round_no = 0
	dealer = rng.randi_range(0, SEATS - 1)
	phase = Phase.WAITING


func next_seat(seat: int) -> int:
	return (seat + 1) % SEATS


func prev_seat(seat: int) -> int:
	return (seat + SEATS - 1) % SEATS


func start_round() -> void:
	round_no += 1
	dealer = next_seat(dealer) if round_no > 1 else dealer
	var deck := Tiles.new_shuffled_deck(rng)
	# Gösterge sahte okey olamaz
	var ind_index := 0
	while Tiles.is_fake(deck[ind_index]):
		ind_index += 1
	indicator = deck[ind_index]
	deck.remove_at(ind_index)
	okey = Tiles.okey_from_indicator(indicator)
	hands = [[], [], [], []]
	discards = [[], [], [], []]
	for s in SEATS:
		var count := HAND_SIZE + (1 if s == dealer else 0)
		for _i in count:
			hands[s].append(deck.pop_back())
	pile = deck
	current = dealer
	phase = Phase.DISCARD  # dağıtan 15 taşla başlar ve taş atar
	turn_count = 0
	played_first_turn = [false, false, false, false]
	indicator_shown = [false, false, false, false]
	last_drawn = [-1, -1, -1, -1]
	last_result = {}
	history.clear()


func top_discard(seat: int) -> int:
	var d: Array = discards[seat]
	return -1 if d.is_empty() else d[-1]


## Oyuncunun alabileceği taş (solundaki oyuncunun attığı son taş)
func takeable_discard(seat: int) -> int:
	return top_discard(prev_seat(seat))


# ------------------------------------------------------------------ Hamleler
## Hepsi "" (başarılı) veya hata mesajı döner.

func can_show_indicator(seat: int) -> bool:
	if phase != Phase.DRAW and phase != Phase.DISCARD:
		return false
	if seat != current or played_first_turn[seat] or indicator_shown[seat]:
		return false
	if seat == dealer and phase != Phase.DISCARD:
		return false
	if seat != dealer and phase != Phase.DRAW:
		return false
	for id in hands[seat]:
		if not Tiles.is_fake(id) and Tiles.color_of(id) == Tiles.color_of(indicator) \
				and Tiles.number_of(id) == Tiles.number_of(indicator):
			return true
	return false


func show_indicator(seat: int) -> String:
	if not can_show_indicator(seat):
		return "Göstergeyi şu an gösteremezsin."
	indicator_shown[seat] = true
	for s in SEATS:
		if s != seat:
			scores[s] -= PENALTY_INDICATOR
	return ""


func draw_from_pile(seat: int) -> String:
	if phase != Phase.DRAW or seat != current:
		return "Sıra sende değil."
	if pile.is_empty():
		return "Deste bitti."
	var id: int = pile.pop_back()
	hands[seat].append(id)
	last_drawn[seat] = id
	phase = Phase.DISCARD
	played_first_turn[seat] = true
	history.append([seat, "pile", -1])
	return ""


func take_discard(seat: int) -> String:
	if phase != Phase.DRAW or seat != current:
		return "Sıra sende değil."
	var from := prev_seat(seat)
	if discards[from].is_empty():
		return "Alınacak taş yok."
	var id: int = discards[from].pop_back()
	hands[seat].append(id)
	last_drawn[seat] = id
	phase = Phase.DISCARD
	played_first_turn[seat] = true
	history.append([seat, "take", id])
	return ""


func discard(seat: int, id: int) -> String:
	if phase != Phase.DISCARD or seat != current:
		return "Şu an taş atamazsın."
	var idx: int = hands[seat].find(id)
	if idx < 0:
		return "Bu taş elinde yok."
	hands[seat].remove_at(idx)
	discards[seat].append(id)
	played_first_turn[seat] = true
	history.append([seat, "discard", id])
	turn_count += 1
	if pile.is_empty():
		_end_round_draw()
		return ""
	current = next_seat(seat)
	phase = Phase.DRAW
	return ""


## Taşı ortaya kapalı atarak eli bitirme.
func finish(seat: int, id: int) -> String:
	if phase != Phase.DISCARD or seat != current:
		return "Şu an bitiremezsin."
	var hand: Array = hands[seat]
	var idx := hand.find(id)
	if idx < 0:
		return "Bu taş elinde yok."
	var rest := hand.duplicate()
	rest.remove_at(idx)
	var res := OkeyRules.check_win(rest, okey)
	if not res.won:
		return "Elin henüz bitmemiş!"
	hand.remove_at(idx)
	var with_okey := Tiles.is_wild(id, okey)
	var penalty := PENALTY_NORMAL
	if res.pairs and with_okey:
		penalty = PENALTY_PAIRS_OKEY
	elif res.pairs:
		penalty = PENALTY_PAIRS
	elif with_okey:
		penalty = PENALTY_OKEY_FINISH
	var deltas: Array[int] = [0, 0, 0, 0]
	for s in SEATS:
		if s != seat:
			scores[s] -= penalty
			deltas[s] = -penalty
	last_result = {
		"winner": seat,
		"finish_tile": id,
		"pairs": res.pairs,
		"okey_finish": with_okey,
		"groups": res.groups,
		"penalty": penalty,
		"deltas": deltas,
		"draw": false,
	}
	_after_round()
	return ""


func _end_round_draw() -> void:
	last_result = {
		"winner": -1, "finish_tile": -1, "pairs": false, "okey_finish": false,
		"groups": [], "penalty": 0, "deltas": [0, 0, 0, 0], "draw": true,
	}
	_after_round()


func _after_round() -> void:
	phase = Phase.ROUND_OVER
	if is_match_over():
		phase = Phase.GAME_OVER


func is_match_over() -> bool:
	if max_rounds > 0 and round_no >= max_rounds:
		return true
	for s in SEATS:
		if scores[s] <= 0:
			return true
	return false


## Sıralama: puanı yüksek olan önde.
func standings() -> Array:
	var order: Array = [0, 1, 2, 3]
	order.sort_custom(func(a, b): return scores[a] > scores[b])
	return order


## Sıra bekleyen oyuncu için otomatik hamle (süre dolunca).
func auto_play(seat: int) -> void:
	if seat != current:
		return
	if phase == Phase.DRAW:
		if draw_from_pile(seat) != "":
			return
	if phase == Phase.DISCARD:
		var id: int = last_drawn[seat]
		if id < 0 or hands[seat].find(id) < 0 or Tiles.is_wild(id, okey):
			var arr := OkeyRules.best_arrangement(hands[seat], okey)
			var left: Array = arr.leftover.filter(func(x): return not Tiles.is_wild(x, okey))
			id = left[0] if not left.is_empty() else hands[seat][0]
		discard(seat, id)


# ------------------------------------------------------------------ Görünüm
## Oyuncuya özel durum (diğerlerinin elleri gizli).
func view_for(seat: int) -> Dictionary:
	var counts: Array = []
	var tops: Array = []
	var disc: Array = []
	for s in SEATS:
		counts.append(hands[s].size())
		tops.append(top_discard(s))
		disc.append((discards[s] as Array).duplicate())
	return {
		"seat": seat,
		"hand": (hands[seat] as Array).duplicate() if seat >= 0 else [],
		"counts": counts,
		"tops": tops,
		"discards": disc,
		"pile": pile.size(),
		"indicator": indicator,
		"okey": [okey.x, okey.y],
		"current": current,
		"phase": phase,
		"dealer": dealer,
		"scores": scores.duplicate(),
		"round": round_no,
		"can_show_indicator": can_show_indicator(seat) if seat >= 0 else false,
		"indicator_shown": indicator_shown.duplicate(),
	}
