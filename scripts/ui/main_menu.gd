## Ana menü (lobi): profil/seviye, çip, HEMEN OYNA, salonlar, günlük çark, alt menü.
extends Control

const SALONS := [
	{"key": "acemi", "name": "ACEMİ", "bet": 100, "bot": 0, "bot_name": "Kolay botlar"},
	{"key": "amator", "name": "AMATÖR", "bet": 1000, "bot": 1, "bot_name": "Orta botlar"},
	{"key": "usta", "name": "USTA", "bet": 5000, "bot": 1, "bot_name": "Orta botlar"},
	{"key": "pro", "name": "PROFESYONEL", "bet": 25000, "bot": 2, "bot_name": "Zor botlar"},
	{"key": "vip", "name": "VIP", "bet": 100000, "bot": 2, "bot_name": "Zor botlar"},
]
const POINT_OPTIONS := [20, 16, 10, 6]
const POINT_NAMES := ["Uzun (20 puan)", "Normal (16 puan)", "Kısa (10 puan)", "Çok kısa (6 puan)"]
const ROUND_OPTIONS := [9, 7, 5, 3]
const ROUND_NAMES := ["Uzun (9 el)", "Normal (7 el)", "Kısa (5 el)", "Çok kısa (3 el)"]

var coin_pill: PanelContainer
var name_label: Label
var level_label: Label
var xp_bar: ProgressBar
var avatar_view: AvatarView
var salon_box: HBoxContainer
var wheel_btn: Button
var free_btn: Button
var _wheel_dot: Control
var _mid: Control
var _mode_btns: Array = []
var _nav: Control


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, "menu")
	UIKit.apply_safe_area(self)
	_build()
	Ads.banner_height_changed.connect(_on_banner_height)
	Profile.coins_changed.connect(_on_coins_changed)
	Profile.changed.connect(_refresh)
	Ads.rewarded_availability_changed.connect(_on_ad_availability)
	Ads.rewarded_earned.connect(_on_rewarded)
	Ads.show_banner()
	_apply_bottom_pad()
	_refresh()
	if Profile.can_spin_wheel() and not OS.has_environment("OKEY_NO_POPUPS"):
		_open_wheel.call_deferred()


func _on_banner_height(_px: float) -> void:
	_apply_bottom_pad()


## Alttaki banner reklam için yer ayır: alt menü ve salonlar reklamın üstünde kalır.
func _apply_bottom_pad() -> void:
	var ins: Dictionary = get_meta("safe_insets", {"bottom": 0.0})
	var banner := UIKit.px_to_canvas(self, Ads.banner_pixels)
	var pad := maxf(8.0, banner - float(ins.bottom) + 6.0)
	_nav.offset_top = -(pad + 74.0)
	_nav.offset_bottom = -pad
	_mid.offset_bottom = -(pad + 82.0)


func _on_coins_changed(_c: int) -> void:
	_refresh()


func _on_ad_availability(_a: bool) -> void:
	_refresh()


func _on_rewarded(amount: int) -> void:
	if amount <= 0:
		return
	Sfx.play("coin")
	UIKit.toast(self, "+%s çip kazandın!" % UIKit.fmt(amount), UIKit.GOLD)


