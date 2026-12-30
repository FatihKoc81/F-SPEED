class_name Updater
extends CanvasLayer
## Uygulama içi güncelleme (sahip 2026-11-29: "tıpkı APEX'te olduğu gibi"): GitHub'daki F-SPEED sürümlerine bakar; APK'sı olan
## ve gövdesinde "versionCode=N" (N > bu sürüm) yazan sürüm varsa APEX/ARENA tarzı kart gösterir: İNDİR VE KUR / ŞİMDİ DEĞİL.
## İndirme oyun içinde (yüzde ve çubuk), sonra Android kurulum ekranı açılır (Godot dosyayı FileProvider ile verir).
## Hesap kısıtlıyken GitHub 404 döner; kart çıkmaz.

const RELEASES_URL := "https://api.github.com/repos/FatihKoc81/F-SPEED/releases?per_page=20"
const APK_PATH := "user://fspeed-update.apk"
const PLAY_URL := "https://play.google.com/store/apps/details?id=com.fatihkoc.fspeed"

var _http: HTTPRequest
var _dl: HTTPRequest
var _panel: PanelContainer
var _msg: Label
var _bar: ProgressBar
var _ok: Button
var _no: Button
var _apk_url := ""
var _new_name := ""
var _state := "idle" # idle, offer, downloading, ready
static var checked_once := false
signal closed

func _ready() -> void:
	layer = 20
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_http.request_completed.connect(_on_releases)
	_dl = HTTPRequest.new()
	_dl.download_file = APK_PATH
	_dl.use_threads = true
	add_child(_dl)
	_dl.request_completed.connect(_on_downloaded)
	_build_card()
	if not OS.has_feature("google_play") and not checked_once and OS.has_feature("android"):
		checked_once = true
		check()

func check() -> void:
	if OS.has_feature("google_play"):
		return
	_manual = false
	_http.cancel_request()
	_http.request(RELEASES_URL, ["Accept: application/vnd.github+json", "User-Agent: F-SPEED"])

## Menüdeki GÜNCELLEME düğmesi: sonuç ne olursa olsun kartta gösterilir
var _manual := false
func check_manual() -> void:
	if OS.has_feature("google_play"):
		OS.shell_open(PLAY_URL)
		return
	if _state == "downloading":
		return
	check()
	_manual = true
	_state = "checking"
	_msg.text = "Güncellemeler denetleniyor…"
	_ok.text = "DENETLENİYOR"
	_ok.disabled = true
	_bar.visible = false
	get_node("Shade").visible = true
	_panel.visible = true
	_no.text = "KAPAT"
	_no.grab_focus()

func _manual_info(text: String) -> void:
	if not _manual:
		return
	_state = "info"
	_msg.text = text
	_ok.text = "TEKRAR DENETLE"
	_ok.disabled = false
	_ok.grab_focus()

