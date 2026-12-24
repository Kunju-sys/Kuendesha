import 'package:flutter_test/flutter_test.dart';
import 'package:kuendesha/backend/local_backend.dart';
import 'package:kuendesha/backend/models.dart';
import 'package:kuendesha/data/app_state.dart';
import 'package:kuendesha/data/content.dart';
import 'package:kuendesha/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> boot(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final content = await tester.runAsync(Content.load);
  final state = AppState(prefs: prefs, backend: LocalBackend(prefs), content: content!);
  await tester.runAsync(state.init);
  tester.view.physicalSize = const Size(1200, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(KuendeshaApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

void main() {
  testWidgets('learner picks language, signs in, reads a lesson and switches to English', (tester) async {
    final s = await boot(tester);
    expect(find.text('Kiswahili'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lang_sw')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('name_field')), 'Asha Mwanafunzi');
    await tester.enterText(find.byKey(const Key('phone_field')), '+255712345678');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign_in_btn')));
    await tester.pumpAndSettle();
    expect(s.user?.role, Role.learner);
    expect(find.text('Habari, Asha!'), findsOneWidget);

    await tester.tap(find.text('Moduli').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('module_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('topic_1_0')));
    await tester.pumpAndSettle();
    expect(find.text('Maana ya udereva'), findsOneWidget);
    expect(s.isRead(1, 0), isTrue);

    await tester.tap(find.text('EN').first);
    await tester.pumpAndSettle();
    expect(find.text('What driving is'), findsOneWidget);
  });

  testWidgets('learner opens a law from the library and from a module', (tester) async {
    final s = await boot(tester);
    s.setLang('en');
    s.setUser(await tester.runAsync(
        () => s.backend.signInLocal(name: 'Asha', phone: '+255712345678', role: Role.learner)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modules').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('laws_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('law_roads')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('section_roads_1')));
    await tester.pumpAndSettle();
    expect(find.text('Road furniture and speed limits'), findsOneWidget);
    await tester.tap(find.text('SW').first);
    await tester.pumpAndSettle();
    expect(find.text('Alama za barabarani na mwendo'), findsOneWidget);
    s.setLang('en');
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('module_13')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duties after an accident'));
    await tester.pumpAndSettle();
    expect(find.textContaining('within 12 hours'), findsOneWidget);
  });

  testWidgets('mock test stays closed while questions are not approved', (tester) async {
    final s = await boot(tester);
    for (final q in s.content.questions) {
      await tester.runAsync(() => s.setReview(q, 'draft'));
    }
    s.setLang('en');
    s.setUser(await tester.runAsync(
        () => s.backend.signInLocal(name: 'Asha', phone: '+255712345678', role: Role.learner)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tests').last);
    await tester.pumpAndSettle();
    final start = find.byKey(const Key('start_mock'));
    expect(tester.widget<ButtonStyleButton>(start).onPressed, isNull);

    // A reviewer approves every question, then the learner can start the test.
    for (final q in s.content.questions) {
      await tester.runAsync(() => s.setReview(q, 'approved'));
    }
    await tester.pumpAndSettle();
    expect(s.approvedCount, s.content.questions.length);
    await tester.tap(start);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byKey(const Key('timer')), findsOneWidget);
    expect(find.text('Answered 0/50'), findsOneWidget);
  });

  testWidgets('learner browses official road signs and reads a sign lesson', (tester) async {
    final s = await boot(tester);
    s.setLang('en');
    s.setUser(await tester.runAsync(
        () => s.backend.signInLocal(name: 'Asha', phone: '+255712345678', role: Role.learner)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signs').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign_R1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sign_group_warning')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign_W308')), findsOneWidget);
    expect(find.byKey(const Key('sign_R1')), findsNothing);
    await tester.tap(find.byKey(const Key('sign_lessons_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign_lesson_shapes')));
    await tester.pumpAndSettle();
    expect(find.text('Sign shapes and colours'), findsOneWidget);
  });

  testWidgets('learner books a lesson and the instructor sees the request', (tester) async {
    final s = await boot(tester);
    s.setLang('en');
    final learner = await tester.runAsync(
        () => s.backend.signInLocal(name: 'Asha', phone: '+255712345678', role: Role.learner));
    final slots = await tester.runAsync(() => s.backend.freeSlots('inst1', DateTime.now()));
    expect(slots, isNotEmpty);
    await tester.runAsync(() => s.backend.createBooking(Booking(
          id: '',
          learnerId: learner!.id,
          learnerName: learner.name,
          instructorId: 'inst1',
          instructorName: 'Mkufunzi Juma',
          schoolId: 'school1',
          kind: BookingKind.lesson,
          start: slots!.first,
          status: BookingStatus.pending,
        )));
    // The same slot can't be booked twice.
    final after = await tester.runAsync(() => s.backend.freeSlots('inst1', DateTime.now()));
    expect(after!.contains(slots!.first), isFalse);

    final inst = await tester.runAsync(
        () => s.backend.signInLocal(name: 'Mkufunzi Juma', phone: '+255700000001', role: Role.instructor));
    expect(inst!.id, 'inst1');
    s.setUser(inst);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Requests').last);
    await tester.pumpAndSettle();
    expect(find.text('Asha  '), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    final list = await tester.runAsync(() => s.backend.bookingsForInstructor('inst1'));
    expect(list!.single.status, BookingStatus.accepted);
  });
}
