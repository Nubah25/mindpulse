# Build Prompt: MindPulse Music (mood-based, free, legal)

Add a **Music** feature to MindPulse (web, mobile, API). People can save favourite songs, build and manage their own
playlists, and listen for free to music picked for how they feel right now. It must feel calm and supportive,
work in English and Bangla, and never put safety, privacy or copyright at risk.

Work in small phases with **one commit per phase**, and run tests after each one. Before writing any code, read the
existing code and write a short plan that names the files you will touch.

---

## 0. Ground rules (do not break)

1. **Only legal, free sources.** Do not download, rip, proxy or re-host audio from YouTube, Spotify or any other
   copyrighted catalogue. Do not let users upload audio files.
2. **Safety comes first.** If the person's latest message or check-in is at crisis level, show the existing
   support/emergency flow, not music. Music never replaces or delays the safety message.
3. **No mood-worsening loops.** For low moods, use the *iso principle*. Start with music that matches the mood
   (soft, gentle), then step the energy up gradually. Never recommend "sadder" music to someone who is already low.
4. **Privacy.**
   - Listening history and mood feedback belong to the user and can be deleted.
   - Account deletion removes them too.
   - Staff and admins see only aggregate numbers, never an individual's songs.
5. **No hardcoded keys.** Third-party credentials go in env vars, such as `JAMENDO_CLIENT_ID`. If a key is
   missing, the feature still works using the bundled tracks.
6. **i18n.** Every visible string lives in `en.json` and `bn.json` (web and mobile). Use Bangla script, not Banglish,
   and keep the same polite আপনি tone as the rest of the app.
7. **Accessibility.**
   - Every control has a label; tap targets are at least 48 px.
   - The player works with the keyboard and screen readers.
   - Pages show no overflow at 320 px width or at 200 % text size. Extend `small_screen_test.dart` and the web a11y
     checks to cover the new pages.

---

## 1. Music sources

| Source | Use for | How |
|---|---|---|
| **Jamendo API** (Creative Commons, full-length free streams) | Main catalogue: search and mood-based recommendations | API proxy `GET /music/search` calls `api.jamendo.com/v3.0/tracks` with `JAMENDO_CLIENT_ID`, filtering by `tags`/`fuzzytags` (e.g. `calm`, `relaxing`, `happy`, `energetic`, `piano`, `ambient`), `audioformat=mp32`, `include=musicinfo`. Cache responses for 1 h (in memory plus a DB row) to respect rate limits. Show artist, licence and a link back on every track (CC attribution). |
| **Bundled tracks** (8–12 CC0 / public-domain tracks, ~1–2 MB each) | Offline fallback, the "no key" mode and instant first play | Store in `apps/web/public/music/` and `apps/mobile/assets/music/`. Record each one's source URL and licence in `docs/music-licences.md`. |
| **YouTube embeds** (optional, favourites only) | Songs people already love that aren't on Jamendo | The user pastes a YouTube link. Save only the video ID, title and channel (from oEmbed, no key needed). Play it in the **official visible embed player** (web IFrame API; mobile `youtube_player_iframe`), which follows YouTube's terms: no background or audio-only playback, no ads removal. Label it "Plays on YouTube". |

Spotify and Apple Music are out of scope: their full playback needs paid accounts.

---

## 2. Mood model and recommendations

### Mood input (any one of these)
- **Quick picker** on the Music page with 6 moods, each shown as an icon plus a label:
  - Sad / Low
  - Anxious / Stressed
  - Angry / Frustrated
  - Tired / Can't sleep
  - Okay / Neutral
  - Happy / Energetic
- **Latest daily check-in** (`Checkin.totalScore` / `band`) from today, used as the default selection.
  Show "Based on today's check-in" with a "Change" option.
- **From the companion chat**, using the analysis `emotions` and `intensity` (see §6).

### Mood → music mapping
Keep this in one file: `apps/api/src/lib/musicMoods.ts`. Unit-test it. Admins can tune it later.

