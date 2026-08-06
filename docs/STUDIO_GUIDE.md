# Filmstore Studio Kullanım Kılavuzu

## 1. Gerekli hesap ve tokenlar

Studio için şunlar gerekir:

- TMDB Read Access Token,
- yalnızca `apexlions16/filmstore` repository’sine erişen fine-grained GitHub token,
- Hugging Face write token,
- Hugging Face dataset repository ID’si.

GitHub tokenında yalnızca **Contents: Read and write** yetkisi yeterlidir. Tokenlar `catalog.json` içine yazılmaz; Studio bunları cihazın güvenli depolamasında tutar.

## 2. Ayarlar

Studio → **Ayarlar** bölümüne şunları girin:

```text
GitHub sahibi: apexlions16
GitHub repo: filmstore
GitHub branch: main
Katalog yolu: catalog/catalog.json
Hugging Face dataset ID: KULLANICI/filmstore-media
```

Ardından GitHub, TMDB ve Hugging Face tokenlarını kaydedin.

## 3. IMDb bağlantısından yapım ekleme

Örnek:

```text
https://www.imdb.com/title/tt1234567/
```

Studio:

1. bağlantıdan `tt` kimliğini çıkarır,
2. TMDB `/find` ile eşleşen film veya diziyi bulur,
3. başlık, özet, yıl, tür, puan, afiş, arka plan ve oyuncuları getirir,
4. dizi ise sezonları ve bölümleri getirir,
5. her film veya bölüm için boş medya alanı oluşturur,
6. **Taslak Kataloğa Ekle** ile yapımı katalog taslağına ekler.

IMDb sayfası HTML olarak kazınmaz.

## 4. Windows Studio’da tek işlemle yükleme

Windows artifact ZIP’ini eksiksiz çıkarın. Bilgisayarda bir kez şunu çalıştırın:

```powershell
python -m pip install -U huggingface_hub
```

Ardından Studio’da:

1. **Yükleme** bölümünü açın.
2. Katalog hedefini seçin:
   - bir film,
   - veya belirli bir dizi bölümü.
3. Bağlanacak medya türünü seçin:
   - ana video,
   - harici ses/dublaj,
   - harici altyazı.
4. Ses veya altyazı için dil kodu ve görünen adı girin.
5. **Medya Klasörünü Seç** düğmesiyle yerel klasörü açın.
6. Studio klasörü tarar ve seçilen medya türüne uygun dosyaları listeler.
7. Kataloğa bağlanacak dosyayı seçin.
8. **Yükle, Bağla ve Commit Et** düğmesine basın.

Tek işlemde şunlar yapılır:

- klasör resmi `huggingface_hub` + Xet akışıyla Hugging Face’e yüklenir,
- seçilen dosyanın `resolve/main/...` URL’si hesaplanır,
- film veya bölümün `media` alanı güncellenir,
- harici ses/al­tyazı parçası gerekiyorsa dil bilgisi eklenir,
- güncel katalog GitHub’a commit edilir.

HF tokenı komut satırı argümanı olarak yazdırılmaz; yalnızca yükleyici işleminin ortam değişkenine aktarılır.

### Aynı klasörü tekrar seçmek

Önce ana videoyu, ardından aynı klasördeki dublaj ve altyazıları ayrı ayrı bağlayabilirsiniz. Xet daha önce yüklenen içerikleri parça bazında tanıyıp tekrar aktarımı azaltır.

### Android Studio sınırlaması

Android sürümü IMDb metadata ve GitHub katalog işlemlerini yapar. Büyük video dosyalarının Xet yüklemesi Windows Studio’da gerçekleştirilir. Android’de bakımı yapılan resmi bir Dart/Flutter Xet istemcisi bulunmadığı için büyük film yüklemesi destekleniyormuş gibi gösterilmez.

## 5. Önerilen yerel klasör yapısı

```text
my-film/
  master.mkv
  audio/
    tr.aac
    en.aac
  subtitles/
    tr.vtt
    en.vtt
```

Dizi bölümü örneği:

```text
episode-01/
  episode-01.mkv
  audio/tr.aac
  subtitles/tr.vtt
```

## 6. Tek MKV kullanımı

Bir MKV içinde video, birden fazla ses dili ve birden fazla altyazı bulunabilir. **Ana video** olarak MKV seçildiğinde Studio yalnızca ana URL’yi kataloğa yazar; Viewer gömülü parçaları player üzerinden listeler.

Örnek katalog sonucu:

```json
"media": {
  "container": "mkv",
  "videoUrl": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/master.mkv",
  "audioTracks": [],
  "subtitleTracks": []
}
```

## 7. Harici ses ve altyazı

Studio’da **Harici ses / dublaj** seçildiğinde oluşacak kayıt:

```json
{
  "language": "tr",
  "label": "Türkçe Dublaj",
  "url": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/audio/tr.aac",
  "default": true
}
```

**Harici altyazı** seçildiğinde aynı yapı `subtitleTracks` içine yazılır.

Harici ses dosyasının süre, başlangıç noktası ve senkronu görüntüyle aynı olmalıdır.

## 8. Manuel katalog düzenleme

Otomatik akış dışında gerektiğinde **Katalog** bölümündeki JSON editörü kullanılabilir:

1. JSON’u düzenleyin.
2. **Taslağa Uygula** düğmesine basın.
3. JSON geçerliyse **Commit Et** düğmesine basın.

Studio mevcut GitHub blob SHA’sını okuyup Contents API ile güvenli güncelleme commit’i oluşturur.

## 9. İlk gerçek test

Tam filmi yüklemeden önce 30–60 saniyelik bir test klibi kullanın:

- H.264 video,
- AAC ses,
- iki farklı ses dili,
- en az bir altyazı,
- tercihen MKV ve MP4 olmak üzere iki varyant.

Ardından ileri sarma, ses değiştirme, altyazı değiştirme ve altyazıyı kapatma işlemlerini hem Android hem Windows Viewer’da deneyin.
