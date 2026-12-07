## Bir masa (oda). Hem çevrimdışı (yerel) hem sunucu tarafında kullanılır.
## Ağdan bağımsızdır: mesajlar send_func(peer_id, msg) ile iletilir.
class_name Room
extends Node

signal closed(room: Room)
signal changed(room: Room)

const BOT_NAMES := ["Ahmet", "Ayşe", "Mehmet", "Fatma", "Kemal", "Zeynep", "Hasan", "Elif",
	"Murat", "Selin", "Osman", "Derya", "Cem", "Leyla", "Burak", "Nur"]
const NEXT_ROUND_DELAY := 13.0  # el sonu sinematiği (~3-5 sn) + sonuç penceresi

var room_id := 0
var room_name := "Masa"
var owner_peer := 0
var is_private := false
var password := ""
var settings := {
	"points": 20,
	"rounds": 0,
	"turn_time": 25,
	"bot_level": BotAI.Level.NORMAL,
	"bot_speed": 1.0,
	"bet": 0,
}

## seats[i] = {"name": String, "peer": int (0 = boş/bot), "bot": bool, "avatar": int}
var seats: Array = [null, null, null, null]
var game: OkeyGame = null
var bots: Array = [null, null, null, null]
var started := false
var send_func: Callable

var _bot_timer := -1.0
var _turn_timer := -1.0
var _turn_total := 0.0
var _next_round_timer := -1.0
var _ready_next := {}
var auto_start_timer := -1.0
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


# ------------------------------------------------------------------ Koltuklar
func human_count() -> int:
	var n := 0
	for s in seats:
		if s != null and not s.bot and s.peer != 0:
			n += 1
	return n


func free_seat() -> int:
	for i in 4:
		if seats[i] == null:
			return i
	# Oyun başlamışsa botun yerine geçilebilir
	if started:
		for i in 4:
			if seats[i].bot:
				return i
	return -1


func seat_of(peer: int) -> int:
	for i in 4:
		if seats[i] != null and not seats[i].bot and seats[i].peer == peer:
			return i
	return -1


func add_player(peer: int, player_name: String, avatar: int = 0) -> int:
	var i := free_seat()
	if i < 0:
		return -1
	seats[i] = {"name": player_name, "peer": peer, "bot": false, "avatar": avatar}
	bots[i] = null
	if owner_peer == 0:
		owner_peer = peer
	broadcast_room()
	if started and game != null:
		_send_state(i, {"type": "join"})
		_schedule()
	changed.emit(self)
	return i


func remove_player(peer: int) -> void:
	var i := seat_of(peer)
	if i < 0:
		return
	var old_name: String = seats[i].name
	if started:
		# Oyun sürüyorsa yerine bot geçer
		seats[i] = {"name": old_name + " (Bot)", "peer": 0, "bot": true, "avatar": seats[i].avatar}
		bots[i] = BotAI.new(settings.bot_level)
	else:
		seats[i] = null
	if owner_peer == peer:
		owner_peer = 0
		for s in seats:
			if s != null and not s.bot:
				owner_peer = s.peer
				break
	if human_count() == 0:
		closed.emit(self)
		return
	broadcast_room()
	chat_system("%s masadan ayrıldı." % old_name)
	_schedule()
	changed.emit(self)


func fill_with_bots() -> void:
	var used := {}
	for s in seats:
		if s != null:
			used[s.name] = true
	var pool := BOT_NAMES.duplicate()
	pool.shuffle()
	for i in 4:
		if seats[i] == null:
			var nm: String = pool.pop_back()
			while used.has(nm) and not pool.is_empty():
				nm = pool.pop_back()
			used[nm] = true
			seats[i] = {"name": nm, "peer": 0, "bot": true, "avatar": rng.randi_range(0, 7)}
			bots[i] = BotAI.new(settings.bot_level)


func info() -> Dictionary:
	var seat_list: Array = []
	for s in seats:
		seat_list.append(s if s != null else {})
	return {
		"id": room_id,
		"name": room_name,
		"owner": owner_peer,
		"seats": seat_list,
		"started": started,
		"humans": human_count(),
		"private": is_private,
		"settings": settings,
	}


