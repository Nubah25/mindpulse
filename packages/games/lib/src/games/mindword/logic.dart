/// MindWord's rules, with no Flutter in them: the word bank, the seeded Daily Word, Clue Mode puzzles and hints,
/// Daily Word scoring and the gentle adaptive difficulty. The screens in `mindword.dart` only draw this.
library;

import 'dart:convert';

const mindwordCategories = ['educational', 'relaxing', 'motivational', 'peaceful', 'vocabulary'];
const mindwordDifficulties = ['easy', 'medium', 'challenging'];

/// One word with everything its Word Card shows.
class WordEntry {
  const WordEntry({
    required this.word,
    required this.category,
    required this.difficulty,
    required this.pos,
    required this.clue,
    required this.definition,
    required this.example,
    this.synonym = '',
    this.affirmation = '',
  });

  final String word, category, difficulty, pos, clue, definition, example, synonym, affirmation;

  /// An admin-added word from the game's config (the API has already checked it).
  static WordEntry? fromConfig(Object? j) {
    if (j is! Map) return null;
    String s(String k) => j[k] is String ? (j[k] as String).trim() : '';
    final word = s('word').toLowerCase();
    if (!RegExp(r'^[a-z]{3,12}$').hasMatch(word) || !mindwordCategories.contains(s('category'))) return null;
    if (s('clue').isEmpty || s('definition').isEmpty) return null;
    return WordEntry(
      word: word,
      category: s('category'),
      difficulty: mindwordDifficulties.contains(s('difficulty')) ? s('difficulty') : 'easy',
      pos: s('pos'),
      clue: s('clue'),
      definition: s('definition'),
      example: s('example'),
      synonym: s('synonym'),
      affirmation: s('affirmation'),
    );
  }
}

/// All the words: the built-in list (assets/mindword/words.json), plus any the admin added, minus any hidden.
class WordBank {
  WordBank._(this.words, this.daily, this._guesses) : _byWord = {for (final w in words) w.word: w};

  final List<WordEntry> words;

  /// Daily Word answers (five letters), in file order.
  final List<String> daily;
  final Set<String> _guesses;
  final Map<String, WordEntry> _byWord;

  /// [wordsJson]: the contents of words.json; [guessesTxt]: one five-letter word per line; [config]: the game's
  /// admin config, `{words: [...], hide: [...]}` (both optional).
  factory WordBank.parse(String wordsJson, String guessesTxt, {Map<String, dynamic> config = const {}}) {
    final data = jsonDecode(wordsJson) as Map<String, dynamic>;
    final hidden = {for (final h in (config['hide'] is List ? config['hide'] as List : const [])) '$h'.trim().toLowerCase()};
    final extra = [for (final j in (config['words'] is List ? config['words'] as List : const [])) ?WordEntry.fromConfig(j)];
    final extraWords = {for (final e in extra) e.word};
    final words = <WordEntry>[];
    final cats = data['categories'] as Map<String, dynamic>;
    for (final cat in mindwordCategories) {
      for (final r in (cats[cat] as List? ?? const [])) {
        final row = (r as List).map((x) => '$x').toList();
        if (hidden.contains(row[0]) || extraWords.contains(row[0])) continue;
        words.add(WordEntry(
          word: row[0], category: cat, difficulty: row[1], pos: row[2], clue: row[3], definition: row[4], example: row[5],
          synonym: row[6], affirmation: row[7],
        ));
      }
    }
    words.addAll(extra.where((e) => !hidden.contains(e.word)));
    final daily = [for (final w in (data['daily'] as List)) '$w'].where((w) => !hidden.contains(w)).toList();
    final guesses = {for (final l in const LineSplitter().convert(guessesTxt)) if (l.trim().length == 5) l.trim().toLowerCase()};
    return WordBank._(words, daily, guesses);
  }

  WordEntry? lookup(String word) => _byWord[word];

  List<WordEntry> inCategory(String category, [String? difficulty]) =>
      words.where((w) => w.category == category && (difficulty == null || w.difficulty == difficulty)).toList();

  /// Whether the Daily Word accepts [w] as a guess (a real five-letter word).
  bool isGuess(String w) => w.length == 5 && (_guesses.contains(w) || daily.contains(w) || _byWord.containsKey(w));

  /// Today's answer: the same for everyone on the same calendar day. The answers are shuffled once with a fixed
  /// seed and then taken in turn, one a day, so a word doesn't come back until the list has gone round.
  String dailyAnswer(DateTime localDay) {
    final order = [...daily];
    seededShuffle(order, Mulberry32(20261));
    final day = DateTime.utc(localDay.year, localDay.month, localDay.day).difference(DateTime.utc(2026, 1, 1)).inDays;
    return order[day % order.length];
  }
}

/// 'YYYY-MM-DD' for a local day.
String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ───────────── Seeded random numbers ─────────────

const _m32 = 0xFFFFFFFF;

/// 32-bit multiply that gives the same answer on the phone and in the browser (where numbers are doubles).
int _imul(int a, int b) {
  final ah = (a >> 16) & 0xFFFF, al = a & 0xFFFF, bh = (b >> 16) & 0xFFFF, bl = b & 0xFFFF;
  return (al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16)) & _m32;
}

