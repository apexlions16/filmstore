# Filmstore Handoff — 6 Ağustos 2026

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
- Harici ses ve altyazı URL’lerini değiştirme.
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
- IMDb’den eklenen yapımların katalog editöründe anında görünmesi için immutable kopyalama akışı eklendi.
- Windows Studio’da klasör seçip resmi `huggingface_hub` + Xet yükleyicisini tek düğmeyle çalıştırma.
- Windows yükleme çıktısını ve hatalarını Studio içinde gösterme.
- Android Studio’da metadata ve katalog yönetimi.

### Altyapı

- Viewer Android APK ve Windows ZIP workflow’u.
- Studio Android APK ve Windows ZIP workflow’u.
- Katalog JSON Schema doğrulama workflow’u.
- Windows artifact içine `filmstore_uploader.py` ekleme.
- Android Studio için minimum SDK 23.
- Android güvenli depolama için `android:allowBackup="false"` ayarı.
- Hugging Face/Xet masaüstü yükleyicisi.
- Kurulum, mimari ve test belgeleri.

## Doğrulanan kontroller

- `tools/filmstore_uploader.py` Python sözdizimi kontrolünden geçti.
- Mevcut `catalog/catalog.json`, Draft 2020-12 şemasına göre doğrulandı.
- Güncel `media_kit` API belgeleriyle harici ses, harici altyazı, track seçimi ve `Video` parametreleri karşılaştırıldı.

## Henüz doğrulanmayan bölüm

- Bu çalışma ortamında Flutter/Dart SDK bulunmadığı için yerel APK veya Windows derlemesi çalıştırılamadı.
- Draft doğrulama PR’ı açıldı: https://github.com/apexlions16/filmstore/pull/1
- Bağlı GitHub aracı PR için sentetik merge commit’i oluşturdu fakat hiçbir workflow run göstermedi.
- Bu nedenle başarılı APK/EXE üretildiği **iddia edilmiyor**.
- Repository içindeki **Actions** sekmesini açın. GitHub bir etkinleştirme ekranı gösterirse Actions’ı etkinleştirin; ardından `Build Viewer` ve `Build Studio` workflow’larını **Run workflow** ile çalıştırın.

Actions: https://github.com/apexlions16/filmstore/actions

## İlk yapılandırma

1. Hugging Face’te bir dataset repository oluşturun; öneri: `apexlions16/filmstore-media`.
2. MVP sırasında medyanın public olup olmayacağına karar verin.
3. TMDB Read Access Token oluşturun.
4. Yalnızca `apexlions16/filmstore` için **Contents: Read and write** yetkili fine-grained GitHub token oluşturun.
5. Windows’ta bir kez çalıştırın:

```powershell
python -m pip install -U huggingface_hub
```

6. Studio → Ayarlar bölümüne şunları girin:
   - GitHub sahibi: `apexlions16`
   - Repository: `filmstore`
   - Branch: `main`
   - Katalog yolu: `catalog/catalog.json`
   - GitHub token
   - TMDB token
   - Hugging Face dataset ID
   - Hugging Face write token
7. Önce 30–60 saniyelik bir test MKV veya MP4 yükleyin.
8. IMDb bağlantısından bir yapımı içe aktarın.
9. Hugging Face `resolve/main/...` URL’sini ilgili `videoUrl` alanına ekleyin.
10. **Taslağa Uygula** ve ardından **Commit Et** düğmesini kullanın.
11. Viewer’da oynatma, ileri sarma, ses dili ve altyazı değiştirmeyi test edin.

## Özellikle test edilmesi gerekenler

- Hugging Face URL’sinden MKV açılıyor mu?
- İleri sarınca dosya baştan mı indiriliyor, yoksa HTTP range isteğiyle devam mı ediyor?
- Türkçe ve diğer gömülü ses kanalları değişiyor mu?
- Gömülü veya harici altyazı açılıp kapatılabiliyor mu?
- Harici ses dosyası görüntüyle senkron mu?
- Dizi sezonları ve bölümleri doğru sırada mı?
- Windows ZIP eksiksiz çıkarıldığında uygulama açılıyor mu?
- Android cihazın mimarisine uygun APK kuruluyor mu?

Tam plan: [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md)

## Bilinen sınırlamalar

- Kullanıcı hesabı, profil ve izleme geçmişi senkronizasyonu yok.
- Çevrimdışı indirme yok.
- Otomatik FFmpeg dönüştürme/HLS üretimi yok.
- Kaynak dosyanın codec uyumluluğu gerçek Android cihazlarda test edilmelidir.
- Private Hugging Face medyası için güvenli oturum/signed URL gateway’i yok.
- Android uygulamasında büyük Xet film yüklemesi yok; büyük dosyalar Windows Studio’dan yüklenir.
- Windows artifact, imzalı kurulum paketi yerine ZIP’tir.
- Son uygulama ikonu, splash ve marka görselleri placeholder durumundadır.
- Gerçek medya URL’si olmadan uçtan uca oynatma doğrulanamaz.

## Sonraki geliştirme sırası

1. İlk gerçek HF videosuyla Android ve Windows oynatma testi.
2. Codec/kap formatını kesinleştirme.
3. İzleme ilerlemesi ve profiller.
4. FFmpeg paketleme ve HLS kalite seçenekleri.
5. Özel içerik için kimlik doğrulamalı medya gateway’i.
6. Android native Xet köprüsü veya güvenli yükleme servisi.
7. İmzalı Windows installer ve Play Store için AAB.
