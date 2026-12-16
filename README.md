# Okey Salonu

Godot Engine **4.7** ile yazılmış; **çevrimdışı (bilgisayara karşı)**, **online (sunucu üzerinden)** ve
**yerel ağda (LAN)** oynanabilen, **AdMob reklamlı** tam teşekküllü bir Okey oyunu.

> **Yayın rehberi:** APK kurulumu, online sunucu, AdMob ve Google Play adımları için
> [docs/REHBER.md](docs/REHBER.md) dosyasına bakın.

## Özellikler

- **Tam Okey kuralları:** 106 taş, gösterge/okey, sahte okey, per (grup), seri (12-13-1 dahil), çiftten bitirme,
  okey atarak bitirme, gösterge gösterme, deste bitince beraberlik.
- **101 Okey modu:** ana menüden Okey / 101 seçimi. 21/22 taş, 101 puanla ya da 5 çiftle el açma, per indirme,
  masadaki perlere taş işleme (perdeki okeyi alma), yandan alınan taşı kullanmama ve işlek taş atma cezası (+101),
  bitiren -101 (okeyle / elden katlanır), açamayan +202, belirli el sayısı (3/5/7/9), en düşük puan kazanır.
  101 botları, online/LAN masalarda da çalışır.
- **Klasik 20 puan sistemi:** normal bitiş -2, okeyle -4, çiftten -4, çiftten okeyle -8, gösterge -1.
- **Yapay zekâ:** Kolay / Orta / Zor botlar (en iyi per dizilimi arama, çift stratejisi, sağdaki oyuncuya taş
  vermeme, atılan taşları takip).
- **Online:** WebSocket tabanlı yetkili (authoritative) sunucu, masa listesi, hızlı oyun (eşleştirme),
  şifreli masa, masa sohbeti, boş koltuklara bot, kopan oyuncunun yerine bot, oyun sırasında bot koltuğuna katılma,
  hamle süresi ve süre dolunca otomatik oynama. Hileye karşı: diğer oyuncuların taşları istemciye hiç gönderilmez.
- **Yerel ağ (LAN):** Bir oyuncu "Masa Kur" der, diğerleri aynı Wi-Fi'da otomatik bulur (UDP yayını) veya IP ile bağlanır.
- **Istaka:** 2 sıra x 15 yuva, sürükle-bırak, "Seri Diz" / "Çift Diz" otomatik dizme, okey işareti,
  bitirme ipucu ("BİTİR!" düğmesi), çift dokunarak taş atma.
- **AdMob:** Ana menüde banner, oyun sonunda geçiş (interstitial) reklamı (sıklık sınırlı),
  ödüllü reklamla çip kazanma, GDPR/UMP onay formu.
- **Lobi:** HEMEN OYNA, bahis seviyelerine göre 5 salon (Acemi → VIP), günlük şans çarkı, seviye/XP.
- **Profil ve ekonomi:** İsim/avatar, çip, masa bahsi, istatistikler.
- Prosedürel ses efektleri, titreşim, Android geri tuşu desteği, yatay ekran.

## Klasör yapısı

```
project.godot            Proje ayarları (giriş sahnesi: scenes/boot.tscn)
scenes/                  boot, main_menu, online_lobby, table sahneleri
scripts/core/            Saf oyun mantığı (ağdan bağımsız)
  tiles.gd               Taş tanımları (id 0..105)
  okey_rules.gd          Bitirme kontrolü, en iyi dizilim, çiftler
  okey_game.gd           El/maç durumu, hamleler, puanlama
  bot_ai.gd              Bilgisayar oyuncusu
  room.gd                Masa: koltuklar, botlar, zamanlayıcılar, mesaj protokolü
scripts/net/             net.gd (autoload Net), lobby.gd (sunucu lobisi), lan_discovery.gd
scripts/autoload/        profile.gd, sfx.gd, ads.gd (AdMob), session.gd (istemci oturumu)
scripts/ui/              Arayüz: masa, ıstaka, taş çizimi, menüler
addons/admob/            Poing Studios Godot AdMob eklentisi v5.1.0 (MIT) + Android ikilileri
server/                  Dockerfile, systemd servisi, Caddy (wss) örneği, başlatma betiği
tests/                   Kural testleri, bot simülasyonu, uçtan uca istemci testi
assets/                  Yazı tipleri (Inter, OFL), arayüz görselleri, uygulama ikonu
tools/generate_assets.py Arayüz görsellerini üreten betik (Python + Pillow + NumPy)
docs/                    Yayın rehberi, gizlilik politikası, mağaza görselleri
```

Çevrimdışı oyun da online oyunla **aynı `Room` sınıfını ve aynı mesaj protokolünü** kullanır; tek fark
mesajların ağ yerine doğrudan iletilmesidir. Bu sayede iki mod birbirinden ayrışmaz.

## Çalıştırma

