import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/i18n.dart';

class Topic {
  final Bi title;
  final Bi body;
  Topic(this.title, this.body);
}

class Module {
  final int id;
  final int hours;
  final bool practical;
  final Bi title;
  final Bi theme;
  final List<Topic> topics;
  final List<String> chapters;
  Module({
    required this.id,
    required this.hours,
    required this.practical,
    required this.title,
    required this.theme,
    required this.topics,
    required this.chapters,
  });

  factory Module.fromJson(Map<String, dynamic> j) => Module(
        id: j['id'],
        hours: j['hours'],
        practical: j['practical'] == true,
        title: Bi.fromJson(j['title']),
        theme: Bi.fromJson(j['theme']),
        topics: [for (final t in j['topics']) Topic(Bi.fromJson(t['title']), Bi.fromJson(t['body']))],
        chapters: [for (final c in j['chapters']) '$c'],
      );
}

/// A block in a book chapter: a heading or a paragraph.
class BookBlock {
  final String text;
  final bool heading;
  BookBlock(this.text, this.heading);
}

class Chapter {
  final String id;
  final String title;
  final List<BookBlock> blocks;
  Chapter(this.id, this.title, this.blocks);

  String get label => id == 'A' ? 'Nyongeza' : 'Sura $id';
}

/// One section of a law, summarised for learners, with the modules it supports.
class LawSection {
  final String ref;
  final Bi title;
  final Bi body;
  final List<int> modules;
  LawSection(this.ref, this.title, this.body, this.modules);
}

/// A law or regulation from assets/content/laws.json.
class Law {
  final String id;
  final Bi shortTitle;
  final Bi title;
  final Bi about;
  final Bi note; // edition and limits of the summary
  final List<LawSection> sections;
  Law({
    required this.id,
    required this.shortTitle,
    required this.title,
    required this.about,
    required this.note,
    required this.sections,
  });

  factory Law.fromJson(Map<String, dynamic> j) => Law(
        id: j['id'],
        shortTitle: Bi.fromJson(j['short']),
        title: Bi.fromJson(j['title']),
        about: Bi.fromJson(j['about']),
        note: Bi.fromJson(j['note']),
        sections: [
          for (final s in j['sections'])
            LawSection(s['ref'], Bi.fromJson(s['title']), Bi.fromJson(s['body']), [for (final m in s['modules']) m as int])
        ],
      );
}

enum QType { mcq, trueFalse, matching, shortAnswer }

QType qTypeFrom(String s) => switch (s) {
      'mcq' => QType.mcq,
      'true_false' => QType.trueFalse,
      'matching' => QType.matching,
      _ => QType.shortAnswer,
    };

class MatchPair {
  final Bi left;
  final Bi right;
  MatchPair(this.left, this.right);
}

class Question {
  final String id;
  final QType type;
  final int module;
  final Bi question;
  final List<Bi> options; // mcq
  final dynamic answer; // int (mcq) or bool (true/false)
  final List<MatchPair> pairs; // matching
  final Bi? modelAnswer; // short answer
  final List<String> keywordsSw;
  final int minKeywords;
  final Bi? explanation;
  final String source;
  final String status; // status shipped in the bank: draft / approved / rejected
  final String? sign; // code of a road sign shown with the question, from signs.json

  Question({
    required this.id,
    required this.type,
    required this.module,
    required this.question,
    this.options = const [],
    this.answer,
    this.pairs = const [],
    this.modelAnswer,
    this.keywordsSw = const [],
    this.minKeywords = 1,
    this.explanation,
    this.source = '',
    this.status = 'draft',
    this.sign,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'],
        type: qTypeFrom(j['type']),
        module: j['module'],
        question: Bi.fromJson(j['question']),
        options: [for (final o in (j['options'] ?? [])) Bi.fromJson(o)],
        answer: j['answer'],
        pairs: [
          for (final p in (j['pairs'] ?? [])) MatchPair(Bi.fromJson(p['left']), Bi.fromJson(p['right']))
        ],
        modelAnswer: j['model_answer'] == null ? null : Bi.fromJson(j['model_answer']),
        keywordsSw: [for (final k in (j['keywords_sw'] ?? [])) '$k'],
        minKeywords: j['min_keywords'] ?? 1,
        explanation: j['explanation'] == null ? null : Bi.fromJson(j['explanation']),
        source: j['source'] ?? '',
        status: j['status'] ?? 'draft',
        sign: j['sign'],
      );

  /// Points this question is worth in a mock test (a matching set counts each pair).
  int get points => type == QType.matching ? pairs.length : 1;
}

class TestFormat {
  final int mcq, trueFalse, matchingItems, shortAnswer, minutes, passPercent;
  const TestFormat({
    this.mcq = 20,
    this.trueFalse = 10,
    this.matchingItems = 10,
    this.shortAnswer = 10,
    this.minutes = 120,
    this.passPercent = 70,
  });

