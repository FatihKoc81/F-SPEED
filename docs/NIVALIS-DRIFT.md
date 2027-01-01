# F-SPEED 8.9.0 · Veyra ve Nivalis

## Sürüş

Hızlı Yarış ekranında **Nivalis Geçidi** ve **Kar** kartlarını seçin. Gün batımı ışığı göl üzerindeki yansımaları belirginleştirir. Eski on pistin kayıt sırası korundu. Nivalis 11. pist, Veyra 12. pist. Seçim şeridinde ikisi de ön sıralarda.

Normal yarışta başlangıç ayarı 8 rakip. **Ayarlar → Normal Yarış** ile 1–20 seçilebilir. Nivalis en az 10, Veyra 20, Sis Korusu GT 12 rakiple başlar. Kariyer etkinlikleri ve eleme kendi kadrosunu kullanır. Zamana karşı ve drift tek araçlıdır. **Sahil Şehri → Gece → Sprint** ile sahil etabına girilir.

Viraja gazla girip direksiyonu hızlı çevirin veya el frenine kısa dokunun. Arka açıldığında direksiyonu kayma yönünün tersine çevirerek açıyı dengeleyin. Gazı azaltmak ve direksiyonu ortaya almak arka tutuşu geri getirir. **Ayarlar → Drift yardımı** varsayılan olarak açık. Kapalıyken açıya göre otomatik direksiyon ve yön düzeltmesi çalışmaz. Mevcut sürüş yardımı ve arkadan kayış hassasiyeti ayrı ayarlardır.

R1 gaz, R2/X nitro, L1 fren, L2/B el freni, Y piste dönüş, Start duraklatma, Select kamera. Yön tuşları direksiyon ve manuel vites için kullanılır. Dokunmatik DRİFT aynı el freni girişini verir.

## Tutuş ve puanlama

VehicleBody3D tekerleklerinde ön temel değer 4,20 ve arka 3,90. Bunlar Godot tekerlek ayarlarıdır. Her iki değer de araç tutuşu ve zemin çarpanı ile ölçeklenir.

| Zemin | Çarpan | Ön | Arka |
| --- | ---: | ---: | ---: |
| Kuru asfalt | 1,00 | 4,200 | 3,900 |
| Islak asfalt | 0,74 | 3,108 | 2,886 |
| Kar | 0,48 | 2,016 | 1,872 |
| Buz | 0,23 | 0,966 | 0,897 |

Tablo, araç tutuşu 1,00 iken ve yük transferi yokken geçerlidir. Nivalis'te göl kesimi buz, geri kalan yol kar. Diğer pistlerde yağmur ıslak asfaltı, kar düşük tutuşu etkinleştirir. Çim cezası ayrıca uygulanır. Frenle öne yük aktarımı en fazla %14. Drift tam devreye girdiğinde ön çarpan 0,65. Yardımlı arka çarpan el freninde 0,13 ve gazda 0,205. Yardımsız arka çarpan el freninde 0,23, gaz kesildiğinde 0,91, tam gazda arkadan itiş için 0,38 veya dört çeker için 0,52. Tutuş hızla azalır ve kademeli geri gelir.

Açıkça verilmiş bir `awd` alanı önceliklidir. Alan eksikse SUV ve OFF-ROAD sınıfları ile `aerion` ve `norvexe` dört çeker, diğerleri arkadan itişli kabul edildi. Çekiş gücü tahrikli tekerlekler arasında bölünür.

Puan, gövde eksenleriyle ölçülen hız bileşenlerinden hesaplanan kayma açısına bağlıdır. İleri hız 8 m/sn ve toplam hız 11 m/sn üzerinde, temas geçerli ve açı 8° ile 68° arasında olmalıdır. Çarpan her 1,6 saniyede artar, en fazla ×5 olur. 0,8 saniye düz gidişte seri toplam puana eklenir. Sert duvar veya araç teması açık seriyi bozar. Yakın ve uzak kamera kayma açısına göre yana açılır.

## Doğrulama

Godot 4.3 ile proje kökünden, testlere özgü boş kullanıcı verisiyle çalıştırın. Ayar ve kariyer testleri yerel kayıt yazabilir. Testlerin içindeki sabit zaman adımı cihaz FPS ölçümü sağlamaz.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path godot --editor --import
godot --headless --fixed-fps 60 --path godot --script res://scripts/validate_scenes.gd
godot --headless --fixed-fps 60 --path godot res://tools/slide_matrix.tscn
SNOW_Q=0 godot --headless --fixed-fps 60 --path godot res://tools/nivalis_test.tscn
SLIDE=1 SNOW_Q=2 godot --headless --fixed-fps 60 --path godot res://tools/nivalis_test.tscn
SAHIL_NIGHT=1 SAHIL_SPRINT=1 SAHIL_Q=0 godot --headless --fixed-fps 60 --path godot res://tools/sahil_test.tscn
XDG_DATA_HOME="$(mktemp -d)" FS_DISPOSABLE_SAVE=1 godot --headless --fixed-fps 60 --path godot res://tools/race_options.tscn
```

Grafikli kayıt için `SHOT_DIR` değerini mevcut bir mutlak klasöre ayarlayın ve sahne testini grafik oturumunda çalıştırın. APK sürüm bilgisi 106 / 8.9.0 olarak kaldı. [Kaynak ve lisans kaydı](../godot/assets/dunya/KAYNAKLAR.md).
