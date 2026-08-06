# Filmstore

Filmstore, bağımsız yapımlar için Netflix esintili bir yayın ve katalog sistemidir. Bu repository yalnızca uygulama kodunu, katalog verisini ve derleme otomasyonunu tutar; film dosyaları GitHub’a yüklenmez.

## Repository içeriği

- **Filmstore Viewer** — Android ve Windows izleyici uygulaması.
- **Filmstore Studio** — Android ve Windows katalog/metadata uygulaması.
- **Hugging Face medya katmanı** — video, harici ses ve altyazı dosyaları.
- **GitHub katalog katmanı** — sürümlenen `catalog/catalog.json`.
- **GitHub Actions** — Viewer ve Studio için evrensel APK ve Windows ZIP derlemeleri.
- **`handoff.md`** — mevcut durum, eksikler ve test sırası.

> Durum: MVP kaynak kodu ve workflow tanımları `main` dalındadır. Derleme sonucunun gerçekten başarılı olduğu henüz doğrulanmadığı için hazır APK/EXE varmış gibi kabul edilmemelidir. Canlı durum için repository içindeki **Actions** sekmesini kontrol edin.

## Mimari

```text
IMDb URL ── tt kimliği ──> TMDB API ── metadata/görsel ──> Studio
                                                               │
Yerel medya ── Windows Studio + Xet ──> Hugging Face          │
                                                               │
                         otomatik URL bağlama + GitHub commit ──┘
                                                               │
                                                               ▼
                                               catalog/catalog.json
                                                               │
                                                               ▼
                                         Viewer (Android + Windows)
```

## Medya biçimleri

### Tek MKV

Bir MKV içinde şunlar birlikte tutulabilir:

- görüntü,
- birden fazla dublaj/ses kanalı,
- birden fazla altyazı.

Viewer, gömülü ses ve altyazı parçalarını çalışma sırasında seçebilir.

### Ayrı dosyalar

Katalog ayrıca şu yapıyı destekler:

- ana MP4/MKV/HLS URL’si,
- ayrı dil ses dosyaları,
- ayrı SRT/VTT/ASS altyazı URL’leri.

Bu yöntem, ana filmi tekrar paketlemeden yeni dil eklemeyi kolaylaştırır.

## Metadata akışı

Studio’ya IMDb bağlantısı veya `tt...` kimliği girilir. Studio IMDb sayfasını kazımak yerine:

1. `tt` kimliğini çıkarır,
2. TMDB `/find` ile eşleşmeyi bulur,
3. film veya dizi detaylarını getirir,
4. dizi ise sezon ve bölüm bilgilerini oluşturur,
5. boş medya alanlarıyla katalog taslağına ekler.

## Otomatik yayın akışı

Windows Studio’da:

1. katalogdaki film veya bölüm seçilir,
2. ana video, harici dublaj veya altyazı türü seçilir,
3. yerel medya klasörü seçilir,
4. bağlanacak dosya seçilir,
5. **Yükle, Bağla ve Commit Et** düğmesine basılır.

Studio klasörü Hugging Face’e Xet ile yükler, seçilen dosyanın URL’sini ilgili film/bölüme bağlar ve güncel kataloğu GitHub’a commit eder.

## Hızlı başlangıç

1. Hugging Face’te bir **dataset repository** oluşturun; örnek: `apexlions16/filmstore-media`.
2. TMDB Read Access Token oluşturun.
3. `filmstore` repository’si için yalnızca **Contents: Read and write** yetkili fine-grained GitHub token oluşturun.
4. GitHub **Actions** sekmesinden `Build Viewer` ve `Build Studio` workflow’larını çalıştırın.
5. Windows Studio ZIP’ini eksiksiz çıkarın.
6. Windows’ta bir kez çalıştırın:

```powershell
python -m pip install -U huggingface_hub
```

7. Studio → Ayarlar bölümüne GitHub, TMDB ve Hugging Face bilgilerini girin.
8. IMDb linkinden yapımı içe aktarın ve taslak kataloğa ekleyin.
9. Önce 30–60 saniyelik test klasörüyle **Yükle, Bağla ve Commit Et** akışını çalıştırın.
10. Viewer’ı açıp oynatma, ileri sarma, ses dili ve altyazı değiştirmeyi test edin.

## Yerel geliştirme

Viewer:

```bash
cd apps/viewer
flutter create --platforms=android,windows --org com.filmstore --project-name filmstore_viewer .
flutter pub get
flutter run
```

Studio:

```bash
cd apps/studio
flutter create --platforms=android,windows --org com.filmstore --project-name filmstore_studio .
flutter pub get
flutter run
```

Komut satırından Hugging Face yükleme:

```bash
python -m pip install -U huggingface_hub
python tools/filmstore_uploader.py upload \
  --repo-id YOUR_NAME/YOUR_DATASET \
  --local ./media/my-film \
  --remote media/my-film
```

## Güvenlik

- Tokenları repository’ye commit etmeyin.
- Studio tokenları cihazın güvenli depolamasında tutar.
- Public Hugging Face datasetindeki medya, URL’yi bilen kişilerce indirilebilir.
- Kalıcı özel HF tokenını APK/EXE içine gömmek güvenli değildir.
- Gerçek özel erişim için ileride oturum açma ve kısa ömürlü medya yetkilendirme katmanı gerekir.

## Belgeler

- [`handoff.md`](handoff.md)
- [`ARCHITECTURE.md`](ARCHITECTURE.md)
- [`docs/STUDIO_GUIDE.md`](docs/STUDIO_GUIDE.md)
- [`docs/HUGGING_FACE_SETUP.md`](docs/HUGGING_FACE_SETUP.md)
- [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md)

## Haklar

Film, dizi, afiş, dublaj, altyazı ve diğer yapım varlıklarının hakları ilgili hak sahibinde kalır. Bu repository medya dosyaları için herhangi bir kullanım lisansı vermez.
