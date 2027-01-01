# F-SPEED • Sahil Şehri

**Hızlı Yarış → Sahil Şehri → Gündüz veya Gece → Tur Yarışı veya Noktadan Noktaya → Yarışa Başla**

Veyra, FK GAME için tasarlanmış kurgu bir kıyı şehri. Seçim kartı Sis Korusu GT'nin yanındadır. Çevrimdışı hızlı yarışta oyuncunun garaj otomobili ve 20 farklı isimli yapay zekâ sürücüsü üçlü sıralar halinde başlar. Eski pistlerin dizinleri değişmez.

## İki yarış biçimi

- **Tur Yarışı** 2.871 m kapalı parkuru menüde seçilen 1, 3 veya 5 tur boyunca kullanır.
- **Noktadan Noktaya** sahil düzlüğünden çarşıdaki 2.408 m finişine uzanır. Aynı parkurun son 463 metresi bu yarışta kullanılmaz. Başlangıçtan sonra dört kontrol noktasının sırayla ve ileri yönde geçilmesi gerekir. Sprint derecesi ayrı saklanır ve tur rekorunu değiştirmez. Ödül tek tur üzerinden hesaplanır.
- Başlangıçta 17,2 m genişliğindeki cadde, ormanlık tepeden sonra çarşıda 10,9 m'ye daralır. Yaklaşık 51 m yükselti farkı vardır. Yapay zekâ çizgiyi, viraj hızını, şerit boşluğunu ve önündeki otomobille arasındaki mesafeyi izler.
- **Kamera** düğmesi takip ve kaput dahil mevcut açılar arasında geçiş yapar. Bu bölgenin kamera seçimi ayrıca saklanır. Denetleyici etkinse alt göstergeler kenarlara, dokunmatik düğmeler açıksa içeri kayar.
- Sıralama, oyuncu çevresindeki beş sürücüyü gösterir. Fark, ortak yol örneğinden ilk geçiş zamanlarıyla hesaplanır. Henüz ortak nokta yoksa mesafe ve hız tahmini kullanılır. Yol örnekleri arasındaki mesafe yaklaşık 2,05 m'dir.
- Seyirciler tribünlerde, yürüyen yayalar bariyer dışındaki kaldırımlardadır. Yelkenliler sahne dekorudur. Gece sahil üstünde havai fişek, cephelerde pencere ışıkları ve zeminde lambaların aydınlattığı bölgeler görünür.

## Tasarım araştırması

