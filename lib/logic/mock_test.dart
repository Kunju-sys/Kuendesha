import 'dart:math';

import '../core/i18n.dart';
import '../data/content.dart';

/// Thrown when there are not enough approved questions of a type.
class NotEnoughQuestions implements Exception {
  final QType type;
  final int need;
  final int have;
  NotEnoughQuestions(this.type, this.need, this.have);
  @override
  String toString() => 'Not enough ${type.name} questions: need $need, have $have';
}

/// A multiple choice item with its options shuffled.
class McqItem {
  final Question q;
  final List<Bi> options;
  final int answer;
  McqItem(this.q, this.options, this.answer);
}

/// A matching set: left items in order, right choices shuffled; answer[i] = index in [right].
class MatchItem {
  final Question q;
  final List<Bi> left;
  final List<Bi> right;
  final List<int> answer;
  MatchItem(this.q, this.left, this.right, this.answer);
}

class MockTest {
  final List<McqItem> mcq;
  final List<Question> trueFalse;
  final List<MatchItem> matching;
  final List<Question> shortAnswer;
  final int minutes;
  final int passPercent;

  MockTest({
    required this.mcq,
    required this.trueFalse,
    required this.matching,
    required this.shortAnswer,
    required this.minutes,
    required this.passPercent,
  });

  int get total =>
      mcq.length + trueFalse.length + matching.fold<int>(0, (a, m) => a + m.left.length) + shortAnswer.length;
}

/// Learner's answers. null = not answered.
class MockAnswers {
  final List<int?> mcq;
  final List<bool?> trueFalse;
  final List<List<int?>> matching;
  final List<String> shortAnswer;

  MockAnswers(MockTest t)
      : mcq = List.filled(t.mcq.length, null),
        trueFalse = List.filled(t.trueFalse.length, null),
        matching = [for (final m in t.matching) List<int?>.filled(m.left.length, null)],
        shortAnswer = List.filled(t.shortAnswer.length, '');

  int answeredCount() =>
      mcq.where((a) => a != null).length +
      trueFalse.where((a) => a != null).length +
      matching.fold<int>(0, (a, m) => a + m.where((x) => x != null).length) +
      shortAnswer.where((a) => a.trim().isNotEmpty).length;
}

/// Pick [n] items spread across modules as evenly as possible (port of pick_spread).
List<T> pickSpread<T extends Question>(List<T> items, int n, Random rng, QType type) {
  final byMod = <int, List<T>>{};
  for (final q in items) {
    byMod.putIfAbsent(q.module, () => []).add(q);
  }
  for (final v in byMod.values) {
    v.shuffle(rng);
  }
  final mods = byMod.keys.toList()..shuffle(rng);
  final out = <T>[];
  while (out.length < n && byMod.values.any((v) => v.isNotEmpty)) {
    for (final m in mods) {
      if (byMod[m]!.isNotEmpty && out.length < n) out.add(byMod[m]!.removeLast());
    }
  }
  if (out.length < n) throw NotEnoughQuestions(type, n, out.length);
  return out;
}

McqItem shuffleMcq(Question q, Random rng) {
  final order = List.generate(q.options.length, (i) => i)..shuffle(rng);
  return McqItem(q, [for (final i in order) q.options[i]], order.indexOf(q.answer as int));
}

MatchItem shuffleMatch(Question q, Random rng) {
  final right = [for (final p in q.pairs) p.right]..shuffle(rng);
  return MatchItem(q, [for (final p in q.pairs) p.left], right, [for (final p in q.pairs) right.indexOf(p.right)]);
}

/// Build a mock test in the official format from [pool] (already filtered to approved).
MockTest buildMockTest(List<Question> pool, TestFormat fmt, {int? seed}) {
  final rng = Random(seed);
  List<Question> of(QType t) => pool.where((q) => q.type == t).toList();
  final sets = (fmt.matchingItems / 5).ceil();
  return MockTest(
    mcq: [for (final q in pickSpread(of(QType.mcq), fmt.mcq, rng, QType.mcq)) shuffleMcq(q, rng)],
    trueFalse: pickSpread(of(QType.trueFalse), fmt.trueFalse, rng, QType.trueFalse),
    matching: [for (final q in pickSpread(of(QType.matching), sets, rng, QType.matching)) shuffleMatch(q, rng)],
    shortAnswer: pickSpread(of(QType.shortAnswer), fmt.shortAnswer, rng, QType.shortAnswer),
    minutes: fmt.minutes,
    passPercent: fmt.passPercent,
  );
}

/// How many of each type are still missing for a full test.
Map<QType, int> missingForTest(List<Question> pool, TestFormat fmt) {
  int have(QType t) => pool.where((q) => q.type == t).length;
  final need = {
    QType.mcq: fmt.mcq,
    QType.trueFalse: fmt.trueFalse,
    QType.matching: (fmt.matchingItems / 5).ceil(),
    QType.shortAnswer: fmt.shortAnswer,
  };
  return {
    for (final e in need.entries)
      if (have(e.key) < e.value) e.key: e.value - have(e.key)
  };
}

