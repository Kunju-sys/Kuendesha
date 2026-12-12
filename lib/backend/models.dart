enum Role { learner, instructor, schoolAdmin, reviewer }

Role roleFrom(String? s) => switch (s) {
      'instructor' => Role.instructor,
      'school_admin' => Role.schoolAdmin,
      'reviewer' => Role.reviewer,
      _ => Role.learner,
    };

String roleKey(Role r) => switch (r) {
      Role.learner => 'learner',
      Role.instructor => 'instructor',
      Role.schoolAdmin => 'school_admin',
      Role.reviewer => 'reviewer',
    };

class AppUser {
  final String id;
  final String name;
  final String phone;
  final Role role;
  final String? schoolId;
  final String? licenceNumber;
  final DateTime? licenceExpiry;

  AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.schoolId,
    this.licenceNumber,
    this.licenceExpiry,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: '${j['id']}',
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        role: roleFrom(j['role']),
        schoolId: j['school_id'],
        licenceNumber: j['licence_number'],
        licenceExpiry: j['licence_expiry'] == null ? null : DateTime.tryParse(j['licence_expiry']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'role': roleKey(role),
        'school_id': schoolId,
        'licence_number': licenceNumber,
        'licence_expiry': licenceExpiry?.toIso8601String().substring(0, 10),
      };

  AppUser copyWith({String? name, String? schoolId, String? licenceNumber, DateTime? licenceExpiry, Role? role}) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        phone: phone,
        role: role ?? this.role,
        schoolId: schoolId ?? this.schoolId,
        licenceNumber: licenceNumber ?? this.licenceNumber,
        licenceExpiry: licenceExpiry ?? this.licenceExpiry,
      );
}

class School {
  final String id;
  final String name;
  final String location;
  final int priceLesson; // TZS per lesson hour
  final int priceMock; // TZS per mock test session

  School({required this.id, required this.name, required this.location, this.priceLesson = 0, this.priceMock = 0});

  factory School.fromJson(Map<String, dynamic> j) => School(
        id: '${j['id']}',
        name: j['name'] ?? '',
        location: j['location'] ?? '',
        priceLesson: (j['price_lesson'] ?? 0) as int,
        priceMock: (j['price_mock'] ?? 0) as int,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'location': location, 'price_lesson': priceLesson, 'price_mock': priceMock};
}

/// A weekly block of time when an instructor takes bookings, split into 1-hour slots.
class WeeklySlot {
  final int weekday; // 1 = Monday
  final int startHour;
  final int endHour;
  WeeklySlot(this.weekday, this.startHour, this.endHour);

  factory WeeklySlot.fromJson(Map<String, dynamic> j) =>
      WeeklySlot(j['weekday'], j['start_hour'], j['end_hour']);
  Map<String, dynamic> toJson() => {'weekday': weekday, 'start_hour': startHour, 'end_hour': endHour};
}

enum BookingKind { lesson, mockTest }

enum BookingStatus { pending, accepted, declined, cancelled, done }

class Booking {
  final String id;
  final String learnerId;
  final String learnerName;
  final String learnerPhone;
  final String instructorId;
  final String instructorName;
  final String schoolId;
  final BookingKind kind;
  final DateTime start;
  final BookingStatus status;
  final String? note;

  Booking({
    required this.id,
    required this.learnerId,
    required this.learnerName,
    this.learnerPhone = '',
    required this.instructorId,
    required this.instructorName,
    required this.schoolId,
    required this.kind,
    required this.start,
    required this.status,
    this.note,
  });

  bool get active => status == BookingStatus.pending || status == BookingStatus.accepted;

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: '${j['id']}',
        learnerId: '${j['learner_id']}',
        learnerName: j['learner_name'] ?? '',
        learnerPhone: j['learner_phone'] ?? '',
        instructorId: '${j['instructor_id']}',
        instructorName: j['instructor_name'] ?? '',
        schoolId: '${j['school_id']}',
        kind: j['kind'] == 'mock_test' ? BookingKind.mockTest : BookingKind.lesson,
        start: DateTime.parse(j['start_at']).toLocal(),
        status: BookingStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => BookingStatus.pending),
        note: j['note'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'learner_id': learnerId,
        'learner_name': learnerName,
        'learner_phone': learnerPhone,
        'instructor_id': instructorId,
        'instructor_name': instructorName,
        'school_id': schoolId,
        'kind': kind == BookingKind.mockTest ? 'mock_test' : 'lesson',
        'start_at': start.toUtc().toIso8601String(),
        'status': status.name,
        'note': note,
      };

  Booking withStatus(BookingStatus s) => Booking.fromJson({...toJson(), 'status': s.name});
}

