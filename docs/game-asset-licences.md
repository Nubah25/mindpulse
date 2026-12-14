# Game asset licences

Every picture, sound and font the Games section uses, where it came from, and the licence it is under. No asset is
taken from an existing game. Before you add an asset, add a row here. CI blocks names of retired games
(`apps/web/test/retired-games.test.mjs`), but it does not check licences, so this list is the record.

## Thumbnails: `packages/games/assets/thumbnails/`

The MindPulse team drew these SVG files by hand for this project. They are released under **CC0 1.0** (public
domain). The phone app (through `flutter_svg`) and the web portal (bundled by Vite from the same files) use the
same files, so the art is identical on both platforms.

| File | Shows | Author | Licence |
| --- | --- | --- | --- |
| `echoes_of_joy.svg` | two cards turning, a cup, raindrops | MindPulse team | CC0 1.0 |
| `mindword.svg` | letter tiles spelling CALM and a leaf | MindPulse team | CC0 1.0 |
| `candy_bloom.svg` | a grid of soft shapes and a sparkle | MindPulse team | CC0 1.0 |
| `fresh_slash.svg` | a watermelon slice, an orange and a light streak | MindPulse team | CC0 1.0 |
| `mood_canvas.svg` | a rainbow swirl and a brush | MindPulse team | CC0 1.0 |

The Echoes of Joy card faces (sunrise, tea, friend and the others) are badges drawn in code in
`packages/games/lib/src/games/echoes_of_joy.dart`. Each badge holds a glyph from **Material Icons** (Apache
License 2.0), which ships with Flutter. The badge drawing is the team's own work and is CC0.

## Sounds: `packages/games/assets/sounds/`

`packages/games/tool/gen_sounds.mjs` synthesises every sound from code (`node tool/gen_sounds.mjs`). They use no
recordings or samples. The team wrote the generator, and the output is released under **CC0 1.0**.

| Files | Use |
| --- | --- |
| `rain`, `stream`, `waves`, `wind`, `birds`, `cafe`, `market` (`.wav`) | background loops (the music channel) |
| `fx_flip`, `fx_match`, `fx_pop`, `fx_finish` (`.wav`) | short, soft effects (the effects channel) |

## Fonts

| Font | Where | Licence |
| --- | --- | --- |
| Material Icons | bundled with Flutter (game icons, card-face glyphs) | Apache License 2.0 |
| Hind Siliguri (Regular, SemiBold) | `apps/mobile/assets/fonts/` (Bangla text in the app and its games) | SIL Open Font License 1.1 (`OFL.txt` alongside) |

On the web, the games embed uses the fonts that ship with Flutter web, and the portal uses the browser's system
fonts.

## Colours

`colorTokens` holds each game's gradient and ink colours. The team chose them, and they are not anyone's brand
colours. They are stored with each game in the database, and they fall back to `GameLook` in
`packages/games/lib/src/common/look.dart` and `GAME_LOOKS` in `apps/web/src/games/look.ts`. Keep those three
places in step.
