# Games

Five calming games: **Echoes of Joy**, **MindWord**, **Candy Bloom**, **Fresh Slash** and **MoodCanvas**. They live
in one Flutter codebase (`packages/games`). The phone app shows them directly. The web portal runs the same code as a
Flutter web build inside an iframe (`apps/web/public/games/`, built with `npm run build:games -w apps/web`).

The games never call the API themselves. The host (the phone app or the web page) passes in settings, progress and
the language, and it saves sessions, progress and pictures for them. This keeps sign-in, the offline queue and crisis
checks in one place on each platform.

Related docs: [games-sound.md](games-sound.md) (the sounds and how loud they are), and
[game-asset-licences.md](game-asset-licences.md) (where every picture, sound and word list came from).

## Modes

| Game | Modes | How it opens |
| --- | --- | --- |
| Echoes of Joy | one | The card's intro sheet has a single **Play**. |
| MindWord | **Clue Mode**, **Relax Mode** (plus My Words, with Review) | The intro sheet offers the two modes. |
| Candy Bloom | **Garden Levels** only | A single **Play** opens the path of gardens, the next one ready; the hub's Continue card opens the garden left part-way. |
| Fresh Slash | **Frenzy** only | A single **Play** starts a 60-second round, with the optional "How frustrated or tense?" before and after, then three slow breaths. |
| MoodCanvas | **Mood Coloring**, **Free Painting** | The intro sheet offers the two modes. |

Retired modes: MindWord's Daily Word, Candy Bloom's Zen Garden, and Fresh Slash's Release and Zen Orchard.

- **Old links:** a link, bookmark or saved state that names one still works. Daily Word opens MindWord's intro sheet, Zen Garden opens the Garden Levels path, and Release and Zen Orchard open Frenzy (`retiredModeRedirect` on the phone and the web).
- **Old sessions:** they stay in the person's history and in "Download my data", with a label such as "Zen Garden (no longer offered)".
- **New sessions:** the API refuses a new session in a retired mode.
- **Check:** `npm run check:retired-modes -w apps/api` (also run in CI as a unit test) fails if code, a route, an asset or a translation for a retired mode comes back.

## MoodCanvas categories

The coloring pages come in ten categories:

- **The categories:** Mandalas, Flowers, Landscapes, Animals, Ocean, Space, Butterflies, Cozy, Happy things and Kind words.
- **Each design belongs to exactly one.** The database allows only these ten, and the game leaves out a design with no category or an unknown one.
- **Offline:** every category has at least ten designs, all bundled with the game, so they colour offline.
- **Where they're made:** the built-in designs are drawn from simple shapes by `node packages/games/tool/make_designs.mjs`, which writes the game's copy and the server's.
- **Check:** `npm run check:designs -w apps/api` (also run in CI as a unit test) fails on any design with no category or an unknown one, a repeated id or artwork, a missing or unreadable picture (the picker draws each thumbnail from it), a category with fewer than ten designs, or a difference between the game's copy and the server's.

