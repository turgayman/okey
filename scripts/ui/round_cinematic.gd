## El / oyun sonu sinematiği: karartma, başlık, kazananın avatarı ve ışınlar, elin taş taş açılması,
## bitiren taşın çakılması, puan düşüşleri, konfeti ve çip yağmuru. Dokununca atlanır.
class_name RoundCinematic
extends Control

signal finished

var data: Dictionary
var _done := false
var _shake_target: Control = null
var _shake_origin := Vector2.ZERO
var _rays: Control = null


## data anahtarları:
##   winner (bool var mı), i_won, title, subtitle, groups (Array[Array[int]]), finish_tile, okey (Vector2i),
##   from_pos (Vector2, ebeveyne göre), avatar_color, avatar_letter, winner_name,
##   floaters: [{pos: Vector2, delta: int}], game_over, rank, reward, shake_target (Control)
static func play(parent: Control, p_data: Dictionary) -> RoundCinematic:
	var c := RoundCinematic.new()
	c.data = p_data
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.z_index = 55
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(c)
	c._run()
	return c


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		finish()


func finish() -> void:
	if _done:
		return
	_done = true
	if _shake_target and is_instance_valid(_shake_target):
		_shake_target.position = _shake_origin
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		finished.emit()
		queue_free())


func _wait(sec: float) -> bool:
	await get_tree().create_timer(sec).timeout
	return not _done and is_inside_tree()


