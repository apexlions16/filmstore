# Filmstore Handoff — 6 Ağustos 2026

## Ana bağlantılar

- Repository: https://github.com/apexlions16/filmstore
- GitHub Actions: https://github.com/apexlions16/filmstore/actions
- Güncel doğrulama PR’ı: https://github.com/apexlions16/filmstore/pull/2
- Test planı: [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md)
- Studio kılavuzu: [`docs/STUDIO_GUIDE.md`](docs/STUDIO_GUIDE.md)
- Hugging Face kılavuzu: [`docs/HUGGING_FACE_SETUP.md`](docs/HUGGING_FACE_SETUP.md)

## Bu aşamada tamamlananlar

### Viewer — Android ve Windows

- Flutter tabanlı ortak kaynak kodu.
- Netflix esintili koyu arayüz.
- Öne çıkan yapım alanı, yatay içerik rafları ve arama.
- Film/dizi detay ekranı.
- Sezon ve bölüm seçimi.
- GitHub’daki `catalog/catalog.json` dosyasını uzaktan okuma.
- `media_kit` ile HTTP üzerinden oynatma.
- MKV, MP4 ve HLS kaynaklarının katalogda tanımlanması.
- MKV içindeki gömülü ses ve altyazı parçalarını değiştirme.
- Harici dublaj/ses ve altyazı URL’lerini değiştirme.
- Altyazıyı kapatma.
- Katalog ve oynatma hata ekranları.

### Studio — Android ve Windows

- Flutter tabanlı ortak kaynak kodu ve modüler sayfa yapısı.
- GitHub, TMDB ve Hugging Face tokenlarını güvenli cihaz depolamasında saklama.
- IMDb bağlantısından veya `tt...` kimliğinden metadata içe aktarma.
- TMDB üzerinden film/dizi, afiş, arka plan, oyuncu, sezon ve bölüm bilgilerini alma.
- Katalog JSON editörü ve temel doğrulama.
- GitHub Contents API ile `catalog/catalog.json` dosyasını commit etme.
- GitHub yazma isteğinde `ref` sorgusunun yanlış taşınması sorunu düzeltildi.
- IMDb’den eklenen yapımların katalog editöründe anında görünmesi için immutable kopyalama akışı.
- Android Studio’da IMDb metadata ve GitHub katalog yönetimi.

### Windows Studio otomatik medya akışı

Windows Studio’da artık normal kullanımda URL’yi elle kopyalayıp JSON’a yapıştırmak gerekmez:

1. katalogdaki film veya belirli dizi bölümü seçilir,
2. ana video, harici ses/dublaj veya harici altyazı seçilir,
3. yerel medya klasörü seçilir,
4. Studio klasörü tarayıp uygun dosyaları listeler,
5. bağlanacak dosya seçilir,
6. **Yükle, Bağla ve Commit Et** düğmesine basılır,
7. klasör resmî `huggingface_hub` + Xet akışıyla Hugging Face’e yüklenir,
8. seçilen dosyanın `resolve/main/...` URL’si hesaplanır,
9. doğru film veya bölümün `media`, `audioTracks` ya da `subtitleTracks` alanı güncellenir,
10. güncel katalog GitHub’a otomatik commit edilir.

Yükleme çıktısı ve hatalar Studio içindeki log alanında gösterilir. Hugging Face tokenı komut satırına yazılmaz; yalnızca yükleyici işleminin ortam değişkenine aktarılır.

### Hugging Face/Xet yükleyici

- Kaynak video, ses veya altyazı yeniden kodlanmaz; kalite düşürülmez.
- Klasör tek bir Hugging Face commit’i olarak gönderilir.
- Xet parça deduplikasyonu ve yeniden çalıştırarak devam etme akışı kullanılır.
- Her klasör için varsayılan güvenli sınır 9.000 dosyadır.
- Bir klasör sınırı aşarsa yükleyici gereken en az shard sayısını gösterip işlemi durdurur.
- Normal bilgisayarda yüksek performans modu varsayılan olarak kapalıdır.

### Derleme altyapısı

- Viewer için Android ve Windows workflow’u.
- Studio için Android ve Windows workflow’u.
- Android’de cihaz mimarisi seçtirmeyen tek evrensel `app-release.apk`.
- Windows’ta tam çalışma klasörünü içeren artifact ZIP’i.
- Android ve Windows artifactlarında `SHA256SUMS.txt`.
- Artifact saklama süresi 30 gün.
- Katalog JSON Schema doğrulama workflow’u.
- Windows Studio artifactına `filmstore_uploader.py` ve kurulum notu ekleme.
- Android Studio minimum SDK 23.
- Android güvenli depolaması için `android:allowBackup="false"`.

## Kesin doğrulanan kontroller