1. Godot 4.7'yi indirin: https://godotengine.org/download
2. Projeyi Godot'ta açın (`project.godot`). İlk açılışta içe aktarma yapılır.
3. F5 ile oynayın. Editörde reklamlar eklentinin sahte (mock) reklamlarıyla gösterilir.

## Online sunucu

Sunucu aynı proje ile çalışır, ayrı bir kod tabanı yoktur.

En kolayı (Ubuntu VPS, Docker'ı da kendisi kurar):

Depo gizli olduğundan yalnızca okuma izinli (Contents: Read-only) bir GitHub erişim anahtarı gerekir
(ayrıntı: docs/REHBER.md, 2.3). Anahtar diske yazılmaz.

```bash
read -s OKEY_TOKEN; export OKEY_TOKEN
# ws://SUNUCU_IP:9080
curl -fsSL -H "Authorization: token $OKEY_TOKEN" https://raw.githubusercontent.com/turgayman/okey/ccr-bfe2673d-3m5omh/server/install.sh | sudo -E bash
# wss://oyun.alanadiniz.com (otomatik SSL, Caddy)
curl -fsSL -H "Authorization: token $OKEY_TOKEN" https://raw.githubusercontent.com/turgayman/okey/ccr-bfe2673d-3m5omh/server/install.sh | sudo -E bash -s -- oyun.alanadiniz.com
```

Elle:

```bash
# Doğrudan
godot --headless --path . -- --server --port=9080
# veya
GODOT=/yol/godot server/run_server.sh 9080

# Docker
docker build -f server/Dockerfile -t okey-server .
docker run -d -p 9080:9080 --restart=always --name okey okey-server
```

Editörden **Proje > Dışa Aktar > "Sunucu (Linux)"** ön ayarıyla tek dosyalık bir sunucu da üretebilirsiniz;
bu dosya çalıştırıldığında otomatik olarak sunucu modunda açılır.

- Oyunda **Ayarlar > Sunucu** veya **Online Oyna** ekranında adresi girin: `ws://SUNUCU_IP:9080`
- Mağaza sürümü için TLS önerilir: `server/Caddyfile` örneğiyle Caddy'yi önüne koyup `wss://alanadiniz.com`
  kullanın. Varsayılan adresi `scripts/autoload/profile.gd` içindeki `server_url` değişkeninden değiştirin.
- Güvenlik duvarında 9080/TCP portunu açın.

## Android derleme ve AdMob

1. Godot'ta **Editör > Dışa Aktarma Şablonlarını Yönet** ile 4.7 şablonlarını kurun.
2. **Proje > Android Derleme Şablonunu Yükle** (AdMob eklentisi Gradle derlemesi gerektirir; ön ayarda
   `Use Gradle Build` açıktır).
3. Editör Ayarları'nda Android SDK / Java yollarını ve keystore'u ayarlayın.
4. AdMob uygulama kimliği: **Proje Ayarları > Genel > Admob > General > Android > App Id**
   (varsayılan olarak Google'ın test kimliği yazılıdır).
5. Reklam birimi kimlikleri: `scripts/autoload/ads.gd` içindeki `PROD_IDS` değerlerini kendi
   kimliklerinizle değiştirin ve `USE_TEST_ADS = false` yapın.
6. **Proje > Dışa Aktar > Android** ile APK/AAB üretin. Paket adı: `com.okeysalonu.game` (değiştirin).

AdMob Android ikilileri `addons/admob/android/bin` altında depoya dahildir. iOS ikilileri boyutu nedeniyle
dahil edilmemiştir; editörde **Proje > Araçlar > AdMob Manager > iOS > Download & Install** ile indirilir.
Eklenti sürümünü güncellerseniz ikilileri de aynı menüden yeniden indirin.

> Not: Test reklam kimlikleriyle yayına çıkmayın; gerçek kimliklerle kendi reklamlarınıza tıklamayın.

## Testler

```bash
GODOT=/yol/godot tests/run_tests.sh                       # kural testleri + Okey ve 101 bot simülasyonları
godot --headless --path . res://tests/auto_client.tscn -- --offline --mode=101   # 101 çevrimdışı uçtan uca
godot --headless --path . res://tests/auto_client.tscn -- --offline              # çevrimdışı uçtan uca
godot --headless --path . res://tests/auto_client.tscn -- --url=ws://127.0.0.1:9080   # online uçtan uca
godot --headless --path . res://tests/auto_client.tscn -- --host                  # LAN ev sahibi
```

## Mesaj protokolü (özet)

İstemci → sunucu: `hello, list, create, join, quick, leave_room, start, draw, take, discard, finish,
indicator, chat, ready_next, sync` ve 101 için `open, lay, add`

Sunucu → istemci: `welcome, rooms, joined, room, state, round_end, chat, error, toast, left_room, penalty`

`state` mesajı yalnızca o oyuncunun kendi elini, diğerlerinin taş sayılarını ve atılan taşları içerir.

## Lisans

Oyun kodu bu deponun sahibine aittir. `addons/admob` Poing Studios tarafından MIT lisansıyla dağıtılır
(`addons/admob/LICENSE`).
