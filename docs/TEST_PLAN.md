# Filmstore Test Planı

## 1. Test medyası

Tam filmi yüklemeden önce 30–60 saniyelik örnekler hazırlayın:

1. MP4: H.264 video + AAC ses.
2. MKV: H.264 video + iki AAC ses kanalı + iki altyazı.
3. MP4 + harici AAC + VTT.
4. İki bölümlü örnek dizi.

Kaynak dosyalar yükleme sırasında yeniden kodlanmamalı veya kalite düşürülmemelidir.

## 2. GitHub Actions ve artifact

- `Build Viewer` workflow’unu manuel çalıştırın.
- `Build Studio` workflow’unu manuel çalıştırın.
- Her workflow’da Android ve Windows job’larının yeşil olduğunu doğrulayın.
- Android artifactında şunlar bulunmalı:
  - `app-release.apk`
  - `SHA256SUMS.txt`
- Windows artifactı eksiksiz ZIP olarak indirilip çıkarılmalı.
- Windows klasöründe `SHA256SUMS.txt` bulunmalı.
- SHA-256 değerleri indirilen dosyalarla karşılaştırılmalı.

## 3. Viewer — Android

- Evrensel `app-release.apk` kurulur.
- Katalog Wi-Fi ve mobil veride açılır.
- Afiş ve arka planlar yüklenir.
- Film detay ekranı açılır.
- Dizi sezon ve bölüm seçimi çalışır.
- Oynatma başlar.
- Sürenin yaklaşık %75’ine ileri sarılır; video baştan başlamadan devam eder.
- Gömülü ses dili değiştirilir.
- Gömülü altyazı değiştirilir.
- Altyazı kapatılır.
- Harici ses ve altyazı seçilir.
- Cihaz döndürülür ve player’dan geri dönülür; çökme olmamalıdır.

## 4. Viewer — Windows

- Artifact ZIP’i eksiksiz çıkarılır; yalnızca EXE ayrı taşınmaz.
- Katalog ve görseller yüklenir.
- MKV açılır.
- MP4 açılır.
- HLS testi varsa açılır.
- Gömülü ve harici ses/al­tyazı değiştirilir.
- İleri sarma testi yapılır.
- Pencere küçültülüp büyütülür; arayüz kullanılabilir kalır.

## 5. Studio — Android

- Ayarlar kaydedilir ve yeniden başlatma sonrası korunur.
- Yanlış IMDb bağlantısı anlaşılır hata gösterir.
- Geçerli film içe aktarılır.
- Geçerli dizi sezon ve bölümleriyle içe aktarılır.
- Yapım taslak katalogda görünür.
- Geçersiz JSON taslağa uygulanamaz.
- GitHub katalog commit’i çalışır.
- Büyük Xet yükleme düğmesi Android’de aktif görünmez.

## 6. Studio — Windows otomatik akış

- Windows Studio ZIP’i eksiksiz çıkarılır.
- `python -m pip install -U huggingface_hub` çalıştırılır.
- IMDb’den test yapımı eklenir.
- **Yükleme** bölümünde film veya bölüm hedefi seçilir.
- Ana video seçilir.
- Yerel klasör seçilir ve uygun video dosyası listelenir.
- **Yükle, Bağla ve Commit Et** çalıştırılır.
- Xet logu Studio içinde görünür.
- Hugging Face dosyası açılır.
- `catalog.json` içindeki doğru film/bölüm `videoUrl` alanı güncellenir.
- GitHub’da yeni katalog commit’i görünür.
- Viewer yeniden açıldığında yapım oynar.

Aynı klasörle tekrar:

- harici Türkçe dublaj seçilir,
- dil `tr`, ad `Türkçe Dublaj` girilir,
- varsayılan parça seçeneği test edilir,
- katalogdaki `audioTracks` güncellenir,
- harici altyazı için `subtitleTracks` güncellenir.

## 7. Hugging Face sınır testleri

- Klasör yüklemesi tek HF commit’i oluşturmalı.
- Aynı klasör tekrar yüklendiğinde Xet mevcut parçaları yeniden kullanmalı.
- Herhangi bir tek klasör 9.000 dosyayı aşarsa yükleyici işlemi durdurmalı.
- Hata mesajı gereken shard sayısını göstermeli.
- Video, ses ve altyazı dosyalarının hash/boyutları kaynakla aynı kalmalı.

## 8. Hata senaryoları

- Boş video URL’si.
- 404 medya URL’si.
- Hugging Face erişim veya kota hatası.
- Yanlış HF tokenı.
- Yanlış TMDB tokenı.
- Yazma yetkisi olmayan GitHub tokenı.
- Aynı katalog kimliğiyle ikinci içe aktarma.
- Yanlış kodlamalı altyazı.
- Görüntüyle senkron olmayan harici ses.
- Python bulunamaması.
- `huggingface_hub` kurulu olmaması.
- Windows ZIP içinden `filmstore_uploader.py` dosyasının eksik çıkarılması.

Her oynatma hatasında cihaz modeli, işletim sistemi, codec, container, dosya boyutu ve kullanılan URL kaydedilmelidir.
