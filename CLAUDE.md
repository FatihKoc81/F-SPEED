# F-SPEED — Harita (kısa)

Godot 4.3 yerel 3D Android TELEFON yarış oyunu (Mobile/Vulkan), yalnız yatay, paket `com.fatihkoc.fspeed`. Telefon + Bluetooth
oyun kolu; web/PC/tablet/TV hedefi YOK. **F TV ayrı bir uygulamadır (depo `F_TV`), karıştırma.**
**Sürüm sürüm tüm geçmiş ve sahip kararları `docs/GECMIS.md`'de** (eski CLAUDE.md). Bir konuya dokunmadan önce yalnız ilgili
yeri ara: `grep -n "<anahtar>" docs/GECMIS.md`. Her sürümün kaydı `docs/GECMIS.md` sonuna eklenir; buraya yalnız kalıcı kural/harita.
Diğer depolar: `APEX/docs/DEPO-HARITASI.md`.

## Teslim
- Doğrudan `main`. `.github/workflows/godot-android.yml` `godot/**` değişince doğrular (headless yarış) ve APK'yı
  `godot-android-latest` sürümüne koyar. Bağlantı yalnız derleme + yükleme başarılıysa verilir; hata olursa log okunur, ayrı commit.
- `VERSION_CODE/VERSION_NAME` (`scripts/game_state.gd`) = `export_presets.cfg` (yoksa `build_android.sh` durur); güncelleme
  kartı (`updater.gd`) sürüm gövdesindeki `versionCode=N`'e bakar. Debug imza anahtarı CI önbelleğinde.
- **Test APK'sı ile Play uygulaması ayrı (sahip 2026-12-23: "Google Play'den indirdiğime değil, test APK'nın üstüne kur").**
  Telefondaki test uygulaması `com.fatihkoc.fspeed.test`, imza `CN=FSPEED-Test` (sertifika SHA-256 `70df5f97…393c481d`), son sürüm
  8.5.3 (kod 84), sürüm etiketi `test-8.5.3`. Onu Codex çıkardı: anahtar ve 8.5.x kaynağı (5 yeni araç dahil) bu depoda YOK.
  `godot-android-latest` APK'sı ise Play kimliğindedir (`com.fatihkoc.fspeed`, `CN=F-SPEED Debug`); sahibe test diye VERİLMEZ.
  Test APK'sı verilmeden önce kimlik, sertifika ve sürüm kodu son test APK'sıyla karşılaştırılır. Simgeye TEST yazısı eklenmez.

## Harita (`godot/`)
- `scripts/`: `game_state.gd` (autoload: ayarlar, kayıt `user://fspeed.cfg`, girişler, sürüm), `main_menu.gd` (ana ekran = sahibin
  resmi + görünmez butonlar, garaj), `car_list.gd`, `career_map.gd`, `env_picker.gd`, `race.gd`, `car.gd` (VehicleBody3D, sürüş
  yardımı, spin koruması, AI), `cars.gd` (katalog 15 araç), `car_visual.gd` (GLB model + teker), `car_body.gd` (eski prosedürel
  gövde), `track.gd` + `track_themes.gd` (5 pist), `hud.gd`, `touch_controls.gd`, `speedometer.gd`, `minimap.gd`,
  `chase_camera.gd`, `cinematic.gd`, `replay.gd`, `ghost.gd`, `drift_score.gd`, `shift_points.gd`, `achievements.gd`,
  `photo_mode.gd`, `post_fx.gd`, `fx.gd`, `skid_marks.gd`, `engine_audio.gd`, `siren_audio.gd`, `updater.gd`,
  `validate_scenes.gd` (CI doğrulaması).
- `assets/cars/*.glb` (+ `CREDITS.md` lisanslar), `assets/ui/`, `shaders/`.
- `tools/`: test araçları (`lap_test`, `handling_test`, `accel_test`, `speed_test`, `slide_test`, `drift_test`, `reverse_test`,
  `dynres_test`), görüntü (`menu_shot`, `race_shot`, `car_studio`, `car_thumbs`, `rain_shot`), Sketchfab içe aktarma
  (`import_sketchfab.py`), `make_cars.py`, `make_music.py`, `owner_logo.py`, `tv_manifest_patch.py` (kullanılmıyor).
- `index.html` eski Three.js web prototipi (`android-apk.yml`), ana ürün değil.

## Kalıcı kurallar
- Commit öncesi: `godot --headless --editor --path godot --quit` ve doğrulama betiği.
- Gerçek marka/model adı/logosu yok; araç modelleri yalnız ticari kullanıma izin veren lisansla (CC-BY vb.), marka rozetleri silinir.
- Doğrulama / APK dışa aktarım / kurulum / cihazda oyun ayrı söylenir; yapılmayan cihaz testi iddia edilmez.
- Dokunmatik (direksiyon/pedal/NİTRO/DRİFT) ve oyun kolu birlikte çalışır; her ekran kolla kullanılabilir.
- Oyun kolu: R1 gaz, R2 nitro, L1 fren, L2 el freni (+B); durunca fren/el freni geri vites.
- Kullanıcı metinleri Türkçe; mobil performans (kalite DÜŞÜK/ORTA/YÜKSEK) korunur. Anahtar/imza/kişisel veri commit edilmez.

## CLAUDE – KOTA KORUMA VE VERİMLİ ÇALIŞMA PROTOKOLÜ (sahip kararı 2026-11-27)
Gereksiz açıklama, uzun plan, her küçük iş için onay, tekrar okuma/analiz, gereksiz araştırma yok. Yalnız gerekli dosyalar
değişir; hata doğrudan düzeltilir; görev bitmeden konuşma bitmez; en az çıktı ve işlemle çalışılır.
RAPOR: Yapılan işlem (tek cümle) · Değiştirilen dosyalar · Hata · Sonuç (tamamlandı / devam ediyor).

## DOĞRUDAN UYGULAMA (sahip kararı 2026-12-02, tüm depolar için kalıcı)
Testlerden geçen her değişiklik doğrudan `main`'e birleştirilir ve gönderilir; onay sorusu sorulmaz, PR açılmaz (sahip isterse
açılır). Test/derleme geçmezse birleştirilmez; düzeltilir, yeniden test edilir.