Admins can upload designs. The upload needs a category (there is no default), the list can be filtered by category (with each category's count), and a design in the wrong category can be moved.

## Phone and web stay in step

| What | How it carries over |
| --- | --- |
| Sound on/off and volume | One setting, saved on the server (`/games/settings`). Mute on the phone, and the web is muted too. |
| Progress (levels, MindWord's saved words, "Continue" cards) | `/games/progress/:gameId`. The newest change wins, so a phone catching up after being offline never overwrites newer progress. |
| MoodCanvas pictures | Kept only on the device by default. With **Keep my artwork in sync** on, an encrypted copy goes to the server, and the other device's Continue card opens the same picture. With sync off, the Continue card explains where the picture is kept. |
| Sessions | Logged from both platforms, each with a client id so a retried upload is never counted twice. Sessions from retired games stay in the history, marked as retired. |

`apps/web/e2e/games.spec.ts` ("across devices") checks this end to end. Two separate browsers stand in for two
devices, and the phone's calls go straight to the API the app uses.

## Offline and closed tabs

On the phone:

- The game list and each game's progress are cached on the phone, so Games still opens with no connection after the
  first visit.
- Sessions wait in a local queue and upload once the phone is back online.
- A settings change made offline is marked as unsent and pushed before the next fetch, so the server's older copy
  never undoes it.
- **A game cut short still logs the session.** The phone keeps the same drafts as the web (below). If the game screen
  goes away without the finished session, its draft is queued. If the app is killed, the next run queues any draft
  an earlier run left.

On the web:

- **Games needs a connection to open.** With no connection, the hub and the player show a short note ("You're
  offline") with Try again or Back, instead of an error or an endless loading screen. The web portal has no service
  worker: caching the app and the ~10 MB game engine, plus a copy of the profile so sign-in works offline, was judged
  not worth the privacy cost and the risk of serving an old version after a deploy. The phone app is the offline way
  to play.
- **A game that's already open keeps working** when the connection drops. Sessions wait in the browser
  (`games/queue.ts`); progress and the sound setting wait too (`games/unsent.ts`). All of it goes up when Games opens
  again or the browser comes back online. Progress keeps the time it was made, so a late upload never overwrites
  newer progress from the phone.
- **A tab closed mid-game still logs the session.** While a game runs, the game shell sends the session so far every
  15 s and whenever the tab is hidden (`GameHost.onCheckpoint`). The page keeps it as a draft under the client id the
  finished session will use (`games/drafts.ts`). A clean finish replaces the draft. When the tab closes, its draft is
  queued and sent. If the tab crashed instead, another page queues the draft once it has gone 3 minutes without an
  update. The server stores each client id once, so a session is never counted twice.

## Download my data

*Settings → Download my data* (web and phone) gives the person one JSON file with everything MindPulse keeps about
them, with encrypted text decrypted for them. That includes their game sessions (with reflections), progress, settings
and a list of their synced MoodCanvas pictures. The file says what is left out and why: the password hash, sign-in
tokens, push addresses, staff review records, the numbers behind the day labels (the app shows only the label), and
the pictures and prescription files themselves (each picture can be exported as a PNG from MoodCanvas). See
`apps/api/src/lib/myData.ts`; a test fails if a new table that holds a person's rows is neither exported nor
deliberately left out.

## Sound and the person's own music

- Effects only, with no background music. Every effect peaks at −6 dB or lower. `test/sound_test.dart` measures the
  sound files on every test run.
- Game sounds mix with other audio and never take audio focus, so music from MindPulse or from another app keeps
  playing.
- If MindPulse music is playing when a game opens, the game asks once: **Pause your music while playing?** "Pause my
  music" pauses it for the game and resumes it afterwards. "Keep it playing" plays the effects at half volume. The
  answer is remembered.
- On the phone, a game starts muted when the phone is on silent or Do Not Disturb.
- On the web, no sound plays before the person's first tap or key press (the browser's rule as well as ours).
- When Emergency Support takes over, the game pauses and saves first, so nothing is lost.

## Android

- Edge-to-edge with transparent system bars. Icon colours follow the light or dark theme. Content draws under a
  display cutout (notch) on Android 9+.
- Games run full screen in immersive mode. A swipe from the edge shows the bars again.
- On phones, games are locked to portrait, except MoodCanvas, which can turn. Tablets can turn for every game. Leaving
  a game restores the normal bars and rotation.
- Predictive back is turned on (`enableOnBackInvokedCallback`). In a game, the first back opens the pause sheet and a
  second back leaves, so one stray swipe never ends a game.

## Accessibility and Bangla

- `packages/games/test/polish_test.dart` checks every start screen and the main play screens in English and Bangla, at
  normal text size and at 130 %, on a 360 × 640 phone. The checks are:
  - tap targets of at least 48 × 48 (MindWord's keyboard keys are 30 × 48 to fit ten in a row);
  - a label on everything tappable;
  - WCAG text contrast;
  - nothing overflowing the screen.
- Numbers show in Bangla digits when the language is Bangla (scores, timers, levels, dates, Continue labels). Colour
  codes such as `#A0C4FF` stay as they are.
- Reduce motion (the phone's setting, or `prefers-reduced-motion` on the web) replaces confetti, fruit bursts,
  ripples, shakes and the growing breathing circle with short fades.

## Performance on low-end devices

Static backgrounds (Fresh Slash's sky and hills, Candy Bloom's board) are drawn once and cached. Moving pieces repaint
on their own. Measured in Chrome with the CPU slowed 4× on an integrated GPU:

| Game | Before | After |
| --- | --- | --- |
| Candy Bloom | 24 fps | 30 fps |
| Fresh Slash | 40 fps | 43 fps |
| MoodCanvas | — | 46–49 fps |

At normal speed, all games run at 56–58 fps.

## Known gaps

- **Not tested on a real low-end phone or in airplane mode.** No Android device or emulator was available. The
  offline behaviour is covered by widget tests only.
- **Bangla wording needs a native speaker's review.**
- **The web needs a connection to open a game** (by choice; see above).
