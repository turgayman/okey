## AdMob reklam yöneticisi (autoload "Ads").
## Poing Studios Godot AdMob eklentisi (addons/admob) kullanılır.
## Masaüstü / sunucu ortamında tüm çağrılar güvenle yok sayılır.
##
## YAYINLAMADAN ÖNCE: USE_TEST_ADS = false yapın ve aşağıdaki ID'leri kendi
## AdMob reklam birimi ID'lerinizle değiştirin. Uygulama ID'si project.godot
## içindeki [admob] bölümündedir (admob/general/android/app_id).
extends Node

signal rewarded_earned(amount: int)
signal rewarded_availability_changed(available: bool)
signal interstitial_closed
## Alttaki banner'ın kapladığı yükseklik değişti (ekran pikseli; 0 = banner yok)
signal banner_height_changed(pixels: float)

const USE_TEST_ADS := true

const TEST_IDS := {
	"Android": {
		"banner": "ca-app-pub-3940256099942544/9214589741",
		"interstitial": "ca-app-pub-3940256099942544/1033173712",
		"rewarded": "ca-app-pub-3940256099942544/5224354917",
	},
	"iOS": {
		"banner": "ca-app-pub-3940256099942544/2435281174",
		"interstitial": "ca-app-pub-3940256099942544/4411468910",
		"rewarded": "ca-app-pub-3940256099942544/1712485313",
	},
}

## Kendi reklam birimi ID'leriniz:
const PROD_IDS := {
	"Android": {
		"banner": "ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB",
		"interstitial": "ca-app-pub-XXXXXXXXXXXXXXXX/IIIIIIIIII",
		"rewarded": "ca-app-pub-XXXXXXXXXXXXXXXX/RRRRRRRRRR",
	},
	"iOS": {
		"banner": "ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB",
		"interstitial": "ca-app-pub-XXXXXXXXXXXXXXXX/IIIIIIIIII",
		"rewarded": "ca-app-pub-XXXXXXXXXXXXXXXX/RRRRRRRRRR",
	},
}

## İki geçiş reklamı arasında en az bu kadar saniye geçmeli
const INTERSTITIAL_MIN_INTERVAL := 90.0

var enabled := false
var initialized := false
var _platform := ""
var _banner: AdView = null
var _banner_wanted := false
var _banner_loaded := false
var _banner_failed := false
var _banner_suspend := 0  # açık pencere sayısı: pencere açıkken banner gizlenir
var banner_pixels := 0.0
var _interstitial: InterstitialAd = null
var _rewarded: RewardedAd = null
var _last_interstitial_time := -INTERSTITIAL_MIN_INTERVAL
var _pending_reward := 0
var _pending_cb := Callable()
var _retry_interstitial := 0.0
var _retry_rewarded := 0.0


func _ready() -> void:
	_platform = OS.get_name()
	var is_mobile := _platform == "Android" or _platform == "iOS"
	var is_editor_preview := OS.has_feature("editor") and DisplayServer.get_name() != "headless"
	enabled = (is_mobile or is_editor_preview) and not OS.has_environment("OKEY_NO_ADS")
	if not enabled:
		return
	if not is_mobile:
		_platform = "Android"  # editörde sahte (mock) reklamlar
	_request_consent()


func _ids() -> Dictionary:
	return (TEST_IDS if USE_TEST_ADS else PROD_IDS)[_platform]


# ------------------------------------------------------------------ Onay (GDPR/UMP)
func _request_consent() -> void:
	var request := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(
		request, _on_consent_updated, func(_e: FormError): _initialize_sdk()
	)
	# Eklenti yoksa (ör. editörde) geri çağrı gelmeyebilir: zaman aşımı
	get_tree().create_timer(4.0).timeout.connect(func():
		if not initialized:
			_initialize_sdk())


func _on_consent_updated() -> void:
	if UserMessagingPlatform.consent_information.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(
			func(form: ConsentForm):
				var status := UserMessagingPlatform.consent_information.get_consent_status()
				if status == UserMessagingPlatform.consent_information.ConsentStatus.REQUIRED:
					form.show(func(_e: FormError): _initialize_sdk())
				else:
					_initialize_sdk(),
			func(_e: FormError): _initialize_sdk()
		)
	else:
		_initialize_sdk()


func _initialize_sdk() -> void:
	if initialized:
		return
	initialized = true
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus):
		_load_interstitial()
		_load_rewarded()
		if _banner_wanted:
			show_banner()
	var cfg := RequestConfiguration.new()
	MobileAds.set_request_configuration(cfg)
	MobileAds.initialize(listener)


func open_privacy_options() -> void:
	if enabled:
		UserMessagingPlatform.show_privacy_options_form(func(_e: FormError): pass)


func _process(delta: float) -> void:
	if not initialized:
		return
	if _retry_interstitial > 0.0:
		_retry_interstitial -= delta
		if _retry_interstitial <= 0.0:
			_load_interstitial()
	if _retry_rewarded > 0.0:
		_retry_rewarded -= delta
		if _retry_rewarded <= 0.0:
			_load_rewarded()


