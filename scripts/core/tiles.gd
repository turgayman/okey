## Okey taş yardımcıları.
## 106 taş: 4 renk x 13 sayı x 2 kopya (id 0..103) + 2 sahte okey (id 104, 105).
class_name Tiles
extends RefCounted

enum { RED = 0, YELLOW = 1, BLUE = 2, BLACK = 3, FAKE = 4 }

const TOTAL := 106
const FAKE_A := 104
const FAKE_B := 105
const COLOR_NAMES := ["Kırmızı", "Sarı", "Mavi", "Siyah", "Sahte Okey"]
const COLOR_VALUES := [
	Color(0.84, 0.13, 0.13),
	Color(0.93, 0.62, 0.02),
	Color(0.10, 0.38, 0.82),
	Color(0.10, 0.10, 0.12),
	Color(0.15, 0.55, 0.25),
]


static func color_of(id: int) -> int:
	if id >= FAKE_A:
		return FAKE
	return (id % 52) / 13


static func number_of(id: int) -> int:
	if id >= FAKE_A:
		return 0
	return (id % 13) + 1


static func is_fake(id: int) -> bool:
	return id >= FAKE_A


## Göstergeye göre okey taşının (renk, sayı) değeri. 13'ün okeyi 1'dir.
static func okey_from_indicator(indicator_id: int) -> Vector2i:
	return Vector2i(color_of(indicator_id), number_of(indicator_id) % 13 + 1)


## Gerçek okey (joker) taşı mı?
static func is_wild(id: int, okey: Vector2i) -> bool:
	return id < FAKE_A and color_of(id) == okey.x and number_of(id) == okey.y


## Taşın oyundaki değeri (sahte okey, okeyin değerini alır).
static func effective(id: int, okey: Vector2i) -> Vector2i:
	if id >= FAKE_A:
		return okey
	return Vector2i(color_of(id), number_of(id))


## Renk/sayı anahtarı 0..51
static func key_of(c: int, n: int) -> int:
	return c * 13 + (n - 1)


static func tile_name(id: int) -> String:
	if is_fake(id):
		return "Sahte Okey"
	return "%s %d" % [COLOR_NAMES[color_of(id)], number_of(id)]


static func new_shuffled_deck(rng: RandomNumberGenerator) -> Array[int]:
	var deck: Array[int] = []
	for i in TOTAL:
		deck.append(i)
	# Fisher-Yates
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := deck[i]
		deck[i] = deck[j]
		deck[j] = t
	return deck
