# Game asset licences

Every picture, sound and font the Games section uses, where it came from, and the licence it is under. No asset is
taken from an existing game. Before you add an asset, add a row here. CI blocks names of retired games
(`apps/web/test/retired-games.test.mjs`). `packages/games/test/assets_test.dart` checks that every asset folder the
games package ships is covered by this file, that every colouring page in `index.json` names its source and licence,
and that no sound, logo or content file is shipped without being used. It can't judge whether a licence is right,
so this list is still the record.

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
| `fx_tap`, `fx_soft`, `fx_solve`, `fx_sparkle` (`.wav`) | MindWord: key tap, a very quiet wrong-letter tap (10 dB below the others), word-solved chime, hint sparkle |
| `fx_swish`, `fx_bloom1`–`fx_bloom5`, `fx_shimmer`, `fx_garden` (`.wav`) | Candy Bloom: swap swish, rising cascade chimes, special-piece shimmer, garden-complete chime |
| `fx_whoosh`, `fx_slice1`–`fx_slice3`, `fx_combo`, `fx_round` (`.wav`) | Fresh Slash: fast-swipe whoosh, juicy slices, combo sparkle, end-of-round chime |

The games have no background music or ambient loops.

MoodCanvas reuses `fx_pop`, `fx_shimmer`, `fx_sparkle` and `fx_tap` and adds no sound files.

## Words: `packages/games/assets/mindword/`

| File | What | Source | Licence |
| --- | --- | --- | --- |
| `words.json` | MindWord's 300 built-in words (60 per category) with clues, definitions, examples, synonyms and affirmations, and the 513 Daily Word answers | written by the MindPulse team for this project; built by `python tool/build_mindword.py <enable1.txt>` from `tool/mindword_words_a.py` and `tool/mindword_words_b.py` | CC0 1.0 |
| `guesses.txt` | the 8,636 five-letter words the Daily Word accepts as guesses | the five-letter words of the **ENABLE** word list (Enhanced North American Benchmark Lexicon) | public domain |

The words themselves are ordinary English words. The clues, definitions, example sentences and affirmations are
the team's own writing. `apps/api/test/unit/mindword.test.ts` checks every one for crisis keywords and heavy
themes (death, self-harm, illness, violence, failure, loneliness) on each test run.

Spoken pronunciation on the Word Card uses the device's own text-to-speech engine through the `flutter_tts`
package (MIT licence), so no recordings ship with the game.

## Gardens: `packages/games/assets/candy_bloom/`

| File | What | Source | Licence |
| --- | --- | --- | --- |
| `levels.json` | Candy Bloom's 60 built-in gardens (tiles, dew, seed pods, goals, moves, stars); the same file is the API's starting config (`apps/api/prisma/candy-bloom-levels.json`) | designed by the MindPulse team; built by `dart run tool/make_levels.dart`, which plays each garden hundreds of times with the game's own checker to set its moves and stars | CC0 1.0 |

The flowers (heart, star, leaf, circle, diamond and swirl, the seed pod and the Rainbow Seed) are simple shapes drawn
in code (`lib/src/games/candy_bloom/pieces.dart`) by the team. No artwork, sounds or level designs come from any
other match-three game.

## Fruit: Fresh Slash

The 13 fruits (watermelon, orange, mango, kiwi, strawberry, pineapple, lychee, banana, apple, coconut, dragon fruit,
grapes and jackfruit), their cut halves, the golden fruit, the juice drops and the confetti are simple shapes drawn in
code (`lib/src/games/fresh_slash/fruits.dart`) by the team. Juice colours are kept soft (watermelon and strawberry
splash pink and coral, never dark or blood-red). No artwork, sounds or designs come from any other fruit-slicing game.

## Colouring pages: `packages/games/assets/mood_canvas/`

| File | What | Source | Licence |
| --- | --- | --- | --- |
| `designs/*.svg` | MoodCanvas's 82 built-in colouring pages in 10 categories (mandalas, flowers, landscapes, animals, ocean, space, butterflies, cozy, happy things, kind words), simple to detailed | drawn by the MindPulse team for this project as plain SVG shapes; each file records its own source and licence | CC0 1.0 |
| `index.json` | the list of designs with title, category, difficulty, area count, source and licence; the API seeds its design table from the same list | MindPulse team | CC0 1.0 |

Every page is original line art made of simple shapes. None is traced or copied from a colouring book, app or
website. The brushes, papers and palettes are drawn in code (`lib/src/games/mood_canvas/`) by the team.

Designs an admin uploads (Admin → Games → MoodCanvas) must name their licence and source. The upload form records
both, and the server checks every file before it is stored (closed areas only, no scripts, links or embedded
images). The person uploading is responsible for having the right to use the file.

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
