# Studio Guide

## 1. Settings

Create:
- TMDB Read Access Token,
- fine-grained GitHub token scoped to `apexlions16/filmstore` with Contents read/write,
- Hugging Face write token.

Enter them in Studio. Tokens are stored using platform secure storage and are not included in `catalog.json`.

## 2. Import a title

Paste:

```text
https://www.imdb.com/title/tt1234567/
```

Studio:
1. extracts the `tt` identifier,
2. finds the matching TMDB movie/series,
3. fetches title, synopsis, year, genre, poster, backdrop and cast,
4. for series, fetches seasons and episodes,
5. creates empty media slots.

## 3. Upload media

On Windows, select files in Upload Planner and run the generated Xet command. Use the printed Hugging Face resolve URLs.

On Android, use Studio for metadata and catalog work. Full-film Xet upload currently requires the Windows helper.

## 4. Attach media URLs

Edit the generated JSON:

Movie:

```json
"media": {
  "container": "mkv",
  "videoUrl": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/master.mkv",
  "audioTracks": [],
  "subtitleTracks": []
}
```

External subtitle:

```json
{
  "language": "tr",
  "label": "Türkçe",
  "url": "https://huggingface.co/datasets/OWNER/REPO/resolve/main/media/film/subtitles/tr.vtt",
  "default": true
}
```

## 5. Publish

Use **Taslağa Uygula**, then **Commit Et**. Studio reads the current GitHub blob SHA and performs a safe Contents API update.
