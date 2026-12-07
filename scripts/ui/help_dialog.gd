## Oyun kuralları penceresi.
class_name HelpDialog
extends RefCounted

const RULES := """[b]Amaç[/b]
Istakandaki 14 taşı per ve serilere dizip 15. taşı ortaya atarak eli bitirmek.

[b]Taşlar[/b]
4 renk (kırmızı, sarı, mavi, siyah), 1'den 13'e kadar, her taştan 2 adet ve 2 sahte okey: toplam 106 taş.

[b]Gösterge ve Okey[/b]
Ortadaki açık taş göstergedir. Göstergenin aynı renkte bir fazlası [color=#f2c14e]okey[/color]dur (13'ün okeyi 1'dir). Okey her taşın yerine geçer. Sahte okey ise okey taşının yerine kullanılır.

[b]Per ve Seri[/b]
• Seri: aynı renk ardışık en az 3 taş (ör. Mavi 4-5-6). 12-13-1 geçerlidir, 13-1-2 geçersizdir.
• Per: aynı sayı, farklı renk 3 veya 4 taş (ör. Kırmızı 7, Sarı 7, Siyah 7).
• Çift: 7 çift aynı taş ile de el bitirilebilir.

[b]Oynanış[/b]
Dağıtan oyuncu 15 taşla başlar ve bir taş atar. Sıra sağa doğru geçer. Her oyuncu ortadaki desteden veya solundaki oyuncunun attığı son taşı çeker, sonra bir taş atar.

[b]Kontroller[/b]
• Taşları ıstakada sürükleyerek dizebilirsin. "Seri Diz" ve "Çift Diz" otomatik dizer.
• Taş çekmek için desteye veya soldaki taşa dokun ya da ıstakaya sürükle.
• Taş atmak için taşı sağ alttaki yere sürükle, çift dokun veya seçip atma yerine dokun.
• Bitirmek için son taşı ortadaki desteye sürükle ya da "BİTİR!" düğmesine bas.

[b]Puanlama[/b]
Herkes 20 puanla başlar. Eli bitiren dışındaki herkes:
• Normal bitiş: -2
• Okey atarak bitiş: -4
• Çiftten bitiş: -4
• Çiftten okey atarak bitiş: -8
• İlk turda göstergeyi gösteren olursa diğerleri: -1
Bir oyuncunun puanı 0'a düştüğünde oyun biter; en yüksek puanlı oyuncu kazanır.
"""


static func show_rules(parent: Control) -> void:
	var v := UIKit.modal(parent, "Nasıl Oynanır?", 820)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.text = RULES
	rt.custom_minimum_size = Vector2(760, 440)
	rt.add_theme_font_size_override("normal_font_size", 19)
	rt.add_theme_font_size_override("bold_font_size", 21)
	rt.add_theme_color_override("default_color", Color.WHITE)
	v.add_child(rt)
	var close := UIKit.button("Tamam", Color("2f8f57"))
	close.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(close)
