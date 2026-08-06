# Filmstore Studio Kullanım Kılavuzu

## 1. Gerekli hesap ve tokenlar

Studio için şunlar gerekir:

- TMDB Read Access Token,
- yalnızca `apexlions16/filmstore` repository’sine erişen fine-grained GitHub token,
- Hugging Face write token,
- Hugging Face dataset repository ID’si.

GitHub tokenında yalnızca **Contents: Read and write** yetkisi yeterlidir.

Tokenlar `catalog.json` içine yazılmaz. Studio bunları platformun güvenli depolamasında tutar.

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

Studio şu işlemleri yapar:

1. bağlantıdan `tt` kimliğini çıkarır,
2. TMDB `/find` ile eşleşen film veya diziyi bulur,
3. başlık, özgün başlık, özet, yıl, tür, puan, afiş, arka plan ve oyuncuları getirir,
4. dizi ise sezonları ve bölümleri getirir,
5. her film veya bölüm için boş medya alanı oluşturur,
6. **Taslak Kataloğa Ekle** ile JSON taslağına ekler.

IMDb sayfası HTML olarak kazınmaz.

## 4. Windows Studio’dan Hugging Face’e yükleme

Windows artifact ZIP’ini eksiksiz çıkarın. Bilgisayarda bir kez şunu çalıştırın:

```powershell
python -m pip install -U huggingface_hub
```

Studio’da:

1. **Yükleme** bölümünü açın.
2. Hugging Face hedef klasörünü yazın; örnek: `media/film-id`.
3. **Medya Klasörünü Seç** düğmesine basın.
4. İçinde video, ses ve altyazı bulunan yerel klasörü seçin.
5. **Şimdi Yükle** düğmesine basın.
6. Yükleme çıktısını Studio içindeki log alanından takip edin.
7. İşlem sonunda yazdırılan `resolve/main/...` URL’sini kopyalayın.

Studio, HF tokenını komut satırı argümanı olarak yazdırmaz; yalnızca yükleyici işleminin ortam değişkenine aktarır.

### Android Studio sınırlaması

Android sürümü metadata ve GitHub katalog işlemlerini yapar. Büyük video dosyalarını Xet ile yüklemek için Windows Studio kullanılır. Android’de resmi, bakımı yapılan bir Dart/Flutter Xet istemcisi bulunmadığı için uygulama büyük film yüklemesini destekliyormuş gibi göstermez.

## 5. Önerilen Hugging Face klasör yapısı

```text
media/
  film-id/
    master.mkv
    audio/
      tr.aac
      en.aac
    subtitles/
      tr.vtt
      en.vtt
  series-id/
    season-01/
      episode-01.mkv
      episode-02.mkv
```

## 6. Tek MKV kullanımı

Bir MKV içinde video, birden fazla ses dili ve birden fazla altyazı bulunabilir:

```json
"media": {
  "container": "mkv",
  "videoUrl": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/master.mkv",
  "audioTracks": [],
  "subtitleTracks": []
}
```

Bu durumda Viewer, MKV içindeki gömülü parçaları player üzerinden listeler.

## 7. Harici ses ve altyazı kullanımı

Harici altyazı örneği:

```json
{
  "language": "tr",
  "label": "Türkçe",
  "url": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/subtitles/tr.vtt",
  "default": true
}
```

Harici ses örneği:

```json
{
  "language": "tr",
  "label": "Türkçe Dublaj",
  "url": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/audio/tr.aac",
  "default": true
}
```

Harici ses dosyasının süre, başlangıç noktası ve senkronu görüntüyle aynı olmalıdır.

## 8. Kataloğu GitHub’a yayınlama

1. Katalog JSON’unu düzenleyin.
2. **Taslağa Uygula** düğmesine basın.
3. JSON hatası yoksa **Commit Et** düğmesine basın.
4. Studio mevcut GitHub blob SHA’sını okur.
5. Contents API ile güvenli bir güncelleme commit’i oluşturur.

Viewer yeniden açıldığında `main` dalındaki güncel kataloğu okur.

## 9. İlk gerçek test

Tam filmi yüklemeden önce 30–60 saniyelik bir test klibi kullanın:

- H.264 video,
- AAC ses,
- iki farklı ses dili,
- en az bir altyazı,
- tercihen MKV ve MP4 olmak üzere iki varyant.

Ardından ileri sarma, ses değiştirme, altyazı değiştirme ve altyazıyı kapatma işlemlerini hem Android hem Windows Viewer’da deneyin.
