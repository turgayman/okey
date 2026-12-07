## Online / LAN lobi ekranı: bağlantı, masa listesi, bekleme odası.
extends Control

var content: VBoxContainer
var title_label: Label
var status_label: Label
var _rooms: Array = []
var _lan_hosts: Array = []
var _chat_log: RichTextLabel = null
var _connecting := false
var _discovery: LanDiscovery = null


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self)
	UIKit.apply_safe_area(self)
	Ads.hide_banner()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 24)
	add_child(m)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	m.add_child(root)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	var back := UIKit.icon_button("back", "red", 58)
	back.pressed.connect(_on_back)
	top.add_child(back)
	title_label = UIKit.title("", 34, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	status_label = UIKit.label("", 19, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	top.add_child(status_label)
	content = VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	root.add_child(content)

	Session.message.connect(_on_message)
	Net.connected.connect(_on_connected)
	Net.connection_failed.connect(_on_failed)
	_show_current()


func _exit_tree() -> void:
	Session.message.disconnect(_on_message)
	Net.connected.disconnect(_on_connected)
	Net.connection_failed.disconnect(_on_failed)
	if _discovery:
		_discovery.stop()


func _clear() -> void:
	for c in content.get_children():
		c.queue_free()
	_chat_log = null


func _show_current() -> void:
	if Session.mode == Session.Mode.ONLINE and Session.connected_online:
		if not Session.room_info.is_empty():
			_show_room()
		else:
			_show_rooms()
	elif OnlineLobbyArgs.mode == "lan":
		_show_lan_connect()
	else:
		_show_online_connect()


# ------------------------------------------------------------------ Bağlantı ekranları
func _show_online_connect() -> void:
	_clear()
	title_label.text = "Online Oyna"
	status_label.text = ""
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(640, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UIKit.label("Oyun sunucusuna bağlan", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var url := LineEdit.new()
	url.text = Profile.server_url
	url.custom_minimum_size = Vector2(0, 54)
	url.placeholder_text = "ws://sunucu-adresi:9080"
	v.add_child(url)
	var name_edit := LineEdit.new()
	name_edit.text = Profile.player_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(0, 54)
	v.add_child(UIKit.row("Oyuncu adı", name_edit))
	var btn := UIKit.button("Bağlan", Color("2f6fd6"), 24, Vector2(0, 60))
	btn.pressed.connect(func():
		Profile.server_url = url.text.strip_edges()
		if name_edit.text.strip_edges() != "":
			Profile.player_name = name_edit.text.strip_edges().left(16)
		Profile.save_profile()
		_connect(Profile.server_url))
	v.add_child(btn)
	var note := UIKit.label("Kendi sunucunu kurmak için README dosyasına bak.", 17, Color(1, 1, 1, 0.6),
		HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(note)


func _show_lan_connect() -> void:
	_clear()
	title_label.text = "Yerel Ağda Oyna"
	status_label.text = ""
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 20)
	content.add_child(h)
	# Ev sahibi ol
	var hp := PanelContainer.new()
	hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hp)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 14)
	hp.add_child(hv)
	hv.add_child(UIKit.title("Masa Kur", 30))
	var d := UIKit.label("Aynı Wi-Fi ağındaki arkadaşların masana katılabilir. Boş koltuklara bilgisayar oturur.",
		19, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(d)
	var host_btn := UIKit.button("Masa Kur (Ev Sahibi)", Color("1f8a8a"), 24, Vector2(0, 72))
	host_btn.pressed.connect(_host_lan)
	hv.add_child(host_btn)
	# Katıl
	var jp := PanelContainer.new()
	jp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(jp)
	var jv := VBoxContainer.new()
	jv.add_theme_constant_override("separation", 10)
	jp.add_child(jv)
	jv.add_child(UIKit.title("Masaya Katıl", 30))
	var list := VBoxContainer.new()
	list.name = "LanList"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	jv.add_child(list)
	list.add_child(UIKit.label("Masalar aranıyor...", 19, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER))
	var ip_row := HBoxContainer.new()
	var ip := LineEdit.new()
	ip.placeholder_text = "IP adresi (ör. 192.168.1.20)"
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip.custom_minimum_size = Vector2(0, 52)
	ip_row.add_child(ip)
	var jb := UIKit.button("Bağlan", Color("2f6fd6"), 20, Vector2(130, 60))
	jb.pressed.connect(func():
		if ip.text.strip_edges() != "":
			_connect(ip.text.strip_edges()))
	ip_row.add_child(jb)
	jv.add_child(ip_row)
	if _discovery == null:
		_discovery = LanDiscovery.new()
		add_child(_discovery)
		_discovery.hosts_changed.connect(_on_lan_hosts)
	if not _discovery.start_listen():
		list.get_child(0).text = "Otomatik arama kullanılamıyor, IP ile bağlan."


func _on_lan_hosts(hosts: Array) -> void:
	var list := content.find_child("LanList", true, false)
	if list == null:
		return
	for c in list.get_children():
		c.queue_free()
	if hosts.is_empty():
		list.add_child(UIKit.label("Masalar aranıyor...", 19, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER))
	for hst in hosts:
		var b := UIKit.button("%s  (%s)" % [hst.name, hst.ip], Color("2f8f57"), 21, Vector2(0, 54))
		var addr := "ws://%s:%d" % [hst.ip, hst.port]
		b.pressed.connect(func(): _connect(addr))
		list.add_child(b)


func _host_lan() -> void:
	if _discovery:
		_discovery.stop()
	var err := Net.host_lan(Net.DEFAULT_PORT, Profile.player_name)
	if err != OK:
		UIKit.toast(self, "Masa kurulamadı: %s" % error_string(err), Color("ff8a80"))
		return
	status_label.text = "IP: " + ", ".join(LanDiscovery.local_ips())


func _connect(url: String) -> void:
	if _connecting:
		return
	_connecting = true
	status_label.text = "Bağlanıyor..."
	if _discovery:
		_discovery.stop()
	var err := Net.join(url)
	if err != OK:
		_connecting = false
		status_label.text = ""
		UIKit.toast(self, "Bağlantı hatası: %s" % error_string(err), Color("ff8a80"))
		return
	get_tree().create_timer(8.0).timeout.connect(func():
		if _connecting and is_instance_valid(self):
			_connecting = false
			Net.close()
			status_label.text = ""
			UIKit.toast(self, "Sunucuya bağlanılamadı.", Color("ff8a80")))


func _on_connected() -> void:
	_connecting = false
	Session.begin_online()
	if Net.role == Net.Role.HOST:
		Session.send({"t": "create", "name": "%s'in Masası" % Profile.player_name,
			"settings": {"turn_time": 30, "bot_level": Profile.bot_level, "mode": Profile.game_mode}})


func _on_failed() -> void:
	_connecting = false
	status_label.text = ""
	UIKit.toast(self, "Sunucuya bağlanılamadı.", Color("ff8a80"))


# ------------------------------------------------------------------ Masa listesi
func _show_rooms() -> void:
	_clear()
	title_label.text = "Online Masalar"
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	content.add_child(bar)
	var quick := UIKit.button("Hızlı Oyun", Color("2f8f57"), 24, Vector2(220, 60))
	quick.pressed.connect(func(): Session.send({"t": "quick", "mode": Profile.game_mode}))
	bar.add_child(quick)
	var create := UIKit.button("Masa Oluştur", Color("2f6fd6"), 24, Vector2(220, 60))
	create.pressed.connect(_create_dialog)
	bar.add_child(create)
	var refresh := UIKit.button("Yenile", Color("5a6b62"), 22, Vector2(140, 60))
	refresh.pressed.connect(func(): Session.send({"t": "list"}))
	bar.add_child(refresh)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "RoomList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	_fill_rooms()


func _fill_rooms() -> void:
	var list := content.find_child("RoomList", true, false)
	if list == null:
		return
	for c in list.get_children():
		c.queue_free()
	if _rooms.is_empty():
		list.add_child(UIKit.label("Henüz masa yok. Hızlı Oyun ile hemen başla!", 21, Color(1, 1, 1, 0.7),
			HORIZONTAL_ALIGNMENT_CENTER))
		return
	for r in _rooms:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UIKit.panel_style(true))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var lock := " [Şifreli]" if r.private else ""
		var nm := UIKit.label(str(r.name) + lock, 23)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var rinfo := "%d puan • %d sn" % [int(r.points), int(r.turn_time)]
		if str(r.get("mode", "okey")) == "101":
			rinfo = "101 Okey • %d el • %d sn" % [int(r.get("rounds", 0)) if int(r.get("rounds", 0)) > 0 else 7, int(r.turn_time)]
		h.add_child(UIKit.label(rinfo, 19, Color(1, 1, 1, 0.7)))
		h.add_child(UIKit.label("%d/4 oyuncu" % int(r.humans), 21, UIKit.GOLD))
		h.add_child(UIKit.label("Oynanıyor" if r.started else "Bekliyor", 19,
			Color("ffb36b") if r.started else Color("8cf0a8")))
		var jb := UIKit.button("Katıl", Color("2f8f57"), 20, Vector2(120, 56))
		jb.disabled = int(r.humans) >= 4
		var rid := int(r.id)
		var priv := bool(r.private)
		jb.pressed.connect(func():
			if priv:
				_password_dialog(rid)
			else:
				Session.send({"t": "join", "id": rid}))
		h.add_child(jb)
		list.add_child(row)


func _password_dialog(rid: int) -> void:
	var v := UIKit.modal(self, "Şifreli Masa", 460)
	var le := LineEdit.new()
	le.secret = true
	le.placeholder_text = "Şifre"
	le.custom_minimum_size = Vector2(0, 52)
	v.add_child(le)
	var ok := UIKit.button("Katıl", Color("2f8f57"))
	ok.pressed.connect(func():
		Session.send({"t": "join", "id": rid, "password": le.text})
		UIKit.close_modal(v))
	v.add_child(ok)
	var cancel := UIKit.button("Vazgeç", Color("6b2f2f"))
	cancel.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(cancel)


func _create_dialog() -> void:
	var v := UIKit.modal(self, "Masa Oluştur", 600)
	var nm := LineEdit.new()
	nm.text = "%s'in Masası" % Profile.player_name
	nm.max_length = 24
	nm.custom_minimum_size = Vector2(0, 50)
	v.add_child(UIKit.row("Masa adı", nm))
	var pw := LineEdit.new()
	pw.placeholder_text = "Boş = herkese açık"
	pw.max_length = 16
	pw.custom_minimum_size = Vector2(0, 50)
	v.add_child(UIKit.row("Şifre", pw))
	var gm := UIKit.option(["Okey", "101 Okey"], 1 if Profile.game_mode == "101" else 0)
	v.add_child(UIKit.row("Oyun", gm))
	var pts := [20, 16, 10]
	var rnds := [9, 7, 5, 3]
	var points := UIKit.option(["20 puan / 9 el", "16 puan / 7 el", "10 puan / 5 el", "6 puan / 3 el"], 0)
	v.add_child(UIKit.row("Süre (Okey/101)", points))
	var times := [15, 25, 40]
	var tt := UIKit.option(["15 sn", "25 sn", "40 sn"], 1)
	v.add_child(UIKit.row("Hamle süresi", tt))
	var lvl := UIKit.option(["Kolay", "Orta", "Zor"], 1)
	v.add_child(UIKit.row("Bot seviyesi", lvl))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var cancel := UIKit.button("Vazgeç", Color("6b2f2f"))
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): UIKit.close_modal(v))
	h.add_child(cancel)
	var ok := UIKit.button("Oluştur", Color("2f8f57"))
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func():
		Session.send({"t": "create", "name": nm.text, "password": pw.text,
			"settings": {"points": [20, 16, 10, 6][points.selected], "turn_time": times[tt.selected],
				"bot_level": lvl.selected, "mode": "101" if gm.selected == 1 else "okey",
				"rounds": rnds[points.selected] if gm.selected == 1 else 0}})
		UIKit.close_modal(v))
	h.add_child(ok)
	v.add_child(h)


