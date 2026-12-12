import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';
import 'models.dart';

/// Uses the hosted Supabase database (see supabase/migrations). Accounts sign in
/// with a phone number and SMS code.
class SupabaseBackend extends Backend {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  bool get isRemote => true;

  String get _uid => _db.auth.currentUser!.id;

  Future<AppUser?> _profile() async {
    final u = _db.auth.currentUser;
    if (u == null) return null;
    final row = await _db.from('profiles').select().eq('id', u.id).maybeSingle();
    return row == null ? null : AppUser.fromJson(row);
  }

  @override
  Future<AppUser?> restoreSession() => _profile();

  @override
  Future<AppUser> signInLocal({required String name, required String phone, required Role role, String? schoolId}) =>
      throw UnsupportedError('Use SMS sign-in when online');

  @override
  Future<void> sendOtp(String phone) => _db.auth.signInWithOtp(phone: phone);

  @override
  Future<AppUser> verifyOtp({required String phone, required String code, String? name}) async {
    await _db.auth.verifyOTP(phone: phone, token: code, type: OtpType.sms);
    var p = await _profile();
    if (p != null && (p.name.isEmpty) && name != null && name.isNotEmpty) {
      p = await updateProfile(p.copyWith(name: name));
    }
    if (p == null) throw StateError('profile_missing');
    return p;
  }

  @override
  Future<void> signOut() => _db.auth.signOut();

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    final row = await _db
        .from('profiles')
        .update({
          'name': user.name,
          'licence_number': user.licenceNumber,
          'licence_expiry': user.licenceExpiry?.toIso8601String().substring(0, 10),
          if (user.role == Role.learner) 'school_id': user.schoolId,
        })
        .eq('id', user.id)
        .select()
        .single();
    return AppUser.fromJson(row);
  }

  @override
  Future<List<School>> schools() async =>
      [for (final r in await _db.from('schools').select().order('name')) School.fromJson(r)];

  @override
  Future<School> saveSchool(School s) async {
    final data = s.toJson()..remove('id');
    final row = s.id.isEmpty
        ? await _db.from('schools').insert(data).select().single()
        : await _db.from('schools').update(data).eq('id', s.id).select().single();
    return School.fromJson(row);
  }

  @override
  Future<List<AppUser>> instructors({String? schoolId}) async {
    var q = _db.from('profiles').select().eq('role', 'instructor');
    if (schoolId != null) q = q.eq('school_id', schoolId);
    return [for (final r in await q.order('name')) AppUser.fromJson(r)];
  }

  @override
  Future<void> addInstructor({required String schoolId, required String name, required String phone}) =>
      _db.rpc('invite_instructor', params: {'p_school': schoolId, 'p_name': name, 'p_phone': phone});

  @override
  Future<void> removeInstructor(String instructorId) =>
      _db.rpc('remove_instructor', params: {'p_instructor': instructorId});

  @override
  Future<List<WeeklySlot>> availability(String instructorId) async => [
        for (final r in await _db.from('availability').select().eq('instructor_id', instructorId))
          WeeklySlot.fromJson(r)
      ];

  @override
  Future<void> setAvailability(String instructorId, List<WeeklySlot> slots) async {
    await _db.from('availability').delete().eq('instructor_id', instructorId);
    if (slots.isEmpty) return;
    await _db.from('availability').insert([
      for (final s in slots) {...s.toJson(), 'instructor_id': instructorId}
    ]);
  }

  @override
  Future<List<DateTime>> blockedDays(String instructorId) async => [
        for (final r in await _db.from('blocked_days').select('day').eq('instructor_id', instructorId))
          DateTime.parse(r['day'])
      ];

  @override
  Future<void> setBlockedDays(String instructorId, List<DateTime> days) async {
    await _db.from('blocked_days').delete().eq('instructor_id', instructorId);
    if (days.isEmpty) return;
    await _db.from('blocked_days').insert([
      for (final d in days) {'instructor_id': instructorId, 'day': d.toIso8601String().substring(0, 10)}
    ]);
  }

  Future<List<Booking>> _bookings(String col, String val) async => [
        for (final r in await _db.from('bookings').select().eq(col, val).order('start_at')) Booking.fromJson(r)
      ];

  @override
  Future<List<Booking>> bookingsForLearner(String learnerId) => _bookings('learner_id', learnerId);

  @override
  Future<List<Booking>> bookingsForInstructor(String instructorId) => _bookings('instructor_id', instructorId);

  @override
  Future<List<Booking>> bookingsForSchool(String schoolId) => _bookings('school_id', schoolId);

  /// Busy times come from a database function so learners don't see other learners' bookings.
  @override
  Future<List<DateTime>> freeSlots(String instructorId, DateTime from, {int days = 14}) async {
    final weekly = await availability(instructorId);
    final blocked = (await blockedDays(instructorId)).map((d) => DateTime(d.year, d.month, d.day)).toSet();
    final busy = <DateTime>{
      for (final r in await _db.rpc('busy_times', params: {'p_instructor': instructorId}) as List)
        DateTime.parse(r is Map ? '${r.values.first}' : '$r').toLocal()
    };
    final out = <DateTime>[];
    final start = DateTime(from.year, from.month, from.day);
    for (var i = 0; i < days; i++) {
      final day = start.add(Duration(days: i));
      if (blocked.contains(day)) continue;
      for (final w in weekly.where((w) => w.weekday == day.weekday)) {
        for (var h = w.startHour; h < w.endHour; h++) {
          final t = DateTime(day.year, day.month, day.day, h);
          if (t.isAfter(from) && !busy.contains(t)) out.add(t);
        }
      }
    }
    return out..sort();
  }

  @override
  Future<Booking> createBooking(Booking b) async {
    final data = b.toJson()
      ..remove('id')
      ..['learner_id'] = _uid;
    try {
      return Booking.fromJson(await _db.from('bookings').insert(data).select().single());
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw StateError('slot_taken');
      rethrow;
    }
  }

  @override
  Future<void> setBookingStatus(String bookingId, BookingStatus status) =>
      _db.from('bookings').update({'status': status.name}).eq('id', bookingId);

  @override
  Future<void> rescheduleBooking(String bookingId, DateTime start) => _db
      .from('bookings')
      .update({'start_at': start.toUtc().toIso8601String(), 'status': 'pending'}).eq('id', bookingId);

  @override
  Future<void> recordSession(PracticalSession s) =>
      _db.from('practical_sessions').insert(s.toJson()..remove('id'));

  @override
  Future<List<PracticalSession>> sessionsForLearner(String learnerId) async => [
        for (final r in await _db.from('practical_sessions').select().eq('learner_id', learnerId).order('date'))
          PracticalSession.fromJson(r)
      ];

  @override
  Future<void> saveAttempt(Attempt a) => _db.from('attempts').upsert(a.toJson());

  @override
  Future<List<Attempt>> attemptsForLearner(String learnerId) async => [
        for (final r in await _db
            .from('attempts')
            .select()
            .eq('learner_id', learnerId)
            .order('created_at', ascending: false))
          Attempt.fromJson(r)
      ];

  @override
  Future<Map<String, QuestionReview>> reviews() async => {
        for (final r in await _db.from('question_reviews').select())
          r['question_id'] as String: QuestionReview.fromJson(r)
      };

  @override
  Future<void> setReview(QuestionReview r) =>
      _db.from('question_reviews').upsert({...r.toJson(), 'reviewer_id': _uid, 'updated_at': DateTime.now().toUtc().toIso8601String()});
}
