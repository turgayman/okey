# Okey Salonu: Adım Adım Yayın Rehberi

Bu rehber, oyunu **telefonda denemekten** **Google Play'de yayınlamaya** kadar her adımı sırayla anlatır.
Her bölümün sonunda **"Bana göndermen gerekenler"** kutusu var. Onları ilettiğinde koddaki ilgili
ayarları ben değiştirip yeni sürümü derlerim.

| Bölüm | Konu | Kim yapar | Süre |
|---|---|---|---|
| 1 | Test APK'sını telefona kurmak | Sen | 5 dk |
| 2 | Online sunucuyu kurmak | Sen (komutlar hazır) + ben | 30-60 dk |
| 3 | AdMob hesabı ve reklam kimlikleri | Sen | 30 dk (onay 1-2 gün) |
| 4 | Google Play Console hesabı | Sen | 1 saat (kimlik onayı 1-3 gün) |
| 5 | Mağaza sayfası, testler ve yayın | Birlikte | 2-3 hafta (zorunlu test süresi) |

---

## 1. Test APK'sını telefona kurmak

1. `OkeySalonu-v1.1.11-test.apk` dosyasını telefonuna indir. Bilgisayara indirdiysen USB kablosuyla,
   Google Drive ile ya da kendine WhatsApp/Telegram'dan göndererek telefona atabilirsin.
2. Telefonda dosyaya dokun.
3. **"Bilinmeyen uygulamaları yükle"** uyarısı çıkarsa **Ayarlar**'a dokun ve dosyayı açtığın uygulama
   (Dosyalarım, Chrome, Drive vb.) için **"Bu kaynaktan izin ver"** seçeneğini aç. Sonra geri dön.
4. **Yükle**'ye dokun. **Play Protect** "tanınmayan uygulama" uyarısı verebilir: bu, uygulama henüz
   mağazada olmadığı için normaldir. **"Ayrıntılar" → "Yine de yükle"** de.
5. Oyunu aç.

**Bu test sürümünde neler var:**
- **Bilgisayara karşı oyun** tam çalışır: salonlar, HEMEN OYNA, günlük çark, seviye ve XP.
- **İki oyun türü**: ana menünün üstündeki **OKEY / 101 OKEY** düğmesiyle seçilir. Salonlar, HEMEN OYNA ve
  online hızlı oyun seçili türü açar. 101 kuralları *Kurallar* ekranında "101 Okey" sekmesinde.
- **Yerel ağ (LAN)**: aynı Wi-Fi'daki iki telefon. Birinde *Yerel Ağ → Masa Kur*, diğerinde *Yerel Ağ* ekranında
  masa otomatik görünür.
- **Reklamlar**: Google'ın **test reklamları** gösterilir ("Test Ad" yazar). Bunlara tıklamak güvenlidir.
  Bedava çip ve çarkta ekstra çevirme reklam izleyince çalışır.
- **Online**: sunucu henüz kurulmadığı için bağlanmaz. 2. bölümden sonra çalışacak.

> Bu APK, yalnızca deneme için geçici bir anahtarla imzalandı. Mağazaya **bu dosya yüklenmez**.
> Mağaza için 4.3'teki gerçek yükleme anahtarıyla **AAB** dosyası üreteceğiz.

**Bana göndermen gerekenler:** Beğenmediğin, takıldığın ya da hatalı gördüğün her şey.
Mümkünse ekran görüntüsüyle ve telefon modelinle birlikte.

---

## 2. Online sunucuyu kurmak

Online oyunda oyuncular aynı **sunucuya** bağlanır. Sunucu, masaları yöneten, taşları dağıtan ve
hile yapılmasını engelleyen programdır. Bu programı internette 7/24 açık duran bir bilgisayarda,
yani bir **VPS**'te (sanal sunucu) çalıştıracağız. Sunucu programı bu projenin içinde hazır; senin
yapacağın tek şey bir VPS kiralayıp birkaç komut yapıştırmak.

### 2.1 VPS kirala

Önerilen en düşük özellik: **2 vCPU, 2-4 GB RAM, Ubuntu 24.04**. Yüzlerce eş zamanlı oyuncuya yeter.

