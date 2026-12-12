import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'models.dart';

/// Keeps accounts, schools and bookings on this device. Used when no server is
/// configured, so the whole app can be tried offline (switch between learner,
/// instructor and admin by signing out and in).
class LocalBackend extends Backend {
  final SharedPreferences prefs;
  LocalBackend(this.prefs) {
    _seed();
  }

  @override
  bool get isRemote => false;

  static const _k = 'local_db_v1';
  final _rnd = Random();

  Map<String, dynamic> get _db {
    final raw = prefs.getString(_k);
    return raw == null ? <String, dynamic>{} : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> _save(Map<String, dynamic> db) => prefs.setString(_k, jsonEncode(db));

  List<Map<String, dynamic>> _list(Map<String, dynamic> db, String table) =>
      ((db[table] ?? []) as List).cast<Map<String, dynamic>>();

  String _id() => '${DateTime.now().microsecondsSinceEpoch}${_rnd.nextInt(9999)}';

  void _seed() {
    if (prefs.getString(_k) != null) return;
    final db = <String, dynamic>{
      'schools': [
        School(id: 'school1', name: 'Shule ya Udereva ya Mfano', location: 'Dar es Salaam', priceLesson: 25000, priceMock: 15000)
            .toJson()
      ],
      'users': [
        AppUser(id: 'inst1', name: 'Mkufunzi Juma', phone: '+255700000001', role: Role.instructor, schoolId: 'school1')
            .toJson(),
        AppUser(id: 'inst2', name: 'Mkufunzi Neema', phone: '+255700000002', role: Role.instructor, schoolId: 'school1')
            .toJson(),
      ],
      'availability': {
        'inst1': [for (var d = 1; d <= 6; d++) WeeklySlot(d, 8, 16).toJson()],
        'inst2': [for (var d = 1; d <= 5; d++) WeeklySlot(d, 9, 17).toJson()],
      },
      'blocked': <String, dynamic>{},
      'bookings': [],
      'sessions': [],
      'attempts': [],
      'reviews': <String, dynamic>{},
    };
    prefs.setString(_k, jsonEncode(db));
  }

  // ---- Accounts ----
  @override
  Future<AppUser?> restoreSession() async {
    final id = prefs.getString('local_session');
    if (id == null) return null;
    final u = _list(_db, 'users').where((u) => u['id'] == id);
    return u.isEmpty ? null : AppUser.fromJson(u.first);
  }

  @override
  Future<AppUser> signInLocal({required String name, required String phone, required Role role, String? schoolId}) async {
    final db = _db;
    final users = _list(db, 'users');
    final norm = phone.replaceAll(RegExp(r'\s'), '');
    final i = users.indexWhere((u) => u['phone'] == norm && u['role'] == roleKey(role));
    AppUser user;
    if (i >= 0) {
      user = AppUser.fromJson(users[i]);
    } else {
      user = AppUser(id: _id(), name: name, phone: norm, role: role, schoolId: schoolId ?? 'school1');
      users.add(user.toJson());
      db['users'] = users;
      await _save(db);
    }
    await prefs.setString('local_session', user.id);
    return user;
  }

  @override
  Future<void> sendOtp(String phone) async => throw UnsupportedError('On-device mode has no SMS sign-in');

  @override
  Future<AppUser> verifyOtp({required String phone, required String code, String? name}) async =>
      throw UnsupportedError('On-device mode has no SMS sign-in');

  @override
  Future<void> signOut() async => prefs.remove('local_session');

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    final db = _db;
    final users = _list(db, 'users');
    final i = users.indexWhere((u) => u['id'] == user.id);
    if (i >= 0) users[i] = user.toJson();
    db['users'] = users;
    await _save(db);
    return user;
  }

  // ---- Schools ----
  @override
  Future<List<School>> schools() async => [for (final s in _list(_db, 'schools')) School.fromJson(s)];

  @override
  Future<School> saveSchool(School s) async {
    final db = _db;
    final list = _list(db, 'schools');
    final saved = s.id.isEmpty
        ? School(id: _id(), name: s.name, location: s.location, priceLesson: s.priceLesson, priceMock: s.priceMock)
        : s;
    final i = list.indexWhere((x) => x['id'] == saved.id);
    if (i >= 0) {
      list[i] = saved.toJson();
    } else {
      list.add(saved.toJson());
    }
    db['schools'] = list;
    await _save(db);
    return saved;
  }

  @override
  Future<List<AppUser>> instructors({String? schoolId}) async => [
        for (final u in _list(_db, 'users'))
          if (u['role'] == 'instructor' && (schoolId == null || u['school_id'] == schoolId)) AppUser.fromJson(u)
      ];

