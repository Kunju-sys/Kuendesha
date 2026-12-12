import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'modules.dart';
import 'practice.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    final next = s.nextModule;
    final lastMock = s.attempts.where((a) => a.kind == 'mock').firstOrNull;
    final weak = s.weakModules();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Card(
            color: kGreen,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('Habari, ${u.name.split(' ').first}!', 'Hello, ${u.name.split(' ').first}!'),
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(context.tr('Daraja B • Maendeleo ya nadharia', 'Class B • Theory progress'),
                    style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: s.overallProgress,
                    minHeight: 10,
                    color: kYellow,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 6),
                Text('${(s.overallProgress * 100).round()}%', style: const TextStyle(color: Colors.white)),
              ]),
            ),
          ),
          SectionTitle(context.tr('Somo linalofuata', 'Next lesson')),
          Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: kYellow, child: Text('${next.id}', style: const TextStyle(color: Colors.black))),
              title: Text(context.bi(next.title)),
              subtitle: Text(context.bi(next.theme)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ModulePage(module: next))),
            ),
          ),
          SectionTitle(context.tr('Miadi inayofuata', 'Next booking')),
          Loader(
            future: s.backend.bookingsForLearner(u.id),
            builder: (context, list) {
              final up = list.where((b) => b.active && b.start.isAfter(DateTime.now())).toList();
              if (up.isEmpty) {
                return Card(child: ListTile(leading: const Icon(Icons.event_busy), title: Text(context.tr('Huna miadi bado', 'No bookings yet'))));
              }
              final b = up.first;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.event_available, color: kGreen),
                  title: Text(b.kind == BookingKind.lesson
                      ? context.tr('Somo la udereva', 'Driving lesson')
                      : context.tr('Mtihani wa majaribio', 'Mock test session')),
                  subtitle: Text('${fmtDateTime(b.start, context.lang)} • ${b.instructorName}'),
                  trailing: b.status == BookingStatus.pending
                      ? Chip(label: Text(context.tr('Inasubiri', 'Pending')))
                      : Chip(label: Text(context.tr('Imekubaliwa', 'Accepted'))),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('quick_quiz'),
            icon: const Icon(Icons.bolt),
            style: FilledButton.styleFrom(backgroundColor: kYellow, foregroundColor: Colors.black),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PracticePage(quick: true))),
            label: Text(context.tr('Jaribio la haraka (maswali 5)', 'Quick quiz (5 questions)')),
          ),
          if (lastMock != null) ...[
            SectionTitle(context.tr('Mtihani wa mwisho', 'Last mock test')),
            Card(
              child: ListTile(
                leading: Icon(lastMock.passed ? Icons.check_circle : Icons.cancel, color: lastMock.passed ? kGreen : kRed),
                title: Text('${lastMock.score}/${lastMock.total} (${lastMock.percent.round()}%)'),
                subtitle: Text(fmtDateTime(lastMock.at, context.lang)),
              ),
            ),
          ],
          if (weak.isNotEmpty) ...[
            SectionTitle(context.tr('Fanya mazoezi zaidi', 'Practise more')),
            for (final m in weak)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.trending_down, color: kRed),
                  title: Text('$m. ${context.bi(s.content.module(m).title)}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PracticePage(module: m))),
                ),
              ),
          ],
        ]),
      ),
    ]);
  }
}
