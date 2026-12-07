## Ana menü.
extends Control

var coins_label: Label
var name_label: Label
var avatar_box: Control
var reward_btn: Button
var daily_btn: Button


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self)
	_build()
	Profile.coins_changed.connect(func(_c): _refresh())
	Ads.rewarded_availability_changed.connect(func(_a): _refresh())
	Ads.rewarded_earned.connect(func(amount):
		Sfx.play("coin")
		UIKit.toast(self, "+%d çip kazandın!" % amount, UIKit.GOLD))
	Ads.show_banner()
	_refresh()
	if Profile.can_claim_daily():
		_claim_daily.call_deferred()


func _build() -> void:
	var root := MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		root.add_theme_constant_override("margin_" + side, 40)
	root.add_theme_constant_override("margin_top", 24)
	root.add_theme_constant_override("margin_bottom", 70)  # banner payı
	add_child(root)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	root.add_child(h)

	# Sol: logo + profil
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 18)
	h.add_child(left)
	var logo := _logo()
	left.add_child(logo)
	var title := UIKit.shadowed(UIKit.label("OKEY SALONU", 64, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 10)
	left.add_child(title)
	var prof := PanelContainer.new()
	left.add_child(prof)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 16)
	prof.add_child(ph)
	avatar_box = CenterContainer.new()
	ph.add_child(avatar_box)
	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(pv)
	name_label = UIKit.label("", 26)
	pv.add_child(name_label)
	coins_label = UIKit.label("", 24, UIKit.GOLD)
	pv.add_child(coins_label)
	var edit := UIKit.button("Profil", Color("2f5e8f"), 20, Vector2(110, 48))
	edit.pressed.connect(_on_profile)
	ph.add_child(edit)
	var bonus := HBoxContainer.new()
	bonus.add_theme_constant_override("separation", 12)
	left.add_child(bonus)
	daily_btn = UIKit.button("Günlük Bonus", Color("b8860b"), 20)
	daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily_btn.pressed.connect(_claim_daily)
	bonus.add_child(daily_btn)
	reward_btn = UIKit.button("Reklam İzle +%d" % Profile.REWARDED_BONUS, Color("8e44ad"), 20)
	reward_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_btn.pressed.connect(_watch_ad)
	bonus.add_child(reward_btn)

	# Sağ: menü düğmeleri
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	h.add_child(right)
	var items := [
		["Bilgisayara Karşı Oyna", Color("2f8f57"), _on_offline],
		["Online Oyna", Color("2f6fd6"), _on_online],
		["Yerel Ağda Oyna (LAN)", Color("1f8a8a"), _on_lan],
		["İstatistikler", Color("6d5a9c"), _on_stats],
		["Ayarlar", Color("5a6b62"), _on_settings],
		["Nasıl Oynanır?", Color("5a6b62"), func(): HelpDialog.show_rules(self)],
	]
	for it in items:
		var b := UIKit.button(it[0], it[1], 26, Vector2(0, 66))
		b.pressed.connect(it[2])
		right.add_child(b)
	var quit := UIKit.button("Çıkış", Color("6b2f2f"), 22, Vector2(0, 52))
	quit.pressed.connect(func(): get_tree().quit())
	quit.visible = OS.get_name() != "iOS" and OS.get_name() != "Web"
	right.add_child(quit)


