## Ekran görüntüsü yardımcı sahnesi (geliştirme için).
## xvfb-run godot --path . res://tests/screenshot.tscn -- --shot=table --out=/tmp/x.png
extends Node

func _ready() -> void:
	# Sahne değişince silinmemek için kökte bağımsız düğüm ol
	if get_tree().current_scene == self:
		var dup := Node.new()
		dup.set_script(get_script())
		dup.name = "ShotRunner"
		get_tree().root.add_child.call_deferred(dup)
		return
	var shot := "menu"
	var out := "user://shot.png"
	var wait := 2.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--wait="):
			wait = float(a.get_slice("=", 1))
	match shot:
		"menu":
			OS.set_environment("OKEY_NO_POPUPS", "1")
			get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		"wheel":
			Profile.last_wheel_day = -1
			get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		"lobby":
			OnlineLobbyArgs.mode = "lan"
			get_tree().change_scene_to_file.call_deferred("res://scenes/online_lobby.tscn")
		"roundend", "gameover":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0, "bot_speed": 1.0}, 500)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
			await get_tree().create_timer(1.0).timeout
			var t := func(c, n): return c * 13 + n - 1
			var groups := [[t.call(1, 1), t.call(1, 2), t.call(1, 3)], [t.call(2, 7), t.call(2, 8), t.call(2, 9), t.call(2, 10)],
				[t.call(3, 11), t.call(1, 11), t.call(2, 11)], [t.call(3, 12), t.call(3, 13), t.call(3, 1), Tiles.FAKE_A]]
			Session.message.emit({"t": "round_end", "seat": 0, "round": 3, "game_over": shot == "gameover",
				"result": {"winner": 2, "finish_tile": t.call(0, 9), "pairs": false, "okey_finish": true,
					"groups": groups, "penalty": 4, "deltas": [-4, -4, 0, -4], "draw": false},
				"hands": [], "scores": [12, 8, 18, 14], "standings": [2, 3, 0, 1],
				"names": ["Sen", "Ahmet", "Zeynep", "Kemal"], "indicator": 5, "okey": [0, 7], "next_in": 9.0})
		"table", "table2":
			Session.start_offline({"bot_level": 1, "points": 20, "turn_time": 0,
				"bot_speed": 6.0 if shot == "table2" else 1.0}, 0)
			get_tree().change_scene_to_file.call_deferred("res://scenes/table.tscn")
	await get_tree().create_timer(wait).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	get_tree().quit()
