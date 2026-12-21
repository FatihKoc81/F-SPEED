# Google Play için F-SPEED

Mevcut GitHub APK’sı ve güncelleyicisi ayrı kalır. Google Play dışa aktarma hedefi `com.fatihkoc.fspeed` paketini korur, Android API 36’yı hedefler ve AAB üretir. Bu hedefin kendi kendini güncelleme izni yoktur; menüdeki güncelleme düğmesi Google Play mağaza sayfasını açar.

## İmzalı AAB oluşturma

1. Godot 4.7 veya 4.8 ve aynı sürümün resmi export ve Android Gradle şablonlarını kur. Android SDK 36, Build Tools 36.1.0 ve JDK 17 kullan. Proje içinden Android Gradle şablonunu kur.
2. Play Console’da bu paket için daha önce yayımlanmış bir sürüm varsa kayıtlı yükleme anahtarını kullan. İlk kayıt ise geliştirici hesabı sahibi Play App Signing’i ve yükleme anahtarını ayarlamalı. Anahtarı, takma adı veya şifreyi sohbete ya da GitHub dosyasına yazma.
3. İmza için `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` ve `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` değerlerini güvenli çalışma ortamında tanımla. `bundletool` JAR dosyasının yerel yolunu `BUNDLETOOL_JAR` değişkenine ver.
4. `bash godot/build_play_bundle.sh` ile imzalı dosyayı oluştur. Bu komut yükleme veya yayın yapmaz.
5. Play Console’da varsa kullanılan en büyük versionCode’u doğrula. Bu dal mevcut kaynak sürümünü (8.4.2 / 79) korur; Play Console’da 79 veya üzeri kullanıldıysa hem presetlerde hem oyunda versionCode’u artır. Yüklemeden önce gerçek Android cihaz doğrulaması, geliştirici hesabı, mağaza görselleri, içerik derecelendirmesi ve veri güvenliği beyanı gerekir.

[Play hedef API](https://support.google.com/googleplay/android-developer/answer/11926878?hl=tr) · [Godot Android dışa aktarma](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)
