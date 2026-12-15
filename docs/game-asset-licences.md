# Game asset licences

Every picture, sound and font the Games section uses, where it came from, and the licence it is under. No asset is
taken from an existing game. Before you add an asset, add a row here. CI blocks names of retired games
(`apps/web/test/retired-games.test.mjs`), but it does not check licences, so this list is the record.

## Logos: `assets/games/logos/`

The MindPulse team designed these five game logos for this project. They are released under **CC0 1.0** (public
domain). The master files live in `assets/games/logos/`. `npm run sync:logos` copies them into the app's games
package (`packages/games/assets/logos/`, drawn with `flutter_svg`) and the web portal (`apps/web/public/game-logos/`).
CI fails if a copy differs from the master, so the logos are identical on both platforms.

| File | Game | Shows | Licence |
| --- | --- | --- | --- |
| `echoes-of-joy.svg` | Echoes of Joy | two cards, the front one with a heart | CC0 1.0 |
| `mindword.svg` | MindWord | a letter tile "A" with a sparkle | CC0 1.0 |
| `candy-bloom.svg` | Candy Bloom | a five-petal candy flower | CC0 1.0 |
| `fresh-slash.svg` | Fresh Slash | a citrus slice cut in two, a light streak, two juice drops | CC0 1.0 |
| `moodcanvas.svg` | MoodCanvas | a brush finishing a soft paint stroke | CC0 1.0 |
| `mindword-small.svg`, `fresh-slash-small.svg` | MindWord, Fresh Slash | the same logos without the sparkle and the juice drops, for sizes below 32 px | CC0 1.0 |

The Echoes of Joy card faces (sunrise, tea, friend and the others) are badges drawn in code in
`packages/games/lib/src/games/echoes_of_joy.dart`. Each badge holds a glyph from **Material Icons** (Apache
License 2.0), which ships with Flutter. The badge drawing is the team's own work and is CC0.

## Sounds: `packages/games/assets/sounds/`

`packages/games/tool/gen_sounds.mjs` synthesises every sound from code (`node tool/gen_sounds.mjs`). They use no
recordings or samples. The team wrote the generator, and the output is released under **CC0 1.0**.

| Files | Use |
| --- | --- |
| `fx_flip`, `fx_match`, `fx_pop`, `fx_finish` (`.wav`) | short, soft effects that answer what the person does |

The games have no background music or ambient loops.

## Fonts

| Font | Where | Licence |
| --- | --- | --- |
| Material Icons | bundled with Flutter (game icons, card-face glyphs, the grey placeholder for retired games) | Apache License 2.0 |
| Hind Siliguri (Regular, SemiBold) | `apps/mobile/assets/fonts/` (Bangla text in the app and its games) | SIL Open Font License 1.1 (`OFL.txt` alongside) |

On the web, the games embed uses the fonts that ship with Flutter web, and the portal uses the browser's system
fonts.

## Colours

`colorTokens` holds each game's gradient and ink colours. The team chose them, and they are not anyone's brand
colours. They are stored with each game in the database, and they fall back to `GameLook` in
`packages/games/lib/src/common/look.dart` and `apps/web/src/games/tokens.json` (also the Tailwind tokens
`game-<id>-start` / `game-<id>-end`). They match each logo's gradient. Keep those three places in step.
