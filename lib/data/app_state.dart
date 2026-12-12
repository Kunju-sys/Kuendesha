import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backend/backend.dart';
import '../backend/models.dart';
import 'content.dart';

/// App-wide state: language, signed-in user, lesson progress, local results and
/// which questions are approved.
class AppState extends ChangeNotifier {
  final SharedPreferences prefs;
  final Backend backend;
  final Content content;

  AppState({required this.prefs, required this.backend, required this.content}) {
    lang = prefs.getString('lang') ?? 'sw';
    langChosen = prefs.getString('lang') != null;
    previewDrafts = prefs.getBool('preview_drafts') ?? false;
    _readTopics = {...(prefs.getStringList('read_topics') ?? const [])};
    _attempts = [
      for (final a in (jsonDecode(prefs.getString('attempts') ?? '[]') as List)) Attempt.fromJson(a)
    ];
  }

  late String lang;
  late bool langChosen;
  AppUser? user;
  bool ready = false;

  /// Reviewers may preview draft questions in tests. Learners never see drafts.
  late bool previewDrafts;
  Map<String, QuestionReview> reviews = {};
  late Set<String> _readTopics;
  late List<Attempt> _attempts;

  Future<void> init() async {
    try {
      user = await backend.restoreSession();
    } catch (_) {
      user = null;
    }
    await refreshReviews();
    ready = true;
    notifyListeners();
  }

  void setLang(String l) {
    lang = l;
    langChosen = true;
    prefs.setString('lang', l);
    notifyListeners();
  }

  void setUser(AppUser? u) {
    user = u;
    notifyListeners();
  }

  Future<void> signOut() async {
    await backend.signOut();
    user = null;
    notifyListeners();
  }

  void setPreviewDrafts(bool v) {
    previewDrafts = v;
    prefs.setBool('preview_drafts', v);
    notifyListeners();
  }

  // ---- Questions ----
  Future<void> refreshReviews() async {
    try {
      reviews = await backend.reviews();
      await prefs.setString('reviews_cache', jsonEncode({for (final r in reviews.values) r.questionId: r.toJson()}));
    } catch (_) {
      final raw = prefs.getString('reviews_cache');
      if (raw != null) {
        reviews = {
          for (final e in (jsonDecode(raw) as Map).entries)
            '${e.key}': QuestionReview.fromJson(Map<String, dynamic>.from(e.value))
        };
      }
    }
    notifyListeners();
  }

  /// Current status: a review decision overrides the status shipped in the bank.
  String statusOf(Question q) => reviews[q.id]?.status ?? q.status;

  bool get canPreviewDrafts => user?.role == Role.reviewer || user?.role == Role.schoolAdmin;

  /// Questions learners may see: approved only (reviewers can preview drafts).
  List<Question> get usableQuestions {
    final drafts = previewDrafts && canPreviewDrafts;
    return content.questions.where((q) {
      final s = statusOf(q);
      return s == 'approved' || (drafts && s == 'draft');
    }).toList();
  }

  int get approvedCount => content.questions.where((q) => statusOf(q) == 'approved').length;

  Future<void> setReview(Question q, String status, [String note = '']) async {
    final r = QuestionReview(q.id, status, note);
    await backend.setReview(r);
    reviews = {...reviews, q.id: r};
    notifyListeners();
  }

  // ---- Lesson progress ----
  String _topicKey(int module, int topic) => '$module:$topic';
  bool isRead(int module, int topic) => _readTopics.contains(_topicKey(module, topic));

  void markRead(int module, int topic) {
    if (_readTopics.add(_topicKey(module, topic))) {
      prefs.setStringList('read_topics', _readTopics.toList());
      notifyListeners();
    }
  }

  double moduleProgress(Module m) {
    if (m.topics.isEmpty) return 0;
    var n = 0;
    for (var i = 0; i < m.topics.length; i++) {
      if (isRead(m.id, i)) n++;
    }
    return n / m.topics.length;
  }

  double get overallProgress {
    final total = content.modules.fold<int>(0, (a, m) => a + m.topics.length);
    return total == 0 ? 0 : _readTopics.length / total;
  }

  /// First module with unread topics.
  Module get nextModule => content.modules.firstWhere((m) => moduleProgress(m) < 1, orElse: () => content.modules.last);

  // ---- Results ----
  List<Attempt> get attempts => List.unmodifiable(_attempts.reversed);

  Future<void> addAttempt(Attempt a) async {
    _attempts.add(a);
    await prefs.setString('attempts', jsonEncode([for (final x in _attempts) x.toJson()]));
    notifyListeners();
    try {
      await backend.saveAttempt(a);
    } catch (_) {
      // Offline: results stay on the device.
    }
  }

  /// Modules with the most wrong answers across recent attempts.
  List<int> weakModules({int take = 3}) {
    final count = <int, int>{};
    for (final a in _attempts.reversed.take(10)) {
      for (final e in a.wrongByModule.entries) {
        count[int.parse(e.key)] = (count[int.parse(e.key)] ?? 0) + e.value;
      }
    }
    final keys = count.keys.toList()..sort((a, b) => count[b]!.compareTo(count[a]!));
    return keys.take(take).toList();
  }
}