# ------------------------------------------------------------------ Akış
func start_game() -> void:
	if started:
		return
	fill_with_bots()
	started = true
	auto_start_timer = -1.0
	game = OkeyGame.new()
	game.start_match(int(settings.points), int(settings.rounds))
	broadcast_room()
	_start_round()
	changed.emit(self)


func _start_round() -> void:
	_ready_next.clear()
	_next_round_timer = -1.0
	game.start_round()
	for i in 4:
		_send_state(i, {"type": "deal"})
	_schedule()


func _process(delta: float) -> void:
	if auto_start_timer > 0.0:
		auto_start_timer -= delta
		if auto_start_timer <= 0.0 and not started:
			start_game()
	if game == null or not started:
		return
	if _bot_timer > 0.0:
		_bot_timer -= delta
		if _bot_timer <= 0.0:
			_bot_step()
	if _turn_timer > 0.0:
		_turn_timer -= delta
		if _turn_timer <= 0.0:
			_on_turn_timeout()
	if _next_round_timer > 0.0:
		_next_round_timer -= delta
		if _next_round_timer <= 0.0:
			_begin_next_round()


func _is_playing() -> bool:
	return game != null and (game.phase == OkeyGame.Phase.DRAW or game.phase == OkeyGame.Phase.DISCARD)


func _schedule() -> void:
	_bot_timer = -1.0
	_turn_timer = -1.0
	if not _is_playing():
		return
	var s: int = game.current
	if seats[s].bot:
		var spd: float = maxf(0.2, float(settings.bot_speed))
		_bot_timer = rng.randf_range(0.7, 1.3) / spd
	elif int(settings.turn_time) > 0:
		_turn_total = float(settings.turn_time)
		_turn_timer = _turn_total


func _bot_step() -> void:
	if not _is_playing():
		return
	var s: int = game.current
	if not seats[s].bot:
		return
	var bot: BotAI = bots[s]
	if bot == null:
		bot = BotAI.new(settings.bot_level)
		bots[s] = bot
	if game.can_show_indicator(s) and game.show_indicator(s) == "":
		_broadcast_state({"type": "indicator", "seat": s, "tile": game.indicator})
	if game.phase == OkeyGame.Phase.DRAW:
		if bot.choose_take_discard(game, s):
			var tile := game.takeable_discard(s)
			game.take_discard(s)
			_broadcast_state({"type": "take", "seat": s, "tile": tile})
		else:
			game.draw_from_pile(s)
			_broadcast_state({"type": "draw", "seat": s})
		_schedule()
		return
	var d: Dictionary = bot.choose_discard(game, s)
	if d.action == "finish" and game.finish(s, d.tile) == "":
		_on_round_over()
		return
	game.discard(s, d.tile)
	_after_discard(s, d.tile)


func _after_discard(s: int, tile: int) -> void:
	if game.phase == OkeyGame.Phase.ROUND_OVER or game.phase == OkeyGame.Phase.GAME_OVER:
		_broadcast_state({"type": "discard", "seat": s, "tile": tile})
		_on_round_over()
		return
	_broadcast_state({"type": "discard", "seat": s, "tile": tile})
	_schedule()


func _on_turn_timeout() -> void:
	if not _is_playing():
		return
	var s: int = game.current
	if seats[s].bot:
		return
	var before_phase := game.phase
	var top := game.takeable_discard(s)
	var count_before: int = game.discards[game.prev_seat(s)].size()
	game.auto_play(s)
	if before_phase == OkeyGame.Phase.DRAW:
		var took: bool = game.discards[game.prev_seat(s)].size() < count_before
		_broadcast_state({"type": "take" if took else "draw", "seat": s, "tile": top if took else -1})
	var last: int = game.discards[s][-1] if not game.discards[s].is_empty() else -1
	_send_to_seat(s, {"t": "toast", "text": "Süre doldu, otomatik oynandı."})
	_after_discard(s, last)


