import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../backend/models.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../logic/mock_test.dart';
import '../../widgets/common.dart';
import '../../widgets/road_sign.dart';
import 'practice.dart';

class MockTestPage extends StatefulWidget {
  final MockTest test;
  const MockTestPage({super.key, required this.test});

  @override
  State<MockTestPage> createState() => _MockTestPageState();
}

class _MockTestPageState extends State<MockTestPage> with SingleTickerProviderStateMixin {
  late final MockAnswers a = MockAnswers(widget.test);
  late final DateTime deadline = DateTime.now().add(Duration(minutes: widget.test.minutes));
  late final TabController tabs = TabController(length: 4, vsync: this);
  late final List<TextEditingController> sa = [for (final _ in widget.test.shortAnswer) TextEditingController()];
  Timer? timer;
  Duration left = Duration.zero;
  bool submitted = false;

  @override
  void initState() {
    super.initState();
    left = deadline.difference(DateTime.now());
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final l = deadline.difference(DateTime.now());
      if (l.isNegative) {
        submit(auto: true);
      } else {
        setState(() => left = l);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    tabs.dispose();
    for (final c in sa) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit({bool auto = false}) async {
    if (submitted) return;
    if (!auto) {
      final unanswered = widget.test.total - a.answeredCount();
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(context.tr('Wasilisha mtihani?', 'Submit the test?')),
          content: Text(unanswered > 0
              ? context.tr('Maswali $unanswered hayajajibiwa.', '$unanswered items are not answered.')
              : context.tr('Umejibu maswali yote.', 'You have answered every item.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.tr('Endelea kujibu', 'Keep going'))),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.tr('Wasilisha', 'Submit'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    submitted = true;
    timer?.cancel();
    for (var i = 0; i < sa.length; i++) {
      a.shortAnswer[i] = sa[i].text;
    }
    final r = scoreMockTest(widget.test, a);
    if (!mounted) return;
    final s = context.read<AppState>();
    await s.addAttempt(Attempt(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      learnerId: s.user!.id,
      kind: 'mock',
      score: r.score,
      total: r.total,
      passed: r.passed,
      at: DateTime.now(),
      wrongByModule: {for (final e in r.wrongByModule.entries) '${e.key}': e.value},
    ));
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => MockResultPage(test: widget.test, answers: a, result: r)));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.test;
    final low = left.inMinutes < 10;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(context.tr('Ondoka kwenye mtihani?', 'Leave the test?')),
            content: Text(context.tr('Majibu yako hayatahifadhiwa.', 'Your answers will not be saved.')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.tr('Hapana', 'No'))),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text(context.tr('Ndiyo, ondoka', 'Yes, leave'))),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Mtihani wa majaribio', 'Mock test')),
          actions: [
            Center(
              child: Container(
                key: const Key('timer'),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: low ? kRed : kYellow, borderRadius: BorderRadius.circular(16)),
                child: Text(fmtDuration(left),
                    style: TextStyle(fontWeight: FontWeight.bold, color: low ? Colors.white : Colors.black)),
              ),
            ),
            const LangSwitch(),
          ],
          bottom: TabBar(
            controller: tabs,
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: kYellow,
            tabs: [
              Tab(text: 'A • ${t.mcq.length}'),
              Tab(text: 'B • ${t.trueFalse.length}'),
              Tab(text: 'C • ${t.matching.fold<int>(0, (s, m) => s + m.left.length)}'),
              Tab(text: 'D • ${t.shortAnswer.length}'),
            ],
          ),
        ),
        body: TabBarView(controller: tabs, children: [
          _list([
            _hint(context.tr('Sehemu A: Chagua jibu sahihi', 'Section A: Choose the correct answer')),
            for (var i = 0; i < t.mcq.length; i++)
              _QCard(n: i + 1, text: context.bi(t.mcq[i].q.question), sign: t.mcq[i].q.sign, children: [
                for (var k = 0; k < t.mcq[i].options.length; k++)
                  OptionTile(
                    label: '${String.fromCharCode(65 + k)}. ${context.bi(t.mcq[i].options[k])}',
                    selected: a.mcq[i] == k,
                    correct: false,
                    wrong: false,
                    onTap: () => setState(() => a.mcq[i] = k),
                  ),
              ]),
          ]),
          _list([
            _hint(context.tr('Sehemu B: Kweli au si kweli', 'Section B: True or false')),
            for (var i = 0; i < t.trueFalse.length; i++)
              _QCard(n: t.mcq.length + i + 1, text: context.bi(t.trueFalse[i].question), sign: t.trueFalse[i].sign, children: [
                Row(children: [
                  for (final v in [true, false])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OptionTile(
                          label: v ? context.tr('Kweli', 'True') : context.tr('Si kweli', 'False'),
                          selected: a.trueFalse[i] == v,
                          correct: false,
                          wrong: false,
                          onTap: () => setState(() => a.trueFalse[i] = v),
                        ),
                      ),
                    ),
                ]),
              ]),
          ]),
          _list([
            _hint(context.tr('Sehemu C: Oanisha kila kipengele na maana yake',
                'Section C: Match each item to its meaning')),
            for (var i = 0; i < t.matching.length; i++) _matching(i),
          ]),
          _list([
            _hint(context.tr(
                'Sehemu D: Jibu kwa ufupi. Majibu hukaguliwa kwa maneno muhimu, kisha utaona jibu la mfano.',
                'Section D: Answer briefly. Answers are checked for key words, then you see the model answer.')),
            for (var i = 0; i < t.shortAnswer.length; i++)
              _QCard(
                n: t.mcq.length + t.trueFalse.length + t.matching.fold<int>(0, (s, m) => s + m.left.length) + i + 1,
                text: context.bi(t.shortAnswer[i].question),
                children: [
                  TextField(
                    controller: sa[i],
                    maxLines: 3,
                    onChanged: (v) => setState(() => a.shortAnswer[i] = v),
                    decoration: InputDecoration(hintText: context.tr('Andika jibu lako', 'Write your answer')),
                  ),
                ],
              ),
          ]),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Text(context.tr('Umejibu ${a.answeredCount()}/${t.total}', 'Answered ${a.answeredCount()}/${t.total}')),
              ),
              FilledButton.icon(
                key: const Key('submit_mock'),
                icon: const Icon(Icons.send),
                onPressed: () => submit(),
                label: Text(context.tr('Wasilisha', 'Submit')),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _hint(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
      );

  Widget _list(List<Widget> children) => ListView(
        padding: const EdgeInsets.all(12),
        children: [Body(maxWidth: 760, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))],
      );

  Widget _matching(int i) {
    final m = widget.test.matching[i];
    return _QCard(
      n: null,
      text: context.bi(m.q.question),
      children: [
        Card(
          color: const Color(0xFFF1F5F2),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var k = 0; k < m.right.length; k++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${String.fromCharCode(65 + k)}. ${context.bi(m.right[k])}'),
                ),
            ]),
          ),
        ),
        for (var j = 0; j < m.left.length; j++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text('${j + 1}. ${context.bi(m.left[j])}')),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: a.matching[i][j],
                hint: const Text('—'),
                items: [
                  for (var k = 0; k < m.right.length; k++)
                    DropdownMenuItem(value: k, child: Text(String.fromCharCode(65 + k))),
                ],
                onChanged: (v) => setState(() => a.matching[i][j] = v),
              ),
            ]),
          ),
      ],
    );
  }
}

