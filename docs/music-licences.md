# Music sources and licences

MindPulse plays music only from free, legal sources. No audio is downloaded from, ripped from, or re-hosted for
YouTube, Spotify or any other copyrighted catalogue, and people cannot upload audio files. Spotify is not used.

**Read on 16 December 2026** (re-check before any public or commercial release; the providers can change them):

| Source | Document | Version read |
|---|---|---|
| Audius | API Terms of Use, https://audius.co/legal/api-terms | Last updated 2 July 2025 |
| Audius | Open Music License, https://openaudiofoundation.org/open-music-license.pdf | 2 July 2025 |
| Audius | API reference, https://api.audius.co/v1 (Swagger) and https://docs.audius.co | as served that day |
| Jamendo | API Terms of Use, https://devportal.jamendo.com/api_terms_of_use | Last modified 17 September 2013 |
| Jamendo | API docs, https://developer.jamendo.com/v3.0 | as served that day |

## What the app does, whatever the source

- **No audio is ever stored**: not on our server, not in the database, not as a download or an offline copy. Audio
  streams from the provider straight to the device. A playback link is fetched when a song starts
  (`POST /music/tracks/:ref/playback`), is never saved, and never contains a key or secret.
- **Saved songs keep a reference only** (`audius:D7KyD`) plus, by default, a title/artist label so a song that
  disappears can still be named (`MUSIC_STORE_TRACK_LABELS=false` keeps the reference alone). Covers, lengths,
  licences and audio links are fetched live. References nobody saved, added to a playlist or rated are deleted
  after a day (nightly, and on every deploy); blocked songs are kept so they stay blocked.
- **Short shared cache.** Pages of results (search 5 min, categories and trending 15 min, both configurable and
  0 = off) are kept in a `music_cache` table so all server instances share them and the providers see fewer
  requests. Keys are hashed (nobody's search words are stored) and audio links are removed before a page is
  written. Saved-song lookups are kept in server memory only.
- **Every song shows its credits**: title, artist, the provider's name, a link to the song's page at the provider,
  and the licence.
- **No secrets reach the apps.** Keys live in the API's environment only.
- Search words are never logged.

## 1. Audius (first source)

https://audius.co: a music platform whose artists publish under the **Open Music License (OML)**. The OML
gives "Music Players" a worldwide, royalty-free right to stream the licensed material. Attribution (artist,
copyright notice, OML notice and a link) is required when a licensee uses the material commercially. MindPulse
is a non-commercial university project, but it shows the credits anyway: artist, "Audius", a link to the song
on audius.co and "Audius Open Music License".

The API is read without credentials ("Most endpoints work without credentials. Use an API key for higher rate
limits"). An optional key (`AUDIUS_API_KEY`) is public by design and is sent in a header, never in a link given
to a client. The API secret and bearer token are only for writing to Audius: MindPulse doesn't need them, and
they must not be set. Songs that are gated (paid or follower-only), deleted, hidden, by a removed artist or not
music (podcasts, audiobooks, comedy, spoken word) are never shown. Plays are counted by Audius as normal
(`app_name=MindPulse`), so artists get credit.

What the API Terms ask, and how we meet them:

| Term | What we do |
|---|---|
| Cache only per session, as needed to operate; cached content must become inaccessible when the session ends | Only page lists (no audio) are cached, for 5–15 minutes; `MUSIC_*_CACHE_SECONDS=0` turns it off. **Open question below.** |
| Show App Users the Audius Privacy Policy and API Terms | Links go in the music credits screen (Phase 5 of the Music update). **Not shown yet.** |
| No scraping or data harvesting; no use for ML/AI training | We read only what a person is looking at; nothing is used for training. |
| Audius may end access at any time | Jamendo and the bundled tracks take over; saved Audius songs show "not available". |

Rate limits: the public figures (about 10 requests a second, 500,000 a month with a key) are on a page that needs a
browser and **could not be confirmed**. `AUDIUS_MONTHLY_LIMIT` only counts requests; it doesn't block.

## 2. Jamendo (second source)

https://www.jamendo.com: independent artists' music under Creative Commons licences, **free for non-commercial
use** through the API. "Commercial" includes any revenue from advertising or affiliation, so MindPulse must
contact licensing@jamendo.com before any such use. The key (`JAMENDO_CLIENT_ID`) is personal to the developer
and stays on the server; audio links don't contain it (we check before handing one out).

- Attribution (clause 4.1): every Jamendo song shows its artist, "Jamendo", its licence (e.g. "CC BY-NC-SA 3.0")
  and a direct link to its Jamendo page.
- Caching (clause 3.3): apps "must not be specifically designed to cache the content nor offer offline access";
  caching only "to the extent reasonably necessary". We cache result pages for minutes and never audio.
- Budget: about **35,000 requests a month** for the whole app (no daily limit found). Requests are counted in the
  `music_provider_usage` table. At 80 % of `JAMENDO_MONTHLY_LIMIT` search stops asking Jamendo. At 95 % only songs
  people have already saved still play from Jamendo.
- Jamendo is also skipped while someone is still typing. It joins when the search is settled (Enter or a pause).

## 3. Bundled tracks (shipped with the web and mobile apps)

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

They are the fallback whenever neither Audius nor Jamendo answers (Music never shows an empty screen), and they
back the mood mixes when Jamendo isn't configured.

## 4. YouTube links (favourites only)

People can save a YouTube link to a song they love. MindPulse stores only the video id, title and channel (from
YouTube's public oEmbed endpoint) and plays it in **YouTube's own embedded player**, visible on screen, as YouTube's
terms require: no audio extraction, no background playback, no ad removal. On mobile the link opens in YouTube.
YouTube tracks are never part of a mix or a queue.

## Open questions (not answered by the documents; ask before a public release)

1. **Labels on saved songs (Audius).** Keeping a title and artist with a saved reference may count as caching
   "consumer data" beyond a session. Switch it off with `MUSIC_STORE_TRACK_LABELS=false` if Audius says so.
   Saved songs are then shown only while Audius answers.
2. **A short shared server cache (Audius).** The terms speak of per-session caching. A 5–15 minute cache shared by
   all users may not be "session-based". `MUSIC_SEARCH_CACHE_SECONDS=0` and `MUSIC_BROWSE_CACHE_SECONDS=0` turn
   it off, at the cost of more requests.
3. **Audius rate limits** could not be read (see above).
4. **Jamendo's terms date from 2013.** They are still the ones linked from the developer portal.
