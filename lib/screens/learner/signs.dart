import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/road_sign.dart';

class SignsPage extends StatefulWidget {
  const SignsPage({super.key});

  @override
  State<SignsPage> createState() => _SignsPageState();
}

class _SignsPageState extends State<SignsPage> {
  SignGroup group = SignGroup.warning;

  String groupLabel(SignGroup g) => switch (g) {
        SignGroup.warning => context.tr('Tahadhari', 'Warning'),
        SignGroup.regulatory => context.tr('Amri', 'Regulatory'),
        SignGroup.information => context.tr('Taarifa', 'Information'),
      };

  @override
  Widget build(BuildContext context) {
    final list = roadSigns.where((s) => s.group == group).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<SignGroup>(
            segments: [for (final g in SignGroup.values) ButtonSegment(value: g, label: Text(groupLabel(g)))],
            selected: {group},
            onSelectionChanged: (v) => setState(() => group = v.first),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.style),
            style: FilledButton.styleFrom(backgroundColor: kYellow, foregroundColor: Colors.black),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignQuizPage())),
            label: Text(context.tr('Jaribio la kadi za alama', 'Sign flashcard quiz')),
          ),
          const SizedBox(height: 12),
          GridView.extent(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            maxCrossAxisExtent: 200,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: .85,
            children: [
              for (final s in list)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        icon: SignIcon(sign: s, size: 120),
                        title: Text(context.bi(s.name)),
                        content: Text(context.bi(s.meaning)),
                        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        SignIcon(sign: s, size: 80),
                        const SizedBox(height: 8),
                        Text(context.bi(s.name), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('Picha za alama ni za kujifunzia; alama halisi barabarani zinaweza kutofautiana kidogo.',
                'Sign pictures are for learning; real road signs may differ slightly.'),
            style: const TextStyle(color: Colors.black45, fontSize: 12),
          ),
        ]),
      ),
    ]);
  }
}

class SignQuizPage extends StatefulWidget {
  const SignQuizPage({super.key});

  @override
  State<SignQuizPage> createState() => _SignQuizPageState();
}

class _SignQuizPageState extends State<SignQuizPage> {
  final rng = Random();
  late final List<RoadSign> deck = (List.of(roadSigns)..shuffle(rng)).take(10).toList();
  late List<RoadSign> options;
  int i = 0, score = 0;
  RoadSign? picked;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  void _deal() {
    if (i >= deck.length) return;
    final others = roadSigns.where((s) => s != deck[i]).toList()..shuffle(rng);
    options = [deck[i], ...others.take(3)]..shuffle(rng);
    picked = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Kadi za alama', 'Sign flashcards')), actions: const [LangSwitch()]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Body(
          maxWidth: 560,
          child: i >= deck.length
              ? Column(children: [
                  const SizedBox(height: 40),
                  Text('$score / ${deck.length}', style: Theme.of(context).textTheme.displaySmall),
                  const SizedBox(height: 24),
                  FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Maliza', 'Done'))),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${i + 1} / ${deck.length}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Center(child: SignIcon(sign: deck[i], size: 160)),
                  const SizedBox(height: 16),
                  Text(context.tr('Alama hii ina maana gani?', 'What does this sign mean?'),
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  for (final o in options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: picked == null
                              ? null
                              : o == deck[i]
                                  ? const Color(0xFFE8F5E9)
                                  : o == picked
                                      ? const Color(0xFFFFEBEE)
                                      : null,
                        ),
                        onPressed: picked != null
                            ? null
                            : () => setState(() {
                                  picked = o;
                                  if (o == deck[i]) score++;
                                }),
                        child: Text(context.bi(o.name)),
                      ),
                    ),
                  if (picked != null) ...[
                    Text(context.bi(deck[i].meaning), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        i++;
                        _deal();
                      }),
                      child: Text(context.tr('Endelea', 'Next')),
                    ),
                  ],
                ]),
        ),
      ),
    );
  }
}