| Mood | Goal | Jamendo tags | Energy path |
|---|---|---|---|
| Sad / Low | comfort, then gentle lift | `calm, piano, acoustic, soft` → `uplifting, hopeful` | low → medium |
| Anxious / Stressed | slow down breathing | `relaxing, ambient, meditation, nature` | low, ~60–80 BPM |
| Angry | release, then settle | `rock, energetic` → `chill, lofi` | high → low |
| Tired / Can't sleep | wind down | `sleep, ambient, lullaby, piano` | very low, no vocals |
| Neutral | focus or pleasant | `lofi, chill, instrumental, focus` | medium |
| Happy | keep it going | `happy, pop, upbeat, dance` | medium → high |

### Recommendation rules
1. Build a **20-track mood mix**:
   - about 60 % from the mood tags;
   - about 25 % from the user's own favourites and liked tracks whose mood tags match;
   - about 15 % from tracks they rated "this helped" before.
   Order it along the energy path.
2. Never include a track the user marked "not for me". Avoid repeats from the last 3 sessions.
3. Use their saved `music_taste` companion memory, if any, as an extra tag boost (e.g. "likes Rabindra Sangeet",
   "likes lo-fi").
4. Offer an **instrumental-only** toggle, on by default for Sleep and Anxious.
5. If Jamendo fails or times out (3 s), serve the bundled tracks for that mood. The user always gets something.

### Feedback loop
- When a session ends (stopped, or 10 min of listening), ask one optional question: "How do you feel now?" with the
  same 6 moods plus "Skip".
- Store the before and after moods. Show a small personal insight on the Progress page, such as
  "Calm piano helped you 4 of the last 5 times you felt stressed". Show it only after at least 3 data points.

---

## 3. Data model (Prisma migration)

```prisma
model MusicTrack {            // cache of a playable track, any source
  id          String   @id @default(uuid()) @db.Uuid
  source      MusicSource      // JAMENDO | BUNDLED | YOUTUBE
  externalId  String   @map("external_id")
  title       String
  artist      String
  durationSec Int?     @map("duration_sec")
  artworkUrl  String?  @map("artwork_url")
  streamUrl   String?  @map("stream_url")    // null for YOUTUBE (embed only)
  licence     String?                          // e.g. "CC BY-NC-SA 3.0"
  pageUrl     String?  @map("page_url")       // attribution link
  moodTags    String[] @map("mood_tags")
  instrumental Boolean @default(false)
  @@unique([source, externalId])
  @@map("music_tracks")
}

model FavoriteTrack { userId, trackId, createdAt; @@id([userId, trackId]) }
model Playlist      { id, userId, name (1–60 chars), description?, mood? (MusicMood), coverEmoji?, isSystem Boolean, createdAt, updatedAt }
model PlaylistItem  { playlistId, trackId, position Int, addedAt; @@id([playlistId, trackId]); @@index([playlistId, position]) }
model TrackOpinion  { userId, trackId, opinion (HELPED | NOT_FOR_ME); @@id([userId, trackId]) }
model ListenSession { id, userId, mood MusicMood, moodAfter MusicMood?, trackCount Int, seconds Int, startedAt, endedAt? }
```

- Every user-owned table uses `onDelete: Cascade` from `User`.
- Limits:
  - up to 50 playlists per user;
  - up to 500 items per playlist;
  - up to 1,000 favourites.
  Return a friendly error when a limit is reached.
- Add these tables to the existing "delete account" and "export my data" paths.

---

## 4. API (`apps/api/src/routes/music.ts`)

All routes need login and the patient role. Validate inputs the same way as the existing routes, and add them to the
OpenAPI schema so `apps/web/src/api/schema.d.ts` regenerates.

