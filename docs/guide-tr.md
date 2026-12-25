# Boreal kullanım kılavuzu

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | <strong>Türkçe</strong><br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## İzlemeye başlama

1. [En son sürümden](https://github.com/NeverStock/Boreal/releases/latest) DMG ve SHA-256 dosyalarını indirin. Açmadan önce [disk görüntüsünü doğrulayın](../SECURITY.md). Bu deneysel sürümde Developer ID imzası ve Apple onayı yoktur. Gatekeeper açık kalsın. Kaynağa güvenmiyorsanız, sağlama toplamı eşleşmiyorsa veya macOS kötü amaçlı yazılım ya da hasar bildiriyorsa durun.

   Boreal 2.30 için iki dosyayı da İndirilenler’e kaydedin. Terminal’de bu komutu çalıştırın. Beklenen sonuç `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. macOS 13 veya sonrasında DMG’yi açıp <strong>Boreal Installer</strong> öğesine çift tıklayın. Yükleyici macOS dilini kullanır. Dili değiştirmek için küre simgesine tıklayın. <strong>İzleme</strong> → <strong>Boreal’i yükle</strong> → <strong>Boreal’i aç</strong> yolunu izleyin. Boreal yönetici izni gerektirmeden `~/Applications` klasörüne yüklenir. Soğutmayı macOS yönetir. Yükleyiciden çıkın ve disk görüntüsünü çıkarın.

Menü çubuğundaki simgeye tıklayın. Grafik son bir dakikadaki CPU ve GPU sıcaklıklarını gösterir. Desteklenen Apple çipli Mac’lerde <strong>SoC gücü</strong> çipin anlık gücünü watt cinsinden tahmin eder. Diğer bileşenlerin tüketimini veya pilin boşalma hızını ölçmez.

<strong>0 RPM</strong> fanın durduğunu, çizgi ise ölçüm olmadığını gösterir. Fansız Mac’lerde bu bölüm gizlidir. [Sensör desteğine](../COMPATIBILITY.md#reading-the-display) bakın.

## Menü çubuğunu özelleştirme

Dişli simgesine tıklayarak veya <strong>⌘,</strong> tuşlarına basarak <strong>Ayarlar</strong> bölümünü açın. <strong>Dil</strong> altında <strong>Sistem</strong> veya bir dil seçin. <strong>Menü çubuğu</strong> bölümünde bir görünüm seçin.

- <strong>Simge ve veriler</strong> — Simgeyi ve anlık değerleri gösterir. Çip gücü varsa ayrı olarak gizlenebilir.
- <strong>Yalnızca simge</strong> — Yalnızca simgeyi gösterir.
- <strong>Tümünü gizle</strong> — Öğeyi kaldırır. Pencereyi tekrar görmek için Uygulamalar’dan Boreal’ı açın.

Soğutmayı macOS yönetirken bile simge en hızlı fanın devrine göre döner. Hiçbir sensör sıfırın üzerinde bir hız bildirmiyorsa durur. Simge gizlendiğinde, ekran uyuduğunda veya Hareketi Azalt açıkken animasyon duraklar. Boreal denetimin macOS’e döndüğünü doğrulayamazsa öncelikle uyarıyı gösterir.

Son pencereyi kapatmak pencere işlemini sonlandırır. İzleme devam eder. Boreal’dan çıkmak için <strong>⌘Q</strong> tuşlarına basın.

## Mac’im performansı kısıtlıyor mu?

Grafiğin altındaki <strong>Isıl kısıtlama</strong> satırına tıklayın. Ayrıntılarda macOS’in termal durumu, CPU hızı ve zamanlama sınırları ile varsa GPU’nun termal sınırı görünür.

| Durum | Anlamı |
| --- | --- |
| <strong>Algılanmadı</strong> | Şu anda belirti yok. Kısa yavaşlamalar veya tek çekirdekteki kısıtlamalar saptanamayabilir. |
| <strong>Ölçülüyor…</strong> | Boreal karşılaştırma için bir başlangıç düzeyi belirliyor. |
| <strong>Etkin</strong> | macOS performansı etkileyen ciddi veya kritik bir termal yük bildiriyor. |
| <strong>Etkin (GPU)</strong> | GPU’nun ısı denetleyicisi performans sınırı bildiriyor. |
| <strong>Performans düşüşü</strong> | Yoğun yükte aynı etkin çekirdek kümesi tekrar tekrar daha düşük performans düzeylerinde çalışıyor. |
| <strong>Olası (CPU)</strong> | Düşüş termal yük artışıyla aynı anda oluyor veya CPU sıcakken sürüyor. Bu bir tahmindir. |
| <strong>CPU sınırı doğrulandı</strong> | macOS, CPU hızının veya ayrılan işlem süresinin %100’ün altında sınırlandığını bildiriyor. Güç yönetimi de buna neden olabilir. |
| <strong>Veri yok</strong> | Ölçüm alınamıyor. |

`Mac17,9` modelinde <strong>Yük altındaki CPU</strong> deneyseldir. Yük altında yaklaşık 4 saniyede, sıcaklık yükseldiğinde 2 saniyede bir kontrol yapar. Düşük yükte duraklar. Yeşil belirti olmadığını, sarı yavaşlamayı, turuncu olası kısıtlamayı, kırmızı doğrulanmış sınırı gösterir. Özette sistemin termal durumu ve GPU sınırları önceliklidir. Ayrıntılardaki <strong>CPU sınır sinyali</strong> tek başına yavaşlama kanıtı değildir.

Doğrulanmış fan profili olan bir Mac serinken grafik yaklaşık 2 saniyede bir güncellenip iki ölçümü birden gösterebilir. Denetim ve tanılama her döngüde sürer. Artan yük, uyarılar ve denetim değişiklikleri hemen görünür. Yalnızca izleme yapılan kurulumlarda yenileme sıklığı değişmez.

Ek CPU kontrolü yalnızca pencere görünürken çalışır. Tek başına sıcaklık göstergeyi tetiklemez. [Sinyallerle ilgili ayrıntılara](../COMPATIBILITY.md#throttling-signals) bakın.

## Deneysel fan denetimi

<strong>İzleme ve fan denetimi</strong> yalnızca yerel arm64 modunda çalışan, `Mac17,9` kimlikli M5 Pro MacBook Pro’da kullanılabilir. Ayrı kurulum ve yönetici onayı gerekir. Önce [kurulum ve kurtarma kılavuzunu](../CONTROL.md) okuyun. Günlük kullanım ve uyumluluk raporları için <strong>İzleme</strong> seçin.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/tr-dark.png">
    <img src="../images/guides/tr-light.png" width="480" alt="Benzetim verileriyle fan denetimi, 85 °C eşik, erken başlatma ve 77 °C’de macOS’e dönüş">
  </picture>
</p>

<strong>Otomatik soğutma</strong> seçeneğini açın ve <strong>Ana eşik</strong> için 75, 80 veya 85 °C seçin. Otomatik dönüş açıksa sıcaklık 10 saniye boyunca dönüş değerinde veya altında kaldığında denetim macOS’e geçer. Yük yeniden artarsa kontrol 3 saniye daha sürebilir. Otomatik dönüş kapalıysa soğuma tek başına denetimi geri vermez. Elle devretmek için <strong>Otomatik soğutma</strong> seçeneğini kapatın ve denetimin macOS’e geçtiğini doğrulayın.

<strong>macOS’e dönüş</strong> anahtarı otomatik devri açıp kapatır. Sıcaklığa tıklayıp bir tam sayı girin. Kaydetmek için <strong>Return</strong> tuşuna basın veya başka bir alana geçin. <strong>Esc</strong> değişikliği iptal eder. Geçersiz girişte eski değer geri gelir. Eşik 85 °C ise 55–84 °C arasında 1 °C adımlarla seçim yapabilirsiniz. Ana eşiği değiştirmek sıcaklık farkını korur.

[Fan eğrisi](../images/guides/tr-curve.png) CPU ve GPU sıcaklıklarından yüksek olanı kullanır. Eşik 85 °C ve dönüş 77 °C iken çip gücü 3 saniye boyunca en az 35 W olursa <strong>Erken</strong> modu soğutmayı 78 °C’de başlatabilir.

Eğri fanların tepkisini belirler. Fabrika çıkışı termal sınırlar korunur. En yüksek sıcaklık yüke ve soğutma kapasitesine bağlıdır. [Üç dakikalık M5 Pro testinde](benchmark.md) sıcaklık, performans ve fan devirlerini karşılaştırın.

## Güncellemeleri denetleme

2.30 sürümünden itibaren Boreal çalışırken günde bir kez GitHub’daki kararlı sürümleri denetler. Bu özelliği kapatmak için ayarlarda <strong>Her gün güncellemeleri denetle</strong> seçeneğini kapatın. Elle denetlemek için ayarlarda veya menü çubuğu simgesine sağ tıkladığınızda <strong>Güncellemeleri Denetle…</strong> komutunu seçin. 2.29 ve daha eski sürümlerde [yükleyiciyi bir kez elle indirin](https://github.com/NeverStock/Boreal/releases/latest).

1. Sürümleri, dosya boyutunu ve GitHub yayınındaki dilde sunulan notları inceleyin. Ertelemek için <strong>Daha sonra</strong>, ayrıntılar için <strong>GitHub’da aç</strong> seçin.
2. <strong>İndir</strong> düğmesine tıklayın. Boreal, DMG boyutunu ve SHA-256 değerini GitHub verileriyle karşılaştırır. Eşleşme dosya bütünlüğünü doğrular ancak yayıncının kimliğini kanıtlamaz. [Güvenlik notlarını](../SECURITY.md#release-checks) okuyun.
3. Sürüme güveniyorsanız <strong>Yükleyiciyi aç</strong> düğmesine tıklayın. Boreal görüntüyü tekrar doğrular ve macOS’ten yükleyiciyi açmasını ister. Gatekeeper açık kalsın. Kötü amaçlı yazılım veya hasar uyarısında durun.
4. Fan denetimi kullanıyorsanız önce [korumalı kurulum adımlarını](../CONTROL.md#set-up-from-the-disk-image) izleyin ve fanları macOS’in yönettiğini doğrulayın. <strong>Boreal’i güncelle</strong> seçmeden önce <strong>⌘Q</strong> ile Boreal’dan çıkın. Korumalı dosyalar için yönetici onayı gerekir. Uygulamayı yeniden açın, yükleyiciden çıkın ve disk görüntüsünü çıkarın.

## Güncelleme, geri alma ve kaldırma

Güvenilir bir DMG kopyasını saklayın. Bu adımlar `~/Applications` klasöründeki <strong>İzleme</strong> kurulumu içindir. Korumalı kurulumda [kurtarma kılavuzunu](../CONTROL.md) kullanın.

- Boreal’dan çıkın, [yeni görüntüyü doğrulayın](../SECURITY.md), <strong>Boreal Installer</strong> uygulamasını açın ve <strong>Boreal’i güncelle</strong> seçin. Önceki sürüm `~/Applications/.Boreal.previous` konumuna kaydedilir. Sonraki güncellemeden önce başka yere taşıyın.
- Boreal’dan çıkıp yükleyicide <strong>İşlemler</strong> → <strong>Güncellemeyi geri al</strong> seçin. Geçerli sürüm yedek olur.
- <strong>Oturum açıldığında başlat</strong> seçeneğini kapatın, Boreal’dan çıkın ve <strong>İşlemler</strong> → <strong>Boreal’i kaldır…</strong> seçin. Tercihler ve yedekler korunur.

## Uyumluluk raporu gönderme

[Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml) yolunu izleyin. Fansız ve Intel işlemcili Mac’lerden gelen raporlar özellikle yararlıdır. [Raporlama kılavuzunu](../COMPATIBILITY.md#share-a-result) izleyin. Seri numaralarını, kullanıcı adlarını ve diğer kişisel bilgileri eklemeyin.

[Boreal ana sayfası](../README.md) | [Sürüm notları](../CHANGELOG.md) | [Güvenlik sorunu bildir](../SECURITY.md#reporting)
