import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/content.dart';
import '../../widgets/common.dart';
import 'laws.dart';
import 'practice.dart';
import 'signs.dart';

class ModulesPage extends StatelessWidget {
  const ModulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Loader<List<PracticalSession>>(
      future: s.backend.sessionsForLearner(s.user!.id).catchError((_) => <PracticalSession>[]),
      builder: (context, sessions) => ListView(padding: const EdgeInsets.all(12), children: [
        Body(
          child: Column(children: [
            Card(
              color: const Color(0xFFE8F0EA),
              child: ListTile(
                key: const Key('laws_tile'),
                leading: const Icon(Icons.gavel, color: kGreen),
                title: Text(context.tr('Sheria za barabarani', 'Road laws'), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(context.tr('Sheria na kanuni ${s.content.laws.length} kwa lugha rahisi',
                    '${s.content.laws.length} laws and regulations in plain language')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LawsPage())),
              ),
            ),
            for (final m in s.content.modules) _ModuleTile(m: m, sessions: sessions),
          ]),
        ),
      ]),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  final Module m;
  final List<PracticalSession> sessions;
  const _ModuleTile({required this.m, required this.sessions});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.moduleProgress(m);
    final logged = sessions.where((x) => x.module == m.id).fold<double>(0, (a, x) => a + x.hours);
    return Card(
      child: ListTile(
        key: Key('module_${m.id}'),
        leading: CircleAvatar(
          backgroundColor: p >= 1 ? kGreen : const Color(0xFFE8F0EA),
          child: p >= 1
              ? const Icon(Icons.check, color: Colors.white)
              : Text('${m.id}', style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
        ),
        title: Text(context.bi(m.title), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(m.practical
              ? context.tr('Vitendo • saa ${logged.toStringAsFixed(logged % 1 == 0 ? 0 : 1)} kati ya ${m.hours}',
                  'Practical • ${logged.toStringAsFixed(logged % 1 == 0 ? 0 : 1)} of ${m.hours} hours')
              : context.tr('Saa ${m.hours} • mada ${m.topics.length}', '${m.hours} hours • ${m.topics.length} topics')),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: m.practical ? (logged / m.hours).clamp(0, 1) : p,
            minHeight: 5,
            borderRadius: BorderRadius.circular(4),
          ),
        ]),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ModulePage(module: m))),
      ),
    );
  }
}

class ModulePage extends StatelessWidget {
  final Module module;
  const ModulePage({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final m = module;
    final qCount = s.usableQuestions.where((q) => q.module == m.id && q.type != QType.matching).length;
    final lawSections = s.content.lawSectionsFor(m.id);
    final signLessons = s.content.signLessonsFor(m.id);
    return Scaffold(
      appBar: AppBar(title: Text('${context.tr('Moduli', 'Module')} ${m.id}'), actions: const [LangSwitch()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.bi(m.title), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${context.bi(m.theme)} • ${context.tr('Saa', 'Hours')} ${m.hours}', style: const TextStyle(color: Colors.black54)),
            if (m.practical)
              Card(
                color: const Color(0xFFFFF8E1),
                child: ListTile(
                  leading: const Icon(Icons.directions_car),
                  title: Text(context.tr(
                      'Moduli hii ni ya vitendo. Mkufunzi wako atarekodi saa na ujuzi uliofanya.',
                      'This is a practical module. Your instructor records your hours and skills.')),
                ),
              ),
            SectionTitle(context.tr('Mada', 'Topics')),
            for (var i = 0; i < m.topics.length; i++)
              Card(
                child: ListTile(
                  key: Key('topic_${m.id}_$i'),
                  leading: Icon(s.isRead(m.id, i) ? Icons.check_circle : Icons.circle_outlined,
                      color: s.isRead(m.id, i) ? kGreen : Colors.grey),
                  title: Text(context.bi(m.topics[i].title)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => LessonReader(module: m, start: i))),
                ),
              ),
            if (m.chapters.isNotEmpty) ...[
              SectionTitle(context.tr('Soma zaidi: Kanuni za Udereva', 'Read more: Kanuni za Udereva')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in m.chapters)
                  if (s.content.chapters[c] != null)
                    ActionChip(
                      avatar: const Icon(Icons.menu_book, size: 18),
                      label: Text(s.content.chapters[c]!.label),
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => ChapterPage(chapter: s.content.chapters[c]!))),
                    ),
              ]),
            ],
            if (lawSections.isNotEmpty) ...[
              SectionTitle(context.tr('Sheria inasemaje', 'What the law says')),
              for (final (law, i) in lawSections)
                Card(
                  child: ListTile(
                    key: Key('law_${law.id}_$i'),
                    leading: const Icon(Icons.gavel, color: kGreen),
                    title: Text(context.bi(law.sections[i].title)),
                    subtitle: Text('${context.bi(law.shortTitle)}, ${law.sections[i].ref}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => LawSectionPage(law: law, index: i))),
                  ),
                ),
            ],
            if (signLessons.isNotEmpty) ...[
              SectionTitle(context.tr('Alama, michoro na taa', 'Signs, markings and signals')),
              for (final x in signLessons)
                Card(
                  child: ListTile(
                    key: Key('sign_lesson_${m.id}_${x.id}'),
                    leading: const Icon(Icons.traffic, color: kGreen),
                    title: Text(context.bi(x.title)),
                    subtitle: Text(context.tr('Mwongozo wa Alama za Barabarani', 'A Guide to Traffic Signing')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SignLessonPage(lesson: x))),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.edit_note),
              onPressed: qCount == 0
                  ? null
                  : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PracticePage(module: m.id))),
              label: Text(qCount == 0
                  ? context.tr('Hakuna maswali yaliyoidhinishwa bado', 'No approved questions yet')
                  : context.tr('Fanya mazoezi ($qCount)', 'Practise ($qCount)')),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Reads one topic at a time, swipe or tap to move on. Marks topics as read.
class LessonReader extends StatefulWidget {
  final Module module;
  final int start;
  const LessonReader({super.key, required this.module, required this.start});

