## 4 botluk maç simülasyonu: godot --headless --path . -s res://tests/test_sim.gd
extends SceneTree


func _init() -> void:
	var wins := [0, 0, 0, 0]
	var draws := 0
	var rounds := 0
	var pairs_wins := 0
	var start := Time.get_ticks_msec()
	var levels := [BotAI.Level.HARD, BotAI.Level.NORMAL, BotAI.Level.EASY, BotAI.Level.NORMAL]
	for m in 6:
		var g := OkeyGame.new(1000 + m)
		g.start_match(20)
		var bots: Array = []
		for s in 4:
			bots.append(BotAI.new(levels[s]))
		while g.phase != OkeyGame.Phase.GAME_OVER:
			g.start_round()
			rounds += 1
			var guard := 0
			while g.phase == OkeyGame.Phase.DRAW or g.phase == OkeyGame.Phase.DISCARD:
				guard += 1
				assert(guard < 1000)
				var s: int = g.current
				if g.can_show_indicator(s):
					g.show_indicator(s)
				if g.phase == OkeyGame.Phase.DRAW:
					var err := ""
					if bots[s].choose_take_discard(g, s):
						err = g.take_discard(s)
					else:
						err = g.draw_from_pile(s)
					if err != "": push_error(err)
				var total := 0
				for h in g.hands:
					total += h.size()
				var d: Dictionary = bots[s].choose_discard(g, s)
				var err2: String = g.finish(s, d.tile) if d.action == "finish" else g.discard(s, d.tile)
				if err2 != "": push_error(err2)
			if g.last_result.draw:
				draws += 1
			else:
				wins[g.last_result.winner] += 1
				if g.last_result.pairs:
					pairs_wins += 1
		print("match %d: rounds=%d scores=%s" % [m, g.round_no, g.scores])
	print("round wins by seat (H,N,E,N): ", wins, " draws: ", draws, " pairs: ", pairs_wins)
	print("total rounds %d in %d ms" % [rounds, Time.get_ticks_msec() - start])
	quit()
