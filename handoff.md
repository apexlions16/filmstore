# Handoff — 2026-08-06

## Completed in this milestone

### Viewer
- Flutter codebase targeting Android and Windows.
- Netflix-inspired dark browsing interface with featured hero, horizontal rails, search, movie/series details and episode selection.
- Remote GitHub JSON catalog loading.
- `media_kit` playback for HTTP media.
- MKV/MP4/HLS catalog support.
- Embedded audio/subtitle track selection.
- External audio and subtitle selection from the catalog.
- Clear playback and catalog error states.
- Continue-watching position is intentionally postponed until the first playback test confirms the chosen storage URLs and seek/range behavior.

### Studio
- Flutter codebase targeting Android and Windows.
- Secure local settings storage for tokens.
- IMDb URL or `tt...` ID parsing.
- TMDB `/find` import for movie or TV metadata.
- TV season and episode metadata import.
- Draft catalog editor/export.
- GitHub catalog publishing through the GitHub Contents API.
- Media upload queue UI and generated desktop uploader command.
- Android Studio can manage metadata/catalog and select files. Very large movie upload is delegated to the desktop Xet uploader because Hugging Face's official robust path uses `huggingface_hub` + Xet, for which there is no maintained Flutter/Dart Xet SDK.

### Infrastructure
- GitHub Actions definitions for Android and Windows Viewer artifacts.
- GitHub Actions definitions for Android and Windows Studio artifacts.
- Catalog validation workflow.
- JSON Schema and sample catalog.
- Desktop Hugging Face/Xet uploader using the official SDK.
- Documentation and cross-platform test plan.
- Draft validation PR: https://github.com/apexlions16/filmstore/pull/1

## Build verification status

- The workflow files and artifact upload steps are committed.
- A pull request was opened to trigger all four Flutter build jobs.
- The connected GitHub interface did not expose a live workflow-run result during this session, so a successful APK/Windows artifact is **not claimed yet**.
- Open the repository's **Actions** tab to see the live run. If GitHub displays an Actions enablement prompt, enable workflows once and rerun `Build Viewer` and `Build Studio` with **Run workflow**.

## Configuration required by the owner

1. Create a Hugging Face dataset repository, preferably named something like `apexlions16/filmstore-media`.
2. Decide whether media will be public for the MVP.
3. Create a TMDB API Read Access Token.
4. Create a fine-grained GitHub token with **Contents: Read and write** only for `apexlions16/filmstore`.
5. Open Studio → Settings and save:
   - GitHub owner: `apexlions16`
   - GitHub repository: `filmstore`
   - GitHub branch: `main`
   - Hugging Face dataset ID
   - TMDB token
   - GitHub token
6. Add one real title using its IMDb link.
7. Upload a short 30–60 second test MKV/MP4 before uploading full films.
8. Publish the generated catalog and test Viewer on both Windows and Android.

## First tests

See [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md). The most important checks are:

- MKV starts from a Hugging Face `resolve/main/...` URL.
- Seeking causes HTTP range requests and does not redownload from byte zero.
- Embedded Turkish/English audio can be switched.
- Embedded or external subtitles can be switched/off.
- An episode can be selected and played.
- GitHub Actions artifacts install and launch.

## Known limitations / next milestone

- No user accounts, profiles, parental controls or watch-history sync.
- No offline downloads yet.
- No transcoding pipeline yet. Source files must already use device-friendly codecs.
- No private-media gateway yet.
- No automatic TMDB attribution footer yet.
- Android large-file Xet upload needs either a native Rust bridge or a small upload service.
- Windows builds are ZIP artifacts rather than signed MSIX/installer packages.
- App icons, splash screens and final brand artwork are placeholders.
- Real playback cannot be validated until a test media URL is entered.

## Recommended next implementation order

1. Validate real HF playback and finalize codecs.
2. Add watch progress and profiles.
3. Add FFmpeg packaging/transcoding presets and HLS fallback.
4. Add authenticated media gateway for private content.
5. Add Android background upload worker/native Xet bridge.
6. Add signed Windows installers and Play Store-ready AAB.