# ------------------------------------------------------------------ Kurulum
func _build() -> void:
	var bottom_pad := 8.0  # _apply_bottom_pad() banner'a göre günceller
	# ---- Üst bar
	var bar := Panel.new()
	var bsb := UIKit.box(Color(0, 0, 0, 0.38), 0)
	bsb.border_color = Color(1, 0.8, 0.35, 0.35)
	bsb.border_width_bottom = 2
	bar.add_theme_stylebox_override("panel", bsb)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 84
	add_child(bar)

	var prof := Button.new()
	prof.flat = true
	prof.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		prof.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	prof.position = Vector2(14, 6)
	prof.size = Vector2(330, 72)
	prof.pressed.connect(_on_profile)
	add_child(prof)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 12)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof.add_child(ph)
	avatar_view = AvatarView.new()
	avatar_view.custom_minimum_size = Vector2(68, 68)
	ph.add_child(avatar_view)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 4)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(pv)
	name_label = UIKit.title("", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	name_label.clip_text = true
	pv.add_child(name_label)
	var xh := HBoxContainer.new()
	xh.add_theme_constant_override("separation", 8)
	xh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(xh)
	level_label = UIKit.label("", 15, UIKit.GOLD)
	level_label.add_theme_font_override("font", UIKit.font_bold)
	xh.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(150, 14)
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_bar.max_value = 1.0
	xp_bar.step = 0.001
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := UIKit.box(Color(0, 0, 0, 0.55), 7, Color(1, 1, 1, 0.2), 1)
	var fg := UIKit.box(Color("3fd16b"), 7)
	fg.border_color = Color("9cffb8")
	fg.border_width_top = 2
	xp_bar.add_theme_stylebox_override("background", bg)
	xp_bar.add_theme_stylebox_override("fill", fg)
	xh.add_child(xp_bar)

	var logo := TextureRect.new()
	logo.texture = UIKit.tex("logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	logo.size = Vector2(300, 114)
	logo.position = Vector2(-150, 0)
	logo.anchor_left = 0.5
	logo.anchor_right = 0.5
	logo.offset_left = -150
	logo.offset_right = 150
	logo.offset_top = 2
	logo.offset_bottom = 116
	add_child(logo)

	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 10)
	rh.alignment = BoxContainer.ALIGNMENT_END
	rh.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rh.offset_left = -420
	rh.offset_right = -14
	rh.offset_top = 12
	rh.offset_bottom = 72
	add_child(rh)
	coin_pill = UIKit.coin_pill("0", 26)
	coin_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rh.add_child(coin_pill)
	var plus := UIKit.icon_button("plus", "green", 54)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.pressed.connect(_on_free_chips)
	rh.add_child(plus)
	var gear := UIKit.icon_button("gear", "wood", 58)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(_on_settings)
	rh.add_child(gear)

	# ---- Orta: sol sütun + salonlar
	var mid := HBoxContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.offset_top = 112
	mid.offset_left = 22
	mid.offset_right = 0
	mid.offset_bottom = -(bottom_pad + 82)
	mid.add_theme_constant_override("separation", 18)
	add_child(mid)
	_mid = mid
	var lc := VBoxContainer.new()
	lc.custom_minimum_size = Vector2(300, 0)
	lc.alignment = BoxContainer.ALIGNMENT_CENTER
	lc.add_theme_constant_override("separation", 12)
	mid.add_child(lc)
	var play := UIKit.button("HEMEN OYNA", "orange", 36, Vector2(300, 132))
	play.add_theme_font_override("font", UIKit.font_black)
	play.add_theme_constant_override("outline_size", 10)
	play.add_theme_constant_override("icon_max_width", 46)
	play.pressed.connect(_on_quick_play)
	lc.add_child(play)
	var pulse := play.create_tween().set_loops()
	play.pivot_offset = Vector2(150, 66)
	pulse.tween_property(play, "scale", Vector2(1.03, 1.03), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	wheel_btn = UIKit.button("Günlük Çark", "purple", 24, Vector2(300, 74), "wheel")
	wheel_btn.add_theme_constant_override("icon_max_width", 40)
	wheel_btn.pressed.connect(_open_wheel)
	lc.add_child(wheel_btn)
	_wheel_dot = _badge_dot()
	wheel_btn.add_child(_wheel_dot)
	free_btn = UIKit.button("Bedava %s Çip" % UIKit.fmt(Profile.REWARDED_BONUS), "green", 22, Vector2(300, 74), "video")
	free_btn.add_theme_constant_override("icon_max_width", 40)
	free_btn.pressed.connect(_on_free_chips)
	lc.add_child(free_btn)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	mid.add_child(right)
	# Oyun türü: OKEY / 101
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	right.add_child(tabs)
	for m in [["okey", "OKEY"], ["101", "101 OKEY"]]:
		var tb := UIKit.button(m[1], "wood", 26, Vector2(230, 58))
		tb.add_theme_font_override("font", UIKit.font_black)
		tb.set_meta("mode", m[0])
		tb.pressed.connect(_set_mode.bind(m[0]))
		tabs.add_child(tb)
		_mode_btns.append(tb)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	right.add_child(scroll)
	var sm := MarginContainer.new()
	sm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sm.add_theme_constant_override("margin_right", 22)
	sm.add_theme_constant_override("margin_top", 6)
	scroll.add_child(sm)
	salon_box = HBoxContainer.new()
	salon_box.alignment = BoxContainer.ALIGNMENT_CENTER
	salon_box.add_theme_constant_override("separation", 16)
	sm.add_child(salon_box)
	for s in SALONS:
		salon_box.add_child(_salon_card(s))
	_update_mode_tabs()

	# ---- Alt menü
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 12)
	nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_top = -(bottom_pad + 74)
	nav.offset_bottom = -bottom_pad
	add_child(nav)
	_nav = nav
	var items := [
		["Online", "blue", "globe", _on_online],
		["Yerel Ağ", "teal", "users", _on_lan],
		["İstatistik", "purple", "chart", _on_stats],
		["Kurallar", "wood", "book", func(): HelpDialog.show_rules(self)],
	]
	if OS.get_name() != "iOS" and OS.get_name() != "Web":
		items.append(["Çıkış", "red", "exit", func(): get_tree().quit()])
	for it in items:
		var b := UIKit.button(it[0], it[1], 21, Vector2(196, 66), it[2])
		b.add_theme_constant_override("icon_max_width", 32)
		b.pressed.connect(it[3])
		nav.add_child(b)


func _badge_dot() -> Control:
	var d := Panel.new()
	d.add_theme_stylebox_override("panel", UIKit.box(Color("ff3b30"), 12, Color.WHITE, 3))
	d.size = Vector2(24, 24)
	d.position = Vector2(270, -4)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := d.create_tween().set_loops()
	tw.tween_property(d, "modulate:a", 0.4, 0.5)
	tw.tween_property(d, "modulate:a", 1.0, 0.5)
	return d


func _salon_card(s: Dictionary) -> Control:
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = Vector2(232, 296)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	card.name = s.key
	var img := TextureRect.new()
	img.texture = UIKit.tex("salon_%s.png" % s.key)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(img)
	var t := UIKit.title(s.name, 26 if s.name.length() < 9 else 21, Color.WHITE)
	t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	t.anchor_top = 0.47
	t.anchor_bottom = 0.60
	t.offset_left = 4
	t.offset_right = -4
	card.add_child(t)
	var sub := UIKit.label(s.bot_name, 15, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.anchor_top = 0.59
	sub.anchor_bottom = 0.68
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(sub)
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 6)
	bh.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bh.anchor_top = 0.72
	bh.anchor_bottom = 0.97
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bh)
	bh.add_child(UIKit.icon_rect("coin", 34))
	var bl := UIKit.title(UIKit.fmt(s.bet), 26, UIKit.GOLD)
	bh.add_child(bl)
	var lock := ColorRect.new()
	lock.name = "Lock"
	lock.color = Color(0, 0, 0, 0.55)
	lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock.offset_left = 5
	lock.offset_top = 5
	lock.offset_right = -5
	lock.offset_bottom = -5
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lock)
	var li := UIKit.icon_rect("lock", 64)
	li.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	li.offset_left = -32
	li.offset_right = 32
	li.offset_top = -60
	li.offset_bottom = 4
	lock.add_child(li)
	card.pivot_offset = Vector2(116, 148)
	card.button_down.connect(func(): card.create_tween().tween_property(card, "scale", Vector2(0.96, 0.96), 0.06))
	card.button_up.connect(func(): card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.1))
	card.pressed.connect(_on_salon.bind(s))
	return card


