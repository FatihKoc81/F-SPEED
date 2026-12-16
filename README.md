# F-SPEED

## Android telefon sürümü

F-SPEED, Godot 4.3 ile geliştirilen yerel 3D gece sokak yarışı oyunudur. **Yalnız Android telefonlarda, yatay ekranda ve Bluetooth gamepad ile oynanır.** PC, web, tablet ve Android TV hedef değildir.

- Ekran: yatay, tam ekran; telefon ekranı için optimize edilir.
- Kontrol: Bluetooth gamepad ana kontrol yöntemidir. Dokunmatik sürüş ve jiroskop kontrolü kullanılmaz.
- Sol analog: direksiyon.
- RT: gaz; LT: fren.
- X: nitro; LB: drift; RB: kamera; Y: aracı kurtar; Start: duraklat.
- Menü: D-pad veya sol analog ile gezinme, A ile seçme, B ile geri.
- Yarış: 2,3 km kapalı şehir pisti, AI rakipler, nitro, drift, trafik/polis modları, garaj ve araç geliştirmeleri.
- Grafik: cihaz performansına göre DÜŞÜK–MAKSİMUM kalite seçenekleri.

## 5.8.0 Geliştirmeleri
- Motor sesi zenginleştirildi (ek harmonikler, yük tepkisi).
- Hız göstergesi modern iğneli + dijital hibrit tasarım.
- Egzoz alevleri güçlendirildi; yüksek gazda da hafif alev, nitroda daha yoğun.
- Sürüm kodu 54.
- 5.8.1: egzoz alevi parçacıkları her karede sıfırlanmıyor (alev görünür, yarış akıcı); sürüm kodu 55.

## Android APK

GitHub Actions, `godot/` içindeki değişiklikler `main` dalına gönderildiğinde Android APK'sını derler ve başarılı olursa `godot-android-latest` sürümüne yükler. Dosya: `F-SPEED-Android.apk`.

Uygulama paketi: `com.fatihkoc.fspeed`.
