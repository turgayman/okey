## Ses efektleri (autoload "Sfx").
## Taş sesleri assets/sfx/ altındaki kayıtlardır (tools/generate_sfx.py ile üretilir); her çalışta
## varyasyonlardan biri rastgele seçilir ve perdesi hafifçe değiştirilir. Diğerleri prosedürel üretilir.
extends Node

const RATE := 22050

const SFX_DIR := "res://assets/sfx/"
## ad -> [dosya öneki, varyasyon sayısı, ses (dB), perde sapması]
const SAMPLED := {
	"tile": ["place", 5, -3.0, 0.06],
	"discard": ["discard", 5, 0.0, 0.05],
	"draw": ["draw", 3, -2.0, 0.05],
	"click": ["click", 2, -8.0, 0.04],
	"shuffle": ["shuffle", 1, -3.0, 0.03],
	"whoosh": ["whoosh", 1, -4.0, 0.03],
	"slam": ["slam", 1, 0.0, 0.03],
	"sparkle": ["sparkle", 1, -6.0, 0.02],
	"coins": ["coins", 1, -6.0, 0.03],
	"laugh": ["laugh", 3, -2.0, 0.07],
	"womp": ["womp", 1, -3.0, 0.02],
}

var _streams := {}
var _variants := {}  # ad -> Array[AudioStream]
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for key in SAMPLED:
		var spec: Array = SAMPLED[key]
		var list: Array[AudioStream] = []
		for i in int(spec[1]):
			var path := "%s%s_%d.wav" % [SFX_DIR, spec[0], i + 1]
			if ResourceLoader.exists(path):
				list.append(load(path))
		if not list.is_empty():
			_variants[key] = list
	_streams["turn"] = _make_tone([880.0], 0.12, 0.25)
	_streams["error"] = _make_tone([220.0, 180.0], 0.12, 0.3)
	_streams["win"] = _make_tone([523.25, 659.25, 783.99, 1046.5], 0.14, 0.35)
	_streams["lose"] = _make_tone([392.0, 330.0, 262.0], 0.18, 0.3)
	_streams["coin"] = _make_tone([1318.5, 1760.0], 0.07, 0.25)
	_streams["chat"] = _make_tone([1046.5], 0.06, 0.15)
	_streams["tick"] = _make_click(0.025, 2600.0, 0.3)


## variant: belirli bir kaydı çalmak için (ör. farklı kahkahaları üst üste bindirmek); -1 = rastgele
func play(sound_name: String, variant: int = -1) -> void:
	if not Profile.sound or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	if _variants.has(sound_name):
		var list: Array = _variants[sound_name]
		var spec: Array = SAMPLED[sound_name]
		p.stream = list[variant % list.size()] if variant >= 0 else list[randi() % list.size()]
		p.volume_db = float(spec[2]) + randf_range(-1.5, 0.5)
		p.pitch_scale = 1.0 + randf_range(-float(spec[3]), float(spec[3]))
	elif _streams.has(sound_name):
		p.stream = _streams[sound_name]
		p.volume_db = 0.0
		p.pitch_scale = 1.0
	else:
		return
	p.play()


func vibrate(ms: int = 30) -> void:
	if Profile.vibration and (OS.get_name() == "Android" or OS.get_name() == "iOS"):
		Input.vibrate_handheld(ms)


func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


## Taş "tık" sesi: filtrelenmiş gürültü + kısa rezonans
func _make_click(length: float, freq: float, vol: float) -> AudioStreamWAV:
	var n := int(RATE * length)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 60.0)
		var noise := randf() * 2.0 - 1.0
		lp = lp * 0.6 + noise * 0.4
		s[i] = (lp * 0.6 + sin(TAU * freq * t) * 0.4) * env * vol
	return _to_wav(s)


func _make_tone(freqs: Array, note_len: float, vol: float) -> AudioStreamWAV:
	var per := int(RATE * note_len)
	var s := PackedFloat32Array()
	s.resize(per * freqs.size())
	for k in freqs.size():
		var f: float = freqs[k]
		for i in per:
			var t := float(i) / RATE
			var env := minf(1.0, t * 200.0) * exp(-t * 8.0)
			s[k * per + i] = (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * env * vol
	return _to_wav(s)