  factory TestFormat.fromJson(Map<String, dynamic>? j) => j == null
      ? const TestFormat()
      : TestFormat(
          mcq: j['mcq'] ?? 20,
          trueFalse: j['true_false'] ?? 10,
          matchingItems: j['matching_items'] ?? 10,
          shortAnswer: j['short_answer'] ?? 10,
          minutes: j['minutes'] ?? 120,
          passPercent: j['pass_percent'] ?? 70,
        );

  int get total => mcq + trueFalse + matchingItems + shortAnswer;
}

enum SignGroup { regulatory, warning, guidance, roadworks }

SignGroup signGroupFrom(String s) =>
    SignGroup.values.firstWhere((g) => g.name == s, orElse: () => SignGroup.guidance);

/// An official road sign from assets/content/signs.json, with its picture from the guide.
class RoadSign {
  final String code;
  final String image;
  final SignGroup group;
  final Bi category;
  final Bi name;
  final Bi meaning;
  RoadSign(this.code, this.image, this.group, this.category, this.name, this.meaning);

  factory RoadSign.fromJson(Map<String, dynamic> j) => RoadSign(j['code'], j['image'], signGroupFrom(j['group']),
      Bi.fromJson(j['category']), Bi.fromJson(j['name']), Bi.fromJson(j['meaning']));
}

/// A lesson about signs, markings or signals from the traffic signing guide.
class SignLesson {
  final String id;
  final String ref;
  final List<int> modules;
  final Bi title;
  final Bi body;
  final List<String> signs;
  SignLesson(this.id, this.ref, this.modules, this.title, this.body, this.signs);

  factory SignLesson.fromJson(Map<String, dynamic> j) => SignLesson(
        j['id'],
        j['ref'] ?? '',
        [for (final m in (j['modules'] ?? [])) m as int],
        Bi.fromJson(j['title']),
        Bi.fromJson(j['body']),
        [for (final c in (j['signs'] ?? [])) '$c'],
      );
}

/// All bundled learning content. Loaded once at start-up; works offline.
class Content {
  final List<Module> modules;
  final Map<String, Chapter> chapters;
  final List<Question> questions;
  final List<Law> laws;
  final List<RoadSign> signs;
  final List<SignLesson> signLessons;
  final Bi signSource;
  final TestFormat format;
  final String bookSource;
  final String curriculumSource;

  Content({
    required this.modules,
    required this.chapters,
    required this.questions,
    this.laws = const [],
    this.signs = const [],
    this.signLessons = const [],
    this.signSource = const Bi('', ''),
    required this.format,
    required this.bookSource,
    required this.curriculumSource,
  });

  static Future<Content> load() async {
    final m = jsonDecode(await rootBundle.loadString('assets/content/modules.json'));
    final b = jsonDecode(await rootBundle.loadString('assets/content/book.json'));
    final q = jsonDecode(await rootBundle.loadString('assets/content/questions.json'));
    final l = jsonDecode(await rootBundle.loadString('assets/content/laws.json'));
    final sg = jsonDecode(await rootBundle.loadString('assets/content/signs.json'));
    return Content.fromJson(m, b, q, l, sg);
  }

  factory Content.fromJson(Map<String, dynamic> m, Map<String, dynamic> b, Map<String, dynamic> q,
      [Map<String, dynamic> l = const {}, Map<String, dynamic> sg = const {}]) {
    final chapters = <String, Chapter>{};
    for (final c in b['chapters']) {
      chapters['${c['id']}'] = Chapter('${c['id']}', c['title'], [
        for (final x in c['blocks'])
          x['h'] != null ? BookBlock(x['h'], true) : BookBlock(x['p'] ?? '', false)
      ]);
    }
    return Content(
      modules: [for (final x in m['modules']) Module.fromJson(x)],
      chapters: chapters,
      questions: [for (final x in q['questions']) Question.fromJson(x)],
      laws: [for (final x in (l['laws'] ?? [])) Law.fromJson(x)],
      signs: [for (final x in (sg['signs'] ?? [])) RoadSign.fromJson(x)],
      signLessons: [for (final x in (sg['lessons'] ?? [])) SignLesson.fromJson(x)],
      signSource: sg['source'] == null ? const Bi('', '') : Bi.fromJson(sg['source']),
      format: TestFormat.fromJson(q['test_format']),
      bookSource: b['source'] ?? '',
      curriculumSource: m['source'] ?? '',
    );
  }

  /// Law sections that support a module, in the order of the laws.
  List<(Law, int)> lawSectionsFor(int module) => [
        for (final l in laws)
          for (var i = 0; i < l.sections.length; i++)
            if (l.sections[i].modules.contains(module)) (l, i)
      ];

  /// Sign lessons that support a module.
  List<SignLesson> signLessonsFor(int module) => [for (final x in signLessons) if (x.modules.contains(module)) x];

  RoadSign? sign(String? code) {
    if (code == null) return null;
    for (final x in signs) {
      if (x.code == code) return x;
    }
    return null;
  }

  Module module(int id) => modules.firstWhere((m) => m.id == id, orElse: () => modules.first);
}
