# Hugging Face Setup

## Recommended repository

Create a **dataset repository**, for example:

```text
apexlions16/filmstore-media
```

Suggested structure:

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

## Install uploader

```powershell
py -m pip install -U huggingface_hub
$env:HF_TOKEN="hf_your_write_token"
py tools/filmstore_uploader.py upload `
  --repo-id apexlions16/filmstore-media `
  --local "D:\Filmstore\my-film" `
  --remote "media/my-film" `
  --high-performance
```

The script prints a `resolve/main/...` URL. Put that URL in `catalog.json`.

## Public versus private

Public dataset:
- simplest MVP,
- direct playback URL,
- anyone with the URL can download the file.

Private dataset:
- requires authorization on every media/range request,
- a permanent token inside Viewer can be extracted,
- use a future authenticated gateway/signed URL service before treating content as private.

## Large-file guidance

Test with a short sample first. Use `HF_XET_HIGH_PERFORMANCE=1` only on a stable desktop connection. The official SDK handles chunking/deduplication and can resume previously committed/chunked content.
