import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/content.dart';
import '../../logic/mock_test.dart';
import '../../widgets/common.dart';
import 'mock_test.dart';
import 'practice.dart';

String typeLabel(BuildContext c, QType t) => switch (t) {
      QType.mcq => c.tr('Chagua jibu sahihi', 'Multiple choice'),
      QType.trueFalse => c.tr('Kweli au si kweli', 'True or false'),
      QType.matching => c.tr('Oanisha', 'Matching'),
      QType.shortAnswer => c.tr('Majibu mafupi', 'Short answer'),
    };

class TestsPage extends StatelessWidget {
  const TestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final f = s.content.format;
    final missing = missingForTest(s.usableQuestions, f);
    final history = s.attempts;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const Icon(Icons.timer, color: kGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(context.tr('Mtihani wa majaribio', 'Mock test'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(context.tr(
                  'Kama mtihani halisi: maswali ${f.total}, saa ${f.minutes ~/ 60}, alama ya kufaulu ${f.passPercent}% (${(f.total * f.passPercent / 100).ceil()}/${f.total}).',
                  'Like the real test: ${f.total} items, ${f.minutes ~/ 60} hours, pass mark ${f.passPercent}% (${(f.total * f.passPercent / 100).ceil()}/${f.total}).',
                )),
                const SizedBox(height: 8),
                Text('A. ${typeLabel(context, QType.mcq)}: ${f.mcq}\n'
                    'B. ${typeLabel(context, QType.trueFalse)}: ${f.trueFalse}\n'
                    'C. ${typeLabel(context, QType.matching)}: ${f.matchingItems}\n'
                    'D. ${typeLabel(context, QType.shortAnswer)}: ${f.shortAnswer}'),
                const SizedBox(height: 12),
                if (missing.isNotEmpty)
                  Card(
                    color: const Color(0xFFFFF8E1),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(context.tr(
                        'Mtihani utapatikana maswali ya kutosha yakishaidhinishwa. Yanayokosekana: ',
                        'The mock test opens once enough questions are approved. Still needed: ',
                      ) +
                          missing.entries.map((e) => '${typeLabel(context, e.key)} ${e.value}').join(', ')),
                    ),
                  ),
                FilledButton.icon(
                  key: const Key('start_mock'),
                  icon: const Icon(Icons.play_arrow),
                  onPressed: missing.isNotEmpty
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MockTestPage(test: buildMockTest(s.usableQuestions, f)),
                            ),
                          ),
                  label: Text(context.tr('Anza mtihani', 'Start test')),
                ),
              ]),
            ),
          ),
          SectionTitle(context.tr('Mazoezi kwa moduli', 'Practice by module')),
          Card(
            child: Column(children: [
              for (final m in s.content.modules.where((m) => !m.practical))
                ListTile(
                  dense: true,
                  leading: Text('${m.id}', style: const TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
                  title: Text(context.bi(m.title)),
                  trailing: Text('${s.usableQuestions.where((q) => q.module == m.id && q.type != QType.matching).length}'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PracticePage(module: m.id))),
                ),
            ]),
          ),
          SectionTitle(context.tr('Historia ya matokeo', 'Results history')),
          if (history.isEmpty)
            EmptyNote(icon: Icons.history, text: context.tr('Bado hujafanya jaribio lolote.', 'No attempts yet.'))
          else
            Card(
              child: Column(children: [
                for (final a in history.take(20))
                  ListTile(
                    leading: Icon(a.passed ? Icons.check_circle : Icons.cancel, color: a.passed ? kGreen : kRed),
                    title: Text(a.kind == 'mock'
                        ? context.tr('Mtihani wa majaribio', 'Mock test')
                        : a.module == null
                            ? context.tr('Jaribio la haraka', 'Quick quiz')
                            : '${context.tr('Mazoezi', 'Practice')} • ${context.tr('Moduli', 'Module')} ${a.module}'),
                    subtitle: Text(fmtDateTime(a.at, context.lang)),
                    trailing: Text('${a.score}/${a.total}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