/// A practical driving lesson recorded by an instructor.
class PracticalSession {
  final String id;
  final String instructorId;
  final String learnerId;
  final DateTime date;
  final double hours;
  final int module; // 8 or 15
  final List<String> skills;
  final String note;

  PracticalSession({
    required this.id,
    required this.instructorId,
    required this.learnerId,
    required this.date,
    required this.hours,
    required this.module,
    required this.skills,
    this.note = '',
  });

  factory PracticalSession.fromJson(Map<String, dynamic> j) => PracticalSession(
        id: '${j['id']}',
        instructorId: '${j['instructor_id']}',
        learnerId: '${j['learner_id']}',
        date: DateTime.parse(j['date']),
        hours: (j['hours'] as num).toDouble(),
        module: j['module'] ?? 8,
        skills: [for (final s in (j['skills'] ?? [])) '$s'],
        note: j['note'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'instructor_id': instructorId,
        'learner_id': learnerId,
        'date': date.toIso8601String().substring(0, 10),
        'hours': hours,
        'module': module,
        'skills': skills,
        'note': note,
      };
}

/// A finished practice round or mock test.
class Attempt {
  final String id;
  final String learnerId;
  final String kind; // 'practice' | 'mock'
  final int? module;
  final int score;
  final int total;
  final bool passed;
  final DateTime at;
  final Map<String, int> wrongByModule;

  Attempt({
    required this.id,
    required this.learnerId,
    required this.kind,
    this.module,
    required this.score,
    required this.total,
    required this.passed,
    required this.at,
    this.wrongByModule = const {},
  });

  double get percent => total == 0 ? 0 : score * 100 / total;

  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(
        id: '${j['id']}',
        learnerId: '${j['learner_id']}',
        kind: j['kind'],
        module: j['module'],
        score: j['score'],
        total: j['total'],
        passed: j['passed'] == true,
        at: DateTime.parse(j['created_at']).toLocal(),
        wrongByModule: {
          for (final e in ((j['wrong_by_module'] ?? {}) as Map).entries) '${e.key}': (e.value as num).toInt()
        },
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'learner_id': learnerId,
        'kind': kind,
        'module': module,
        'score': score,
        'total': total,
        'passed': passed,
        'created_at': at.toUtc().toIso8601String(),
        'wrong_by_module': wrongByModule,
      };
}

class QuestionReview {
  final String questionId;
  final String status; // approved | rejected | draft
  final String note;
  QuestionReview(this.questionId, this.status, [this.note = '']);

  factory QuestionReview.fromJson(Map<String, dynamic> j) =>
      QuestionReview(j['question_id'], j['status'], j['note'] ?? '');
  Map<String, dynamic> toJson() => {'question_id': questionId, 'status': status, 'note': note};
}

/// Practical skills an instructor can tick when recording a lesson (modules 8 and 15).
const practicalSkills = <String, List<String>>{
  'moving_off': ['Kuondoka salama', 'Moving off safely'],
  'stopping': ['Kusimamisha gari', 'Stopping'],
  'gears': ['Kubadilisha gia', 'Changing gear'],
  'straight': ['Kuendesha mstari wa moja kwa moja', 'Driving in a straight line'],
  'corners': ['Kugeuza kona', 'Turning corners'],
  'lanes': ['Kubadilisha njia', 'Changing lanes'],
  'reversing': ['Kurudi nyuma', 'Reversing'],
  'parking': ['Kuegesha gari', 'Parking'],
  'junctions': ['Makutano', 'Junctions'],
  'town': ['Kuendesha mjini', 'Town driving'],
  'highway': ['Barabara kuu', 'Highway driving'],
  'overtaking': ['Kupita magari', 'Overtaking'],
  'roundabouts': ['Mizunguko', 'Roundabouts'],
};