# ------------------------------------------------------------------ Bekleme odası
func _show_room() -> void:
	_clear()
	var r := Session.room_info
	title_label.text = str(r.get("name", "Masa"))
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 20)
	content.add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	h.add_child(left)
	var seats: Array = r.get("seats", [])
	for i in seats.size():
		var s: Dictionary = seats[i]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UIKit.panel_style(true))
		var ph := HBoxContainer.new()
		ph.add_theme_constant_override("separation", 14)
		p.add_child(ph)
		if s.is_empty():
			ph.add_child(UIKit.avatar(7, "?", 48))
			ph.add_child(UIKit.label("Boş koltuk (başlarken bilgisayar oturur)", 21, Color(1, 1, 1, 0.5)))
		else:
			ph.add_child(UIKit.avatar(int(s.avatar), str(s.name), 48))
			var nm := str(s.name)
			if int(s.peer) == int(r.get("owner", 0)):
				nm += "  (Masa sahibi)"
			if int(s.peer) == Session.my_peer:
				nm += "  (Sen)"
			ph.add_child(UIKit.label(nm, 23))
		left.add_child(p)
	var is_owner := int(r.get("owner", 0)) == Session.my_peer
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	left.add_child(bar)
	var leave := UIKit.button("Masadan Ayrıl", Color("6b2f2f"), 22, Vector2(220, 60))
	leave.pressed.connect(func():
		if Net.role == Net.Role.HOST:
			_on_back()
		else:
			Session.leave_table())
	bar.add_child(leave)
	if is_owner:
		var start := UIKit.button("Oyunu Başlat", Color("2f8f57"), 24, Vector2(260, 60))
		start.pressed.connect(func(): Session.send({"t": "start"}))
		bar.add_child(start)
	else:
		bar.add_child(UIKit.label("Masa sahibinin başlatması bekleniyor...", 19, Color(1, 1, 1, 0.7)))
	if Net.role == Net.Role.HOST:
		var ips := LanDiscovery.local_ips()
		left.add_child(UIKit.label("Arkadaşların bu IP ile bağlanabilir: %s" % ", ".join(ips), 19, UIKit.GOLD))
	# Sohbet
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(420, 0)
	h.add_child(right)
	var rv := VBoxContainer.new()
	right.add_child(rv)
	rv.add_child(UIKit.label("Sohbet", 22, UIKit.GOLD))
	_chat_log = RichTextLabel.new()
	_chat_log.bbcode_enabled = true
	_chat_log.scroll_following = true
	_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_log.add_theme_font_size_override("normal_font_size", 18)
	rv.add_child(_chat_log)
	var ch := HBoxContainer.new()
	var le := LineEdit.new()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.max_length = 120
	le.placeholder_text = "Mesaj..."
	ch.add_child(le)
	var send := UIKit.button("Gönder", Color("2f6fd6"), 18, Vector2(110, 54))
	var do_send := func():
		if le.text.strip_edges() != "":
			Session.send({"t": "chat", "text": le.text})
			le.text = ""
	send.pressed.connect(do_send)
	le.text_submitted.connect(func(_t): do_send.call())
	ch.add_child(send)
	rv.add_child(ch)