/// mulberry32: a tiny seeded generator. Same seed, same numbers, everywhere.
class Mulberry32 {
  Mulberry32(int seed) : _a = seed & _m32;
  int _a;

  int nextUint32() {
    _a = (_a + 0x6D2B79F5) & _m32;
    var t = _imul(_a ^ (_a >> 15), _a | 1);
    t = ((t + _imul(t ^ (t >> 7), t | 61)) & _m32) ^ t;
    return (t ^ (t >> 14)) & _m32;
  }

  /// 0 ≤ n < [max].
  int nextInt(int max) => (nextUint32() / 4294967296 * max).floor();
}

void seededShuffle<T>(List<T> xs, Mulberry32 rng) {
  for (var i = xs.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final t = xs[i];
    xs[i] = xs[j];
    xs[j] = t;
  }
}

// ───────────── Clue Mode ─────────────

enum HintKind { letter, firstLetter, definition, synonym, shape }

enum LetterResult { correct, wrong, again }

/// One Clue Mode word: guess it letter by letter. Wrong letters just fade; hints are free and unlimited (but
/// counted); "Show me the word" is always there and is never a loss.
class CluePuzzle {
  CluePuzzle(this.entry, {Set<String>? tried, Set<HintKind>? shown, this.hintsUsed = 0, this.revealed = false, this.helpOffered = false})
      : tried = tried ?? {},
        shown = shown ?? {};

  final WordEntry entry;

  /// Every letter tried so far, right or wrong.
  final Set<String> tried;

  /// Hints showing extra text (definition, synonym, shape).
  final Set<HintKind> shown;
  int hintsUsed;
  bool revealed;

  /// "Want a little help?" has been offered for this word (once, after 5 wrong letters).
  bool helpOffered;

  String get word => entry.word;
  Set<String> get _letters => word.split('').toSet();
  int get wrongLetters => tried.where((l) => !word.contains(l)).length;
  bool get solved => !revealed && _letters.every(tried.contains);
  bool get done => revealed || solved;

  /// What each tile shows: the letter, or null while it's still blank.
  List<String?> get tiles => [for (final l in word.split('')) (revealed || tried.contains(l)) ? l : null];

  LetterResult guess(String letter) {
    final l = letter.toLowerCase();
    if (done || tried.contains(l) || !RegExp(r'^[a-z]$').hasMatch(l)) return LetterResult.again;
    tried.add(l);
    return word.contains(l) ? LetterResult.correct : LetterResult.wrong;
  }

  /// After 5 wrong letters, a gentle offer of help (once per word).
  bool get shouldOfferHelp => !done && !helpOffered && wrongLetters >= 5;

  /// Fills in a letter that's still missing (chosen with [pick], e.g. Random().nextInt). Null if none is left.
  String? revealLetter(int Function(int max) pick) {
    final missing = _letters.where((l) => !tried.contains(l)).toList()..sort();
    if (done || missing.isEmpty) return null;
    final l = missing[pick(missing.length)];
    tried.add(l);
    hintsUsed++;
    return l;
  }

  /// Fills in the first letter (wherever else it appears too).
  bool showFirstLetter() {
    if (done || tried.contains(word[0])) return false;
    tried.add(word[0]);
    hintsUsed++;
    return true;
  }

  /// Shows the definition, synonym, or the word's shape (length and part of speech). Each counts once.
  bool show(HintKind kind) {
    if (kind == HintKind.letter || kind == HintKind.firstLetter) return false;
    if (kind == HintKind.synonym && entry.synonym.isEmpty) return false;
    if (!shown.add(kind)) return false;
    hintsUsed++;
    return true;
  }

  void reveal() => revealed = true;

  Map<String, dynamic> toJson() => {
        'word': word,
        'tried': tried.join(),
        'shown': [for (final k in shown) k.name],
        'hints': hintsUsed,
        if (revealed) 'revealed': true,
        if (helpOffered) 'helpOffered': true,
      };

  static CluePuzzle? fromJson(Object? j, WordBank bank) {
    if (j is! Map) return null;
    final entry = bank.lookup('${j['word']}');
    if (entry == null) return null;
    return CluePuzzle(
      entry,
      tried: '${j['tried'] ?? ''}'.split('').where((l) => RegExp(r'^[a-z]$').hasMatch(l)).toSet(),
      shown: {for (final n in (j['shown'] is List ? j['shown'] as List : const [])) ...HintKind.values.where((k) => k.name == n)},
      hintsUsed: (j['hints'] as num?)?.toInt() ?? 0,
      revealed: j['revealed'] == true,
      helpOffered: j['helpOffered'] == true,
    );
  }
}

