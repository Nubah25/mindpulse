# Music for your mood

People pick how they feel and get a free mix of music chosen for that mood. They can also save
favourite songs and build their own playlists. Everything is on the web portal and the Android app.

## Where the music comes from

Only free, legal sources are used. Audio never passes through the MindPulse API. See
[music-licences.md](music-licences.md) for each source's licence.

| Source | What it's for | How it plays |
|---|---|---|
| **Audius** (Open Music License) | The main catalogue: search, categories, trending. Needs no key | Streamed from Audius to the device; a fresh link is fetched when a song starts |
| **Bundled tracks** (8, composed for MindPulse, CC0) | Always available, even offline on the phone, and when no Jamendo key is set | From the app's own files (`/music/*.mp3` on the web, assets on the phone) |
| **Jamendo** (Creative Commons) | Second source (search when settled, categories) and the mood mixes, when `JAMENDO_CLIENT_ID` is set | Streamed from Jamendo to the device; artist, licence and source link shown on every track |
| **YouTube links** | Favourite songs that aren't on Jamendo | YouTube's own visible player on the web; opens in the YouTube app on the phone. Never part of a mix or queue |

If Jamendo doesn't answer within **3 s** or returns an error, the mix uses the bundled tracks instead.
The page then says "Playing MindPulse's own calm tracks right now".

## The live catalogue (`apps/api/src/music/`)

| File | Job |
|---|---|
| `providers/audius.ts`, `providers/jamendo.ts`, `providers/local.ts` | One adapter per source, all returning the same song shape (`types.ts`) |
| `catalog.ts` | Categories, trending and search across the sources; cursors; dedupe; 2 songs per artist per page; blocklist; saved-song lookups; playback links; the nightly prune |
| `categories.ts` | The seven categories as settings (Audius genres, moods and words; Jamendo tags and words; excluded moods; handpicked songs), editable by admins; English, Bangla and Banglish words → categories |
| `http.ts` | 5 s timeout, one retry, Retry-After on 429, a 60 s pause after 5 failures in a row |
| `cache.ts` | Short shared page cache in Postgres (`music_cache`); identical requests share one call; no audio links stored |
| `budget.ts` | Monthly request counts per provider (`music_provider_usage`); Jamendo's 80 % / 95 % rules |

- A list is made of several provider queries ("streams") read side by side. The opaque cursor remembers each
  stream's place and the songs already sent, so pages never repeat a song (same title and artist, length
  within 2 s, counts as the same song).
- Categories keep the same order through a day (seeded by the date) and change the next day.
- **Bangla & South Asian.** Audius and Jamendo have little Bangla music, and the bare word "bangla" finds
  mostly noise, so this category searches named styles and instruments (Rabindra Sangeet, sitar, bansuri, tabla;
  on Jamendo the Bangla artist Khalid Sangeet). Admins handpick songs on *Admin → Music*; any category's
  handpicked songs open its first page in their order, and the searches never repeat them. With both sources
  down this row is empty: none of our own tracks is Bangla. Bangla search words (রবীন্দ্রসংগীত, নজরুল, বাউল,
  সেতার, তবলা, লোকগীতি) are also searched in English.
- **Song titles.** A title about suicide or self-harm is never offered, in any list or search. A heavy title
  (sad, lonely, broken, pain, death…) stays out of every list MindPulse picks (categories, Trending, mood
  mixes), but search finds it, so a song someone loves is never missing. Both word lists are in
  `apps/api/src/lib/jamendo.ts`. A search with a crisis phrase gets the support card instead of songs.
- If one source fails the answer is `partial: true`. If all fail, categories and search use the bundled tracks,
  and an empty search answers `PROVIDER_DOWN`.
- A page that is at least three quarters full after filtering goes out as it is, so a page usually costs one
  round of provider calls. It can hold a few songs fewer than asked for; the cursor carries on.
- A song that a source confirms is gone is marked unavailable. A song whose source can't be reached is not.
  A song that comes back is restored.
- Errors: `TRACK_UNAVAILABLE` (410), `PROVIDER_DOWN` (503), `RATE_LIMITED` (429; 30 searches and 120 playback
  links a minute per person).