func _refresh() -> void:
	if not is_instance_valid(name_label):
		return
	name_label.text = Profile.player_name
	level_label.text = "Seviye %d" % Profile.level()
	xp_bar.value = Profile.level_progress()
	avatar_view.color = UIKit.AVATAR_COLORS[Profile.avatar % UIKit.AVATAR_COLORS.size()]
	avatar_view.letter = Profile.player_name.left(1).to_upper()
	avatar_view.level = Profile.level()
	avatar_view.queue_redraw()
	(coin_pill.find_child("Amount", true, false) as Label).text = UIKit.fmt(Profile.coins)
	for card in salon_box.get_children():
		var s: Dictionary = SALONS[card.get_index()]
		(card.get_node("Lock") as Control).visible = Profile.coins < int(s.bet)
	_wheel_dot.visible = Profile.can_spin_wheel()
	free_btn.visible = Ads.enabled
	free_btn.disabled = not Ads.is_rewarded_ready()


# ------------------------------------------------------------------ Oyun başlatma
func _set_mode(m: String) -> void:
	if Profile.game_mode == m:
		return
	Profile.game_mode = m
	Profile.save_profile()
	Sfx.play("click")
	_update_mode_tabs()


func _update_mode_tabs() -> void:
	for tb in _mode_btns:
		var on: bool = str(tb.get_meta("mode")) == Profile.game_mode
		var st := "orange" if on else "wood"
		tb.add_theme_stylebox_override("normal", UIKit.btn_style(st))
		tb.add_theme_stylebox_override("hover", UIKit.btn_style(st, 1.1))
		tb.add_theme_stylebox_override("pressed", UIKit.btn_style(st, 0.9, 3))
		tb.add_theme_stylebox_override("focus", UIKit.btn_style(st))
		tb.modulate = Color.WHITE if on else Color(0.85, 0.85, 0.85)


