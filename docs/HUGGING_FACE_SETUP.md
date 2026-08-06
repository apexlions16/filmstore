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
  --remote "media/my-film"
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
- use an authenticated gateway or short-lived URL service before treating content as private.

## Large-file guidance

- Test with a short sample first.
- The official `huggingface_hub` upload path uses Xet by default, chunks and deduplicates data, retries internally, and can resume by rerunning the same upload.
- Leave adaptive concurrency at its default for an ordinary PC.
- `--high-performance` sets `HF_XET_HIGH_PERFORMANCE=1`. Hugging Face currently recommends that mode only for machines with high bandwidth and at least about 64 GB RAM; otherwise it may reduce performance.
- A Hub file URL may resolve to Hugging Face-hosted storage or a CDN URL. Real video seeking and HTTP range behavior must still be tested with the exact uploaded file and target devices.
