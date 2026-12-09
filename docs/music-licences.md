# Music sources and licences

MindPulse plays music only from free, legal sources. No audio is downloaded from, ripped from, or re-hosted for
YouTube, Spotify or any other copyrighted catalogue, and people cannot upload audio files.

## 1. Bundled tracks (shipped with the web and mobile apps)

Composed for MindPulse by `apps/web/scripts/compose-music.mjs` (synthesised in code, no samples), released under
**CC0 1.0** (public domain, https://creativecommons.org/publicdomain/zero/1.0/). Files:
`apps/web/public/music/*.mp3` and `apps/mobile/assets/music/*.mp3` (identical copies).

| File | Title | Length | Energy (0–4) | Moods |
|---|---|---|---|---|
| still-water.mp3 | Still Water | 1:24 | 0 | tired, anxious |
| slow-breath.mp3 | Slow Breath (pads swell at 6 breaths a minute) | 1:20 | 1 | anxious, tired |
| soft-morning.mp3 | Soft Morning | 1:20 | 1 | low, neutral, anxious |
| small-light.mp3 | Small Light | 1:20 | 3 | low, happy |
| desk-lamp.mp3 | Desk Lamp | 1:22 | 2 | neutral, angry, low |
| let-it-out.mp3 | Let It Out (driving, then settles) | 1:16 | 4 | angry |
| sunny-steps.mp3 | Sunny Steps | 1:16 | 4 | happy |
| open-window.mp3 | Open Window | 1:18 | 3 | happy, neutral, low |

They are the whole catalogue when `JAMENDO_CLIENT_ID` is not set, and the fallback whenever Jamendo is slow (3 s) or down.

## 2. Jamendo (main catalogue)

https://www.jamendo.com — independent artists' music under Creative Commons licences, free to stream for
non-commercial use through the API (https://developer.jamendo.com/v3.0, terms: https://devportal.jamendo.com).
The API returns metadata only; audio streams directly from Jamendo to the device. Every track shows its artist,
its licence (e.g. "CC BY-NC-SA 3.0") and a link to its Jamendo page, as attribution requires.

Set `JAMENDO_CLIENT_ID` (free key from https://devportal.jamendo.com) in `apps/api/.env` and on Vercel.

## 3. YouTube links (favourites only)

People can save a YouTube link to a song they love. MindPulse stores only the video id, title and channel (from
YouTube's public oEmbed endpoint) and plays it in **YouTube's own embedded player**, visible on screen, as YouTube's
terms require: no audio extraction, no background playback, no ad removal. On mobile the link opens in YouTube.
YouTube tracks are never part of a mix or a queue.
