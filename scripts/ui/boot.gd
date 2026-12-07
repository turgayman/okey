## Açılış: --server parametresiyle adanmış sunucu olarak, aksi halde ana menü.
extends Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	args.append_array(OS.get_cmdline_args())
	var server := DisplayServer.get_name() == "headless" and OS.has_feature("dedicated_server")
	var port := Net.DEFAULT_PORT
	for a in args:
		if a == "--server":
			server = true
		elif a.begins_with("--port="):
			port = int(a.get_slice("=", 1))
	if OS.has_environment("OKEY_PORT"):
		port = int(OS.get_environment("OKEY_PORT"))
	if server:
		var err := Net.start_dedicated(port)
		if err != OK:
			printerr("[Okey] Sunucu başlatılamadı: ", error_string(err))
			get_tree().quit(1)
		return
	# Mobilde gerçek tam ekran (durum çubuğu ve gezinme çubuğu gizli).
	# Android 15+ uygulamaları kenardan kenara çizdiği için bu olmadan sistem çubukları arayüzün üstüne biner.
	if OS.get_name() == "Android" or OS.get_name() == "iOS":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
