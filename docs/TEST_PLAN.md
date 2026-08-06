# Test Plan

## Test media

Start with a 30–60 second clip. Create variants:

1. MP4: H.264 + AAC.
2. MKV: H.264 + two AAC audio tracks + two subtitle tracks.
3. MP4 plus external AAC and VTT.
4. One series entry with two episodes.

## Viewer — Android

- Install the correct split APK (`arm64-v8a` on most modern phones).
- Catalog opens over mobile data and Wi-Fi.
- Posters/backdrops load.
- Movie detail opens.
- Playback begins within a reasonable time.
- Seek to 75%; playback resumes instead of restarting.
- Switch embedded audio.
- Switch embedded subtitle.
- Turn subtitles off.
- Select external audio/subtitle.
- Rotate the device and return from player without a crash.
- Select a series episode.

## Viewer — Windows

- Extract the full artifact ZIP; do not run the EXE without its DLL/data files.
- Repeat all track and seek checks.
- Resize the window and verify rails/details remain usable.
- Verify MKV playback on a clean Windows machine.

## Studio — Android and Windows

- Settings persist after restart.
- Invalid IMDb URL shows a useful error.
- Valid movie imports.
- Valid series imports all seasons/episodes.
- Imported item appears in catalog JSON.
- Invalid JSON cannot be applied.
- GitHub commit succeeds.
- Viewer sees the new catalog after relaunch.

## Failure cases

- Empty video URL.
- 404 media URL.
- Hugging Face rate/availability error.
- Wrong TMDB token.
- GitHub token without write permission.
- Duplicate item ID.
- Subtitle with wrong encoding or timing.
- External audio with drift.

Record device model, OS version, media codec/container and exact URL for every playback failure.