| Method & path | Purpose |
|---|---|
| `GET /music/moods` | The 6 moods with labels and icons, plus today's suggested mood from the latest check-in. |
| `GET /music/mix?mood=&instrumental=` | The 20-track mood mix (§2). Response includes `source: "live" \| "fallback"`. |
| `GET /music/search?q=&mood=&page=` | Jamendo search (proxied and cached). `q` ≤ 100 chars. Max 20 per page. |
| `POST /music/youtube` `{url}` | Validate the URL (youtube.com / youtu.be only), fetch oEmbed, upsert `MusicTrack`, add to favourites. |
| `GET/POST/DELETE /music/favorites[/:trackId]` | List, add and remove favourites. |
| `GET/POST /music/playlists` | List and create playlists. |
| `GET/PATCH/DELETE /music/playlists/:id` | Get with items, rename or edit, delete. Owner only (return 404, not 403, for other users' playlists). |
| `POST /music/playlists/:id/items` `{trackId}` | Add a track (it goes to the end; adding a duplicate does nothing). |
| `DELETE /music/playlists/:id/items/:trackId` | Remove a track. |
| `PUT /music/playlists/:id/order` `{trackIds[]}` | Reorder: one transaction, rewrites the positions. |
| `POST /music/playlists/from-mix` `{mood, name}` | Save the current mood mix as a playlist. |
| `POST /music/tracks/:id/opinion` `{opinion}` | Mark a track as "helped" or "not for me" (or clear the mark). |
| `POST /music/sessions` / `PATCH /music/sessions/:id` | Start or end a listening session, with the after-mood. |
| `DELETE /music/history` | Delete all sessions and opinions. |

**Admin (aggregate only).** Add one card to the existing Analytics page:
- most-used moods;
- the share of sessions where the after-mood improved;
- the share served from the fallback.

---

## 5. UI / UX

### Navigation
- Add **Music** to the patient navigation, between Games and Journal, on both web and mobile.
- On the Dashboard, add a small "Music for your mood" card that opens the Music page with today's mood preselected.

### Music page (web `pages/patient/Music.tsx`, mobile `features/music/`)
Three tabs: **For you** · **Favourites** · **Playlists**, plus search.

1. **For you**
   - Shows the "How are you feeling?" mood chips, with today's mood preselected.
   - Below them is a 20-track mix with a large **Play all** button and the instrumental toggle.
   - Each row shows artwork, title, artist, duration and three actions: ♥ favourite, ＋ add to playlist,
     ⋯ (helped / not for me / source and licence).
   - A "Save as playlist" button saves the whole mix.
2. **Favourites**
   - Lists the user's saved tracks.
   - "Add a song" offers two ways: search the free catalogue, or paste a YouTube link.
   - Empty state: a friendly illustration and "Save songs that make you feel better".
3. **Playlists**
   - Shows the user's playlists as cards with an emoji cover, name and track count.
   - Create, rename and delete (with a confirmation) are supported.
   - The detail view supports drag-to-reorder (on mobile, long-press drag plus a reorder mode with up/down
     buttons for accessibility), swipe or button to remove with **Undo**, and Play / Shuffle.
   - Ship 3 read-only starter playlists (`isSystem`): "Calm down", "Sleep", "Lift me up". Users can copy them.

### Player
- A **persistent mini-player** at the bottom of the screen, above the nav bar. It shows artwork, title,
  play/pause and next, and keeps playing while the user moves between pages.
- Tapping it opens the **full player**, with:
  - seek bar, previous/next, shuffle and repeat;
  - a sleep timer (15 / 30 / 60 min, fading out over the last 30 s);
  - volume (web);
  - the licence and source link;
  - an optional "Breathe with it" overlay: a slow expanding circle at 6 breaths a minute, reusing the
    calming-game style, shown for Anxious.
- **Mobile:** use `just_audio` with `audio_service` for background play and lock-screen controls (Jamendo and
  bundled tracks only), and handle audio focus (pause for calls and other apps). YouTube tracks open in the embed
  view, play only while it is visible, and are skipped automatically in "Play all".
- **Web:** use an HTML5 `<audio>` element with a Media Session API title and artwork. YouTube uses the IFrame API in
  a visible player panel.
- Show clear loading, buffering and "can't play this one, skipping" states. Never fail silently.
- Use the existing theme in light and dark modes, with soft colours and no flashing. Respect reduced motion.

### Companion chat integration (§6)
When the companion offers music and the person says yes, the chat shows a **music card**:
> 🎵 Calm piano for stress · 20 songs · ▶ Play

Tapping **Play** starts that mood mix in the mini-player without leaving the chat.

---

## 6. Companion integration

- When analysis shows sadness, stress, anger or sleeplessness and the turn is not risky, the companion may *offer*
  music, as it already does in `companion.ts`.
- Add a structured `suggestedMusicMood` field to the `done` SSE event. Set it only when the person accepted, or
  explicitly asked for music.
- Clients render the music card from that field. The model never invents track names in the card; the API mix does
  that.
- Never attach music to a crisis or safety reply. Add a test for this.
- Read the `music_taste` memory for recommendations. If the person names a song or artist they love, the companion
  may offer to save it to favourites. Do this through a button only, never automatically.

---

## 7. Hosting notes (Vercel)

- Audio streams go from Jamendo or bundled static files **directly to the client**, never through the serverless
  function.
- The API returns only metadata and URLs.
- Cache search results and mixes (`Cache-Control: private, max-age=300`, plus a server cache).
- Add `JAMENDO_CLIENT_ID` to Vercel (production and preview) and to `.env.example`.

---

## 8. Tests (required before each commit)

**API (vitest).** No real Jamendo or YouTube calls: mock `fetch`, as is done for Gemini. Cover:
- mood mapping and mix rules (iso order, no "not for me" tracks, no recent repeats, fallback when Jamendo errors or
  times out);
- playlist CRUD, ownership (another user gets 404), limits, reorder in a transaction, duplicate adds;
- YouTube URL validation (reject other hosts, `javascript:` and playlist-only URLs);
- account deletion removes all music data; `DELETE /music/history`;
- no music card on a crisis reply.

**Web.**
- Unit tests for the player queue (next, previous, shuffle, repeat, skip on error).
- A Playwright flow: pick a mood → play → favourite → create a playlist → reorder → delete. Run Playwright with
  `--workers=1`.

**Mobile.**
- Widget tests for the three tabs, the mini-player and the reorder mode.
- Add the Music pages to `small_screen_test.dart` (320/360 px × 100/130/200 % text).

**i18n.** A check fails if any new key is missing from `bn.json`.

---

## 9. Phases (one commit each)

1. Schema, migration, `musicMoods.ts` and bundled tracks with `docs/music-licences.md`.
2. API: favourites, playlists and mood mix, with the Jamendo proxy, cache and fallback.
3. Web: Music page, player and mini-player.
4. Mobile: Music feature, background audio and mini-player.
5. YouTube favourites (web and mobile embed).
6. Feedback loop, Progress insight and admin aggregate card.
7. Companion music card.
8. Docs (`docs/music.md`: sources, licences, mood mapping, privacy) and env setup; deploy.

---

## 10. Done when

- [ ] A new user with no API key set can pick a mood and hear music within 2 s (bundled fallback).
- [ ] With `JAMENDO_CLIENT_ID` set, each mood returns a 20-track mix whose order follows the energy path.
- [ ] Favourites and playlists (create, rename, reorder, remove, delete, save mix as playlist) work on web and mobile
      and stay in sync between them.
- [ ] Playback continues across page changes (web) and with the screen locked (mobile, non-YouTube).
- [ ] Every track shows its source and licence; no audio is hosted or proxied except the bundled CC0 files.
- [ ] Crisis-level users see support, not music; this is covered by a test.
- [ ] Every string is in English and Bangla; there is no overflow at 320 px or 200 % text; a11y checks pass.
- [ ] All existing tests still pass, CI is green and the deploy works.
