# F-SPEED 8.9.0 · Veyra ve Nivalis

## Sürüş

Hızlı Yarış ekranında **Nivalis Geçidi** ve **Kar** kartlarını seçin. Gün batımı ışığı göl üzerindeki yansımaları belirginleştirir. Eski on pistin kayıt sırası korundu. Nivalis 11. pist, Veyra 12. pist. Seçim şeridinde ikisi de ön sıralarda.

Normal yarışta başlangıç ayarı 8 rakip. **Ayarlar → Normal Yarış** ile 1–20 seçilebilir. Nivalis en az 10, Veyra 20, Sis Korusu GT 12 rakiple başlar. Kariyer etkinlikleri ve eleme kendi kadrosunu kullanır. Zamana karşı ve drift tek araçlıdır. **Sahil Şehri → Gece → Sprint** ile sahil etabına girilir.

Viraja gazla girip direksiyonu hızlı çevirin veya el frenine kısa dokunun. Arka açıldığında direksiyonu kayma yönünün tersine çevirerek açıyı dengeleyin. Gazı azaltmak ve direksiyonu ortaya almak arka tutuşu geri getirir. **Ayarlar → Drift yardımı** varsayılan olarak açık. Kapalıyken karşı direksiyon sürücüye aittir; savrulma önleyici denge yardımı %34 güçte devam eder. Eski on pistte kuru zeminde drift yardımı açıkken 512145b denetim formülleri kullanılır. Veyra, Nivalis, ıslak ve yardımsız sürüş yeni lastik modelini kullanır. Mevcut sürüş yardımı ve arkadan kayış hassasiyeti ayrı ayarlardır.

R1 gaz, R2/X nitro, L1 fren, L2/B el freni, Y piste dönüş, Start duraklatma, Select kamera. Yön tuşları direksiyon ve manuel vites için kullanılır. Dokunmatik DRİFT aynı el freni girişini verir.

## Tutuş ve puanlama

VehicleBody3D tekerleklerinde ön temel değer 4,20 ve arka 3,90. Bunlar Godot tekerlek ayarlarıdır. Her iki değer de araç tutuşu ve zemin çarpanı ile ölçeklenir.

| Zemin | Çarpan | Ön | Arka |
| --- | ---: | ---: | ---: |
| Kuru asfalt | 1,00 | 4,200 | 3,900 |
| Islak asfalt | 0,86 | 3,612 | 3,354 |
| Kar | 0,48 | 2,016 | 1,872 |
| Buz | 0,23 | 0,966 | 0,897 |

Tablo, araç tutuşu 1,00 iken ve yük transferi yokken geçerlidir. Nivalis'te göl kesimi buz, geri kalan yol kar. Diğer pistlerde yağmur ıslak asfaltı, kar düşük tutuşu etkinleştirir. Çim cezası ayrıca uygulanır. Frenle öne yük aktarımı en fazla %14. Drift tam devreye girdiğinde ön çarpan 0,65. Yardımlı arka çarpan el freninde 0,13 ve gazda 0,205. Yardımsız arka çarpan el freninde 0,23, gaz kesildiğinde 0,91, tam gazda arkadan itiş için 0,38 veya dört çeker için 0,52. Tutuş hızla azalır ve kademeli geri gelir.

Açıkça verilmiş bir `awd` alanı önceliklidir. Yeni lastik modelinde alan eksikse SUV ve OFF-ROAD sınıfları ile `aerion` ve `norvexe` dört çeker, diğerleri arkadan itişli kabul edildi. Çekiş gücü tahrikli tekerlekler arasında bölünür. Eski kuru/yardımlı davranışta 512145b sürümünün arka aks çekişi korunur.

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

## Sahil / kar görsel düzeltmesi

- Sahil gündüz ve gece: gerçek balkon döşemeleri, renkli cepheler, cam ve korkuluk, çok bölmeli pencere çerçeveleri, saksılar; eski yol JSON verisi değişmedi.
- Düz seyirci resimleri bu pistte kapatıldı; düşük detaylı ayrı 3B baş, gövde, kollar ve bacaklarla 3B seyirciler ve yürüyen yayalar.
- Sahil yarışında kendi katalog otomobili, oyuncu seçimi hariç 21 özgün mevcut modelden 20 tanesi tekrarsız seçilir; GT pistine dokunulmaz. Orijinal GLB gövde/jant ve hafif lastik LOD kullanılır.
- Nivalis'te yakında 3 kat döndürülmüş mevcut çam geometrisi; 3 düzlem uzak LOD, karın düşük frekanslı gölgesi ve tekrar deseni, belirgin çift lastik şeridi, yakın rakiplerde bile kar tozu, kar üzerinde giderken dinamik izler.
- Kuru/yardımlı 512145b regresyonu için iki arabanın fizik izleri karşılaştırılır, 12 gerçek yarış sahnesinde tur tamamlanır. Performans çizim sayısı ve motorun render primitive sayısı ile ölçülür; yazılımsal masaüstü sonucu gerçek Android FPS değildir.
- Android dışa aktarım imzasızdır. Hedef resimler karşılaştırma için kullanılır, pakete veya açık depoya eklenmez.

### 8.9.0 mobil grafik optimizasyonu
Düşük/Orta ayarda özgün çam dal geometrisinin iki çapraz kopyası (önceki orijinal tek modelden daha dolgun) ve biraz daha yakın LOD sınırı kullanılır. Yüksek ayar üç kopyayı korur. Karın yüzey dokusu, teker izi, kar tozu ve buzlu göl korunurken pahalı iç içe sinüsler mobil shader yolunda mevcut gürültü dokusuyla değiştirilmiştir. Yeni lisanslı kaynak yoktur.