- `tools/filmstore_uploader.py` Python sözdizimi kontrolünden geçti.
- 9.000 dosya klasör sınırı ve shard hesaplama mantığı yapay klasörle test edildi.
- Mevcut `catalog/catalog.json`, Draft 2020-12 şemasına göre doğrulandı.
- Güncel `media_kit` API belgeleriyle gömülü/harici ses, altyazı, track seçimi ve `Video` parametreleri karşılaştırıldı.
- Güncel `file_picker` klasör seçimi ve `flutter_secure_storage` Android gereksinimleriyle kaynak kodu karşılaştırıldı.

## Henüz doğrulanmayan bölüm

- Bu çalışma ortamında Flutter/Dart SDK bulunmadığı için yerel APK veya Windows derlemesi çalıştırılamadı.
- İlk doğrulama PR’ı eski tabanda kaldığı için kapatıldı.
- Güncel `main` commit’inden temiz doğrulama PR’ı açıldı: https://github.com/apexlions16/filmstore/pull/2
- PR #2 birleştirilebilir durumda ve Viewer/Studio yollarını değiştiren iki tetikleyici dosya içeriyor.
- Bağlı GitHub aracı sentetik merge commit’i oluşturdu fakat yine hiçbir workflow run göstermedi.
- Bu nedenle başarılı APK/EXE üretildiği **iddia edilmiyor**.
- Repository içindeki **Actions** sekmesini açın. GitHub bir etkinleştirme ekranı gösterirse Actions’ı etkinleştirin; ardından `Build Viewer` ve `Build Studio` workflow’larını **Run workflow** ile çalıştırın.

## İlk yapılandırma

1. Hugging Face’te bir dataset repository oluşturun; öneri: `apexlions16/filmstore-media`.
2. MVP sırasında medyanın public olup olmayacağına karar verin.
3. TMDB Read Access Token oluşturun.
4. Yalnızca `apexlions16/filmstore` için **Contents: Read and write** yetkili fine-grained GitHub token oluşturun.
5. GitHub Actions’tan Viewer ve Studio artifactlarını oluşturun.
6. Windows Studio ZIP’ini eksiksiz çıkarın.
7. Windows’ta bir kez çalıştırın:

```powershell
python -m pip install -U huggingface_hub
```

8. Studio → Ayarlar bölümüne şunları girin:
   - GitHub sahibi: `apexlions16`
   - Repository: `filmstore`
   - Branch: `main`
   - Katalog yolu: `catalog/catalog.json`
   - GitHub token
   - TMDB token
   - Hugging Face dataset ID
   - Hugging Face write token
9. IMDb bağlantısından yapımı içe aktarın ve taslak kataloğa ekleyin.
10. Önce 30–60 saniyelik test klasörüyle **Yükle, Bağla ve Commit Et** akışını çalıştırın.
11. Viewer’da oynatma, ileri sarma, ses dili ve altyazı değiştirmeyi test edin.

## Özellikle test edilmesi gerekenler

- Hugging Face URL’sinden MKV açılıyor mu?
- İleri sarınca dosya baştan mı indiriliyor, yoksa HTTP range isteğiyle devam mı ediyor?
- Türkçe ve diğer gömülü ses kanalları değişiyor mu?
- Gömülü veya harici altyazı açılıp kapatılabiliyor mu?
- Harici ses dosyası görüntüyle senkron mu?
- Dizi sezonları ve bölümleri doğru sırada mı?
- Otomatik yükleme sonrası doğru film/bölüm URL’si güncelleniyor mu?
- GitHub katalog commit’i oluşuyor mu?
- Windows ZIP eksiksiz çıkarıldığında uygulama açılıyor mu?
- Evrensel Android APK kuruluyor mu?
- Artifact SHA-256 değerleri eşleşiyor mu?

## Bilinen sınırlamalar

- Kullanıcı hesabı, profil ve izleme geçmişi senkronizasyonu yok.
- Çevrimdışı indirme yok.
- Otomatik FFmpeg dönüştürme veya HLS kalite varyantı üretimi yok; kaynak kalite olduğu gibi korunur.
- Kaynak dosyanın codec uyumluluğu gerçek Android cihazlarda test edilmelidir.
- Private Hugging Face medyası için güvenli oturum veya kısa ömürlü URL gateway’i yok.
- Android uygulamasında büyük Xet film yüklemesi yok; büyük dosyalar Windows Studio’dan yüklenir.
- Windows artifact, imzalı kurulum paketi yerine ZIP’tir.
- Son uygulama ikonu, splash ve marka görselleri placeholder durumundadır.
- Gerçek medya URL’si olmadan uçtan uca oynatma doğrulanamaz.

## Sonraki geliştirme sırası

1. İlk gerçek HF videosuyla Android ve Windows oynatma testi.
2. Codec/container standardını kesinleştirme.
3. İzleme ilerlemesi ve profiller.
4. İsteğe bağlı FFmpeg paketleme ve HLS kalite seçenekleri.
5. Özel içerik için kimlik doğrulamalı medya gateway’i.
6. Android native Xet köprüsü veya güvenli yükleme servisi.
7. İmzalı Windows installer ve Play Store için AAB.
