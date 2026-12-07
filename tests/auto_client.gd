## Uçtan uca test: Session üzerinden otomatik oynayan istemci.
## Çevrimdışı:  godot --headless --path . res://tests/auto_client.tscn -- --offline
## Çevrimiçi:   godot --headless --path . res://tests/auto_client.tscn -- --url=ws://127.0.0.1:9080
extends Node

var bot := BotAI.new(BotAI.Level.NORMAL)
var bot101 := Bot101.new(BotAI.Level.NORMAL)
var mode := "okey"
var rounds := 0
var states := 0
var errors := 0
var started_sent := false
var max_rounds := 3


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Session.message.connect(_on_msg)
	var url := ""
	for a in args:
		if a.begins_with("--url="):
			url = a.get_slice("=", 1)
		if a.begins_with("--rounds="):
			max_rounds = int(a.get_slice("=", 1))
		if a.begins_with("--mode="):
			mode = a.get_slice("=", 1)
	get_tree().create_timer(240.0).timeout.connect(func():
		printerr("TIMEOUT rounds=%d states=%d" % [rounds, states])
		get_tree().quit(2))
	if "--host" in args:
		print("[test] LAN host")
		Net.connected.connect(func(): Session.begin_online())
		Net.host_lan(9081, "TestHost")
	elif url == "":
		print("[test] offline")
		var idle := "--idle" in args
		Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 1 if idle else 0, "bot_speed": 20.0,
			"mode": mode}, 0)
		if idle:
			set_meta("idle", true)
	else:
		print("[test] online ", url)
		Net.connected.connect(func(): Session.begin_online())
		Net.connection_failed.connect(func():
			printerr("connection failed")
			get_tree().quit(3))
		Net.join(url)


func _on_msg(msg: Dictionary) -> void:
	match str(msg.t):
		"welcome":
			print("[test] welcome id=", msg.id)
			Session.send({"t": "quick", "mode": mode})
		"joined":
			print("[test] joined room ", msg.room.name, " seat ", msg.seat)
			if not started_sent:
				started_sent = true
				Session.send({"t": "start"})
		"state":
			states += 1
			_play.call_deferred(msg.view)
		"round_end":
			rounds += 1
			var r: Dictionary = msg.result
			print("[test] round %d end winner=%d pairs=%s okey=%s scores=%s game_over=%s" % [
				msg.round, r.winner, r.pairs, r.okey_finish, msg.scores, msg.game_over])
			if rounds >= max_rounds or msg.game_over:
				print("[test] OK rounds=%d states=%d errors=%d" % [rounds, states, errors])
				get_tree().quit(0 if errors == 0 else 1)
				return
			Session.send({"t": "ready_next"})
		"error":
			errors += 1
			printerr("[test] error: ", msg.text)


var _last_key := ""

func _play(view: Dictionary) -> void:
	if has_meta("idle"):
		return
	if int(view.current) != int(view.seat):
		return
	var key := "%d-%d-%d-%s" % [view.round, view.phase, (view.hand as Array).size(), var_to_str(view.get("melds", []))]
	if key == _last_key:
		return
	_last_key = key
	if str(view.get("mode", "")) == "101":
		_play101(view)
		return
	# Botun mantığını kullanarak yerel bir OkeyGame görünümü kur
	var g := OkeyGame.new()
	var s := int(view.seat)
	g.hands = [[], [], [], []]
	g.hands[s] = (view.hand as Array).duplicate()
	g.discards = view.discards.duplicate(true)
	g.okey = Vector2i(view.okey[0], view.okey[1])
	g.pile.resize(int(view.pile))
	g.current = s
	if bool(view.can_show_indicator):
		Session.send({"t": "indicator"})
	if int(view.phase) == OkeyGame.Phase.DRAW:
		Session.send({"t": "take" if bot.choose_take_discard(g, s) else "draw"})
	elif int(view.phase) == OkeyGame.Phase.DISCARD:
		var d := bot.choose_discard(g, s)
		Session.send({"t": d.action, "tile": d.tile})


func _play101(view: Dictionary) -> void:
	var s := int(view.seat)
	var g := Game101.new()
	g.hands = [[], [], [], []]
	g.hands[s] = (view.hand as Array).duplicate()
	g.discards = view.discards.duplicate(true)
	g.okey = Vector2i(view.okey[0], view.okey[1])
	g.melds = (view.melds as Array).duplicate(true)
	for i in 4:
		g.opened[i] = bool(view.opened[i])
		g.open_kind[i] = str(view.open_kind[i])
	g.taken[s] = int(view.taken)
	g.current = s
	g.phase = int(view.phase)
	g.pile.resize(int(view.pile))
	var hand: Array = g.hands[s]
	if g.phase == OkeyGame.Phase.DRAW:
		Session.send({"t": "take" if bot101.choose_take_discard(g, s) else "draw"})
		return
	if g.phase != OkeyGame.Phase.DISCARD:
		return
	if not g.opened[s]:
		var b := Rules101.best_melds(hand, g.okey)
		if b.points >= 101:
			var groups := bot101._keep_one(b.groups, hand.size())
			if Rules101.groups_points(bot101._to_melds(groups, g.okey)) >= 101:
				print("[test] 101 open %d" % b.points)
				Session.send({"t": "open", "groups": groups})
				return
	else:
		for tile in hand:
			if Tiles.is_wild(tile, g.okey):
				continue
			for mi in g.melds.size():
				var r := Rules101.can_add(g.melds[mi], tile, g.okey)
				if not r.is_empty() and (int(r.swap) >= 0 or hand.size() >= 2):
					Session.send({"t": "add", "tile": tile, "meld": mi})
					return
		if g.open_kind[s] == "sets":
			for grp in Rules101.best_melds(hand, g.okey).groups:
				if hand.size() - (grp as Array).size() >= 1:
					Session.send({"t": "lay", "groups": [grp]})
					return
	Session.send({"t": "discard", "tile": bot101.choose_discard(g, s)})
