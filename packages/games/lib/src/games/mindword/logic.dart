/// MindWord's rules, with no Flutter in them: the word bank, Clue Mode puzzles and hints, and the gentle adaptive
/// difficulty. The screens in `mindword.dart` only draw this.
library;

import 'dart:convert';

export '../../common/rng.dart';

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
  WordBank._(this.words) : _byWord = {for (final w in words) w.word: w};

  final List<WordEntry> words;
  final Map<String, WordEntry> _byWord;

  /// [wordsJson]: the contents of words.json; [config]: the game's admin config, `{words: [...], hide: [...]}`
  /// (both optional).
  factory WordBank.parse(String wordsJson, {Map<String, dynamic> config = const {}}) {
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
    return WordBank._(words);
  }

  WordEntry? lookup(String word) => _byWord[word];

  List<WordEntry> inCategory(String category, [String? difficulty]) =>
      words.where((w) => w.category == category && (difficulty == null || w.difficulty == difficulty)).toList();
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