func _on_round_over() -> void:
	_bot_timer = -1.0
	_turn_timer = -1.0
	var res := game.last_result.duplicate(true)
	var hands: Array = []
	for i in 4:
		hands.append((game.hands[i] as Array).duplicate())
	var names: Array = []
	for st in seats:
		names.append(st.name)
	var msg := {
		"t": "round_end",
		"result": res,
		"hands": hands,
		"scores": game.scores.duplicate(),
		"round": game.round_no,
		"game_over": game.phase == OkeyGame.Phase.GAME_OVER,
		"standings": game.standings(),
		"names": names,
		"indicator": game.indicator,
		"okey": [game.okey.x, game.okey.y],
		"next_in": NEXT_ROUND_DELAY,
	}
	for i in 4:
		var m := msg.duplicate()
		m["seat"] = i
		_send_to_seat(i, m)
	if game.phase == OkeyGame.Phase.GAME_OVER:
		started = false
		game = null
		for i in 4:
			if seats[i] != null and seats[i].bot:
				seats[i] = null
				bots[i] = null
		broadcast_room()
		changed.emit(self)
	else:
		_next_round_timer = NEXT_ROUND_DELAY


func _begin_next_round() -> void:
	if game == null or game.phase != OkeyGame.Phase.ROUND_OVER:
		return
	_start_round()


# ------------------------------------------------------------------ Mesajlar
func handle_message(peer: int, msg: Dictionary) -> void:
	var t: String = str(msg.get("t", ""))
	var s := seat_of(peer)
	match t:
		"start":
			if peer == owner_peer and not started:
				start_game()
			return
		"leave":
			remove_player(peer)
			return
		"chat":
			if s >= 0:
				var text := str(msg.get("text", "")).strip_edges().left(120)
				if text != "":
					_broadcast({"t": "chat", "seat": s, "name": seats[s].name, "text": text})
			return
		"ready_next":
			if s >= 0 and game != null and game.phase == OkeyGame.Phase.ROUND_OVER:
				_ready_next[s] = true
				var all := true
				for i in 4:
					if not seats[i].bot and not _ready_next.has(i):
						all = false
				if all:
					_begin_next_round()
			return
		"sync":
			if s >= 0:
				send_func.call(peer, {"t": "room", "room": info()})
				if game != null:
					_send_state(s, {"type": "sync"})
			return
	if s < 0 or game == null:
		return
	var err := ""
	match t:
		"draw":
			err = game.draw_from_pile(s)
			if err == "":
				_broadcast_state({"type": "draw", "seat": s})
		"take":
			var tile := game.takeable_discard(s)
			err = game.take_discard(s)
			if err == "":
				_broadcast_state({"type": "take", "seat": s, "tile": tile})
		"discard":
			var tile2 := int(msg.get("tile", -1))
			err = game.discard(s, tile2)
			if err == "":
				_after_discard(s, tile2)
		"finish":
			var tile3 := int(msg.get("tile", -1))
			err = game.finish(s, tile3)
			if err == "":
				_on_round_over()
		"indicator":
			err = game.show_indicator(s)
			if err == "":
				_broadcast_state({"type": "indicator", "seat": s, "tile": game.indicator})
				chat_system("%s göstergeyi gösterdi! Diğerleri 1 puan kaybetti." % seats[s].name)
	if err != "":
		send_func.call(peer, {"t": "error", "text": err})
		# İstemciyi senkronla
		_send_state(s, {"type": "sync"})


func chat_system(text: String) -> void:
	_broadcast({"t": "chat", "seat": -1, "name": "", "text": text})


func broadcast_room() -> void:
	_broadcast({"t": "room", "room": info()})


func _broadcast(msg: Dictionary) -> void:
	for i in 4:
		_send_to_seat(i, msg)


func _send_to_seat(i: int, msg: Dictionary) -> void:
	var st = seats[i]
	if st == null or st.bot or st.peer == 0:
		return
	if send_func.is_valid():
		send_func.call(st.peer, msg)


func _broadcast_state(event: Dictionary) -> void:
	for i in 4:
		_send_state(i, event)


func _send_state(i: int, event: Dictionary) -> void:
	if game == null:
		return
	var st = seats[i]
	if st == null or st.bot or st.peer == 0:
		return
	var view := game.view_for(i)
	view["names"] = []
	view["avatars"] = []
	view["bots"] = []
	for x in seats:
		view.names.append(x.name)
		view.avatars.append(x.avatar)
		view.bots.append(x.bot)
	view["turn_left"] = _turn_timer if _turn_timer > 0.0 else -1.0
	view["turn_total"] = float(settings.turn_time)
	view["max_rounds"] = int(settings.rounds)
	_send_to_seat(i, {"t": "state", "view": view, "event": event})
