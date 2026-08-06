# Filmstore

Filmstore is a self-hosted streaming platform for an independent filmmaker. The repository contains:

- **Filmstore Viewer** — Android APK and Windows desktop viewer.
- **Filmstore Studio** — Android APK and Windows desktop catalog/metadata manager.
- **Hugging Face media storage** — video, optional external audio and subtitle files.
- **GitHub catalog** — a versioned `catalog/catalog.json` consumed by the viewer.
- **GitHub Actions** — reproducible Android and Windows builds.

> Current milestone: **MVP foundation**. The viewer, multilingual track model, IMDb-link-to-TMDB importer, catalog editor, desktop Xet uploader and CI pipelines are included. See [`handoff.md`](handoff.md) for exactly what is ready and what must be configured/tested.

## Architecture

```text
IMDb URL ──extract tt-id──> TMDB API ──metadata/images──> Studio
                                                     │
Local media ──desktop Xet uploader──> Hugging Face  │
                                                     ▼
                                      GitHub catalog/catalog.json
                                                     │
                                                     ▼
                              Viewer (Android + Windows)
```

### Why this design?

- IMDb's official real-time API is an AWS Data Exchange product. The Studio therefore accepts an IMDb URL/ID, then uses TMDB's `/find/{imdb_id}` endpoint for practical metadata lookup.
- `media_kit` is used for broad container/codec support and runtime audio/subtitle track selection.
- MKV can be used as a single file when it contains all audio and subtitle tracks. MP4/HLS plus separate audio/subtitle URLs are also represented by the catalog.
- Large uploads use the official `huggingface_hub`/Xet path on desktop instead of embedding a Hugging Face write token in a public CI workflow.

## Quick start

1. Create a Hugging Face **dataset** repository for your media.
2. Copy `config/studio.example.json` to a private local file and fill the values.
3. Get a TMDB Read Access Token.
4. In Studio, enter the GitHub repository, branch, TMDB token and Hugging Face dataset ID.
5. For a first test, keep `catalog/catalog.json` unchanged and build the viewer.
6. Trigger the GitHub Actions workflows:
   - `Build Viewer`
   - `Build Studio`

Artifacts contain:
- Android APK
- Windows ZIP

## Local development

Flutter is generated per app so platform boilerplate does not need to be maintained manually:

```bash
cd apps/viewer
flutter create --platforms=android,windows --project-name filmstore_viewer .
flutter pub get
flutter run
```

Studio:

```bash
cd apps/studio
flutter create --platforms=android,windows --project-name filmstore_studio .
flutter pub get
flutter run
```

Desktop Xet uploader:

```bash
python -m pip install -U huggingface_hub
python tools/filmstore_uploader.py upload \
  --repo-id YOUR_NAME/YOUR_DATASET \
  --local ./media \
  --remote media/my-film
```

## Security notes

- Never commit Hugging Face, GitHub or TMDB tokens.
- Public Hugging Face repositories expose the media URLs to anyone who discovers them.
- A private Hugging Face repository cannot be safely streamed by putting a permanent read token inside an APK/EXE. A future authenticated gateway/signed-URL service is required for real access control.
- This repository intentionally does not contain any film files.

## Ownership

Source code is provided for the repository owner’s project. Film assets, artwork, dubbing, subtitles and metadata remain the rights holder’s property. No media license is granted by this repository.
