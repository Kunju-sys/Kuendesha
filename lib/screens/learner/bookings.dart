import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/booking_tile.dart';
import '../../widgets/common.dart';

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  late Future<List<Booking>> f;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    final s = context.read<AppState>();
    f = s.backend.bookingsForLearner(s.user!.id);
  }

  Future<void> refresh() async => setState(load);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_booking'),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Weka miadi', 'Book')),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const NewBookingPage()));
          refresh();
        },
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
          Body(
            child: Loader(
              future: f,
              builder: (context, list) {
                final now = DateTime.now();
                final up = list.where((b) => b.start.isAfter(now) && b.active).toList();
                final past = list.where((b) => !(b.start.isAfter(now) && b.active)).toList().reversed.toList();
                if (list.isEmpty) {
                  return EmptyNote(
                    icon: Icons.event,
                    text: context.tr('Huna miadi. Bonyeza "Weka miadi" kuchagua mkufunzi na muda.',
                        'No bookings. Tap "Book" to choose an instructor and a time.'),
                  );
                }
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SectionTitle(context.tr('Ijayo', 'Upcoming')),
                  if (up.isEmpty) Text(context.tr('Hakuna', 'None')),
                  for (final b in up)
                    BookingTile(b: b, actions: [
                      TextButton(
                        onPressed: () async {
                          final t = await pickSlot(context, b.instructorId);
                          if (t == null) return;
                          await s.backend.rescheduleBooking(b.id, t);
                          refresh();
                        },
                        child: Text(context.tr('Badilisha muda', 'Reschedule')),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: kRed),
                        onPressed: () async {
                          await s.backend.setBookingStatus(b.id, BookingStatus.cancelled);
                          refresh();
                        },
                        child: Text(context.tr('Ghairi', 'Cancel')),
                      ),
                    ]),
                  if (past.isNotEmpty) ...[
                    SectionTitle(context.tr('Zilizopita na zilizoghairiwa', 'Past and cancelled')),
                    for (final b in past) BookingTile(b: b),
                  ],
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// Shows an instructor's free slots for the next 2 weeks and returns the chosen one.
Future<DateTime?> pickSlot(BuildContext context, String instructorId) => showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .75,
        child: SlotPicker(instructorId: instructorId, onPick: (t) => Navigator.pop(c, t)),
      ),
    );

class SlotPicker extends StatefulWidget {
  final String instructorId;
  final ValueChanged<DateTime> onPick;
  const SlotPicker({super.key, required this.instructorId, required this.onPick});

  @override
  State<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends State<SlotPicker> {
  late final Future<List<DateTime>> f =
      context.read<AppState>().backend.freeSlots(widget.instructorId, DateTime.now());
  DateTime? day;

  @override
  Widget build(BuildContext context) => Loader(
        future: f,
        builder: (context, slots) {
          if (slots.isEmpty) {
            return EmptyNote(
                icon: Icons.event_busy,
                text: context.tr('Hakuna muda wazi wiki mbili zijazo.', 'No free times in the next two weeks.'));
          }
          final days = <DateTime>{for (final t in slots) dayOnly(t)}.toList()..sort();
          day ??= days.first;
          final times = slots.where((t) => dayOnly(t) == day).toList();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(context.tr('Chagua siku', 'Choose a day'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                height: 64,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final d in days)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: d == day,
                        onSelected: (_) => setState(() => day = d),
                        label: Text('${shortDay(d.weekday, context.lang)}\n${d.day}/${d.month}', textAlign: TextAlign.center),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 16),
              Text(context.tr('Chagua muda', 'Choose a time'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final t in times)
                      ActionChip(
                        key: Key('slot_${t.hour}'),
                        avatar: const Icon(Icons.schedule, size: 18, color: kGreen),
                        label: Text(fmtTime(t)),
                        onPressed: () => widget.onPick(t),
                      ),
                  ]),
                ),
              ),
            ]),
          );
        },
      );
}

class NewBookingPage extends StatefulWidget {
  const NewBookingPage({super.key});

  @override
  State<NewBookingPage> createState() => _NewBookingPageState();
}

