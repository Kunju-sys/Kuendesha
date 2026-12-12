import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/booking_tile.dart';
import '../../widgets/common.dart';
import '../root.dart';
import '../learner/tests.dart';
import 'review_queue.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AppState>().user!.role;
    return RoleShell(
      title: context.tr('Msimamizi', 'Admin'),
      dests: [
        Dest(Icons.fact_check, context.tr('Maswali', 'Questions'), const ReviewQueuePage()),
        Dest(Icons.quiz, context.tr('Jaribu mitihani', 'Try tests'), const TestsPage()),
        if (role == Role.schoolAdmin) ...[
          Dest(Icons.school, context.tr('Shule', 'School'), const SchoolSetupPage()),
          Dest(Icons.event_note, context.tr('Miadi yote', 'All bookings'), const SchoolBookingsPage()),
        ],
      ],
    );
  }
}

class SchoolSetupPage extends StatefulWidget {
  const SchoolSetupPage({super.key});

  @override
  State<SchoolSetupPage> createState() => _SchoolSetupPageState();
}

class _SchoolSetupPageState extends State<SchoolSetupPage> {
  School? school;
  final name = TextEditingController(), loc = TextEditingController();
  final pl = TextEditingController(), pm = TextEditingController();
  late Future<List<AppUser>> inst;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    final all = await s.backend.schools();
    final mine = all.where((x) => x.id == s.user!.schoolId).firstOrNull ?? all.firstOrNull;
    setState(() {
      school = mine;
      name.text = mine?.name ?? '';
      loc.text = mine?.location ?? '';
      pl.text = '${mine?.priceLesson ?? 0}';
      pm.text = '${mine?.priceMock ?? 0}';
      inst = mine == null ? Future.value(<AppUser>[]) : s.backend.instructors(schoolId: mine.id);
    });
  }

  Future<void> save() async {
    final s = context.read<AppState>();
    final saved = await s.backend.saveSchool(School(
      id: school?.id ?? '',
      name: name.text.trim(),
      location: loc.text.trim(),
      priceLesson: int.tryParse(pl.text) ?? 0,
      priceMock: int.tryParse(pm.text) ?? 0,
    ));
    if (s.user!.schoolId != saved.id) s.setUser(await s.backend.updateProfile(s.user!.copyWith(schoolId: saved.id)));
    if (mounted) toast(context, context.tr('Imehifadhiwa', 'Saved'));
    _load();
  }

  Future<void> addInstructor() async {
    final n = TextEditingController(), p = TextEditingController(text: '+255');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.tr('Ongeza mkufunzi', 'Add instructor')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: InputDecoration(labelText: context.tr('Jina', 'Name'))),
          const SizedBox(height: 8),
          TextField(controller: p, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: context.tr('Simu', 'Phone'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.tr('Ghairi', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.tr('Ongeza', 'Add'))),
        ],
      ),
    );
    if (ok != true || school == null || n.text.trim().isEmpty) return;
    if (!mounted) return;
    await context.read<AppState>().backend.addInstructor(schoolId: school!.id, name: n.text.trim(), phone: p.text.trim());
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle(context.tr('Taarifa za shule', 'School details')),
          TextField(controller: name, decoration: InputDecoration(labelText: context.tr('Jina la shule', 'School name'))),
          const SizedBox(height: 8),
          TextField(controller: loc, decoration: InputDecoration(labelText: context.tr('Mahali', 'Location'))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                  controller: pl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: context.tr('Bei ya somo (TZS)', 'Lesson price (TZS)'))),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                  controller: pm,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: context.tr('Bei ya mtihani (TZS)', 'Mock test price (TZS)'))),
            ),
          ]),
          const SizedBox(height: 12),
          FilledButton(onPressed: save, child: Text(context.tr('Hifadhi', 'Save'))),
          SectionTitle(
            context.tr('Wakufunzi', 'Instructors'),
            trailing: TextButton.icon(
                onPressed: school == null ? null : addInstructor,
                icon: const Icon(Icons.person_add),
                label: Text(context.tr('Ongeza', 'Add'))),
          ),
          if (school != null)
            Loader(
              future: inst,
              builder: (context, list) => Column(children: [
                if (list.isEmpty) Text(context.tr('Bado hakuna wakufunzi.', 'No instructors yet.')),
                for (final i in list)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person, color: kGreen),
                      title: Text(i.name),
                      subtitle: Text(i.phone),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await s.backend.removeInstructor(i.id);
                          _load();
                        },
                      ),
                    ),
                  ),
                if (s.backend.isRemote)
                  Text(
                    context.tr('Mkufunzi ataingia kwa namba ya simu uliyoweka.',
                        'The instructor signs in with the phone number you entered.'),
                    style: const TextStyle(color: Colors.black54),
                  ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class SchoolBookingsPage extends StatelessWidget {
  const SchoolBookingsPage({super.key});

  Future<List<Booking>> _load(AppState s) async {
    final id = s.user!.schoolId ?? (await s.backend.schools()).firstOrNull?.id;
    return id == null ? <Booking>[] : await s.backend.bookingsForSchool(id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Loader<List<Booking>>(
          future: _load(s),
          builder: (context, list) => list.isEmpty
              ? EmptyNote(icon: Icons.event_note, text: context.tr('Hakuna miadi bado.', 'No bookings yet.'))
              : Column(children: [
                  for (final b in list.reversed)
                    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      BookingTile(b: b, showLearner: true),
                      Padding(
                        padding: const EdgeInsets.only(left: 12, bottom: 6),
                        child: Text('${context.tr('Mkufunzi', 'Instructor')}: ${b.instructorName}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ),
                    ]),
                ]),
        ),
      ),
    ]);
  }
}
