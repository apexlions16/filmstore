# Filmstore Architecture

## Components

| Component | Technology | Responsibility |
|---|---|---|
| Viewer | Flutter + media_kit | Browse catalog, choose episode, play video, switch tracks |
| Studio | Flutter | Import metadata, edit catalog, publish GitHub JSON |
| Desktop uploader | Python + huggingface_hub/Xet | Robust large media upload |
| Catalog | GitHub JSON | Versioned source of truth |
| Media | Hugging Face dataset repo | Large video/audio/subtitle storage |
| CI | GitHub Actions | Build APK/Windows ZIP and validate catalog |

## Media strategies

### A. Single MKV (recommended for archival simplicity)
The file may contain:
- one video track,
- multiple audio tracks,
- multiple subtitle tracks.

The player exposes embedded tracks at runtime. Use broadly supported codecs for Android:
- Video: H.264/AVC for safest compatibility; H.265/HEVC only after device testing.
- Audio: AAC is safest; Opus/AC-3 support varies by device.
- Subtitles: SRT/ASS can work through mpv, but WebVTT/SRT external files are easier to debug.

### B. MP4/HLS + external tracks
Catalog contains:
- `videoUrl`,
- optional `audioTracks`,
- optional `subtitleTracks`.

This is useful when adding a language without remuxing the main video. External audio must be synchronized exactly with the video.

### C. HLS renditions
Best future option for adaptive quality. Requires transcoding and a playlist hierarchy. Not produced automatically in this milestone.

## Catalog flow

Studio publishes `catalog/catalog.json` using the GitHub Contents API. Viewer reads the raw GitHub URL. GitHub commit history provides rollback/auditability.

## Metadata flow

The user pastes an IMDb link. Studio extracts `tt1234567`, calls TMDB `/find/{external_id}?external_source=imdb_id`, then fetches movie/TV details, credits, seasons and episodes. Studio never scrapes IMDb HTML.

## Authentication model

MVP:
- Studio tokens stored in platform secure storage.
- Viewer consumes public GitHub catalog and public Hugging Face media.

Production privacy:
- Do not embed a private HF token in Viewer.
- Add a small authenticated backend that issues short-lived media access or proxies range requests.
