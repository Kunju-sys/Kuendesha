import 'models.dart';

/// Everything that needs accounts or is shared between people (bookings, schools, results).
/// [LocalBackend] keeps it all on this device (demo / single school PC);
/// [SupabaseBackend] uses the hosted database.
abstract class Backend {
  /// True when data is shared through a server.
  bool get isRemote;

  /// Whether sign-in uses SMS codes (remote) or a simple form (on-device).
  bool get usesOtp => isRemote;

  Future<AppUser?> restoreSession();

  /// On-device sign-in: no password, picks or creates a local user.
  Future<AppUser> signInLocal({required String name, required String phone, required Role role, String? schoolId});

  Future<void> sendOtp(String phone);
  Future<AppUser> verifyOtp({required String phone, required String code, String? name});

  Future<void> signOut();
  Future<AppUser> updateProfile(AppUser user);

  // Schools and instructors
  Future<List<School>> schools();
  Future<School> saveSchool(School s);
  Future<List<AppUser>> instructors({String? schoolId});

  /// Adds an instructor to a school. On-device it creates the account; online it
  /// stores an invite that is applied when that phone number signs in.
  Future<void> addInstructor({required String schoolId, required String name, required String phone});
  Future<void> removeInstructor(String instructorId);

  // Availability
  Future<List<WeeklySlot>> availability(String instructorId);
  Future<void> setAvailability(String instructorId, List<WeeklySlot> slots);
  Future<List<DateTime>> blockedDays(String instructorId);
  Future<void> setBlockedDays(String instructorId, List<DateTime> days);

  // Bookings
  Future<List<Booking>> bookingsForLearner(String learnerId);
  Future<List<Booking>> bookingsForInstructor(String instructorId);
  Future<List<Booking>> bookingsForSchool(String schoolId);
  Future<Booking> createBooking(Booking b);
  Future<void> setBookingStatus(String bookingId, BookingStatus status);
  Future<void> rescheduleBooking(String bookingId, DateTime start);

  // Practical lessons
  Future<void> recordSession(PracticalSession s);
  Future<List<PracticalSession>> sessionsForLearner(String learnerId);

  // Results
  Future<void> saveAttempt(Attempt a);
  Future<List<Attempt>> attemptsForLearner(String learnerId);

  // Question review
  Future<Map<String, QuestionReview>> reviews();
  Future<void> setReview(QuestionReview r);

  /// Free 1-hour start times for an instructor between [from] and [from]+[days].
  Future<List<DateTime>> freeSlots(String instructorId, DateTime from, {int days = 14}) async {
    final weekly = await availability(instructorId);
    final blocked = (await blockedDays(instructorId)).map((d) => DateTime(d.year, d.month, d.day)).toSet();
    final taken = (await bookingsForInstructor(instructorId))
        .where((b) => b.active)
        .map((b) => b.start)
        .toSet();
    final out = <DateTime>[];
    final start = DateTime(from.year, from.month, from.day);
    for (var i = 0; i < days; i++) {
      final day = start.add(Duration(days: i));
      if (blocked.contains(day)) continue;
      for (final w in weekly.where((w) => w.weekday == day.weekday)) {
        for (var h = w.startHour; h < w.endHour; h++) {
          final t = DateTime(day.year, day.month, day.day, h);
          if (t.isAfter(from) && !taken.contains(t)) out.add(t);
        }
      }
    }
    out.sort();
    return out;
  }

  /// Learners who have booked with this instructor.
  Future<List<AppUser>> learnersForInstructor(String instructorId) async {
    final seen = <String, AppUser>{};
    for (final b in await bookingsForInstructor(instructorId)) {
      seen[b.learnerId] = AppUser(id: b.learnerId, name: b.learnerName, phone: b.learnerPhone, role: Role.learner);
    }
    return seen.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }
}