  @override
  State<LessonReader> createState() => _LessonReaderState();
}

class _LessonReaderState extends State<LessonReader> {
  late final PageController pc = PageController(initialPage: widget.start);
  late int i = widget.start;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppState>().markRead(widget.module.id, i));
  }

  void go(int to) {
    pc.animateToPage(to, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    final n = m.topics.length;
    return Scaffold(
      appBar: AppBar(
        title: Text('${context.tr('Moduli', 'Module')} ${m.id} • ${i + 1}/$n'),
        actions: const [LangSwitch()],
      ),
      body: PageView.builder(
        controller: pc,
        itemCount: n,
        onPageChanged: (v) {
          setState(() => i = v);
          context.read<AppState>().markRead(m.id, v);
        },
        itemBuilder: (context, k) {
          final t = m.topics[k];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Body(
              maxWidth: 700,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(context.bi(m.title).toUpperCase(),
                    style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: .5)),
                const SizedBox(height: 8),
                Text(context.bi(t.title),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Text(context.bi(t.body), style: const TextStyle(fontSize: 18, height: 1.5)),
                const SizedBox(height: 24),
                Text(context.tr('Chanzo: Kitabu cha Wanafunzi, Moduli ${m.id}', 'Source: Kitabu cha Wanafunzi, Module ${m.id}'),
                    style: const TextStyle(color: Colors.black45, fontSize: 12)),
              ]),
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: i == 0 ? null : () => go(i - 1),
                child: Text(context.tr('Nyuma', 'Back')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const Key('lesson_next'),
                onPressed: i == n - 1 ? () => Navigator.pop(context) : () => go(i + 1),
                child: Text(i == n - 1 ? context.tr('Maliza', 'Finish') : context.tr('Endelea', 'Next')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class ChapterPage extends StatelessWidget {
  final Chapter chapter;
  const ChapterPage({super.key, required this.chapter});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final blocks = chapter.blocks;
    return Scaffold(
      appBar: AppBar(title: Text(chapter.label), actions: const [LangSwitch()]),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: blocks.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Body(
              maxWidth: 720,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (s.lang == 'en')
                  Card(
                    color: const Color(0xFFFFF8E1),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('This chapter of ${s.content.bookSource} is available in Kiswahili only. '
                          'Each module\'s topics are in English under Modules.'),
                    ),
                  ),
                Text(chapter.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
              ]),
            );
          }
          if (i == blocks.length + 1) {
            return Body(
              maxWidth: 720,
              child: Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text('Chanzo / Source: ${s.content.bookSource}', style: const TextStyle(color: Colors.black45, fontSize: 12)),
              ),
            );
          }
          final b = blocks[i - 1];
          return Body(
            maxWidth: 720,
            child: Padding(
              padding: EdgeInsets.only(top: b.heading ? 16 : 4, bottom: 6),
              child: Text(
                b.text,
                style: b.heading
                    ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: kGreen)
                    : const TextStyle(fontSize: 16, height: 1.5),
              ),
            ),
          );
        },
      ),
    );
  }
}
