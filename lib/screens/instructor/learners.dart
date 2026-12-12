import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

class LearnersPage extends StatelessWidget {
  const LearnersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Loader(
          future: s.backend.learnersForInstructor(s.user!.id),
          builder: (context, list) => list.isEmpty
              ? EmptyNote(
                  icon: Icons.groups,
                  text: context.tr('Wanafunzi wataonekana hapa baada ya kuweka miadi nawe.',
                      'Learners appear here once they book with you.'))
              : Column(children: [
                  for (final l in list)
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(backgroundColor: kGreen, child: Icon(Icons.person, color: Colors.white)),
                        title: Text(l.name),
                        subtitle: Text(l.phone),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LearnerDetailPage(learner: l))),
                      ),
                    ),
                ]),
        ),
      ),
    ]);
  }
}

class LearnerDetailPage extends StatefulWidget {
  final AppUser learner;
  const LearnerDetailPage({super.key, required this.learner});

  @override
  State<LearnerDetailPage> createState() => _LearnerDetailPageState();
}

class _LearnerDetailPageState extends State<LearnerDetailPage> {
  late Future<(List<Attempt>, List<PracticalSession>)> f;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    final b = context.read<AppState>().backend;
    f = (() async => (await b.attemptsForLearner(widget.learner.id), await b.sessionsForLearner(widget.learner.id)))();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.learner;
    return Scaffold(
      appBar: AppBar(title: Text(l.name), actions: const [LangSwitch()]),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.edit_note),
        label: Text(context.tr('Rekodi somo', 'Record lesson')),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordLessonPage(learner: l)))
            .then((_) => setState(load)),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
        Body(
          child: Loader(
            future: f,
            builder: (context, data) {
              final (attempts, sessions) = data;
              final mocks = attempts.where((a) => a.kind == 'mock').toList();
              double hours(int m) => sessions.where((s) => s.module == m).fold(0.0, (a, s) => a + s.hours);
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionTitle(context.tr('Saa za vitendo', 'Practical hours')),
                Card(
                  child: Column(children: [
                    ListTile(title: Text(context.tr('Moduli 8: Ujuzi wa kuendesha', 'Module 8: Driving skills')), trailing: Text('${hours(8)} / 50')),
                    ListTile(title: Text(context.tr('Moduli 15: Vitendo barabarani', 'Module 15: Road practice')), trailing: Text('${hours(15)} / 70')),
                  ]),
                ),
                SectionTitle(context.tr('Mitihani ya majaribio', 'Mock tests')),
                if (mocks.isEmpty) Text(context.tr('Bado hakuna.', 'None yet.')),
                for (final a in mocks)
                  Card(
                    child: ListTile(
                      leading: Icon(a.passed ? Icons.check_circle : Icons.cancel, color: a.passed ? kGreen : kRed),
                      title: Text('${a.score}/${a.total} (${a.percent.round()}%)'),
                      subtitle: Text(fmtDateTime(a.at, context.lang)),
                    ),
                  ),
                SectionTitle(context.tr('Masomo yaliyorekodiwa', 'Recorded lessons')),
                if (sessions.isEmpty) Text(context.tr('Bado hakuna.', 'None yet.')),
                for (final s in sessions.reversed)
                  Card(
                    child: ListTile(
                      title: Text('${fmtDate(s.date, context.lang)} • ${s.hours} h • ${context.tr('Moduli', 'Module')} ${s.module}'),
                      subtitle: Text([
                        for (final k in s.skills) (practicalSkills[k] ?? [k, k])[context.lang == 'en' ? 1 : 0],
                        if (s.note.isNotEmpty) '\n${s.note}',
                      ].join(', ')),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class RecordLessonPage extends StatefulWidget {
  final AppUser learner;
  final Booking? booking;
  const RecordLessonPage({super.key, required this.learner, this.booking});

  @override
  State<RecordLessonPage> createState() => _RecordLessonPageState();
}

class _RecordLessonPageState extends State<RecordLessonPage> {
  int module = 8;
  double hours = 1;
  final skills = <String>{};
  final note = TextEditingController();
  late DateTime date = widget.booking?.start ?? DateTime.now();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text('${context.tr('Rekodi somo', 'Record lesson')}: ${widget.learner.name}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          maxWidth: 640,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Tarehe', 'Date')),
              subtitle: Text(fmtDate(date, context.lang)),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final d = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime.now().subtract(const Duration(days: 60)),
                    lastDate: DateTime.now());
                if (d != null) setState(() => date = d);
              },
            ),
            SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 8, label: Text(context.tr('Moduli 8', 'Module 8'))),
                ButtonSegment(value: 15, label: Text(context.tr('Moduli 15', 'Module 15'))),
              ],
              selected: {module},
              onSelectionChanged: (v) => setState(() => module = v.first),
            ),
            SectionTitle('${context.tr('Saa', 'Hours')}: $hours'),
            Slider(value: hours, min: .5, max: 4, divisions: 7, label: '$hours', onChanged: (v) => setState(() => hours = v)),
            SectionTitle(context.tr('Ujuzi uliofanyiwa mazoezi', 'Skills covered')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in practicalSkills.entries)
                FilterChip(
                  label: Text(context.tr(e.value[0], e.value[1])),
                  selected: skills.contains(e.key),
                  onSelected: (v) => setState(() => v ? skills.add(e.key) : skills.remove(e.key)),
                ),
            ]),
            const SizedBox(height: 16),
            TextField(
              controller: note,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.tr('Maelezo kwa mwanafunzi', 'Note for the learner')),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                await s.backend.recordSession(PracticalSession(
                  id: '',
                  instructorId: s.user!.id,
                  learnerId: widget.learner.id,
                  date: date,
                  hours: hours,
                  module: module,
                  skills: skills.toList(),
                  note: note.text.trim(),
                ));
                if (widget.booking != null) {
                  await s.backend.setBookingStatus(widget.booking!.id, BookingStatus.done);
                }
                if (context.mounted) {
                  toast(context, context.tr('Somo limerekodiwa', 'Lesson recorded'));
                  Navigator.pop(context);
                }
              },
              child: Text(context.tr('Hifadhi', 'Save')),
            ),
          ]),
        ),
      ]),
    );
  }
}
