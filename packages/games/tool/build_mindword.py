"""Builds MindWord's word assets.

    python tool/build_mindword.py

Writes assets/mindword/words.json: the built-in words, their clues and Word Cards.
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

WORD_RE = re.compile(r'^[a-z]{3,12}$')
DIFFICULTIES = ('easy', 'medium', 'challenging')


def main() -> None:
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

    if problems:
        print('\n'.join(problems))
        sys.exit(1)

    assets = HERE.parent / 'assets' / 'mindword'
    assets.mkdir(parents=True, exist_ok=True)
    data = {'version': 1, 'columns': ['word', 'difficulty', 'pos', 'clue', 'definition', 'example', 'synonym', 'affirmation'],
            'categories': out}
    (assets / 'words.json').write_text(json.dumps(data, ensure_ascii=False, indent=0) + '\n', encoding='utf-8', newline='\n')
    print(f'{len(seen)} words')


if __name__ == '__main__':
    main()
