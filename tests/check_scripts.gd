## Tüm proje betiklerini yükleyip ayrıştırma hatası var mı kontrol eder.
extends Node

func _ready() -> void:
	var bad := 0
	for dir in ["res://scripts/core", "res://scripts/net", "res://scripts/ui", "res://scripts/autoload"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s = load(dir + "/" + f)
				if s == null or not s.can_instantiate():
					printerr("BAD: ", dir + "/" + f)
					bad += 1
	for sc in ["boot", "main_menu", "table", "online_lobby"]:
		var p = load("res://scenes/%s.tscn" % sc)
		if p == null:
			bad += 1
			printerr("BAD SCENE ", sc)
	print("bad=", bad)
	get_tree().quit(bad)
