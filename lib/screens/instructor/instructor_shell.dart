import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/booking_tile.dart';
import '../../widgets/common.dart';
import '../root.dart';
import 'learners.dart';

class InstructorShell extends StatelessWidget {
  const InstructorShell({super.key});

  @override
  Widget build(BuildContext context) => RoleShell(
        title: context.tr('Mkufunzi', 'Instructor'),
        dests: [
          Dest(Icons.today, context.tr('Leo', 'Today'), const BookingsBoard(today: true)),
          Dest(Icons.inbox, context.tr('Maombi', 'Requests'), const BookingsBoard(today: false)),
          Dest(Icons.calendar_month, context.tr('Ratiba', 'Availability'), const AvailabilityPage()),
          Dest(Icons.groups, context.tr('Wanafunzi', 'Learners'), const LearnersPage()),
        ],
      );
}

/// Today's bookings, or pending requests to accept or decline.
class BookingsBoard extends StatefulWidget {
  final bool today;
  const BookingsBoard({super.key, required this.today});

  @override
  State<BookingsBoard> createState() => _BookingsBoardState();
}

class _BookingsBoardState extends State<BookingsBoard> {
  late Future<List<Booking>> f;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    final s = context.read<AppState>();
    f = s.backend.bookingsForInstructor(s.user!.id);
  }

  Future<void> set(Booking b, BookingStatus st) async {
    await context.read<AppState>().backend.setBookingStatus(b.id, st);
    setState(load);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(load),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          child: Loader(
            future: f,
            builder: (context, all) {
              final now = DateTime.now();
              final list = widget.today
                  ? all
                      .where((b) => dayOnly(b.start) == dayOnly(now) && b.status == BookingStatus.accepted)
                      .toList()
                  : all.where((b) => b.status == BookingStatus.pending && b.start.isAfter(now)).toList();
              final upcoming = widget.today
                  ? all.where((b) => b.status == BookingStatus.accepted && dayOnly(b.start).isAfter(dayOnly(now))).take(10).toList()
                  : <Booking>[];
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (widget.today) SectionTitle(fmtDate(now, context.lang)),
                if (list.isEmpty)
                  EmptyNote(
                    icon: widget.today ? Icons.free_breakfast : Icons.inbox,
                    text: widget.today
                        ? context.tr('Hakuna miadi iliyokubaliwa leo.', 'No accepted bookings today.')
                        : context.tr('Hakuna maombi mapya.', 'No new requests.'),
                  ),
                for (final b in list)
                  BookingTile(
                    b: b,
                    showLearner: true,
                    actions: widget.today
                        ? [
                            if (b.kind == BookingKind.lesson)
                              TextButton.icon(
                                icon: const Icon(Icons.edit_note),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RecordLessonPage(
                                      learner: AppUser(id: b.learnerId, name: b.learnerName, phone: b.learnerPhone, role: Role.learner),
                                      booking: b,
                                    ),
                                  ),
                                ).then((_) => setState(load)),
                                label: Text(context.tr('Rekodi somo', 'Record lesson')),
                              ),
                            TextButton(
                              onPressed: () => set(b, BookingStatus.done),
                              child: Text(context.tr('Imekamilika', 'Mark done')),
                            ),
                          ]
                        : [
                            TextButton(
                              style: TextButton.styleFrom(foregroundColor: kRed),
                              onPressed: () => set(b, BookingStatus.declined),
                              child: Text(context.tr('Kataa', 'Decline')),
                            ),
                            FilledButton(
                              key: Key('accept_${b.id}'),
                              onPressed: () => set(b, BookingStatus.accepted),
                              child: Text(context.tr('Kubali', 'Accept')),
                            ),
                          ],
                  ),
                if (upcoming.isNotEmpty) ...[
                  SectionTitle(context.tr('Siku zijazo', 'Coming up')),
                  for (final b in upcoming) BookingTile(b: b, showLearner: true),
                ],
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  /// weekday -> (start, end) or null when off
  final Map<int, RangeValues?> week = {};
  List<DateTime> blocked = [];
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    final id = s.user!.id;
    final slots = await s.backend.availability(id);
    final b = await s.backend.blockedDays(id);
    setState(() {
      for (var d = 1; d <= 7; d++) {
        final w = slots.where((x) => x.weekday == d);
        week[d] = w.isEmpty ? null : RangeValues(w.first.startHour.toDouble(), w.first.endHour.toDouble());
      }
      blocked = b..sort();
      loaded = true;
    });
  }

  Future<void> save() async {
    final s = context.read<AppState>();
    final id = s.user!.id;
    await s.backend.setAvailability(id, [
      for (final e in week.entries)
        if (e.value != null) WeeklySlot(e.key, e.value!.start.round(), e.value!.end.round())
    ]);
    await s.backend.setBlockedDays(id, blocked);
    if (mounted) toast(context, context.tr('Ratiba imehifadhiwa', 'Availability saved'));
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.tr('Saa unazopokea miadi kila wiki (kila somo ni saa 1).',
              'Hours you take bookings each week (each lesson is 1 hour).')),
          const SizedBox(height: 8),
          for (var d = 1; d <= 7; d++)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Column(children: [
                  Row(children: [
                    Expanded(child: Text(dayName(d, context.lang), style: const TextStyle(fontWeight: FontWeight.w600))),
                    if (week[d] != null)
                      Text('${week[d]!.start.round().toString().padLeft(2, '0')}:00 – ${week[d]!.end.round().toString().padLeft(2, '0')}:00'),
                    Switch(
                      value: week[d] != null,
                      onChanged: (v) => setState(() => week[d] = v ? const RangeValues(8, 16) : null),
                    ),
                  ]),
                  if (week[d] != null)
                    RangeSlider(
                      values: week[d]!,
                      min: 6,
                      max: 20,
                      divisions: 14,
                      onChanged: (v) => setState(() => week[d] = v.end - v.start < 1 ? week[d] : v),
                    ),
                ]),
              ),
            ),
          SectionTitle(
            context.tr('Siku za mapumziko', 'Days off'),
            trailing: TextButton.icon(
              icon: const Icon(Icons.add),
              label: Text(context.tr('Ongeza', 'Add')),
              onPressed: () async {
                final d = await showDatePicker(
                    context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 180)));
                if (d != null) setState(() => blocked = {...blocked, dayOnly(d)}.toList()..sort());
              },
            ),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in blocked)
              InputChip(label: Text(fmtDate(d, context.lang)), onDeleted: () => setState(() => blocked.remove(d))),
          ]),
          const SizedBox(height: 20),
          FilledButton(onPressed: save, child: Text(context.tr('Hifadhi ratiba', 'Save availability'))),
        ]),
      ),
    ]);
  }
}