/// Picks the next Clue Mode word in [category] at [difficulty], avoiding [recent] words. Falls back to other
/// difficulties, then to recent words, so there is always a word.
WordEntry pickWord(WordBank bank, String category, String difficulty, Iterable<String> recent, int Function(int max) pick) {
  final avoid = recent.toSet();
  final inCat = bank.inCategory(category);
  final pool = inCat.isEmpty ? bank.words : inCat;
  for (final candidates in [
    pool.where((w) => w.difficulty == difficulty && !avoid.contains(w.word)),
    pool.where((w) => !avoid.contains(w.word)),
    pool,
  ]) {
    final list = candidates.toList();
    if (list.isNotEmpty) return list[pick(list.length)];
  }
  throw StateError('MindWord has no words');
}

// ───────────── Adaptive difficulty ─────────────

/// Starts at easy. Moves up a level after 5 solved words that needed 1 hint or fewer on average; moves down after
/// 3 words in a row were revealed. Never mentioned to the person.
class Adaptive {
  Adaptive({this.level = 'easy', List<int>? recentHints, this.revealsInRow = 0}) : recentHints = recentHints ?? [];

  String level;

  /// Hints used on each word solved at this level (the last 5).
  final List<int> recentHints;
  int revealsInRow;

  int get _i => mindwordDifficulties.indexOf(level).clamp(0, mindwordDifficulties.length - 1);

  void record({required bool revealed, required int hints}) {
    if (revealed) {
      revealsInRow++;
      if (revealsInRow >= 3) {
        if (_i > 0) level = mindwordDifficulties[_i - 1];
        revealsInRow = 0;
        recentHints.clear();
      }
      return;
    }
    revealsInRow = 0;
    recentHints.add(hints);
    if (recentHints.length > 5) recentHints.removeAt(0);
    if (recentHints.length == 5 && recentHints.fold<int>(0, (s, h) => s + h) <= 5) {
      if (_i < mindwordDifficulties.length - 1) level = mindwordDifficulties[_i + 1];
      recentHints.clear();
    }
  }

  Map<String, dynamic> toJson() => {'level': level, 'recentHints': recentHints, 'revealsInRow': revealsInRow};

  factory Adaptive.fromJson(Object? j) {
    if (j is! Map) return Adaptive();
    final level = mindwordDifficulties.contains(j['level']) ? j['level'] as String : 'easy';
    return Adaptive(
      level: level,
      recentHints: [for (final h in (j['recentHints'] is List ? j['recentHints'] as List : const [])) if (h is num) h.toInt()],
      revealsInRow: (j['revealsInRow'] as num?)?.toInt() ?? 0,
    );
  }
}

// ───────────── Daily Word ─────────────

enum Mark { correct, present, absent }

const dailyLength = 5;
const dailyTries = 6;

/// Marks for one Daily Word guess. A letter that appears once in the answer is marked at most once (green before
/// yellow), so "geese" against "sheep" gives exactly the right number of hints.
List<Mark> scoreGuess(String guess, String answer) {
  final marks = List.filled(guess.length, Mark.absent);
  final left = <String, int>{};
  for (var i = 0; i < answer.length; i++) {
    if (i < guess.length && guess[i] == answer[i]) {
      marks[i] = Mark.correct;
    } else {
      left[answer[i]] = (left[answer[i]] ?? 0) + 1;
    }
  }
  for (var i = 0; i < guess.length; i++) {
    if (marks[i] == Mark.correct) continue;
    final n = left[guess[i]] ?? 0;
    if (n > 0) {
      marks[i] = Mark.present;
      left[guess[i]] = n - 1;
    }
  }
  return marks;
}

/// The best thing known about each letter so far (for colouring the keyboard).
Map<String, Mark> keyboardMarks(List<String> guesses, String answer) {
  final out = <String, Mark>{};
  for (final g in guesses) {
    final marks = scoreGuess(g, answer);
    for (var i = 0; i < g.length; i++) {
      final had = out[g[i]];
      if (had == null || marks[i].index < had.index) out[g[i]] = marks[i];
    }
  }
  return out;
}

enum DailyEntry { added, notAWord, tooShort, alreadyTried, finished }

/// Today's Daily Word: up to 6 guesses. A guess that isn't a word just shakes and doesn't use a try.
class DailyGame {
  DailyGame({required this.answer, required this.date, List<String>? guesses}) : guesses = guesses ?? [];

  final String answer;
  final String date;
  final List<String> guesses;

  bool get solved => guesses.contains(answer);
  bool get finished => solved || guesses.length >= dailyTries;

  DailyEntry submit(String guess, WordBank bank) {
    final g = guess.toLowerCase();
    if (finished) return DailyEntry.finished;
    if (g.length < dailyLength) return DailyEntry.tooShort;
    if (!bank.isGuess(g)) return DailyEntry.notAWord;
    if (guesses.contains(g)) return DailyEntry.alreadyTried;
    guesses.add(g);
    return DailyEntry.added;
  }

  Map<String, dynamic> toJson() => {'date': date, 'guesses': guesses};
}

/// Days played for the gentle "days played" count: +1 the first time a Daily Word is finished on a new day.
/// Never goes down (no streak to break).
({int days, String? last}) countDay({required int days, required String? last, required String today}) =>
    last == today ? (days: days, last: last) : (days: days + 1, last: today);
