import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/content.dart';
import '../../widgets/common.dart';
import '../../widgets/road_sign.dart';
import '../learner/tests.dart';

/// Approve or reject questions before learners see them.
class ReviewQueuePage extends StatefulWidget {
  const ReviewQueuePage({super.key});

  @override
  State<ReviewQueuePage> createState() => _ReviewQueuePageState();
}

class _ReviewQueuePageState extends State<ReviewQueuePage> {
  String filter = 'draft';
  QType? type;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final all = s.content.questions;
    final counts = <String, int>{};
    for (final q in all) {
      counts[s.statusOf(q)] = (counts[s.statusOf(q)] ?? 0) + 1;
    }
    final list = all.where((q) => s.statusOf(q) == filter && (type == null || q.type == type)).toList();
    String label(String st) => switch (st) {
          'draft' => context.tr('Rasimu', 'Draft'),
          'approved' => context.tr('Yameidhinishwa', 'Approved'),
          _ => context.tr('Yamekataliwa', 'Rejected'),
        };
    return RefreshIndicator(
      onRefresh: s.refreshReviews,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.tr(
              'Maswali ${all.length}. Wanafunzi wanaona yaliyoidhinishwa tu (${s.approvedCount}).',
              '${all.length} questions. Learners only see approved ones (${s.approvedCount}).',
            )),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                for (final st in ['draft', 'approved', 'rejected'])
                  ButtonSegment(value: st, label: Text('${label(st)} (${counts[st] ?? 0})')),
              ],
              selected: {filter},
              onSelectionChanged: (v) => setState(() => filter = v.first),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              ChoiceChip(label: Text(context.tr('Zote', 'All')), selected: type == null, onSelected: (_) => setState(() => type = null)),
              for (final t in QType.values)
                ChoiceChip(label: Text(typeLabel(context, t)), selected: type == t, onSelected: (_) => setState(() => type = t)),
            ]),
            const SizedBox(height: 8),
            if (filter == 'draft' && list.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.done_all),
                  label: Text(context.tr('Idhinisha zote zinazoonekana (${list.length})', 'Approve all shown (${list.length})')),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        content: Text(context.tr('Idhinisha maswali ${list.length}?', 'Approve ${list.length} questions?')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.tr('Hapana', 'No'))),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.tr('Ndiyo', 'Yes'))),
                        ],
                      ),
                    );
                    if (ok == true) {
                      for (final q in list) {
                        await s.setReview(q, 'approved');
                      }
                    }
                  },
                ),
              ),
            if (list.isEmpty) EmptyNote(icon: Icons.inbox, text: context.tr('Hakuna maswali hapa.', 'Nothing here.')),
            for (final q in list) _ReviewCard(q: q),
          ]),
        ),
      ]),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Question q;
  const _ReviewCard({required this.q});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = s.statusOf(q);
    final note = s.reviews[q.id]?.note ?? '';
    Widget both(Bi b, {TextStyle? style}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(b.sw, style: style),
          Text(b.en, style: (style ?? const TextStyle()).copyWith(color: Colors.black54)),
        ]);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(q.id, style: const TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
            const SizedBox(width: 8),
            Expanded(child: Text('${typeLabel(context, q.type)} • ${context.tr('Moduli', 'Module')} ${q.module}',
                style: const TextStyle(color: Colors.black54))),
          ]),
          const SizedBox(height: 6),
          both(q.question, style: const TextStyle(fontWeight: FontWeight.w600)),
          QuestionSign(code: q.sign, size: 90),
          const SizedBox(height: 6),
          if (q.type == QType.mcq)
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${String.fromCharCode(65 + i)}. ${q.options[i].sw} / ${q.options[i].en}',
                  style: TextStyle(
                      fontWeight: i == q.answer ? FontWeight.bold : null, color: i == q.answer ? kGreen : null),
                ),
              ),
          if (q.type == QType.trueFalse)
            Text(q.answer == true ? 'KWELI / TRUE' : 'SI KWELI / FALSE',
                style: const TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
          if (q.type == QType.matching)
            for (final p in q.pairs) Text('• ${p.left.sw} → ${p.right.sw}\n   ${p.left.en} → ${p.right.en}'),
          if (q.type == QType.shortAnswer && q.modelAnswer != null) ...[
            both(q.modelAnswer!, style: const TextStyle(color: kGreen)),
            Text('${context.tr('Maneno muhimu', 'Key words')} (${q.minKeywords}+): ${q.keywordsSw.join(', ')}',
                style: const TextStyle(fontSize: 12)),
          ],
          if (q.explanation != null) ...[const SizedBox(height: 6), both(q.explanation!, style: const TextStyle(fontSize: 13))],
          if (q.source.isNotEmpty) Text(q.source, style: const TextStyle(fontSize: 12, color: Colors.black45)),
          if (note.isNotEmpty) Text('${context.tr('Maoni', 'Note')}: $note', style: const TextStyle(fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
            if (st != 'rejected')
              TextButton(
                style: TextButton.styleFrom(foregroundColor: kRed),
                onPressed: () async {
                  final c = TextEditingController();
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: Text(context.tr('Kataa swali ${q.id}', 'Reject ${q.id}')),
                      content: TextField(
                          controller: c, decoration: InputDecoration(labelText: context.tr('Sababu (hiari)', 'Reason (optional)'))),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false), child: Text(context.tr('Ghairi', 'Cancel'))),
                        FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(context.tr('Kataa', 'Reject'))),
                      ],
                    ),
                  );
                  if (ok == true) await s.setReview(q, 'rejected', c.text.trim());
                },
                child: Text(context.tr('Kataa', 'Reject')),
              ),
            if (st != 'draft')
              TextButton(onPressed: () => s.setReview(q, 'draft'), child: Text(context.tr('Rudisha rasimu', 'Back to draft'))),
            if (st != 'approved')
              FilledButton(
                key: Key('approve_${q.id}'),
                onPressed: () => s.setReview(q, 'approved'),
                child: Text(context.tr('Idhinisha', 'Approve')),
              ),
          ]),
        ]),
      ),
    );
  }
}
