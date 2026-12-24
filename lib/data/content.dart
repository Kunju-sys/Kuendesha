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

/// All bundled learning content. Loaded once at start-up; works offline.
class Content {
  final List<Module> modules;
  final Map<String, Chapter> chapters;
  final List<Question> questions;
  final List<Law> laws;
  final TestFormat format;
  final String bookSource;
  final String curriculumSource;

  Content({
    required this.modules,
    required this.chapters,
    required this.questions,
    this.laws = const [],
    required this.format,
    required this.bookSource,
    required this.curriculumSource,
  });

  static Future<Content> load() async {
    final m = jsonDecode(await rootBundle.loadString('assets/content/modules.json'));
    final b = jsonDecode(await rootBundle.loadString('assets/content/book.json'));
    final q = jsonDecode(await rootBundle.loadString('assets/content/questions.json'));
    final l = jsonDecode(await rootBundle.loadString('assets/content/laws.json'));
    return Content.fromJson(m, b, q, l);
  }

  factory Content.fromJson(Map<String, dynamic> m, Map<String, dynamic> b, Map<String, dynamic> q,
      [Map<String, dynamic> l = const {}]) {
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

  Module module(int id) => modules.firstWhere((m) => m.id == id, orElse: () => modules.first);
}
