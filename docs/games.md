# Games

Five calming games: **Echoes of Joy**, **MindWord**, **Candy Bloom**, **Fresh Slash** and **MoodCanvas**. They live
in one Flutter codebase (`packages/games`). The phone app shows them directly. The web portal runs the same code as a
Flutter web build inside an iframe (`apps/web/public/games/`, built with `npm run build:games -w apps/web`).

The games never call the API themselves. The host (the phone app or the web page) passes in settings, progress and
the language, and it saves sessions, progress and pictures for them. This keeps sign-in, the offline queue and crisis
checks in one place on each platform.

Related docs: [games-sound.md](games-sound.md) (the sounds and how loud they are), and
[game-asset-licences.md](game-asset-licences.md) (where every picture, sound and word list came from).

## Phone and web stay in step

| What | How it carries over |
| --- | --- |
| Sound on/off and volume | One setting, saved on the server (`/games/settings`). Mute on the phone, and the web is muted too. |
| Progress (levels, MindWord's saved words, "Continue" cards) | `/games/progress/:gameId`. The newest change wins, so a phone catching up after being offline never overwrites newer progress. |
| MoodCanvas pictures | Kept only on the device by default. With **Keep my artwork in sync** on, an encrypted copy goes to the server, and the other device's Continue card opens the same picture. With sync off, the Continue card explains where the picture is kept. |
| Sessions | Logged from both platforms, each with a client id so a retried upload is never counted twice. Sessions from retired games stay in the history, marked as retired. |

`apps/web/e2e/games.spec.ts` ("across devices") checks this end to end. Two separate browsers stand in for two
devices, and the phone's calls go straight to the API the app uses.

## Offline (phone)

- The game list and each game's progress are cached on the phone, so Games still opens with no connection after the
  first visit.
- Sessions wait in a local queue and upload once the phone is back online.
- A settings change made offline is marked as unsent and pushed before the next fetch, so the server's older copy
  never undoes it.
- On the web, a session that can't be sent waits in the browser and uploads the next time Games opens. Games needs a
  connection to load on the web.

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
- **"Download my data" doesn't exist yet, so game data can't be exported.** Deleting the account removes game data.
- **The web needs a connection to open a game.** It has no offline cache beyond the queue for unsent sessions.
- **On the web, a session isn't logged if the page closes abruptly** (the tab is killed instead of the person leaving
  the game).