func _start_salon(s: Dictionary, points: int) -> void:
	var bet := int(s.bet)
	if not Profile.spend_coins(bet):
		_no_chips()
		return
	Session.start_offline({
		"bot_level": int(s.bot),
		"points": points,
		"turn_time": 0,
		"bot_speed": Profile.bot_speed,
		"mode": Profile.game_mode,
		"rounds": Profile.rounds_101 if Profile.game_mode == "101" else 0,
	}, bet)
	get_tree().change_scene_to_file("res://scenes/table.tscn")


func _no_chips() -> void:
	Sfx.play("error")
	var v := UIKit.modal(self, "Çip Yetersiz", 520)
	var l := UIKit.label("Bu salona girmek için yeterli çipin yok.\nÇarkı çevir ya da reklam izleyerek bedava çip kazan!",
		21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	if Ads.enabled:
		var ad := UIKit.button("Bedava Çip", "green", 22, Vector2(0, 62), "video")
		ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ad.pressed.connect(func():
			UIKit.close_modal(v)
			_on_free_chips())
		h.add_child(ad)
	var ok := UIKit.button("Tamam", "blue", 22, Vector2(0, 62))
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func(): UIKit.close_modal(v))
	h.add_child(ok)


func _on_quick_play() -> void:
	# Çipinin en az 4 katını karşılayan en yüksek salon; hiçbiri yoksa en düşük
	var pick: Dictionary = SALONS[0]
	for s in SALONS:
		if int(s.bet) * 4 <= Profile.coins:
			pick = s
	if Profile.coins < int(pick.bet):
		_no_chips()
		return
	_start_salon(pick, Profile.game_points)