  @override
  Future<void> addInstructor({required String schoolId, required String name, required String phone}) async {
    final db = _db;
    final users = _list(db, 'users');
    final id = _id();
    users.add(AppUser(id: id, name: name, phone: phone.replaceAll(' ', ''), role: Role.instructor, schoolId: schoolId)
        .toJson());
    db['users'] = users;
    (db['availability'] as Map)[id] = [for (var d = 1; d <= 5; d++) WeeklySlot(d, 8, 16).toJson()];
    await _save(db);
  }

  @override
  Future<void> removeInstructor(String instructorId) async {
    final db = _db;
    db['users'] = _list(db, 'users').where((u) => u['id'] != instructorId).toList();
    await _save(db);
  }

  // ---- Availability ----
  @override
  Future<List<WeeklySlot>> availability(String instructorId) async =>
      [for (final s in ((_db['availability'] as Map?)?[instructorId] ?? [])) WeeklySlot.fromJson(s)];

  @override
  Future<void> setAvailability(String instructorId, List<WeeklySlot> slots) async {
    final db = _db;
    (db['availability'] ??= <String, dynamic>{})[instructorId] = [for (final s in slots) s.toJson()];
    await _save(db);
  }

  @override
  Future<List<DateTime>> blockedDays(String instructorId) async =>
      [for (final d in ((_db['blocked'] as Map?)?[instructorId] ?? [])) DateTime.parse(d)];

  @override
  Future<void> setBlockedDays(String instructorId, List<DateTime> days) async {
    final db = _db;
    (db['blocked'] ??= <String, dynamic>{})[instructorId] = [
      for (final d in days) d.toIso8601String().substring(0, 10)
    ];
    await _save(db);
  }

  // ---- Bookings ----
  List<Booking> get _bookings => [for (final b in _list(_db, 'bookings')) Booking.fromJson(b)]
    ..sort((a, b) => a.start.compareTo(b.start));

  @override
  Future<List<Booking>> bookingsForLearner(String learnerId) async =>
      _bookings.where((b) => b.learnerId == learnerId).toList();

  @override
  Future<List<Booking>> bookingsForInstructor(String instructorId) async =>
      _bookings.where((b) => b.instructorId == instructorId).toList();

  @override
  Future<List<Booking>> bookingsForSchool(String schoolId) async =>
      _bookings.where((b) => b.schoolId == schoolId).toList();

  @override
  Future<Booking> createBooking(Booking b) async {
    final db = _db;
    final clash = _bookings.any((x) => x.instructorId == b.instructorId && x.start == b.start && x.active);
    if (clash) throw StateError('slot_taken');
    final saved = Booking.fromJson({...b.toJson(), 'id': _id()});
    db['bookings'] = [..._list(db, 'bookings'), saved.toJson()];
    await _save(db);
    return saved;
  }

  Future<void> _updateBooking(String id, Map<String, dynamic> patch) async {
    final db = _db;
    final list = _list(db, 'bookings');
    final i = list.indexWhere((b) => b['id'] == id);
    if (i >= 0) list[i] = {...list[i], ...patch};
    db['bookings'] = list;
    await _save(db);
  }

  @override
  Future<void> setBookingStatus(String bookingId, BookingStatus status) =>
      _updateBooking(bookingId, {'status': status.name});

  @override
  Future<void> rescheduleBooking(String bookingId, DateTime start) =>
      _updateBooking(bookingId, {'start_at': start.toUtc().toIso8601String(), 'status': BookingStatus.pending.name});

  // ---- Practical sessions ----
  @override
  Future<void> recordSession(PracticalSession s) async {
    final db = _db;
    db['sessions'] = [..._list(db, 'sessions'), PracticalSession.fromJson({...s.toJson(), 'id': _id()}).toJson()];
    await _save(db);
  }

  @override
  Future<List<PracticalSession>> sessionsForLearner(String learnerId) async => [
        for (final s in _list(_db, 'sessions'))
          if (s['learner_id'] == learnerId) PracticalSession.fromJson(s)
      ];

  // ---- Attempts ----
  @override
  Future<void> saveAttempt(Attempt a) async {
    final db = _db;
    db['attempts'] = [..._list(db, 'attempts'), a.toJson()];
    await _save(db);
  }

  @override
  Future<List<Attempt>> attemptsForLearner(String learnerId) async => [
        for (final a in _list(_db, 'attempts'))
          if (a['learner_id'] == learnerId) Attempt.fromJson(a)
      ]..sort((a, b) => b.at.compareTo(a.at));

  // ---- Reviews ----
  @override
  Future<Map<String, QuestionReview>> reviews() async => {
        for (final e in ((_db['reviews'] ?? {}) as Map).entries)
          '${e.key}': QuestionReview.fromJson(Map<String, dynamic>.from(e.value))
      };

  @override
  Future<void> setReview(QuestionReview r) async {
    final db = _db;
    (db['reviews'] ??= <String, dynamic>{})[r.questionId] = r.toJson();
    await _save(db);
  }
}