class _NewBookingPageState extends State<NewBookingPage> {
  School? school;
  AppUser? instructor;
  BookingKind kind = BookingKind.lesson;
  DateTime? time;
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Weka miadi', 'New booking')), actions: const [LangSwitch()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          maxWidth: 640,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle(context.tr('1. Aina', '1. Type')),
            SegmentedButton<BookingKind>(
              segments: [
                ButtonSegment(value: BookingKind.lesson, label: Text(context.tr('Somo', 'Lesson')), icon: const Icon(Icons.directions_car)),
                ButtonSegment(value: BookingKind.mockTest, label: Text(context.tr('Mtihani wa majaribio', 'Mock test')), icon: const Icon(Icons.quiz)),
              ],
              selected: {kind},
              onSelectionChanged: (v) => setState(() => kind = v.first),
            ),
            SectionTitle(context.tr('2. Shule ya udereva', '2. Driving school')),
            Loader(
              future: s.backend.schools(),
              builder: (context, list) => Column(children: [
                for (final sc in list)
                  Card(
                    color: school?.id == sc.id ? const Color(0xFFE8F0EA) : null,
                    child: ListTile(
                      key: Key('school_${sc.id}'),
                      leading: const Icon(Icons.school, color: kGreen),
                      title: Text(sc.name),
                      subtitle: Text('${sc.location} • ${context.tr('Somo', 'Lesson')} ${tzs(sc.priceLesson)} • '
                          '${context.tr('Mtihani', 'Mock')} ${tzs(sc.priceMock)}'),
                      trailing: school?.id == sc.id ? const Icon(Icons.check_circle, color: kGreen) : null,
                      onTap: () => setState(() {
                        school = sc;
                        instructor = null;
                        time = null;
                      }),
                    ),
                  ),
              ]),
            ),
            if (school != null) ...[
              SectionTitle(context.tr('3. Mkufunzi', '3. Instructor')),
              Loader(
                key: ValueKey(school!.id),
                future: s.backend.instructors(schoolId: school!.id),
                builder: (context, list) => list.isEmpty
                    ? Text(context.tr('Shule hii haina wakufunzi bado.', 'This school has no instructors yet.'))
                    : Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final i in list)
                          ChoiceChip(
                            key: Key('inst_${i.id}'),
                            avatar: const Icon(Icons.person),
                            label: Text(i.name),
                            selected: instructor?.id == i.id,
                            onSelected: (_) => setState(() {
                              instructor = i;
                              time = null;
                            }),
                          ),
                      ]),
              ),
            ],
            if (instructor != null) ...[
              SectionTitle(context.tr('4. Muda', '4. Time')),
              OutlinedButton.icon(
                key: const Key('pick_time'),
                icon: const Icon(Icons.schedule),
                onPressed: () async {
                  final t = await pickSlot(context, instructor!.id);
                  if (t != null) setState(() => time = t);
                },
                label: Text(time == null ? context.tr('Chagua muda', 'Choose a time') : fmtDateTime(time!, context.lang)),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('confirm_booking'),
              onPressed: time == null || busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        final u = s.user!;
                        await s.backend.createBooking(Booking(
                          id: '',
                          learnerId: u.id,
                          learnerName: u.name,
                          learnerPhone: u.phone,
                          instructorId: instructor!.id,
                          instructorName: instructor!.name,
                          schoolId: school!.id,
                          kind: kind,
                          start: time!,
                          status: BookingStatus.pending,
                        ));
                        if (context.mounted) {
                          toast(context, context.tr('Ombi la miadi limetumwa kwa mkufunzi.', 'Booking request sent to the instructor.'));
                          Navigator.pop(context);
                        }
                      } on StateError {
                        if (context.mounted) {
                          toast(context, context.tr('Muda huo umechukuliwa. Chagua mwingine.', 'That time was just taken. Choose another.'));
                        }
                        setState(() => time = null);
                      } catch (e) {
                        if (context.mounted) toast(context, '$e');
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: Text(context.tr('Thibitisha miadi', 'Confirm booking')),
            ),
          ]),
        ),
      ]),
    );
  }
}