func _on_salon(s: Dictionary) -> void:
	if Profile.coins < int(s.bet):
		_no_chips()
		return
	var v := UIKit.modal(self, "%s SALONU%s" % [s.name, " • 101" if Profile.game_mode == "101" else ""], 580)
	var info := HBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 10)
	info.add_child(UIKit.label("Masa bahsi:", 22, Color(1, 1, 1, 0.85)))
	info.add_child(UIKit.icon_rect("coin", 32))
	info.add_child(UIKit.title(UIKit.fmt(s.bet), 26, UIKit.GOLD))
	v.add_child(info)
	var prize := UIKit.label("Birinci olursan %s çip kazanırsın! İkinciye bahis iade." % UIKit.fmt(int(s.bet) * 4),
		18, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	prize.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(prize)
	var is101 := Profile.game_mode == "101"
	var pidx := maxi(0, POINT_OPTIONS.find(Profile.game_points))
	if is101:
		pidx = maxi(0, ROUND_OPTIONS.find(Profile.rounds_101))
	var points := UIKit.option(ROUND_NAMES if is101 else POINT_NAMES, pidx)
	v.add_child(UIKit.row("Oyun: %s" % ("101 Okey" if is101 else "Okey"), points))
	var speeds := [0.6, 1.0, 1.8]
	var speed_idx := 1
	for i in speeds.size():
		if is_equal_approx(speeds[i], Profile.bot_speed):
			speed_idx = i
	var speed := UIKit.option(["Yavaş", "Normal", "Hızlı"], speed_idx)
	v.add_child(UIKit.row("Oyun hızı", speed))
	var start := UIKit.button("OYNA", "orange", 30, Vector2(0, 76), "play")
	start.add_theme_constant_override("icon_max_width", 34)
	v.add_child(start)
	start.pressed.connect(func():
		if is101:
			Profile.rounds_101 = ROUND_OPTIONS[points.selected]
		else:
			Profile.game_points = POINT_OPTIONS[points.selected]
		Profile.bot_speed = speeds[speed.selected]
		Profile.save_profile()
		_start_salon(s, Profile.game_points))


# ------------------------------------------------------------------ Çark ve bedava çip
func _on_free_chips() -> void:
	if not Ads.enabled:
		UIKit.toast(self, "Reklamlar bu cihazda kapalı.")
		return
	if not Ads.show_rewarded():
		UIKit.toast(self, "Şu an reklam yok, biraz sonra tekrar dene.")


func _open_wheel() -> void:
	var v := UIKit.modal(self, "GÜNLÜK ÇARK", 500)
	v.add_theme_constant_override("separation", 10)
	var holder := CenterContainer.new()
	v.add_child(holder)
	var wheel := WheelView.new()
	wheel.custom_minimum_size = Vector2(300, 300)
	holder.add_child(wheel)
	var result := UIKit.title("", 20, UIKit.GOLD)
	v.add_child(result)
	# Tek düğme yeri: önce "ÇEVİR!", hak bitince "Reklam izle, tekrar çevir"
	var spin := UIKit.button("ÇEVİR!", "orange", 28, Vector2(0, 68), "wheel")
	spin.add_theme_constant_override("icon_max_width", 36)
	v.add_child(spin)
	var extra := UIKit.button("Reklam İzle, Tekrar Çevir", "green", 21, Vector2(0, 68), "video")
	extra.add_theme_constant_override("icon_max_width", 30)
	v.add_child(extra)
	var show_extra := func():
		# Günlük hak bitti: reklamla ekstra çevirme (reklamlar kapalıysa pasif düğme)
		extra.visible = Ads.enabled
		extra.disabled = not Ads.is_rewarded_ready()
		spin.visible = not Ads.enabled
		spin.disabled = true
		spin.text = "Yarın tekrar gel!"
	var do_spin := func():
		spin.visible = true
		spin.disabled = true
		extra.visible = false
		result.text = ""
		wheel.spin(WheelView.pick_index())
	if Profile.can_spin_wheel():
		result.text = "Bugünkü bedava çevirme hakkın hazır!"
		extra.visible = false
		spin.pressed.connect(func():
			Profile.mark_wheel_spun()
			_refresh()
			do_spin.call())
	else:
		result.text = "Bugünkü bedava hakkını kullandın."
		show_extra.call()
	extra.pressed.connect(func():
		if not Ads.show_rewarded(0, do_spin):
			UIKit.toast(self, "Şu an reklam yok, biraz sonra tekrar dene."))
	wheel.finished.connect(func(k: int):
		var amount: int = WheelView.PRIZES[k]
		Profile.add_coins(amount)
		Sfx.play("win")
		Sfx.vibrate(80)
		result.add_theme_font_size_override("font_size", 28)
		result.text = "+%s ÇİP KAZANDIN!" % UIKit.fmt(amount)
		show_extra.call())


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
	var save := UIKit.button("Kaydet", "green")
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
		["Kazanılan çip", UIKit.fmt(int(st.coins_won))],
	]
	for r in rows:
		grid.add_child(UIKit.label(r[0], 22, Color(1, 1, 1, 0.8)))
		grid.add_child(UIKit.label(r[1], 22, UIKit.GOLD))
	var cc := CenterContainer.new()
	cc.add_child(grid)
	v.add_child(cc)
	var ok := UIKit.button("Kapat", "green")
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
		var priv := UIKit.button("Reklam Gizlilik Seçenekleri", "gray", 20)
		priv.pressed.connect(func(): Ads.open_privacy_options())
		v.add_child(priv)
	var ok := UIKit.button("Kapat", "green")
	ok.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(ok)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if find_child("Modal", false, false):
			find_child("Modal", false, false).queue_free()
		else:
			get_tree().quit()