| Kaynak | Gözlem ve bu bölgedeki karşılığı |
| --- | --- |
| [CarX Street • Google Play](https://play.google.com/store/apps/details?id=com.carxtech.sr) | Mobil şehir sokakları, açık yollar ve farklı saatler. Veyra'da sahil, yokuş ve çarşı tek kesintisiz rota üzerinde. |
| [Asphalt Legends • Gameloft](https://asphaltlegends.com/ko/news/asphalt-legends-unite-is-coming) | Dinamik ışık, boya yansıması ve far efektleri. Burada araç boyası ve yol parlaması korunurken sokak ışıklarının izi yol malzemesinde hesaplanıyor. |
| [Forza Horizon 5 • Forza](https://forza.net/forzahorizon5) | Farklı çevreler arasında geçiş. Sahil ve ağaçlık tepe birbirinden farklı siluet ve görüş mesafelerine sahip. |
| [Need for Speed Heat • EA](https://news.ea.com/press-releases/press-releases-details/2019/Race-Into-the-Night-in-Need-for-Speed-Heat-Available-Worldwide-Today/default.aspx) | Yarış öncesi saat tercihi. Aynı yol gece farklı aydınlatma ve atmosferle okunabiliyor. |
| [Godot • 3B performans](https://docs.godotengine.org/en/4.4/tutorials/performance/optimizing_3d_performance.html) | Görüş mesafeleri, ayrıntı düzeyleri ve aynı modeli paylaşan nesneleri toplu çizme. |

İlk iki örnek mobil yarış görselliği için, diğer iki oyun çevre ve zaman tasarımı için incelendi. Kaynaklar oyunların açıkladığı özellikleri gösterir. Veyra'nın teknik uygulaması Godot'a özgüdür. Bölge, yarış ve mevcut serbest sürüş için bariyerli bir rota sunar. Yan sokaklara serbestçe sapılan bütün bir şehir simülasyonu içermez.

## Grafik yükü

| Ayar | Ayrıntılı palmiye sınırı | Yakın dekor | Yol parçaları | Uzak orman |
| --- | ---: | ---: | ---: | ---: |
| Düşük | 72 m | 110 m | 360 m | 340 m |
| Orta | 114 m | 175 m | 550 m | 460 m |
| Yüksek | 170 m | 270 m | 820 m | 580 m |

Mesafeler nesne grubunun merkezine göre uygulanır. Düşük ayarda ana orman iki çapraz yüzeyli ağaçlardan çizilir. Ön sırada ayrıca üç boyutlu bitkiler ve kayalar bulunur. Orta ve Yüksek ayarda yakın orman hücreleri ayrıntılı ağlara geçer. Yayalar ve palmiyeler toplu çizilir. Rakipler gövde ve tekerlek ağlarını paylaşır. Mevcut mobil çözünürlük uyarlaması korunur. 30 FPS hedefi için kare başına bütçe 33,3 ms'dir. Hedef cihazda sürüş ölçümü gereklidir.

## Derleme ve tekrar deneme

Harita ve sürüş verisi depoya dahil. Haritayı yeniden üretmek için depo kökünde NumPy, SciPy ve Pillow kurulu bir Python ortamıyla `python3 araclar/dunya/sahil_sehri.py` çalıştırılır. Yalnızca Sahil Şehri GLB ve JSON dosyaları yazılır. Godot proje dizini `godot/`.

```bash
cd godot
godot --headless --editor --import
XDG_DATA_HOME="$(mktemp -d)" SAHIL_MENU=1 godot --headless res://tools/sahil_test.tscn
XDG_DATA_HOME="$(mktemp -d)" SAHIL_Q=0 godot --headless --fixed-fps 60 res://tools/sahil_test.tscn
XDG_DATA_HOME="$(mktemp -d)" SAHIL_Q=1 SAHIL_NIGHT=1 SAHIL_SPRINT=1 godot --headless --fixed-fps 60 res://tools/sahil_test.tscn
```

Otomatik sürüş denemelerinde kayıtların etkilenmemesi için ayrı kullanıcı dizini kullanın. `--fixed-fps` sadece simülasyon adımını belirler. Ekran görüntüsü için görüntü sunucusu açıkken `--headless` seçeneğini kaldırıp `SHOT_DIR` değerini mevcut bir mutlak dizine ayarlayın. `SAHIL_PAD=1` ekrandaki dokunmatik düğmeleri gizler. `SAHIL_BENCH=1` aynı görüntülü çalıştırmada 5 ısınma karesinin ardından 20 çizimin duvar saati süresini ölçer. Test sahnesi mobil paketin dışında kalır.

Paket **com.fatihkoc.fspeed**, sürüm **106 / 8.9.0**. [Varlıklar ve kullanım koşulları](../godot/assets/dunya/KAYNAKLAR.md).

1 Ocak 2027 güncellemesi: yeni Veyra 3B seyirci, cephe ve balkon ayrıntıları, gerçek katalog rakip modelleri. Fiziğin eski kuru/yardımlı davranışı ve paket kimliği korunur; bkz. [Nivalis ve sürüş](NIVALIS-DRIFT.md).

### 8.9.0 düşük ve orta araç LOD
Veyra rakipleri özgün garaj GLB modellerini ve araç kimliklerini korur. Düşük/Orta ayarda Godot'nun içe aktardığı aynı geometriye ait sadeleştirilmiş indeksler kullanılır: yakın mesafede özgün malzeme ayrımı, uzakta altı malzeme grubu ve gölge çizimi yoktur. Yeni araç modeli, doku veya lisans eklenmemiştir. Oyuncunun ve garajın tam modeli ile Yüksek grafik ayarı korunur. Ekran karşılaştırması ve FPS ölçümü yazılımsal masaüstü render ile yapılır; telefon FPS'si değildir.