# ------------------------------------------------------------------ Akış
func _run() -> void:
	var W := size.x if size.x > 0 else get_viewport_rect().size.x
	var H := size.y if size.y > 0 else get_viewport_rect().size.y
	_shake_target = data.get("shake_target", null)
	if _shake_target:
		_shake_origin = _shake_target.position
	var has_winner: bool = data.get("winner", false)
	var i_won: bool = data.get("i_won", false)

	# Karartma + kenar gölgesi
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.68, 0.3)
	var vig := TextureRect.new()
	vig.texture = _vignette_tex()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.modulate.a = 0.0
	add_child(vig)
	create_tween().tween_property(vig, "modulate:a", 1.0, 0.4)

	# Başlık
	Sfx.play("whoosh")
	var title := UIKit.title(str(data.get("title", "EL BİTTİ")), 62, UIKit.GOLD)
	title.size = Vector2(W, 80)
	title.position = Vector2(-W, H * 0.06)
	title.pivot_offset = Vector2(W / 2.0, 40)
	add_child(title)
	var tt := create_tween()
	tt.tween_property(title, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(title, "scale", Vector2(1.08, 1.08), 0.12)
	tt.tween_property(title, "scale", Vector2.ONE, 0.15)
	var sub := UIKit.title(str(data.get("subtitle", "")), 30, Color.WHITE)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	sub.size = Vector2(W, 44)
	sub.position = Vector2(0, H * 0.06 + 78)
	sub.modulate.a = 0.0
	add_child(sub)
	create_tween().tween_property(sub, "modulate:a", 1.0, 0.3).set_delay(0.3)

	if not has_winner:
		if not await _wait(1.6):
			return
		finish()
		return

	# Kazananın avatarı: kendi yerinden ortaya uçar; arkasında dönen ışınlar
	var center := Vector2(W / 2.0, H * 0.37)
	_rays = _make_rays()
	_rays.position = center
	_rays.scale = Vector2.ZERO
	add_child(_rays)
	create_tween().tween_property(_rays, "scale", Vector2.ONE, 0.5).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var av := AvatarView.new()
	av.color = data.get("avatar_color", Color.GRAY)
	av.letter = str(data.get("avatar_letter", "?"))
	var ad := 132.0
	av.size = Vector2(ad, ad)
	av.pivot_offset = av.size / 2.0
	var from: Vector2 = data.get("from_pos", center)
	av.position = from - av.size / 2.0
	av.scale = Vector2(0.5, 0.5)
	add_child(av)
	var at := create_tween().set_parallel()
	at.tween_property(av, "position", center - av.size / 2.0, 0.5).set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	at.tween_property(av, "scale", Vector2.ONE, 0.5).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	av.set_active(true)
	var nm := UIKit.title(str(data.get("winner_name", "")), 26, Color.WHITE)
	nm.size = Vector2(400, 36)
	nm.position = center + Vector2(-200, ad / 2.0 + 4)
	nm.modulate.a = 0.0
	add_child(nm)
	create_tween().tween_property(nm, "modulate:a", 1.0, 0.25).set_delay(0.55)

	if not await _wait(0.6):
		return

	# Kazanan el: taşlar avatarın yanından uçup sıraya dizilir, açılarak döner
	var groups: Array = data.get("groups", [])
	var ok: Vector2i = data.get("okey", Vector2i(-1, -1))
	var ts := Vector2(50, 69)
	var gap := 16.0
	var total := 0.0
	for g in groups:
		total += g.size() * (ts.x + 3.0) + gap
	var fin := int(data.get("finish_tile", -1))
	if fin >= 0:
		total += ts.x + 28.0
	var scale_f := minf(1.0, (W - 40.0) / maxf(total, 1.0))
	ts *= scale_f
	gap *= scale_f
	total *= scale_f
	var x := (W - total) / 2.0
	var y := H * 0.62
	var k := 0
	for g in groups:
		for id in g:
			var tv := TileView.new(int(id), false)
			tv.okey = ok
			tv.size = ts
			tv.custom_minimum_size = ts
			tv.pivot_offset = ts / 2.0
			tv.position = center - ts / 2.0
			tv.scale = Vector2(0.3, 0.3)
			tv.modulate.a = 0.0
			add_child(tv)
			var target := Vector2(x, y)
			var d := k * 0.045
			var tw := create_tween()
			tw.tween_interval(d)
			tw.tween_callback(func():
				tv.modulate.a = 1.0
				if k % 2 == 0:
					Sfx.play("tile"))
			tw.set_parallel()
			tw.tween_property(tv, "position", target, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(tv, "scale", Vector2(0.0, 1.0), 0.14).set_delay(0.14)
			tw.chain().tween_callback(func():
				tv.face_up = true
				tv.queue_redraw())
			tw.tween_property(tv, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			x += ts.x + 3.0 * scale_f
			k += 1
		x += gap
	if not await _wait(k * 0.045 + 0.35):
		return

	# Bitiren taş: yukarıdan büyük gelir, masaya çakılır
	if fin >= 0:
		x += 12.0 * scale_f
		var ft := TileView.new(fin, true)
		ft.okey = ok
		ft.size = ts
		ft.custom_minimum_size = ts
		ft.pivot_offset = ts / 2.0
		ft.glow = true
		ft.position = Vector2(x, y - 120)
		ft.scale = Vector2(2.4, 2.4)
		ft.modulate.a = 0.0
		ft.rotation = deg_to_rad(-20)
		add_child(ft)
		var fl := UIKit.label("BİTİREN TAŞ", 15, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		fl.add_theme_font_override("font", UIKit.font_bold)
		fl.size = Vector2(ts.x + 60, 20)
		fl.position = Vector2(x - 30, y + ts.y + 4)
		fl.modulate.a = 0.0
		add_child(fl)
		var st := create_tween().set_parallel()
		st.tween_property(ft, "modulate:a", 1.0, 0.08)
		st.tween_property(ft, "position", Vector2(x, y), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		st.tween_property(ft, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		st.tween_property(ft, "rotation", 0.0, 0.22)
		st.chain().tween_callback(func():
			Sfx.play("slam")
			Sfx.vibrate(60)
			_shake(10.0, 0.35)
			_ring(Vector2(x, y) + ts / 2.0)
			fl.modulate.a = 1.0)
		if not await _wait(0.45):
			return

	# Puan değişimleri oyuncuların üstünde
	for f in data.get("floaters", []):
		_floater(f.pos, int(f.delta))

	if i_won:
		Sfx.play("sparkle")
		_confetti()
		_coin_burst(center)

	if data.get("game_over", false):
		if not await _wait(0.6):
			return
		await _game_over_card()
		if not await _wait(2.0):
			return
	else:
		if not await _wait(1.5):
			return
	finish()


# ------------------------------------------------------------------ Parçalar
func _game_over_card() -> void:
	var W := size.x
	var H := size.y
	var rank := int(data.get("rank", 3))
	var reward := int(data.get("reward", 0))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIKit.panel_style(true))
	add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	card.add_child(h)
	var trophy := UIKit.icon_rect("trophy", 72)
	trophy.modulate = [Color("ffd34d"), Color("dfe6ee"), Color("e0a060"), Color(0.6, 0.6, 0.6)][clampi(rank, 0, 3)]
	h.add_child(trophy)
	var v := VBoxContainer.new()
	h.add_child(v)
	var rt: String = ["BİRİNCİ OLDUN!", "İKİNCİ OLDUN", "ÜÇÜNCÜ OLDUN", "DÖRDÜNCÜ OLDUN"][clampi(rank, 0, 3)]
	v.add_child(UIKit.title(rt, 34, UIKit.GOLD if rank == 0 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	var rl: Label = null
	if reward > 0:
		var rh := HBoxContainer.new()
		rh.add_child(UIKit.icon_rect("coin", 34))
		rl = UIKit.title("+0", 30, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		rh.add_child(rl)
		v.add_child(rh)
	card.reset_size()
	await get_tree().process_frame
	card.pivot_offset = card.size / 2.0
	card.position = Vector2((W - card.size.x) / 2.0, H * 0.80 - card.size.y / 2.0)
	card.scale = Vector2(0.3, 0.3)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	Sfx.play("win" if rank == 0 else "turn")
	if rank == 0 and not data.get("i_won", false):
		_confetti()
	if rl:
		Sfx.play("coins")
		var ct := create_tween()
		ct.tween_method(func(v2: float): rl.text = "+" + UIKit.fmt(int(v2)), 0.0, float(reward), 1.0).set_delay(0.3)


func _floater(pos: Vector2, delta: int) -> void:
	if delta == 0:
		return
	var bad := delta > 0 if bool(data.get("low_good", false)) else delta < 0
	var l := UIKit.title("%+d" % delta, 40, Color("ff5a4a") if bad else UIKit.GOLD)
	l.size = Vector2(160, 50)
	l.position = pos - Vector2(80, 25)
	l.pivot_offset = Vector2(80, 25)
	l.scale = Vector2(0.4, 0.4)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2(1.2, 1.2), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_property(l, "position:y", l.position.y - 50, 1.0).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)


func _shake(strength: float, dur: float) -> void:
	if _shake_target == null or not is_instance_valid(_shake_target):
		return
	var tw := create_tween()
	var steps := 8
	for i in steps:
		var f := strength * (1.0 - float(i) / steps)
		tw.tween_property(_shake_target, "position",
			_shake_origin + Vector2(randf_range(-f, f), randf_range(-f, f)), dur / steps)
	tw.tween_property(_shake_target, "position", _shake_origin, 0.05)


func _ring(at: Vector2) -> void:
	var r := _RingFx.new()
	r.position = at
	add_child(r)


func _make_rays() -> Control:
	var r := _RaysFx.new()
	return r


func _confetti() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(size.x / 2.0, -20)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x / 2.0, 10)
	p.amount = 160
	p.lifetime = 3.2
	p.one_shot = true
	p.explosiveness = 0.55
	p.direction = Vector2(0, 1)
	p.spread = 25.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 260)
	p.damping_min = 20.0
	p.damping_max = 60.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 7.0
	p.scale_amount_max = 13.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray([Color("ffd34d"), Color("e8463a"), Color("2c8fe0"), Color("3fb85a"), Color("e0479c")])
	p.color_initial_ramp = g
	add_child(p)
	p.emitting = true


func _coin_burst(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.texture = UIKit.tex("ic_coin.png")
	p.position = at
	p.amount = 26
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 380.0
	p.initial_velocity_max = 720.0
	p.gravity = Vector2(0, 1100)
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	p.scale_amount_min = 0.22
	p.scale_amount_max = 0.38
	add_child(p)
	p.emitting = true
	Sfx.play("coins")


static func _vignette_tex() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.15), Color(0, 0, 0, 0.75)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.05, 1.05)
	t.width = 256
	t.height = 256
	return t


# ------------------------------------------------------------------ Efekt düğümleri
## Kazananın arkasında yavaşça dönen altın ışınlar ve parıltı
class _RaysFx extends Control:
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var r := 330.0
		var n := 14
		for i in n:
			var a0 := t * 0.35 + TAU * i / n
			var a1 := a0 + TAU / n * 0.45
			var pts := PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * r, Vector2(cos(a1), sin(a1)) * r])
			var cols := PackedColorArray([Color(1, 0.86, 0.35, 0.55), Color(1, 0.8, 0.2, 0.0), Color(1, 0.8, 0.2, 0.0)])
			draw_polygon(pts, cols)
		var pulse := 0.5 + 0.5 * sin(t * 3.0)
		for k in 6:
			draw_circle(Vector2.ZERO, 110.0 - k * 12.0, Color(1, 0.85, 0.3, 0.05 + 0.03 * pulse))


## Bitiren taş çakıldığında genişleyen halka
class _RingFx extends Node2D:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if t > 0.5:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := t / 0.5
		draw_arc(Vector2.ZERO, 20.0 + 110.0 * k, 0, TAU, 48, Color(1, 0.85, 0.3, 1.0 - k), 8.0 * (1.0 - k) + 1.0, true)
