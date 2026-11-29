# F-SPEED

## Godot 4 sürümü (ana oyun, yatay ekran APK)

`godot/` klasöründe Godot 4.3 ile yazılmış yerel 3D gece sokak yarışı. Yatay ekran, 1920x1080 taban çözünürlük,
MSAA, glow ve ıslak asfalt yansımaları. 2,3 km kapalı şehir pisti, 3 tur, en fazla 5 yapay zekâ rakip,
nitro, drift, 3 kamera, mini harita, hız göstergesi, sentetik motor sesi, rekor kaydı.

- APK: Releases → **F-SPEED Godot 3D Android (yatay)** → `F-SPEED-Android.apk` (her `main` push'unda yeniden üretilir).
- Dokunmatik: solda gerçek direksiyon gibi çevrilen simit, sağda GAZ ve FREN pedalları, NİTRO ve DRİFT.
- Menüde KONTROL: DİREKSİYON (simit), JİROSKOP (telefonu sağa/sola yatır; yarış başındaki duruş düz kabul edilir) ya da OYUN KOLU;
  HASSASİYET: DÜŞÜK / ORTA / YÜKSEK.
- Klavye: W/S gaz-fren, A/D direksiyon, Shift nitro, Boşluk drift, C kamera, R araç kurtar, Esc duraklat.
- Oyun kolu (Bluetooth/USB): sol analog direksiyon, RT gaz, LT fren, X nitro, LB drift, RB kamera, Y kurtar, Start duraklat;
  menüler D-pad/analog + A ile gezilir, B geri. Kol kullanılırken dokunmatik kontroller gizlenir, kol titreşir (çarpışma, nitro, drift).

## Eski web prototipi

Mobil odaklı 3D gece sokak yarışı. Telefon dikey ve yatay konumda çalışır; yatay görünüm daha geniş görüş alanı sağlar.

## Çalıştırma

GitHub Pages üzerinden açılır. Three.js CDN kullanıldığı için internet bağlantısı gerekir.

## Mobil kontroller

- **Direksiyon:** Sol taraftaki sanal direksiyona dokunup sağa/sola sürükle.
- **Gaz:** Sağ pedala basılı tut.
- **Fren:** Sol pedala basılı tut.
- **El freni:** Drift düğmesi.
- **Nitro:** Nitro düğmesi; nitro zamanla dolar.

## Klavye ve gamepad

- **W / Yukarı:** Gaz
- **S / Aşağı:** Fren
- **A-D / Sol-Sağ:** Direksiyon
- **Bluetooth gamepad:** Sol analog direksiyon; RT/A gaz; LT/B fren; X nitro; LB el freni

## Bu sürümde

- Şekillendirilmiş spor coupe gövdesi, camlar, jantlar ve aerodinamik detaylar
- Takip kamerası ve hıza göre görüş açısı
- Gece şehir blokları, yol aydınlatmaları, bariyerler ve şerit çizgileri
- Trafik araçları ve çarpışma etkisi
- Nitro alevi, drift dumanı ve sentetik motor sesi
- 5 kontrol noktalı yarış
- Dikey/yatay telefon ekranına uyumlu direksiyon ve ayrı gaz-fren pedalları

Bu, gelişmiş bir oynanabilir prototiptir. Tam kapsamlı AAA/Need for Speed ölçeğinde açık dünya oyunu değildir; yeni araçlar, rakip yarışçılar, garaj, modifiye ve daha kapsamlı yarış modları sonraki geliştirmelerdir.