| Sağlayıcı | Örnek paket | Yaklaşık aylık |
|---|---|---|
| Hetzner Cloud | CX22 (Almanya/Finlandiya) | ~4-5 € |
| DigitalOcean | Basic Droplet 2 GB (Frankfurt) | ~12 $ |
| Türk sağlayıcılar (Natro, Turhost, Güzel Hosting vb.) | Ubuntu VPS | değişken |

Türkiye'deki oyuncular için Frankfurt veya İstanbul lokasyonu gecikmeyi düşük tutar.

Kiralarken:
- İşletim sistemi olarak **Ubuntu 24.04**'ü seç.
- Giriş yöntemi olarak **şifre (root password)** seçebilirsin. SSH anahtarı daha güvenlidir ama şart değil.
- Kurulum bitince sağlayıcı sana bir **IP adresi** verir (ör. `91.98.12.34`). Onu not al.

### 2.2 Sunucuya bağlan

- **Windows 10/11:** Başlat menüsünde "PowerShell" ara ve aç.
- **Mac:** "Terminal" uygulamasını aç.

Şunu yaz (IP'yi kendi IP'nle değiştir):

```bash
ssh root@91.98.12.34
```

İlk seferde "Are you sure you want to continue connecting" sorusuna `yes` yaz, sonra şifreni gir.
Şifre yazarken ekranda bir şey görünmez; bu normal.

### 2.3 Sunucuyu kur

Oyunun deposu **gizli** (private) olduğu için sunucunun kodu indirebilmesi için GitHub'dan
yalnızca okuma izinli bir **erişim anahtarı (token)** alman gerekir.

**a) Anahtarı oluştur (bir kerelik):**

1. github.com'a gir → sağ üstte profil resmin → **Settings**.
2. Sol menünün en altında **Developer settings** → **Personal access tokens** → **Fine-grained tokens** → **Generate new token**.
3. **Token name:** `okey-sunucu`. **Expiration:** istediğin süre (ör. 1 yıl).
4. **Repository access:** **Only select repositories** → `turgayman/okey`.
5. **Permissions → Repository permissions → Contents:** **Read-only**. Başka izin verme.
6. **Generate token**'a bas ve çıkan anahtarı (`github_pat_...`) kopyala. Sayfayı kapatınca bir daha göremezsin.

Bu anahtarı kimseyle paylaşma, sohbete de yapıştırma; yalnızca kendi sunucunda kullanacaksın.

**b) Sunucuda çalıştır:** Önce şu satırı yaz, Enter'a bas, sonra anahtarı yapıştırıp tekrar Enter'a bas
(yapıştırırken ekranda bir şey görünmez, bu normal):

```bash
read -s OKEY_TOKEN; export OKEY_TOKEN
```

Ardından kurulum satırını yapıştır ve Enter'a bas. PowerShell'de yapıştırmak için sağ tık yeterli.

```bash
curl -fsSL -H "Authorization: token $OKEY_TOKEN" https://raw.githubusercontent.com/turgayman/okey/ccr-bfe2673d-3m5omh/server/install.sh | sudo -E bash
```

Anahtar sunucunun diskine yazılmaz; yalnızca indirme sırasında kullanılır. Bu yüzden güncellerken de
aynı iki adımı tekrarlarsın.

Bu tek satır şunları kendisi yapar: oyun kodunu indirir, Docker'ı kurar, sunucuyu derler ve başlatır.
İlk seferde 3-5 dakika sürebilir. Sonunda şöyle bir çıktı görürsün:

```
 Oyunda Ayarlar > Sunucu alanına şunu yazın:
   ws://91.98.12.34:9080
```

Sunucu artık 7/24 çalışır, VPS yeniden başlasa bile kendiliğinden açılır.

### 2.4 Telefondan dene

Oyunda **sağ üstteki dişli → Sunucu** alanına `ws://91.98.12.34:9080` yaz. Ana menüde **Online**'a dokun.
İki telefonla aynı masaya oturabilirsin. Boş koltuklara bot oturur.

