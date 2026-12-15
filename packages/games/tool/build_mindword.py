"""Builds MindWord's word assets.

    python tool/build_mindword.py path/to/enable1.txt

Writes assets/mindword/words.json (the built-in list and the Daily Word answers) and
assets/mindword/guesses.txt (every five-letter word the Daily Word accepts as a guess).
The ENABLE word list is public domain; see docs/game-asset-licences.md.
"""
import json
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from mindword_words_a import EDUCATIONAL, RELAXING  # noqa: E402
from mindword_words_b import MOTIVATIONAL, PEACEFUL, VOCABULARY  # noqa: E402

CATEGORIES = {
    'educational': EDUCATIONAL,
    'relaxing': RELAXING,
    'motivational': MOTIVATIONAL,
    'peaceful': PEACEFUL,
    'vocabulary': VOCABULARY,
}

# Calm, everyday five-letter answers for the Daily Word. Singular nouns and plain
# adjectives only, nothing about illness, harm, loss or conflict.
DAILY_EXTRA = """
acorn adore aglow album amber ample apple apron arbor aroma aspen attic award bagel
baker banjo basil basin baton beach beech bench berry bingo birch bison blend bliss
bloom blush board bonus booth brass brave bread brook broth brown brush buddy bugle
cabin cadet camel cameo canoe caper cargo carol cedar cello chair chalk champ charm
cheer chess chick chime chirp choir chord cider civic clean clear cliff clock cloud
clove coast cocoa comet comfy coral couch craft crane cream creek crest crisp crown
crumb cubby curve daily dairy daisy dance dandy decor delta denim depot diary donut
dough draft drama dream dress drift dwell eager eagle early earth easel elbow elder
ember enjoy equal extra fable fairy fancy feast ferry fiber field fizzy fjord flair
flake flask fleet float flock flora flour fluff flute foamy focus foggy forge forum
fresh frond frost fruit fudge funny gavel gecko giant given glade glass glaze gleam
glide glint globe glory glove gnome goose gourd grace grain grand grape graph grass
gravy green grove guava guest guide gummy gusto habit haiku happy hatch haven hazel
hedge hello heron hippo hobby holly homey honey honor horse hotel house hover humor
husky igloo image index inlet ivory jaunt jazzy jelly jewel jiffy jolly juice jumbo
kayak kebab khaki kiosk knack knoll koala ladle lapel larch latch latte laugh lemon
lemur level light lilac linen llama lobby local lodge logic lotus loyal lucid lucky
lunar lyric macaw magic mambo mango manor maple marsh mason mauve medal melon mercy
merit merry metro mimic minty mirth mixer mocha model month moose mossy motif motto
mound mouse movie mural music nifty noble north novel nudge nutty nylon oasis ocean
olive onion opera orbit otter owlet paint panda paper paste patio peace peach pearl
pecan peony perch pesto petal piano pilot pinto piper pixel pizza plaid place plank
plant plate plaza plume plush poise polar poppy porch pouch prawn prism prize prose
proud pupil puppy quack queen quest quiet quill quilt quirk radio rainy rally ranch
raven ready recap regal relax remix renew resin rhyme ridge ripen river roast robin
robot rodeo roomy roost round rover royal rugby ruler sable salad salsa sandy sauce
sauna savor scale scarf scone scoop scout sepia shade share sheep shelf shell shine
shiny shore shrub silky skate slate slide slope smart smile snack snail snowy solar
solid sound south space spark spice spool spoon sport spray sprig squid stamp stone
story stove straw study style suave sugar sunny super sweet swift swing swirl syrup
tabby table tango taste tasty teach teddy tempo thank theme thumb thyme tiara tidal
tiger toast topaz torch tower trail train treat trend trout truly trust truth tulip
tutor twine twirl uncle union unity upper urban usual value vapor vault verse villa
vinyl viola visit visor vista vivid vocal voice vowel wafer wagon waltz watch water
weave wedge whale wharf wheat wheel whirl whisk widen windy woven world yacht yearn
yeast yield yodel young youth yummy zebra zesty zippy
""".split()

WORD_RE = re.compile(r'^[a-z]{3,12}$')
DIFFICULTIES = ('easy', 'medium', 'challenging')


def main() -> None:
    enable_path = pathlib.Path(sys.argv[1])
    enable = {w.strip() for w in enable_path.read_text().splitlines()}
    five = sorted(w for w in enable if len(w) == 5 and w.isalpha())

    seen: dict[str, str] = {}
    problems: list[str] = []
    out: dict[str, list[list[str]]] = {}
    for cat, rows in CATEGORIES.items():
        counts = {d: 0 for d in DIFFICULTIES}
        for row in rows:
            word, diff, pos, clue, definition, example, synonym, affirmation = row
            if not WORD_RE.match(word):
                problems.append(f'{word}: letters a-z only, 3 to 12 long')
            if word in seen:
                problems.append(f'{word}: in both {seen[word]} and {cat}')
            seen[word] = cat
            if diff not in DIFFICULTIES:
                problems.append(f'{word}: difficulty {diff}')
            counts[diff] += 1
            if word in clue.lower():
                problems.append(f'{word}: the clue gives the word away')
            if synonym and synonym == word:
                problems.append(f'{word}: synonym is the word itself')
            needs_affirmation = cat in ('motivational', 'peaceful')
            if needs_affirmation != bool(affirmation):
                problems.append(f'{word}: affirmation only (and always) for motivational and peaceful')
            for text in (clue, definition, example):
                if not text:
                    problems.append(f'{word}: empty text')
        if len(rows) < 60:
            problems.append(f'{cat}: {len(rows)} words, needs 60')
        if any(n < 20 for n in counts.values()):
            problems.append(f'{cat}: {counts}')
        out[cat] = [list(r) for r in rows]

    listed_five = [w for w in seen if len(w) == 5]
    daily = sorted(set(DAILY_EXTRA) | set(listed_five))
    missing = [w for w in daily if w not in enable]
    if missing:
        problems.append('daily words not in ENABLE: ' + ' '.join(missing))
    if problems:
        print('\n'.join(problems))
        sys.exit(1)

    assets = HERE.parent / 'assets' / 'mindword'
    assets.mkdir(parents=True, exist_ok=True)
    data = {'version': 1, 'columns': ['word', 'difficulty', 'pos', 'clue', 'definition', 'example', 'synonym', 'affirmation'],
            'categories': out, 'daily': daily}
    (assets / 'words.json').write_text(json.dumps(data, ensure_ascii=False, indent=0) + '\n', encoding='utf-8', newline='\n')
    guesses = sorted(set(five) | set(daily))
    (assets / 'guesses.txt').write_text('\n'.join(guesses) + '\n', encoding='utf-8', newline='\n')
    print(f'{len(seen)} words, {len(daily)} daily answers, {len(guesses)} guesses')


if __name__ == '__main__':
    main()