func _on_releases(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if OS.has_feature("google_play"):
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_manual_info("Sunucuya ulaşılamadı (%s). İnternet bağlantısını kontrol edip tekrar deneyin." % (str(code) if code > 0 else "bağlantı yok"))
		return
	var list = JSON.parse_string(body.get_string_from_utf8())
	if not list is Array:
		_manual_info("Sürüm bilgisi okunamadı.")
		return
	var best := 0
	for rel in list:
		if not rel is Dictionary or rel.get("draft", false):
			continue
		# Ayrı kurulan F-SPEED 8 yalnız kendi sürümlerine bakar (Play ve başka denemelerin APK'sını önermez)
		var marker := "fspeed-gamepadtest-code=(\\d+)" if OS.has_feature("gamepadtest") else ("fspeed8-kod=(\\d+)" if OS.has_feature("sekiz") else "versionCode=(\\d+)")
		if OS.has_feature("gamepadtest") and not str(rel.get("tag_name", "")).begins_with("fspeed-gamepadtest-v"):
			continue
		var m := RegEx.create_from_string(marker).search(str(rel.get("body", "")))
		if m == null:
			continue
		var vc := int(m.get_string(1))
		if vc <= GameState.VERSION_CODE or vc <= best:
			continue
		for a in rel.get("assets", []):
			var asset_name := str(a.get("name", "")).to_lower()
			if OS.has_feature("gamepadtest") and not asset_name.begins_with("f-speed-gamepad-test-"):
				continue
			if asset_name.ends_with(".apk"):
				best = vc
				_apk_url = str(a.get("browser_download_url", ""))
				_new_name = str(rel.get("name", "yeni sürüm"))
	if best > 0 and _apk_url != "":
		_show_offer()
	else:
		_manual_info("En güncel sürümü kullanıyorsun: %s %s" % [GameState.GAME_NAME, GameState.VERSION_NAME])

func _build_card() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0.01, 0.03, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	shade.name = "Shade"
	add_child(shade)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.2, 0.98)
	sb.border_color = Color(0.25, 0.55, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(36)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.position = Vector2(480, 300)
	_panel.custom_minimum_size = Vector2(960, 0)
	_panel.visible = false
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	_panel.add_child(col)
	var title := Label.new()
	title.text = GameState.GAME_NAME + " güncellemesi"
	title.add_theme_font_override("font", GameState.ui_font(900, true))
	title.add_theme_font_size_override("font_size", 46)
	col.add_child(title)
	_msg = Label.new()
	_msg.add_theme_font_override("font", GameState.ui_font(600))
	_msg.add_theme_font_size_override("font_size", 30)
	_msg.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_msg)
	_bar = ProgressBar.new()
	_bar.min_value = 0
	_bar.max_value = 100
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 16)
	_bar.visible = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.14, 0.25)
	bg.set_corner_radius_all(8)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.25, 0.55, 1.0)
	fg.set_corner_radius_all(8)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fg)
	col.add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	_ok = Button.new()
	_ok.custom_minimum_size = Vector2(420, 84)
	RaceHUD.style_button(_ok, 30, Color(0.3, 0.6, 1.0))
	_ok.pressed.connect(_on_ok)
	row.add_child(_ok)
	_no = Button.new()
	_no.text = "ŞİMDİ DEĞİL"
	_no.custom_minimum_size = Vector2(380, 84)
	RaceHUD.style_button(_no, 30, Color(0.6, 0.63, 0.7))
	_no.pressed.connect(_close)
	row.add_child(_no)

func _show_offer() -> void:
	_state = "offer"
	_msg.text = "%s %s indirilsin ve kurulsun mu?" % [GameState.GAME_NAME, _new_name.trim_prefix("F-SPEED").strip_edges()]
	_ok.text = "İNDİR VE KUR"
	_ok.disabled = false
	_no.text = "ŞİMDİ DEĞİL"
	_bar.visible = false
	get_node("Shade").visible = true
	_panel.visible = true
	_ok.grab_focus()

func _close() -> void:
	if _state == "downloading":
		_dl.cancel_request()
	_state = "idle"
	_panel.visible = false
	get_node("Shade").visible = false
	closed.emit()

func _on_ok() -> void:
	if OS.has_feature("google_play"):
		OS.shell_open(PLAY_URL)
		return
	match _state:
		"offer":
			_state = "downloading"
			_ok.disabled = true
			_bar.visible = true
			_bar.value = 0
			var err := _dl.request(_apk_url, ["User-Agent: F-SPEED"])
			if err != OK:
				_fail()
		"ready":
			_install()
		"info":
			check_manual()

func _process(_d: float) -> void:
	if _state == "downloading":
		var total := _dl.get_body_size()
		var got := _dl.get_downloaded_bytes()
		var pct := int(100.0 * got / total) if total > 0 else 0
		_bar.value = pct
		_ok.text = "İNDİRİLİYOR %%%d" % pct

func _on_downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	if OS.has_feature("google_play"):
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail()
		return
	_state = "ready"
	_bar.value = 100
	_ok.text = "KUR"
	_ok.disabled = false
	_ok.grab_focus()
	_install()

func _install() -> void:
	# Bilinmeyen kaynak izni yoksa Android önce izin ekranını gösterir; izin verilince KUR'a tekrar basılır.
	if OS.shell_open(ProjectSettings.globalize_path(APK_PATH)) != OK:
		_msg.text = "Kurulum ekranı açılamadı. Ayarlar → Uygulamalar → " + GameState.GAME_NAME + " → Bilinmeyen uygulamaları yükle iznini verip KUR'a basın."

func _fail() -> void:
	_state = "offer"
	_ok.disabled = false
	_ok.text = "TEKRAR DENE"
	_msg.text = "İndirilemedi. İnternet bağlantısını kontrol edip tekrar deneyin."