### 2.5 Alan adı ve şifreli bağlantı (mağaza sürümü için önerilir)

IP adresiyle de çalışır, ancak mağaza sürümünde şifreli bağlantı (`wss://`) daha güvenli ve profesyoneldir.

1. Bir alan adı al (ör. `okeysalonu.com`, yıllık ~10-15 $). Natro, GoDaddy, Namecheap veya Cloudflare kullanabilirsin.
2. Alan adının DNS ayarlarına bir **A kaydı** ekle:
   - **Ad / Host:** `oyun`
   - **Değer:** VPS'in IP adresi
   - Böylece `oyun.okeysalonu.com` adresi sunucuyu gösterir.
3. 10-30 dakika bekle, sonra sunucuda aynı satırı alan adınla çalıştır (sondaki adresi kendi alan adınla değiştir):

```bash
read -s OKEY_TOKEN; export OKEY_TOKEN
curl -fsSL -H "Authorization: token $OKEY_TOKEN" https://raw.githubusercontent.com/turgayman/okey/ccr-bfe2673d-3m5omh/server/install.sh | sudo -E bash -s -- oyun.okeysalonu.com
```

Betik, Caddy adlı programla ücretsiz SSL sertifikasını otomatik alır. Yeni adres: `wss://oyun.okeysalonu.com`.

### 2.6 Güncelleme ve bakım

Oyunu güncellemek için **2.3'teki iki satırı (anahtar + kurulum) aynen tekrar çalıştır**. En yeni kodu indirip sunucuyu yeniden başlatır.

```bash
cd /opt/okey
docker compose -f server/docker-compose.yml logs -f okey     # canlı kayıtlar (çıkmak için Ctrl+C)
docker compose -f server/docker-compose.yml restart okey     # yeniden başlat
```

**Bana göndermen gerekenler:** Sunucu adresi (`ws://IP:9080` veya `wss://alanadin`). Oyunun varsayılan sunucu
adresini buna çevireceğim. Böylece oyuncular hiçbir ayar yapmadan online oynayabilecek.

---

## 3. AdMob: reklamlardan gelir

### 3.1 Hesap aç

1. https://admob.google.com adresine git ve Google hesabınla giriş yap.
2. Ülke: **Türkiye**, saat dilimi ve para birimi seç (TRY veya USD). Sözleşmeyi kabul et.
3. **Ödemeler** bölümünde adres ve vergi bilgilerini doldur. Ödeme, bakiye eşiği aşılınca (yaklaşık 100 $)
   banka hesabına yapılır.

### 3.2 Uygulamayı ekle

1. **Uygulamalar → Uygulama ekle**.
2. Platform: **Android**. "Uygulama desteklenen bir uygulama mağazasında listeleniyor mu?" sorusuna **Hayır** de.
   Mağazaya çıktıktan sonra bağlayacağız.
3. Uygulama adı: **Okey Salonu**.
4. Oluşan **Uygulama Kimliği**'ni kopyala. Şuna benzer: `ca-app-pub-1234567890123456~1234567890`.
   Kimliğin ortasında **~** işareti vardır.

### 3.3 Üç reklam birimi oluştur

**Uygulamalar → Okey Salonu → Reklam birimleri → Reklam birimi ekle**:

| Tür | Ad önerisi | Ayar |
|---|---|---|
| **Banner** | menu_banner | varsayılan |
| **Geçiş (Interstitial)** | oyun_sonu | varsayılan |
| **Ödüllü (Rewarded)** | bedava_cip | Ödül miktarı: **750**, ödül öğesi: **Çip** |

