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
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