func _logo() -> Control:
	var c := HBoxContainer.new()
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_theme_constant_override("separation", 8)
	var tiles := [Tiles.key_of(Tiles.RED, 7), Tiles.key_of(Tiles.YELLOW, 7), Tiles.FAKE_A,
		Tiles.key_of(Tiles.BLUE, 7), Tiles.key_of(Tiles.BLACK, 7)]
	for i in tiles.size():
		var tv := TileView.new(tiles[i], true)
		tv.custom_minimum_size = Vector2(62, 88)
		tv.size = Vector2(62, 88)
		tv.rotation = deg_to_rad((i - 2) * 6.0)
		tv.pivot_offset = Vector2(31, 88)
		c.add_child(tv)
		var tw := tv.create_tween().set_loops()
		tw.tween_property(tv, "position:y", -6.0, 0.9 + i * 0.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(tv, "position:y", 0.0, 0.9 + i * 0.1).set_trans(Tween.TRANS_SINE)
	return c


func _refresh() -> void:
	name_label.text = Profile.player_name
	coins_label.text = "%s çip" % _fmt(Profile.coins)
	for ch in avatar_box.get_children():
		ch.queue_free()
	avatar_box.add_child(UIKit.avatar(Profile.avatar, Profile.player_name, 64))
	daily_btn.disabled = not Profile.can_claim_daily()
	daily_btn.text = "Günlük Bonus" if Profile.can_claim_daily() else "Bonus Alındı"
	reward_btn.disabled = not Ads.is_rewarded_ready()
	reward_btn.visible = Ads.enabled


static func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "." + out
	return out


func _claim_daily() -> void:
	var amount := Profile.claim_daily()
	if amount > 0:
		Sfx.play("coin")
		var v := UIKit.modal(self, "Günlük Bonus", 440)
		v.add_child(UIKit.label("+%d çip hesabına eklendi!" % amount, 26, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var ok := UIKit.button("Harika!", Color("2f8f57"))
		ok.pressed.connect(func(): UIKit.close_modal(v))
		v.add_child(ok)
	_refresh()


func _watch_ad() -> void:
	if not Ads.show_rewarded():
		UIKit.toast(self, "Şu an reklam yok, biraz sonra tekrar dene.")


# ------------------------------------------------------------------ Çevrimdışı
func _on_offline() -> void:
	var v := UIKit.modal(self, "Bilgisayara Karşı", 600)
	var diff := UIKit.option(["Kolay", "Orta", "Zor"], Profile.bot_level)
	v.add_child(UIKit.row("Zorluk", diff))
	var bets := [0, 100, 500, 1000, 5000, 10000]
	var bet_names: Array = []
	for b in bets:
		bet_names.append("Bahissiz" if b == 0 else "%s çip" % _fmt(b))
	var bet := UIKit.option(bet_names, 2)
	v.add_child(UIKit.row("Masa bahsi", bet))
	var pts := [20, 16, 10, 6]
	var points := UIKit.option(["20 puan (klasik)", "16 puan", "10 puan (kısa)", "6 puan (çok kısa)"], 0)
	v.add_child(UIKit.row("Başlangıç puanı", points))
	var speeds := [0.6, 1.0, 1.8]
	var speed_idx := 1
	for i in speeds.size():
		if is_equal_approx(speeds[i], Profile.bot_speed):
			speed_idx = i
	var speed := UIKit.option(["Yavaş", "Normal", "Hızlı"], speed_idx)
	v.add_child(UIKit.row("Oyun hızı", speed))
	var info := UIKit.label("Birinci olursan bahsin 4 katını, ikinci olursan bahsini geri alırsın.",
		18, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var cancel := UIKit.button("Vazgeç", Color("6b2f2f"))
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): UIKit.close_modal(v))
	h.add_child(cancel)
	var start := UIKit.button("Başla", Color("2f8f57"))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(start)
	v.add_child(h)
	start.pressed.connect(func():
		var b: int = bets[bet.selected]
		if b > Profile.coins:
			UIKit.toast(self, "Yeterli çipin yok! Reklam izleyerek çip kazanabilirsin.", Color("ff8a80"))
			return
		Profile.bot_level = diff.selected
		Profile.bot_speed = speeds[speed.selected]
		Profile.save_profile()
		if b > 0:
			Profile.spend_coins(b)
		Session.start_offline({
			"bot_level": diff.selected,
			"points": pts[points.selected],
			"turn_time": 0,
			"bot_speed": speeds[speed.selected],
		}, b)
		get_tree().change_scene_to_file("res://scenes/table.tscn"))


# ------------------------------------------------------------------ Diğer
func _on_online() -> void:
	OnlineLobbyArgs.mode = "online"
	get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")


func _on_lan() -> void:
	OnlineLobbyArgs.mode = "lan"
	get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")


func _on_profile() -> void:
	var v := UIKit.modal(self, "Profil", 560)
	var le := LineEdit.new()
	le.text = Profile.player_name
	le.max_length = 16
	le.custom_minimum_size = Vector2(0, 50)
	v.add_child(UIKit.row("İsim", le))
	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 8)
	var chosen := [Profile.avatar]
	var btns: Array = []
	for i in UIKit.AVATAR_COLORS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 52)
		b.add_theme_stylebox_override("normal", UIKit.box(UIKit.AVATAR_COLORS[i], 26,
			Color.WHITE if i == Profile.avatar else Color(0, 0, 0, 0), 4))
		b.add_theme_stylebox_override("hover", UIKit.box(UIKit.AVATAR_COLORS[i].lightened(0.1), 26))
		b.add_theme_stylebox_override("pressed", UIKit.box(UIKit.AVATAR_COLORS[i], 26))
		btns.append(b)
		b.pressed.connect(func():
			chosen[0] = i
			for j in btns.size():
				btns[j].add_theme_stylebox_override("normal", UIKit.box(UIKit.AVATAR_COLORS[j], 26,
					Color.WHITE if j == i else Color(0, 0, 0, 0), 4)))
		grid.add_child(b)
	v.add_child(UIKit.label("Renk seç:", 20))
	v.add_child(grid)
	var save := UIKit.button("Kaydet", Color("2f8f57"))
	save.pressed.connect(func():
		var n := le.text.strip_edges()
		if n != "":
			Profile.player_name = n.left(16)
		Profile.avatar = chosen[0]
		Profile.save_profile()
		_refresh()
		UIKit.close_modal(v))
	v.add_child(save)