# ------------------------------------------------------------------ Banner
func show_banner() -> void:
	_banner_wanted = true
	if not enabled or not initialized:
		_emit_banner_height()
		return
	if _banner != null:
		_apply_banner_visibility()
		return
	_banner_failed = false
	var size := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
	_banner = AdView.new(_ids().banner, size, AdPosition.BOTTOM)
	var l := AdListener.new()
	l.on_ad_loaded = func():
		_banner_loaded = true
		_apply_banner_visibility()
	l.on_ad_failed_to_load = func(_e: LoadAdError):
		if _banner:
			_banner.destroy()
		_banner = null
		_banner_loaded = false
		_banner_failed = true
		_emit_banner_height()
	_banner.ad_listener = l
	_banner.load_ad(AdRequest.new())
	_emit_banner_height()


func hide_banner() -> void:
	_banner_wanted = false
	_apply_banner_visibility()


## Pencere (modal) açılınca banner geçici olarak gizlenir; reklam içeriğin üstüne binmez.
func suspend_banner() -> void:
	_banner_suspend += 1
	_apply_banner_visibility()


func resume_banner() -> void:
	_banner_suspend = maxi(0, _banner_suspend - 1)
	_apply_banner_visibility()


func _apply_banner_visibility() -> void:
	if _banner != null:
		if _banner_wanted and _banner_suspend == 0:
			_banner.show()
		else:
			_banner.hide()
	_emit_banner_height()


## Banner için ayrılması gereken yükseklik (ekran pikseli). Banner yüklenmeden önce
## Google'ın uyarlanabilir banner formülüyle tahmin edilir; böylece düzen sonradan zıplamaz.
func reserved_banner_pixels() -> float:
	if OS.has_environment("OKEY_FAKE_BANNER"):  # test: banner yüksekliğini taklit et
		return float(OS.get_environment("OKEY_FAKE_BANNER")) if _banner_wanted else 0.0
	if not enabled or not _banner_wanted or _banner_failed:
		return 0.0
	if _banner != null and _banner_loaded:
		var h := float(_banner.get_height_in_pixels())
		if h > 0.0:
			return h
	var win_h := float(DisplayServer.window_get_size().y)
	var dpi := float(DisplayServer.screen_get_dpi())
	var px_per_dp := maxf(1.0, dpi / 160.0)
	var h_dp := clampf(win_h / px_per_dp * 0.15, 50.0, 90.0)
	return h_dp * px_per_dp


## Banner şu an ekranda görünüyor mu (pencere açıkken gizlenir)
func banner_visible() -> bool:
	return _banner_wanted and _banner_suspend == 0 and banner_pixels > 0.0


func _emit_banner_height() -> void:
	var h := reserved_banner_pixels()
	if not is_equal_approx(h, banner_pixels):
		banner_pixels = h
		banner_height_changed.emit(h)


# ------------------------------------------------------------------ Geçiş reklamı
func _load_interstitial() -> void:
	if not enabled or _interstitial != null:
		return
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd):
		_interstitial = ad
		var fs := FullScreenContentCallback.new()
		fs.on_ad_dismissed_full_screen_content = func():
			_destroy_interstitial()
			interstitial_closed.emit()
		fs.on_ad_failed_to_show_full_screen_content = func(_e: AdError):
			_destroy_interstitial()
			interstitial_closed.emit()
		ad.full_screen_content_callback = fs
	cb.on_ad_failed_to_load = func(_e: LoadAdError):
		_retry_interstitial = 30.0
	InterstitialAdLoader.new().load(_ids().interstitial, AdRequest.new(), cb)


func _destroy_interstitial() -> void:
	if _interstitial:
		_interstitial.destroy()
	_interstitial = null
	_retry_interstitial = 1.0


## Uygunsa geçiş reklamı gösterir. Gösterilirse true döner (interstitial_closed beklenmeli).
func try_show_interstitial() -> bool:
	if not enabled or _interstitial == null:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_interstitial_time < INTERSTITIAL_MIN_INTERVAL:
		return false
	_last_interstitial_time = now
	_interstitial.show()
	return true


# ------------------------------------------------------------------ Ödüllü reklam
func _load_rewarded() -> void:
	if not enabled or _rewarded != null:
		return
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd):
		_rewarded = ad
		var fs := FullScreenContentCallback.new()
		fs.on_ad_dismissed_full_screen_content = func():
			_destroy_rewarded()
			_deliver_reward()
		fs.on_ad_failed_to_show_full_screen_content = func(_e: AdError):
			_destroy_rewarded()
		ad.full_screen_content_callback = fs
		rewarded_availability_changed.emit(true)
	cb.on_ad_failed_to_load = func(_e: LoadAdError):
		_retry_rewarded = 30.0
	RewardedAdLoader.new().load(_ids().rewarded, AdRequest.new(), cb)


func _destroy_rewarded() -> void:
	if _rewarded:
		_rewarded.destroy()
	_rewarded = null
	rewarded_availability_changed.emit(false)
	_retry_rewarded = 1.0


func is_rewarded_ready() -> bool:
	return enabled and _rewarded != null


## amount > 0 ise ödül çip olarak verilir; on_reward verilirse reklam kapanınca çağrılır.
func show_rewarded(amount: int = Profile.REWARDED_BONUS, on_reward: Callable = Callable()) -> bool:
	if not is_rewarded_ready():
		return false
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem):
		_pending_reward = amount
		_pending_cb = on_reward
	_rewarded.show(listener)
	return true


func _deliver_reward() -> void:
	if _pending_cb.is_valid():
		var cb := _pending_cb
		_pending_cb = Callable()
		cb.call()
	if _pending_reward > 0:
		var amount := _pending_reward
		_pending_reward = 0
		Profile.add_coins(amount)
		rewarded_earned.emit(amount)