class _QCard extends StatelessWidget {
  final int? n;
  final String text;
  final List<Widget> children;
  final String? sign;
  const _QCard({required this.n, required this.text, required this.children, this.sign});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(n == null ? text : '$n. $text', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            QuestionSign(code: sign, size: 120),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );
}

class MockResultPage extends StatelessWidget {
  final MockTest test;
  final MockAnswers answers;
  final MockResult result;
  const MockResultPage({super.key, required this.test, required this.answers, required this.result});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final r = result;
    final t = test;
    final a = answers;
    final names = {
      'A': context.tr('Chagua jibu', 'Multiple choice'),
      'B': context.tr('Kweli/Si kweli', 'True/false'),
      'C': context.tr('Oanisha', 'Matching'),
      'D': context.tr('Majibu mafupi', 'Short answer'),
    };
    String tf(bool? v) => v == null ? '—' : (v ? context.tr('Kweli', 'True') : context.tr('Si kweli', 'False'));
    final weak = r.wrongByModule.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Matokeo', 'Results')), actions: const [LangSwitch()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          maxWidth: 760,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Card(
              color: r.passed ? kGreen : kRed,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Icon(r.passed ? Icons.emoji_events : Icons.replay, color: Colors.white, size: 48),
                  const SizedBox(height: 8),
                  Text('${r.score} / ${r.total}',
                      key: const Key('mock_score'),
                      style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                  Text(
                    '${r.percent.round()}% • ${r.passed ? context.tr('UMEFAULU', 'PASSED') : context.tr('HUJAFAULU', 'NOT PASSED')}',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  Text(context.tr('Alama ya kufaulu ${t.passPercent}%', 'Pass mark ${t.passPercent}%'),
                      style: const TextStyle(color: Colors.white70)),
                ]),
              ),
            ),
            Card(
              child: Column(children: [
                for (final e in r.sections.entries)
                  ListTile(
                    dense: true,
                    title: Text('${e.key}. ${names[e.key]}'),
                    trailing: Text('${e.value.score}/${e.value.total}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ]),
            ),
            if (weak.isNotEmpty) ...[
              SectionTitle(context.tr('Moduli za kufanyia mazoezi zaidi', 'Modules to practise more')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final w in weak.take(4))
                  ActionChip(
                    label: Text('${w.key}. ${context.bi(s.content.module(w.key).title)} (${w.value})'),
                    onPressed: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => PracticePage(module: w.key))),
                  ),
              ]),
            ],
            SectionTitle(context.tr('Pitia majibu yasiyo sahihi', 'Review wrong answers')),
            for (var i = 0; i < t.mcq.length; i++)
              if (!r.mcqOk[i])
                _Review(
                  q: context.bi(t.mcq[i].q.question),
                  yours: a.mcq[i] == null ? '—' : context.bi(t.mcq[i].options[a.mcq[i]!]),
                  right: context.bi(t.mcq[i].options[t.mcq[i].answer]),
                  explain: t.mcq[i].q.explanation == null ? null : context.bi(t.mcq[i].q.explanation!),
                  source: t.mcq[i].q.source,
                ),
            for (var i = 0; i < t.trueFalse.length; i++)
              if (!r.tfOk[i])
                _Review(
                  q: context.bi(t.trueFalse[i].question),
                  yours: tf(a.trueFalse[i]),
                  right: tf(t.trueFalse[i].answer as bool),
                  explain: t.trueFalse[i].explanation == null ? null : context.bi(t.trueFalse[i].explanation!),
                  source: t.trueFalse[i].source,
                ),
            for (var i = 0; i < t.matching.length; i++)
              for (var j = 0; j < t.matching[i].left.length; j++)
                if (!r.matchOk[i][j])
                  _Review(
                    q: context.bi(t.matching[i].left[j]),
                    yours: a.matching[i][j] == null ? '—' : context.bi(t.matching[i].right[a.matching[i][j]!]),
                    right: context.bi(t.matching[i].right[t.matching[i].answer[j]]),
                    source: t.matching[i].q.source,
                  ),
            for (var i = 0; i < t.shortAnswer.length; i++)
              if (!r.saOk[i])
                _Review(
                  q: context.bi(t.shortAnswer[i].question),
                  yours: a.shortAnswer[i].trim().isEmpty ? '—' : a.shortAnswer[i],
                  right: t.shortAnswer[i].modelAnswer == null ? '' : context.bi(t.shortAnswer[i].modelAnswer!),
                  rightLabel: context.tr('Jibu la mfano', 'Model answer'),
                  source: t.shortAnswer[i].source,
                ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Maliza', 'Done'))),
          ]),
        ),
      ]),
    );
  }
}

class _Review extends StatelessWidget {
  final String q, yours, right;
  final String? explain, rightLabel;
  final String source;
  const _Review({required this.q, required this.yours, required this.right, this.explain, this.rightLabel, this.source = ''});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(q, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('${context.tr('Jibu lako', 'Your answer')}: $yours', style: const TextStyle(color: kRed)),
            Text('${rightLabel ?? context.tr('Jibu sahihi', 'Correct answer')}: $right', style: const TextStyle(color: kGreen)),
            if (explain != null) ...[const SizedBox(height: 4), Text(explain!)],
            if (source.isNotEmpty) Text(source, style: const TextStyle(color: Colors.black45, fontSize: 12)),
          ]),
        ),
      );
}