Her birim için verilen kimliği kopyala. Bunlarda ortada **/** işareti vardır: `ca-app-pub-1234567890123456/9876543210`.

### 3.4 Gizlilik mesajı (GDPR/UMP)

Avrupa'daki oyuncular için izin penceresi gerekir. Oyunda bu pencereyi gösteren kod hazır; senin yalnızca
mesajı oluşturman gerekiyor.

1. **Gizlilik ve mesajlaşma → Avrupa düzenlemeleri → Mesaj oluştur**.
2. Uygulamayı seç, dilleri Türkçe ve İngilizce yap.
3. Gizlilik politikası adresini gir (bkz. 5.2), **Yayınla**.

### 3.5 Önemli kurallar

- Mağaza sürümünde **kendi reklamlarına asla tıklama**. Hesabın kapanabilir. Test ederken her zaman test reklamlarını kullan.
- Yayından sonra AdMob, **app-ads.txt** dosyasını isteyecek. Bunu 5. bölümde birlikte ayarlarız.

**Bana göndermen gerekenler:**
1. Uygulama kimliği (`~` olan).
2. Banner, geçiş ve ödüllü reklam birimi kimlikleri (`/` olanlar).

Bunları koda yazıp test reklamlarını kapatırım. Bunlar gizli bilgi değildir; uygulamanın içinde zaten bulunurlar.

---

## 4. Google Play Console hesabı

### 4.1 Geliştirici hesabı aç

1. https://play.google.com/console adresine git.
2. Hesap türü:
   - **Kişisel:** Tek kişi için en kolayı. Ancak yeni kişisel hesaplarda yayından önce **en az 12 kişilik
     kapalı testin 14 gün boyunca** yapılması zorunludur (bkz. 5.5).
   - **Kuruluş:** Şirketin varsa bunu seç. D-U-N-S numarası gerekir; kapalı test zorunluluğu yoktur.
3. Tek seferlik **25 $** kayıt ücretini öde (kredi/banka kartı).
4. Kimlik doğrulama: kimlik kartının fotoğrafı ve adres bilgisi. Onay 1-3 gün sürebilir.
5. Telefonunda **Play Console** uygulamasını kurman da istenir. Cihaz doğrulaması için gereklidir.

### 4.2 Paket adı (kalıcı karar)

Uygulamanın kimliği şu an `com.okeysalonu.game`. Mağazaya ilk yüklemeden sonra **asla değiştirilemez**.
Değiştirmek istersen (ör. `com.turgay.okey`) ilk yüklemeden önce söyle.

### 4.3 Yükleme anahtarı (çok önemli)

Google Play uygulamayı kendi anahtarıyla imzalar (**Play Uygulama İmzalama**). Bizim tek ihtiyacımız,
güncellemeleri Google'a yüklerken kullanacağımız bir **yükleme anahtarı**. Kaybedersen Google'dan sıfırlama
istenebilir, ancak bu günler sürer.

İki seçeneğin var:

- **(A) Ben oluşturayım:** Anahtar dosyasını ve şifresini sana gönderirim. Bunları **en az iki yerde**
  saklarsın: ör. Google Drive'da şifreli bir klasör ve bir USB bellek.
- **(B) Sen oluştur:** Bilgisayarında Java yüklüyse şu komut yeterli:

```bash
keytool -genkeypair -v -keystore okey-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

Şifreyi ve dosyayı güvenli yerde sakla.

> Anahtar dosyası ve şifresi **asla GitHub'a yüklenmez**. Proje ayarlarında `.gitignore` buna göre yapılandırıldı.

### 4.4 Uygulamayı oluştur

**Tüm uygulamalar → Uygulama oluştur**:
- Ad: **Okey Salonu** (en fazla 30 karakter)
- Varsayılan dil: **Türkçe**
- Uygulama mı oyun mu: **Oyun**
- Ücretsiz mi ücretli mi: **Ücretsiz**. Ücretsiz bir uygulama sonradan ücretliye çevrilemez.
- Beyanları onayla ve oluştur.

---

## 5. Mağaza sayfası, testler ve yayın

### 5.1 Mağaza girişi (Büyüme → Mağaza girişi → Ana mağaza girişi)

Hazır görseller bu depoda, `docs/store/` klasöründe:

| Alan | Dosya / metin |
|---|---|
| Uygulama simgesi (512x512) | `docs/store/icon_512.png` |
| Öne çıkan grafik (1024x500) | `docs/store/feature_graphic.png` |
| Telefon ekran görüntüleri (en az 2) | `menu.png`, `table2.png`, `wheel.png`, `roundend.png` |
| Kısa açıklama (80 karakter) | aşağıda |
| Tam açıklama (4000 karakter) | aşağıda |

**Kısa açıklama:**
```
Klasik Okey keyfi! Online, bilgisayara karşı ya da arkadaşlarınla aynı masada.
```

**Tam açıklama:**
```
Okey Salonu ile en sevilen taş oyunu cebinde!

★ ONLINE OYNA: Türkiye'nin dört bir yanından oyuncularla gerçek zamanlı masalarda yarış. Hızlı oyun ile saniyeler içinde masaya otur, istersen şifreli masa kurup sadece arkadaşlarını davet et.

★ İNTERNETSİZ OYNA: Kolay, orta ve zor seviyede akıllı bilgisayar rakiplerine karşı istediğin zaman oyna.

★ ARKADAŞLARINLA AYNI WI-FI'DA: Aynı ağdaki telefonlar masayı otomatik bulur. Ev, kahve, yazlık... İnternet gerekmez.

★ SALONLAR: Acemi'den VIP'ye beş farklı salon. Çiplerini katla, yükseklere çık!

★ GÜNLÜK ÇARK: Her gün bedava çark çevir, binlerce çip kazan.

★ GERÇEK OKEY KURALLARI: 106 taş, gösterge, okey ve sahte okey, seri ve per, çiftten bitirme, okey atarak bitirme, gösterge gösterme ve klasik 20 puan sistemi.

★ KOLAY KONTROLLER: Taşları sürükle-bırak ile diz, "Seri Diz" ve "Çift Diz" ile tek dokunuşta sırala. Elin bittiğinde "BİTİR!" düğmesi seni uyarır.

★ SEVİYE ATLA: Her elde XP kazan, seviyeni yükselt.

Oyundaki çipler sanaldır, gerçek para değeri yoktur ve satın alınamaz. Oyun gerçek parayla kumar içermez.
```

- **Kategori:** Oyun → **Masa Oyunları** (Board)
- **Etiketler:** Okey, Masa oyunu, Çok oyunculu
- **İletişim e-postası:** Oyuncuların göreceği bir e-posta adresi (zorunlu)

### 5.2 Gizlilik politikası

Reklam kullandığımız için **zorunludur** ve herkese açık bir web adresinde durmalıdır. Hazır metin:
[`docs/GIZLILIK.md`](GIZLILIK.md). Bu metinde iletişim e-postası ve geliştirici adı alanlarını doldurmak
yeterli.

Yayınlamak için en kolay iki yol:
- **Google Sites** (ücretsiz): sites.google.com → Yeni site → metni yapıştır → Yayınla. Adresi kopyala.
- **GitHub Pages:** Depo herkese açık olduğu için `docs/` klasörünü yayınlayabilirim. Söylemen yeterli.

### 5.3 Uygulama içeriği beyanları (Politika → Uygulama içeriği)

| Bölüm | Cevap |
|---|---|
| Gizlilik politikası | 5.2'deki adres |
| Reklamlar | **Evet**, uygulama reklam içeriyor |
| Uygulama erişimi | Tüm işlevler özel erişim gerektirmez (giriş/şifre yok) |
| Hedef kitle | **18 yaş ve üzeri** (sanal çip bahsi ve reklamlar nedeniyle; çocuklara yönelik politikalardan kaçınırız) |
| İçerik derecelendirmesi (IARC anketi) | Kategori: Oyun. Şiddet, cinsellik, küfür yok. **Simüle kumar: Evet** (sanal çiple bahis var, gerçek para yok). Kullanıcılar etkileşim kurabilir: **Evet** (online sohbet). |
| Reklam kimliği | **Evet**, reklam amacıyla kullanılıyor |
| Veri güvenliği | aşağıda |
| Devlet / finans / sağlık uygulaması | Hayır |

**Veri güvenliği formu.** Oyunun kendisi kişisel veri toplamaz: isim ve istatistikler yalnızca telefonda tutulur.
Online oyunda yazdığın oyuncu adı sunucuya gider ama saklanmaz. AdMob (Google) ise şunları toplar:

- **Konum:** Yaklaşık konum (Reklam, Analiz)
- **Uygulama etkinliği:** Uygulama etkileşimleri (Reklam, Analiz)
- **Uygulama bilgileri ve performansı:** Kilitlenme günlükleri, teşhis (Analiz)
- **Cihaz veya diğer kimlikler:** Reklam kimliği (Reklam)

Diğer cevaplar:
- Veriler **paylaşılıyor mu**: Evet, reklam ağıyla (Google).
- Aktarım sırasında şifreleniyor mu: **Evet**.
- Kullanıcı verilerin silinmesini isteyebilir mi: Hesap sistemi yok. "Veriler cihazda tutulur, uygulamayı silmek yeterlidir" açıklamasını ekle.

Formu doldururken Google'ın güncel AdMob rehberine de bakmanı öneririm (Play Console'da formun yanındaki
"Google Mobile Ads SDK" bağlantısı).

### 5.4 İlk sürüm (AAB)

Mağazaya APK değil **AAB** (Android App Bundle) yüklenir. Bölüm 2, 3 ve 4'teki bilgileri aldıktan sonra:

1. Sunucu adresini, AdMob kimliklerini ve yükleme anahtarını projeye ben işlerim.
2. `OkeySalonu-1.0.0.aab` dosyasını ben derlerim.
3. Sen Play Console'da **Test et ve yayınla → Test → Dahili test → Yeni sürüm oluştur**'a girip AAB'yi yüklersin.
4. Play Uygulama İmzalama'yı **kabul et** (varsayılan).

### 5.5 Test aşamaları

1. **Dahili test** (en fazla 100 kişi, inceleme yok, dakikalar içinde): Önce kendin ve birkaç arkadaşınla dene.
   Testçilerin e-postalarını listeye ekle; onlara bir katılım bağlantısı gider.
2. **Kapalı test** (kişisel hesaplar için zorunlu): **En az 12 testçi**, **14 gün kesintisiz** testte kalmalı.
   Arkadaşlarından, ailenden ya da okey gruplarından 15-20 kişi bulmanı öneririm; birkaçı yarıda bırakabilir.
   Testçiler oyunu indirip ara ara açmalı.
3. 14 gün sonra **Üretime erişim başvurusu** yaparsın. Google birkaç soru sorar: testte ne öğrendin, neleri
   düzelttin gibi. Bunları birlikte cevaplarız.
4. **Üretim (yayın):** Onaydan sonra herkese açılır. İlk inceleme genelde 1-7 gün sürer.

### 5.6 Güncellemeler

Her yeni sürümde `version/code` sayısı bir artırılır (1 → 2 → 3...). Yeni AAB'yi ben derlerim, sen
**Üretim → Yeni sürüm oluştur** ile yüklersin.

### 5.7 Yayından sonra: app-ads.txt

AdMob'un tam gelir ödemesi için, mağaza sayfasında yazan **web sitenin kök dizininde** `app-ads.txt` dosyası
bulunmalıdır. Bunun için bir alan adın olması işi kolaylaştırır (2.5). Dosyanın içeriğini AdMob verecek;
yerine koymayı birlikte yaparız.

---

## Yapılacaklar listesi (özet)

- [ ] Test APK'sını kur, dene, geri bildirim ver
- [ ] VPS kirala → tek satırlık kurulum komutu → sunucu adresini bana gönder
- [ ] (İsteğe bağlı) Alan adı al → A kaydı → kurulum satırını alan adıyla çalıştır
- [ ] AdMob hesabı → uygulama + 3 reklam birimi → kimlikleri bana gönder
- [ ] Play Console hesabı (25 $) → kimlik doğrulaması
- [ ] Paket adına karar ver (`com.okeysalonu.game` kalsın mı?)
- [ ] Yükleme anahtarı (A: ben oluşturayım / B: sen oluştur)
- [ ] Gizlilik politikası adresi
- [ ] Ben: gerçek kimliklerle AAB derlerim
- [ ] Dahili test → Kapalı test (12+ kişi, 14 gün) → Üretim