func _on_stats() -> void:
	var st := Profile.stats
	var v := UIKit.modal(self, "İstatistikler", 520)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	var games := int(st.games)
	var rounds := int(st.rounds)
	var rows := [
		["Oynanan oyun", str(games)],
		["Kazanılan oyun", "%d (%%%d)" % [int(st.games_won), (int(st.games_won) * 100 / games) if games > 0 else 0]],
		["Oynanan el", str(rounds)],
		["Kazanılan el", "%d (%%%d)" % [int(st.rounds_won), (int(st.rounds_won) * 100 / rounds) if rounds > 0 else 0]],
		["Okey atarak bitirme", str(st.okey_finishes)],
		["Çiftten bitirme", str(st.pairs_finishes)],
		["Online oyun", str(st.online_games)],
		["Kazanılan çip", _fmt(int(st.coins_won))],
	]
	for r in rows:
		grid.add_child(UIKit.label(r[0], 22, Color(1, 1, 1, 0.8)))
		grid.add_child(UIKit.label(r[1], 22, UIKit.GOLD))
	var cc := CenterContainer.new()
	cc.add_child(grid)
	v.add_child(cc)
	var ok := UIKit.button("Kapat", Color("2f8f57"))
	ok.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(ok)


func _on_settings() -> void:
	var v := UIKit.modal(self, "Ayarlar", 600)
	var toggles := [
		["Ses efektleri", "sound"],
		["Titreşim", "vibration"],
		["Okey taşını işaretle", "highlight_okey"],
		["Bitirme ipucu göster", "auto_finish_hint"],
	]
	for t in toggles:
		var cb := CheckButton.new()
		cb.text = t[0]
		cb.button_pressed = Profile.get(t[1])
		var key: String = t[1]
		cb.toggled.connect(func(on):
			Profile.set(key, on)
			Profile.save_profile())
		v.add_child(cb)
	var url := LineEdit.new()
	url.text = Profile.server_url
	url.placeholder_text = "ws://sunucu-adresi:9080"
	url.custom_minimum_size = Vector2(0, 50)
	url.text_changed.connect(func(t):
		Profile.server_url = t.strip_edges()
		Profile.save_profile())
	v.add_child(UIKit.row("Sunucu", url))
	if Ads.enabled:
		var priv := UIKit.button("Reklam Gizlilik Seçenekleri", Color("5a6b62"), 20)
		priv.pressed.connect(func(): Ads.open_privacy_options())
		v.add_child(priv)
	var ok := UIKit.button("Kapat", Color("2f8f57"))
	ok.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(ok)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if find_child("Modal", false, false):
			find_child("Modal", false, false).queue_free()
		else:
			get_tree().quit()
