import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/content.dart';
import '../../logic/mock_test.dart';
import '../../widgets/common.dart';
import '../../widgets/road_sign.dart';

/// 10 questions from one module (or 5 from all for a quick quiz) with instant feedback.
class PracticePage extends StatefulWidget {
  final int? module;
  final bool quick;
  const PracticePage({super.key, this.module, this.quick = false});

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  final rng = Random();
  late List<Question> qs;
  late List<McqItem?> mcq;
  int i = 0;
  int score = 0;
  final wrong = <String, int>{};
  // Answer state for the current question
  int? picked;
  bool? pickedTf;
  final saCtl = TextEditingController();
  bool checked = false;
  bool ok = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    final pool = s.usableQuestions
        .where((q) => q.type != QType.matching && (widget.module == null || q.module == widget.module))
        .toList()
      ..shuffle(rng);
    final take = widget.quick ? 5 : 10;
    qs = (widget.quick ? pool.where((q) => q.type != QType.shortAnswer).toList() : pool).take(take).toList();
    mcq = [for (final q in qs) q.type == QType.mcq ? shuffleMcq(q, rng) : null];
  }

  void check() {
    final q = qs[i];
    setState(() {
      checked = true;
      ok = switch (q.type) {
        QType.mcq => picked == mcq[i]!.answer,
        QType.trueFalse => pickedTf == q.answer,
        _ => markShort(q, saCtl.text) == 1,
      };
      if (ok) {
        score++;
      } else {
        wrong['${q.module}'] = (wrong['${q.module}'] ?? 0) + 1;
      }
    });
  }

  void next() {
    if (i == qs.length - 1) {
      finish();
      return;
    }
    setState(() {
      i++;
      picked = null;
      pickedTf = null;
      saCtl.clear();
      checked = false;
    });
  }

  void finish() {
    final s = context.read<AppState>();
    s.addAttempt(Attempt(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      learnerId: s.user!.id,
      kind: 'practice',
      module: widget.module,
      score: score,
      total: qs.length,
      passed: score * 100 >= 70 * qs.length,
      at: DateTime.now(),
      wrongByModule: wrong,
    ));
    setState(() => i = qs.length);
  }

  bool get canCheck => switch (qs[i].type) {
        QType.mcq => picked != null,
        QType.trueFalse => pickedTf != null,
        _ => saCtl.text.trim().isNotEmpty,
      };

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final title = widget.quick
        ? context.tr('Jaribio la haraka', 'Quick quiz')
        : '${context.tr('Mazoezi', 'Practice')} • ${context.tr('Moduli', 'Module')} ${widget.module}';
    Widget body;
    if (qs.isEmpty) {
      body = EmptyNote(
        icon: Icons.hourglass_empty,
        text: context.tr('Hakuna maswali yaliyoidhinishwa kwa sehemu hii bado.', 'No approved questions here yet.'),
      );
    } else if (i >= qs.length) {
      body = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Icon(score * 100 >= 70 * qs.length ? Icons.emoji_events : Icons.replay, size: 64, color: kGreen),
          const SizedBox(height: 12),
          Text('$score / ${qs.length}', style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Maliza', 'Done'))),
        ]),
      );
    } else {
      body = _question(context, s);
    }
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [LangSwitch()]),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Body(maxWidth: 700, child: body)),
    );
  }

  Widget _question(BuildContext context, AppState s) {
    final q = qs[i];
    final explain = q.explanation;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LinearProgressIndicator(value: (i + 1) / qs.length, minHeight: 6, borderRadius: BorderRadius.circular(4)),
      const SizedBox(height: 8),
      Text('${i + 1} / ${qs.length}', style: const TextStyle(color: Colors.black54)),
      const SizedBox(height: 12),
      QuestionSign(code: q.sign),
      Text(context.bi(q.question), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      if (q.type == QType.mcq)
        for (var k = 0; k < mcq[i]!.options.length; k++)
          OptionTile(
            label: '${String.fromCharCode(65 + k)}. ${context.bi(mcq[i]!.options[k])}',
            selected: picked == k,
            correct: checked && k == mcq[i]!.answer,
            wrong: checked && picked == k && k != mcq[i]!.answer,
            onTap: checked ? null : () => setState(() => picked = k),
          ),
      if (q.type == QType.trueFalse)
        for (final v in [true, false])
          OptionTile(
            label: v ? context.tr('Kweli', 'True') : context.tr('Si kweli', 'False'),
            selected: pickedTf == v,
            correct: checked && v == q.answer,
            wrong: checked && pickedTf == v && v != q.answer,
            onTap: checked ? null : () => setState(() => pickedTf = v),
          ),
      if (q.type == QType.shortAnswer)
        TextField(
          controller: saCtl,
          enabled: !checked,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: context.tr('Andika jibu lako', 'Write your answer')),
        ),
      const SizedBox(height: 12),
      if (checked)
        Card(
          color: ok ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ok ? context.tr('Sahihi!', 'Correct!') : context.tr('Si sahihi', 'Not correct'),
                  style: TextStyle(fontWeight: FontWeight.bold, color: ok ? kGreen : kRed)),
              if (q.type == QType.shortAnswer && q.modelAnswer != null) ...[
                const SizedBox(height: 6),
                Text('${context.tr('Jibu la mfano', 'Model answer')}: ${context.bi(q.modelAnswer!)}'),
              ],
              if (explain != null) ...[const SizedBox(height: 6), Text(context.bi(explain))],
              if (q.source.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(q.source, style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ],
            ]),
          ),
        ),
      const SizedBox(height: 12),
      FilledButton(
        key: const Key('practice_action'),
        onPressed: checked ? next : (canCheck ? check : null),
        child: Text(checked
            ? (i == qs.length - 1 ? context.tr('Maliza', 'Finish') : context.tr('Swali linalofuata', 'Next question'))
            : context.tr('Hakiki jibu', 'Check answer')),
      ),
    ]);
  }
}

class OptionTile extends StatelessWidget {
  final String label;
  final bool selected, correct, wrong;
  final VoidCallback? onTap;
  const OptionTile({super.key, required this.label, required this.selected, required this.correct, required this.wrong, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = correct
        ? kGreen
        : wrong
            ? kRed
            : selected
                ? kGreen
                : Colors.grey.shade300;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: correct
            ? const Color(0xFFE8F5E9)
            : wrong
                ? const Color(0xFFFFEBEE)
                : selected
                    ? const Color(0xFFE8F0EA)
                    : Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), side: BorderSide(color: color, width: selected || correct || wrong ? 2 : 1)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
              if (correct) const Icon(Icons.check_circle, color: kGreen),
              if (wrong) const Icon(Icons.cancel, color: kRed),
            ]),
          ),
        ),
      ),
    );
  }
}

