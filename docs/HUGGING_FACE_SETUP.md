# Hugging Face Medya Deposu Kurulumu

## Önerilen repository

Medya için bir **dataset repository** oluşturun. Örnek:

```text
apexlions16/filmstore-media
```

Önerilen yapı:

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
      episode-01/
        episode-01.mkv
        audio/tr.aac
        subtitles/tr.vtt
```

## Windows Studio kurulumu

Windows Studio artifact ZIP’ini eksiksiz çıkarın. Bilgisayarda bir kez çalıştırın:

```powershell
py -m pip install -U huggingface_hub
```

Studio → **Ayarlar** bölümüne Hugging Face dataset ID’sini ve write tokenını kaydedin. Normal kullanımda tokenı PowerShell’e elle yazmanız gerekmez.

## Otomatik Studio akışı

Windows Studio’daki **Yükleme** ekranı:

1. katalogdaki film veya bölümü seçer,
2. ana video, harici ses veya altyazı türünü seçtirir,
3. yerel klasörü tarar,
4. seçilen klasörü Hugging Face’e yükler,
5. seçilen dosyanın `resolve/main/...` URL’sini oluşturur,
6. URL’yi doğru film veya bölüme bağlar,
7. güncel kataloğu GitHub’a commit eder.

Yükleme sırasında medya yeniden kodlanmaz; video, ses ve altyazı dosyaları olduğu gibi gönderilir.

## Komut satırı kullanımı

Studio dışında yükleme yapmak için:

```powershell
$env:HF_TOKEN="hf_your_write_token"
py tools/filmstore_uploader.py upload `
  --repo-id apexlions16/filmstore-media `
  --local "D:\Filmstore\my-film" `
  --remote "media/my-film"
```

Klasör yüklemesi tek bir Hub commit’i olarak gönderilir. Komut tamamlandığında bir `resolve/main/...` URL şablonu yazdırılır.

## 9.000 dosya güvenlik sınırı

Filmstore yükleyicisi, tek bir dizinde varsayılan olarak **9.000’den fazla dosya** varsa yüklemeyi başlatmaz. Bu, çok büyük klasörlerin tek dizinde yığılmasını önlemek için proje tarafından seçilmiş güvenli sınırdır.

Örnek shard düzeni:

```text
subtitles/
  part-001/
  part-002/
  part-003/
```

Sınır aşılırsa yükleyici gereken en az shard sayısını logda gösterir. Toplam proje dosyası 9.000’i aşabilir; sınır her klasör için ayrı uygulanır.

## Public ve private medya

### Public dataset

- MVP için en basit yöntemdir.
- Viewer doğrudan `resolve/main/...` URL’sini oynatabilir.
- URL’yi bilen kişiler dosyayı indirebilir.

### Private dataset

- Her medya ve HTTP range isteğinde yetkilendirme gerekir.
- Kalıcı HF read tokenını APK veya EXE içine gömmek güvenli değildir.
- Gerçek özel erişim için oturum açmalı bir gateway veya kısa ömürlü medya URL’si katmanı gerekir.

## Büyük dosya notları

- Önce 30–60 saniyelik kısa bir test klibi yükleyin.
- Resmî `huggingface_hub` yükleme yolu Xet kullanır; veriyi parçalara ayırır, yinelenen parçaları yeniden kullanır ve başarısız yüklemeyi aynı komutu yeniden çalıştırarak sürdürebilir.
- Normal bilgisayarda varsayılan uyarlanabilir eşzamanlılığı kullanın.
- `--high-performance`, `HF_XET_HIGH_PERFORMANCE=1` ayarını açar. Bu mod yüksek bant genişliği ve çok yüksek RAM bulunan makineler içindir; sıradan bilgisayarda varsayılan kapalı kalmalıdır.
- Gerçek ileri sarma ve HTTP range davranışı, yüklenen dosyanın tam URL’siyle Android ve Windows cihazlarda test edilmelidir.