# ------------------------------------------------------------------ Mesajlar
func _on_message(msg: Dictionary) -> void:
	match str(msg.get("t", "")):
		"welcome":
			status_label.text = "Çevrimiçi: %d" % int(msg.get("online", 0))
			if Net.role != Net.Role.HOST:
				_show_rooms()
		"rooms":
			_rooms = msg.get("rooms", [])
			if Session.room_info.is_empty() and content.find_child("RoomList", true, false) != null:
				_fill_rooms()
		"joined", "room":
			var info: Dictionary = Session.room_info
			if bool(info.get("started", false)):
				return
			_show_room()
		"left_room":
			_show_rooms()
		"state":
			get_tree().change_scene_to_file("res://scenes/table.tscn")
		"chat":
			if _chat_log:
				var nm := str(msg.get("name", ""))
				if int(msg.get("seat", -1)) < 0:
					_chat_log.append_text("[color=#f2c14e]%s[/color]\n" % _esc(str(msg.text)))
				else:
					_chat_log.append_text("[b]%s:[/b] %s\n" % [_esc(nm), _esc(str(msg.text))])
		"error":
			Sfx.play("error")
			UIKit.toast(self, str(msg.get("text", "Hata")), Color("ff8a80"))
			if msg.get("fatal", false):
				Session.leave()
				_show_current()
		"disconnected":
			UIKit.toast(self, "Sunucu bağlantısı koptu.", Color("ff8a80"))
			Session.leave()
			_show_current()


func _esc(t: String) -> String:
	return t.replace("[", "[lb]")


func _on_back() -> void:
	if _discovery:
		_discovery.stop()
	Session.leave()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if find_child("Modal", false, false):
			find_child("Modal", false, false).queue_free()
		else:
			_on_back()
