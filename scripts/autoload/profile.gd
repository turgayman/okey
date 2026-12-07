## Oyuncu profili, ayarlar, çip ve istatistikler (autoload "Profile").
extends Node

signal coins_changed(coins: int)
signal changed

const SAVE_PATH := "user://profile.cfg"
const START_COINS := 5000
const DAILY_BONUS := 1000
const REWARDED_BONUS := 750

var player_name := ""
var avatar := 0
var coins := START_COINS
var sound := true
var vibration := true
var highlight_okey := true
var auto_finish_hint := true
var server_url := "ws://127.0.0.1:9080"
var bot_level := 1
var bot_speed := 1.0
var last_daily_day := -1
var stats := {
	"games": 0, "games_won": 0, "rounds": 0, "rounds_won": 0,
	"okey_finishes": 0, "pairs_finishes": 0, "online_games": 0, "coins_won": 0,
}


func _ready() -> void:
	load_profile()


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		player_name = "Oyuncu%d" % (randi() % 9000 + 1000)
		save_profile()
		return
	player_name = cfg.get_value("p", "name", "Oyuncu")
	avatar = cfg.get_value("p", "avatar", 0)
	coins = cfg.get_value("p", "coins", START_COINS)
	sound = cfg.get_value("s", "sound", true)
	vibration = cfg.get_value("s", "vibration", true)
	highlight_okey = cfg.get_value("s", "highlight_okey", true)
	auto_finish_hint = cfg.get_value("s", "auto_finish_hint", true)
	server_url = cfg.get_value("s", "server_url", server_url)
	bot_level = cfg.get_value("s", "bot_level", 1)
	bot_speed = cfg.get_value("s", "bot_speed", 1.0)
	last_daily_day = cfg.get_value("p", "last_daily_day", -1)
	var st: Dictionary = cfg.get_value("p", "stats", {})
	for k in st:
		stats[k] = st[k]


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("p", "name", player_name)
	cfg.set_value("p", "avatar", avatar)
	cfg.set_value("p", "coins", coins)
	cfg.set_value("p", "last_daily_day", last_daily_day)
	cfg.set_value("p", "stats", stats)
	cfg.set_value("s", "sound", sound)
	cfg.set_value("s", "vibration", vibration)
	cfg.set_value("s", "highlight_okey", highlight_okey)
	cfg.set_value("s", "auto_finish_hint", auto_finish_hint)
	cfg.set_value("s", "server_url", server_url)
	cfg.set_value("s", "bot_level", bot_level)
	cfg.set_value("s", "bot_speed", bot_speed)
	cfg.save(SAVE_PATH)
	changed.emit()


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	save_profile()
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	add_coins(-amount)
	return true


func _today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


func can_claim_daily() -> bool:
	return last_daily_day != _today()


func claim_daily() -> int:
	if not can_claim_daily():
		return 0
	last_daily_day = _today()
	add_coins(DAILY_BONUS)
	return DAILY_BONUS


func add_stat(key: String, amount: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + amount
