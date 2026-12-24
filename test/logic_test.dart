import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kuendesha/data/content.dart';
import 'package:kuendesha/logic/mock_test.dart';

Content loadContent() {
  Map<String, dynamic> j(String f) => jsonDecode(File('assets/content/$f').readAsStringSync());
  return Content.fromJson(j('modules.json'), j('book.json'), j('questions.json'), j('laws.json'), j('signs.json'));
}

void main() {
  final c = loadContent();

  test('content has 16 modules, book chapters and the question bank', () {
    expect(c.modules.length, 16);
    expect(c.modules.every((m) => m.topics.isNotEmpty), isTrue);
    expect(c.modules.every((m) => m.topics.every((t) => t.title.en.isNotEmpty && t.body.sw.isNotEmpty)), isTrue);
    for (final m in c.modules) {
      for (final ch in m.chapters) {
        expect(c.chapters.containsKey(ch), isTrue, reason: 'module ${m.id} links missing chapter $ch');
      }
    }
    expect(c.questions.length, greaterThanOrEqualTo(150));
    expect(c.format.total, 50);
    expect(c.format.minutes, 120);
    expect(c.format.passPercent, 70);
  });

  test('the five laws are complete in both languages and linked to real modules', () {
    expect(c.laws.map((l) => l.id), ['rta', 'roads', 'eac-load', 'eac-special', 'eac-dims']);
    final ids = {for (final m in c.modules) m.id};
    for (final l in c.laws) {
      expect(l.sections, isNotEmpty);
      for (final x in l.sections) {
        expect([x.ref, x.title.sw, x.title.en, x.body.sw, x.body.en].every((t) => t.isNotEmpty), isTrue);
        expect(x.modules, isNotEmpty);
        expect(ids.containsAll(x.modules), isTrue, reason: '${l.id} ${x.ref}');
      }
    }
    expect(c.lawSectionsFor(3), isNotEmpty);
  });

  test('road signs from the guide have a picture and text in both languages', () {
    expect(c.signs.length, greaterThanOrEqualTo(190));
    expect({for (final x in c.signs) x.code}.length, c.signs.length);
    for (final g in SignGroup.values) {
      expect(c.signs.where((x) => x.group == g), isNotEmpty, reason: g.name);
    }
    for (final x in c.signs) {
      expect(File(x.image).existsSync(), isTrue, reason: x.image);
      expect([x.name.sw, x.name.en, x.meaning.sw, x.meaning.en].every((t) => t.isNotEmpty), isTrue, reason: x.code);
    }
    final ids = {for (final m in c.modules) m.id};
    expect(c.signLessons.length, greaterThanOrEqualTo(10));
    for (final l in c.signLessons) {
      expect([l.title.sw, l.title.en, l.body.sw, l.body.en].every((t) => t.isNotEmpty), isTrue, reason: l.id);
      expect(ids.containsAll(l.modules), isTrue, reason: l.id);
      for (final code in l.signs) {
        expect(c.sign(code), isNotNull, reason: '${l.id} $code');
      }
    }
    expect(c.signLessonsFor(4), isNotEmpty);
    // Every question that shows a sign points to a sign that exists.
    for (final q in c.questions.where((q) => q.sign != null)) {
      expect(c.sign(q.sign), isNotNull, reason: q.id);
    }
    expect(c.questions.where((q) => q.sign != null).length, greaterThanOrEqualTo(20));
  });

  test('question bank is well formed', () {
    expect({for (final q in c.questions) q.id}.length, c.questions.length);
    for (final q in c.questions) {
      expect(q.question.sw.isNotEmpty && q.question.en.isNotEmpty, isTrue, reason: q.id);
      if (q.type == QType.mcq) {
        expect(q.answer as int, inInclusiveRange(0, q.options.length - 1), reason: q.id);
        expect({for (final o in q.options) o.sw}.length, q.options.length, reason: q.id);
      }
      if (q.type == QType.matching) {
        expect(q.pairs.length, 5, reason: q.id);
        expect({for (final p in q.pairs) p.right.sw}.length, 5, reason: q.id);
      }
      if (q.type == QType.shortAnswer) {
        // The model answer must earn the mark in either language.
        expect(markShort(q, q.modelAnswer!.sw), 1, reason: '${q.id} sw');
        expect(markShort(q, q.modelAnswer!.en), 1, reason: '${q.id} en');
      }
    }
  });

  test('approved questions are enough for a full mock test', () {
    final approved = c.questions.where((q) => q.status == 'approved').toList();
    expect(missingForTest(approved, c.format), isEmpty);
    expect(missingForTest(<Question>[], c.format).length, 4);
  });

  test('mock test follows the official format: 20 + 10 + 10 + 10 = 50', () {
    final t = buildMockTest(c.questions, c.format, seed: 1);
    expect(t.mcq.length, 20);
    expect(t.trueFalse.length, 10);
    expect(t.matching.fold<int>(0, (a, m) => a + m.left.length), 10);
    expect(t.shortAnswer.length, 10);
    expect(t.total, 50);
    expect(t.minutes, 120);
    // shuffled answers still point at the right option
    for (final m in t.mcq) {
      expect(m.options[m.answer], m.q.options[m.q.answer as int]);
    }
    for (final m in t.matching) {
      for (var i = 0; i < m.left.length; i++) {
        expect(m.right[m.answer[i]], m.q.pairs[i].right);
      }
    }
  });

  test('a perfect paper scores 50/50 and passes; an empty paper fails', () {
    final t = buildMockTest(c.questions, c.format, seed: 7);
    final a = MockAnswers(t);
    for (var i = 0; i < t.mcq.length; i++) {
      a.mcq[i] = t.mcq[i].answer;
    }
    for (var i = 0; i < t.trueFalse.length; i++) {
      a.trueFalse[i] = t.trueFalse[i].answer as bool;
    }
    for (var i = 0; i < t.matching.length; i++) {
      for (var j = 0; j < t.matching[i].left.length; j++) {
        a.matching[i][j] = t.matching[i].answer[j];
      }
    }
    for (var i = 0; i < t.shortAnswer.length; i++) {
      a.shortAnswer[i] = t.shortAnswer[i].keywordsSw.join(' ');
    }
    final r = scoreMockTest(t, a);
    expect(r.score, 50);
    expect(r.passed, isTrue);

    final empty = scoreMockTest(t, MockAnswers(t));
    expect(empty.score, 0);
    expect(empty.passed, isFalse);
    expect(empty.wrongByModule.values.fold<int>(0, (s, x) => s + x), 50);
  });

  test('pass mark is 35 of 50', () {
    final t = buildMockTest(c.questions, c.format, seed: 3);
    final a = MockAnswers(t);
    // 20 MCQ + 10 T/F + 5 matching right = 35
    for (var i = 0; i < t.mcq.length; i++) {
      a.mcq[i] = t.mcq[i].answer;
    }
    for (var i = 0; i < t.trueFalse.length; i++) {
      a.trueFalse[i] = t.trueFalse[i].answer as bool;
    }
    for (var j = 0; j < t.matching[0].left.length; j++) {
      a.matching[0][j] = t.matching[0].answer[j];
    }
    expect(scoreMockTest(t, a).score, 35);
    expect(scoreMockTest(t, a).passed, isTrue);
    a.mcq[0] = (t.mcq[0].answer + 1) % t.mcq[0].options.length;
    expect(scoreMockTest(t, a).passed, isFalse);
  });

  test('short answers are marked by key words in Kiswahili or English', () {
    final q = c.questions.firstWhere((q) => q.id == 'SA001');
    expect(markShort(q, 'Uangalifu, nidhamu na uvumilivu'), 1);
    expect(markShort(q, 'nidhamu tu'), 0);
    expect(markShort(q, 'Carefulness, discipline and patience'), 1);
    expect(markShort(q, ''), 0);
  });

  test('not enough questions is reported', () {
    expect(() => buildMockTest(c.questions.where((q) => q.type != QType.matching).toList(), c.format),
        throwsA(isA<NotEnoughQuestions>()));
  });
}
