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
| Rakip otomobiller ve jantları | Projenin altı mevcut kurgu GT profili ve bu pist için önbelleğe alınan gövdeler ile jantlar. Yeni üçüncü taraf otomobil modeli eklenmedi. Oyuncunun kendi garaj seçimi korunur. Önceden bulunan modellerin farklı koşulları `assets/cars/CREDITS.md` dosyasında kalır. |
| Sesler | Mevcut sentezlenmiş araç sesleri geçerlidir. Bkz. `assets/ses/KAYNAK.md`. Yeni ses veya müzik eklenmedi. |
| Pist seçim resmi | Sahil Şehri yarışında arayüz kapatılarak alınmış Godot görüntüsü. |

Gönderilen hedef kolaj sadece kıyas için kullanıldı. Oyun paketine referans fotoğraf, dış oyun haritası, marka amblemi veya lisanslı oyun içeriği eklenmedi.