String normalise(String s) {
  const from = 'àáâäãåèéêëìíîïòóôöõùúûüñç';
  const to = 'aaaaaaeeeeiiiiooooouuuunc';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i] : c);
  }
  return b.toString();
}

const _stop = {
  'the', 'and', 'for', 'with', 'that', 'this', 'from', 'your', 'you', 'are', 'not', 'when', 'into', 'then',
  'they', 'their', 'have', 'has', 'will', 'can', 'any', 'all', 'its', 'was', 'but', 'also', 'such', 'other',
  'before', 'after', 'about', 'only', 'more', 'than', 'which', 'what', 'where', 'there', 'them', 'must',
  'should', 'give', 'make', 'keep', 'good',
};

/// English key words taken from the English model answer (the bank stores key words in Kiswahili).
List<String> englishKeywords(Question q) {
  final text = q.modelAnswer?.en ?? '';
  final words = RegExp(r"[a-zA-Z][a-zA-Z\-']{3,}").allMatches(text).map((m) => m.group(0)!.toLowerCase());
  return {for (final w in words) if (!_stop.contains(w)) w.length > 6 ? w.substring(0, 6) : w}.toList();
}

/// Offline marking: 1 point if the answer contains enough key words (Kiswahili list, or
/// English words from the model answer). The learner then sees the model answer.
int markShort(Question q, String text) {
  final t = normalise(text);
  if (t.trim().isEmpty) return 0;
  final sw = q.keywordsSw.where((k) => t.contains(normalise(k))).length;
  final en = englishKeywords(q).where((k) => t.contains(k)).length;
  return max(sw, en) >= q.minKeywords ? 1 : 0;
}

class SectionScore {
  final int score;
  final int total;
  SectionScore(this.score, this.total);
}

class MockResult {
  final Map<String, SectionScore> sections; // A, B, C, D
  final int score;
  final int total;
  final bool passed;
  final Map<int, int> wrongByModule;
  final List<bool> mcqOk, tfOk, saOk;
  final List<List<bool>> matchOk;

  MockResult({
    required this.sections,
    required this.score,
    required this.total,
    required this.passed,
    required this.wrongByModule,
    required this.mcqOk,
    required this.tfOk,
    required this.saOk,
    required this.matchOk,
  });

  double get percent => total == 0 ? 0 : score * 100 / total;
}

MockResult scoreMockTest(MockTest t, MockAnswers a) {
  final wrong = <int, int>{};
  void miss(int m, [int n = 1]) => wrong[m] = (wrong[m] ?? 0) + n;

  final mcqOk = [for (var i = 0; i < t.mcq.length; i++) a.mcq[i] == t.mcq[i].answer];
  final tfOk = [for (var i = 0; i < t.trueFalse.length; i++) a.trueFalse[i] == t.trueFalse[i].answer];
  final matchOk = [
    for (var i = 0; i < t.matching.length; i++)
      [for (var j = 0; j < t.matching[i].left.length; j++) a.matching[i][j] == t.matching[i].answer[j]]
  ];
  final saOk = [for (var i = 0; i < t.shortAnswer.length; i++) markShort(t.shortAnswer[i], a.shortAnswer[i]) == 1];

  for (var i = 0; i < mcqOk.length; i++) {
    if (!mcqOk[i]) miss(t.mcq[i].q.module);
  }
  for (var i = 0; i < tfOk.length; i++) {
    if (!tfOk[i]) miss(t.trueFalse[i].module);
  }
  for (var i = 0; i < matchOk.length; i++) {
    final n = matchOk[i].where((x) => !x).length;
    if (n > 0) miss(t.matching[i].q.module, n);
  }
  for (var i = 0; i < saOk.length; i++) {
    if (!saOk[i]) miss(t.shortAnswer[i].module);
  }

  int c(List<bool> l) => l.where((x) => x).length;
  final sections = {
    'A': SectionScore(c(mcqOk), mcqOk.length),
    'B': SectionScore(c(tfOk), tfOk.length),
    'C': SectionScore(matchOk.fold(0, (s, l) => s + c(l)), matchOk.fold(0, (s, l) => s + l.length)),
    'D': SectionScore(c(saOk), saOk.length),
  };
  final score = sections.values.fold<int>(0, (s, x) => s + x.score);
  final total = t.total;
  return MockResult(
    sections: sections,
    score: score,
    total: total,
    passed: score * 100 >= t.passPercent * total,
    wrongByModule: wrong,
    mcqOk: mcqOk,
    tfOk: tfOk,
    saOk: saOk,
    matchOk: matchOk,
  );
}