## My Library, playlists and Recently Played

| Part | How it works |
|---|---|
| **Songs** | One saved-songs list (`favorite_tracks`): the ♥ everywhere, "My Library" and the old favourites are the same list. Newest or A–Z, a filter, pages of 50, 10-second Undo |
| **Playlists** | Name suggestions, a ✓ on playlists that already have the song, drag or ↑/↓ (one move changes one row). Deleting asks first, offers Undo, and never removes songs from My Library |
| **Recently Played** | Recorded after 30 s of listening (half of a song shorter than a minute). One row per song, the latest 50 per person (`music_recent`), Clear history. *Continue listening* on the home page is the latest one |
| **Songs that are gone** | Greyed out with their saved name and a Remove button; skipped when playing; never removed by themselves |

- **Two devices.** The same API and database serve the web and the phone. Lists refresh when the page or app
  comes back to the front, and at once where the live connection runs. Vercel has no live connection, so the
  live site relies on the refresh.
- **Deleted playlists** are hidden at once and can be restored for a day. The nightly job then erases them.
  Vercel doesn't run the nightly jobs, so there they stay hidden in the database until it runs elsewhere.
- *Download my data* includes the library, playlists and Recently Played; *Delete my data* removes them.

## Moods and mixes

There are six moods: sad/low, anxious/stressed, angry, tired/can't sleep, okay, and happy.
- The page preselects the mood the person picked last.
- The person can always change it.

The mood → music mapping lives in one file, `apps/api/src/lib/music.ts`.

| Mood | Goal | Energy path |
|---|---|---|
| Sad / low | Comfort first, then gently lift (the *iso principle*: never "sadder" music) | low → medium |
| Anxious / stressed | Slow the breathing down; instrumental by default | low, flat |
| Angry | Let it out, then settle | high → medium |
| Tired / can't sleep | Wind down; instrumental by default | very low |
| Okay | Focus or relax | medium |
| Happy | Keep it going | medium → high |

A mix has 20 tracks:
- About 60 % come from the catalogue for that mood.
- About 25 % come from the person's favourites tagged with that mood.
- About 15 % are tracks they marked **"This helped"**.

The mix is ordered along the energy path. A track marked **"Not for me"** never appears. Tracks played
in the last three sessions are left out unless nothing else is available.

## Safety and privacy

- **Support first.** If the person has an emergency support event from the last 24 hours that they
  haven't acknowledged, the mix is empty and the page shows the support card instead. The same applies to
  the chat's music card.
- **Music card in the chat.** It appears only when the person asks for music, or says yes right after
  the companion offers some. It never appears on a concern or crisis turn, a failed reply or a safety
  message, and it is covered by tests. The mood comes from the companion's analysis when available,
  otherwise from words in English, Bangla or Banglish.
- **Personal data.**
  - Favourites, playlists, ratings and listening sessions are the person's own.
  - Other people get a 404 for someone else's playlist.
  - *Settings → Music history* deletes sessions and ratings. *Recently Played → Clear history* clears that list.
  - Deleting the account removes all of it. Shared catalogue rows (song metadata only) stay.
- **Admins** see only aggregates on *Analytics*: sessions per mood, how often people felt better
  afterwards, and how often the fallback played. Each figure is hidden below 10 people.

## "How do you feel now?"

A listening session records the mood and the tracks played. After a session ends, or after 10 minutes
of listening, the app asks once, optionally, how the person feels now. After at least 3 answers,
*Progress* shows an insight such as "Music helped you 4 of the last 5 times you felt anxious".

## Player

- **Mini-player.** Shown above the tab bar on phones and at the bottom right on the web. Music keeps
  playing between pages.
- **Full player.** Seek, previous and next, shuffle, repeat (off / all / one), volume (web), and a sleep
  timer (15, 30 or 60 minutes, fading out over the last 30 s).
- **Breathe with it.** A circle that breathes 6 times a minute; it doesn't move when reduced motion is on.
- **Unplayable tracks.** A track that can't load is skipped with a short note.
- **Phone.** The music takes audio focus and keeps playing with the screen off.
- **Web.** Media Session shows the title and artwork on the lock screen and responds to media keys.

