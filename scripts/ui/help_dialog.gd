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


const RULES_101 := """[b]101 Okey'de amaç[/b]
Elini en az [color=#f2c14e]101 puanlık[/color] per ve serilerle açmak, sonra taşlarını masaya indirip işleyerek elindeki son taşı atmak. Oyun belirli sayıda el sürer; [b]en düşük puanlı oyuncu kazanır[/b] (puan cezadır).

[b]Dağıtım[/b]
Herkese 21 taş, dağıtana 22 taş verilir. Gösterge ve okey normal okeydeki gibidir.

[b]El açmak[/b]
• Istakanda dizdiğin geçerli per ve serilerin taş değerleri toplamı en az 101 olmalı (okey, yerine geçtiği taşın değerini alır).
• Seride 1 yalnızca başta olur (1-2-3). [b]12-13-1 geçersizdir[/b].
• Ya da en az [b]5 çift[/b] ile çiftten açabilirsin.
• Açarken elinde atmak için en az bir taş kalmalı.
• Grupları aralarında boşluk bırakarak diz; sayaç "Per: 87 / 101" gibi gösterir. 101'e ulaşınca "EL AÇ" düğmesi çıkar. "Seri Diz" en yüksek puanlı dizilimi yapar.

[b]Açtıktan sonra[/b]
• Yeni per/seri indirebilir (çiftten açan yalnızca çift indirir).
• Masadaki herhangi bir pere taş [b]işleyebilirsin[/b]: taşı pere sürükle ya da taşı seçip pere dokun.
• Perdeki okeyin yerine o taşın kendisini koyarsan okeyi alırsın.

[b]Cezalar (+101)[/b]
• Soldan aldığın taşı aynı el kullanmazsan (açmaz ya da işlemezsen).
• Masadaki bir pere işlenebilecek (işlek) taşı atarsan.
Oyun seni uyarmaz; dikkat etmek sana kalmış!

[b]El sonu puanları[/b]
• Bitiren: -101 (okey atarak bitirirse -202; aynı el açıp bitirirse, yani elden bitirirse bir kat daha).
• Elini açamayan: +202 (bitiriş katlıysa o da katlanır).
• Elini açan: elinde kalan taşların toplamı (okey elde kalırsa 101). Çiftten açanın cezası iki katıdır.
• Deste biterse kimse bitirmemiş sayılır: açanlar elindeki taşları, açamayanlar 202 yazar.
"""


static func show_rules(parent: Control) -> void:
	var v := UIKit.modal(parent, "Nasıl Oynanır?", 820)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	v.add_child(tabs)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.text = RULES_101 if Profile.game_mode == "101" else RULES
	for m in [["Okey", RULES], ["101 Okey", RULES_101]]:
		var tb := UIKit.button(m[0], "wood", 20, Vector2(180, 50))
		tb.pressed.connect(func():
			rt.text = m[1]
			rt.scroll_to_line(0))
		tabs.add_child(tb)
	rt.custom_minimum_size = Vector2(760, 440)
	rt.add_theme_font_size_override("normal_font_size", 19)
	rt.add_theme_font_size_override("bold_font_size", 21)
	rt.add_theme_color_override("default_color", Color.WHITE)
	v.add_child(rt)
	var close := UIKit.button("Tamam", Color("2f8f57"))
	close.pressed.connect(func(): UIKit.close_modal(v))
	v.add_child(close)
