# Gündüz pistlerinin kaynakları
- Doku, gökyüzü (HDRI) ve ağaç/kaya modelleri: Poly Haven (polyhaven.com) ve ambientCG (ambientcg.com), **CC0** (ticari kullanım serbest, atıf gerekmez).
- Yol, arazi, bina, tribün, bariyer, pano ve tabelalar bizim üreticimizle yapıldı (`araclar/dunya/`); panolardaki adlar uydurmadır, gerçek marka yok.

## Sahil Şehri • Veyra

| İçerik | Üretim ve kullanım |
| --- | --- |
| Veyra güzergâhı, yükseklikler, sürüş ve çarpışma verisi, binalar, plaj, tribünler, tekneler, şemsiyeler, palmiye geometrisi ve pist donanımı | FK GAME için bu projede üretildi. Kaynak `araclar/dunya/sahil_sehri.py` ve aynı dizindeki proje yardımcıları. |
| Yayalar, animasyon, gece ışık halkaları, havai fişek, asfalt, bitki ve gökyüzü efektleri | Projenin kendi Godot kodu ve gölgelendiricileri. |
| Pano ve tribün dokuları, sürücü adları, Veyra, Veyrix ve Korvyra yazıları | Projenin özgün içeriği. Mevcut `araclar/dunya/doku.py` pano ve seyirci atlaslarını üretir. |
| Asfalt, kaldırım, cephe, kabuk, gökyüzü, zemin, ağaç ve kaya kaynakları | Depodaki [Poly Haven](https://polyhaven.com/license) ve [ambientCG](https://ambientcg.com/license) kaynaklarından işlenmiş CC0 içerik. Mevcut dünya kitaplığı yeniden kullanılır. |
| Rakip otomobiller ve jantları | Mevcut 22 garaj modelinin gövde/jant kaynakları; oyuncu hariç 20 farklı rakip seçilir. İthal edilmiş GLB modellerin önceki lisansları aynen korunur; yeni üçüncü taraf otomobil modeli eklenmedi. Önceden bulunan modellerin farklı koşulları `assets/cars/CREDITS.md` dosyasında kalır. |
| Sesler | Mevcut sentezlenmiş araç sesleri geçerlidir. Bkz. `assets/ses/KAYNAK.md`. Yeni ses veya müzik eklenmedi. |
| Pist seçim resmi | Sahil Şehri yarışında arayüz kapatılarak alınmış Godot görüntüsü. |

Gönderilen hedef kolaj sadece kıyas için kullanıldı. Oyun paketine referans fotoğraf, dış oyun haritası, marka amblemi veya lisanslı oyun içeriği eklenmedi.

## Nivalis Geçidi ve kayma efektleri

| İçerik | Üretim ve kullanım |
| --- | --- |
| Geçit, pist çizgisi, dağ silueti, donmuş göl, kıyı şeridi, kırmızı sınır dikmeleri, turuncu oklar ve FK GAME bayrakları | FK GAME için hazırlanan özgün geometri ve desenler. Kaynak `scripts/nivalis.gd` ve `shaders/dunya/nivalis_*.gdshader`. |
| Çamlar, kaya, gökyüzü ve yüzey ayrıntıları | Depodaki dünya kitaplığından yeniden kullanılan ağaç modeli ve dokular. Mevcut CC0 kaynakları ve projenin kendi dokuları geçerli. Yeni dış model veya doku indirilmedi. |
| Kar yağışı, tekerden kalkan kar, buz yansımaları, lastik izi ve Veyra gece efektleri | Projenin kendi Godot kodu, mevcut parçacık ve yüzey kaynakları. |
| Pist ve hava seçimi görseli | `assets/ui/pist/nivalis.jpg` oyun motorunda Nivalis yarışından alınan görüntüden kesildi. Hedef kolajdan piksel alınmadı. |
| Araç ve lastik sesi | Mevcut sentezler, bkz. [ses kaynakları](../ses/KAYNAK.md). Yeni ses veya müzik yok. |

Bu eklemeler mevcut otomobillerin lisans ve atıf koşullarını değiştirmez. Önceden eklenmiş modellerin listesi [otomobil kaynaklarında](../cars/CREDITS.md) korunuyor.

1 Ocak 2027: Balkon, pencere, korkuluk, 3B seyirci/yaya meshleri, kar dokusu/shader değişiklikleri, yoğunlaştırılmış çam geometrisi ve kar izi/tozu özgün kod ve mevcut CC0 kaynaklarından türetilmiştir. Yeni harici asset/ses/doku yoktur.