## Speed (live, 10 Dec 2026)

Each mix writes one `music_timing` log line with durations only, no personal data.

| Step | Typical (warm) | Notes |
|---|---|---|
| Jamendo (all stages in parallel) | 0.4–0.6 s | 3 s timeout → bundled tracks |
| Person's context (support check, favourites, ratings, recent plays) | 0.2–0.5 s | one parallel round |
| Saving the mix's tracks | 0 s on a warm instance, 0.2–0.5 s otherwise | one SQL statement; each instance remembers saved tracks |
| **Whole mix, server side** | **0.9–1.5 s** | 1.2–2 s as seen from Bangladesh |

A request that lands on a **new serverless instance** can take 4–6 s, because opening the first database
connection is slow (one small query has taken about 2 s). That is the hosting's cold start, not Jamendo. Using
Neon's **pooled** connection string (`-pooler` host, with `?pgbouncer=true` for Prisma, and the direct URL
kept for migrations) usually shortens it. Check this in the Vercel and Neon dashboards.

## Limits

- 50 playlists per person.
- 500 songs per playlist.
- 1,000 favourites.
- 30 searches and 120 playback links a minute (`MUSIC_SEARCHES_PER_MINUTE`, `MUSIC_PLAYBACKS_PER_MINUTE`).

Going over a limit returns `409 limit_reached` with a friendly message.

## Setup

1. Nothing is needed for Audius. An optional `AUDIUS_API_KEY` raises its rate limit (public by design). Don't set
   the API secret or a bearer token: they're only for writing to Audius.
2. For Jamendo, get a free client ID at https://devportal.jamendo.com and set `JAMENDO_CLIENT_ID` in
   `apps/api/.env`, and on Vercel (Production and Preview).
3. Every other setting (cache lifetimes, labels, budgets, limits) is listed in `apps/api/.env.example`.
4. With no network at all, Music still works with the bundled tracks.

To rebuild the bundled tracks, see the header of `apps/web/scripts/compose-music.mjs`.

## API

All endpoints are under `/api/v1/music`, for patients only, and documented in
`packages/api-contract/openapi.yaml` under the `music` tag:
- moods and mix
- search (the new paged answer when `cursor` is sent)
- categories, trending, one song, playback links
- youtube
- favourites
- My Library (sort, filter, pages)
- playlists, including items, one-song moves and restore
- Recently Played
- track opinions
- sessions
- insights
- history

## Tests

- **API:**
  - `test/unit/music.test.ts`: mood mapping, mix rules, chat trigger, link and licence checks.
  - `test/integration/music.test.ts`: every endpoint, the Jamendo fallback and timeout, the support gate,
    ownership, limits, atomic reorder, deletion.
  - `test/integration/music-catalogue.test.ts`: the Audius adapter on real (trimmed) records, paging without
    repeats, partial results and outages, Bangla search, the crisis check, per-person limits, artist limits and
    excluded moods, the blocklist, the shared cache (and turning it off), the Jamendo budget, playback links
    without secrets, outage vs removal, what is stored, the prune, My Library, one-row playlist moves, delete
    and restore, the 50-song Recently Played limit. Providers are faked: tests never call them.
  - Plus the chat music card in `companion.test.ts`.
- **Web:**
  - `test/queue.test.mjs` for the player queue.
  - `e2e/music.spec.ts` for the full flow (runs in CI).
  - `test/i18n.test.mjs`: every string in English and Bangla, matching placeholders, mobile in sync.
  - The Music pages in the axe scan (`e2e/a11y.spec.ts`), in English and Bangla, light and dark.
- **Mobile:** `test/music_test.dart` covers the queue, screens, playlists, the "how do you feel now?"
  question, My Library, Recently Played, 500-song lists (only the rows near the screen are built), 320/360 px at
  100/130/200 % text, Bangla at 320 px and 200 %, and tap-target, label and contrast checks in light and dark.
- **Both:** `apps/mobile/test/cross_platform_test.dart` saves songs, a playlist and a play through the phone's
  API client and reads them from the endpoints the web uses (runs in CI against a real API).
