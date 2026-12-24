import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/content.dart';
import '../../widgets/common.dart';
import '../../widgets/road_sign.dart';

String signGroupLabel(BuildContext context, SignGroup g) => switch (g) {
      SignGroup.regulatory => context.tr('Amri', 'Regulatory'),
      SignGroup.warning => context.tr('Tahadhari', 'Warning'),
      SignGroup.guidance => context.tr('Maelekezo na taarifa', 'Guidance and information'),
      SignGroup.roadworks => context.tr('Matengenezo', 'Roadworks'),
    };

void showSignDetails(BuildContext context, RoadSign s) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: SignImage(sign: s, size: 140),
        title: Text(context.bi(s.name)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(context.bi(s.meaning)),
          const SizedBox(height: 10),
          Text('${s.code} • ${context.bi(s.category)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );

class SignsPage extends StatefulWidget {
  const SignsPage({super.key});

  @override
  State<SignsPage> createState() => _SignsPageState();
}

class _SignsPageState extends State<SignsPage> {
  SignGroup group = SignGroup.regulatory;

  @override
  Widget build(BuildContext context) {
    final content = context.watch<AppState>().content;
    final list = content.signs.where((s) => s.group == group).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Body(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (content.signLessons.isNotEmpty)
            Card(
              child: ListTile(
                key: const Key('sign_lessons_tile'),
                leading: const Icon(Icons.school, color: kGreen),
                title: Text(context.tr('Masomo ya alama, michoro na taa', 'Lessons on signs, markings and signals'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(context.tr('Masomo ${content.signLessons.length} kutoka Mwongozo wa Alama za Barabarani',
                    '${content.signLessons.length} lessons from A Guide to Traffic Signing')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignLessonsPage())),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('sign_quiz_btn'),
            icon: const Icon(Icons.style),
            style: FilledButton.styleFrom(backgroundColor: kYellow, foregroundColor: Colors.black),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignQuizPage())),
            label: Text(context.tr('Jaribio la kadi za alama', 'Sign flashcard quiz')),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final g in SignGroup.values)
              ChoiceChip(
                key: Key('sign_group_${g.name}'),
                label: Text(
                    '${signGroupLabel(context, g)} (${content.signs.where((s) => s.group == g).length})'),
                selected: group == g,
                onSelected: (_) => setState(() => group = g),
              ),
          ]),
          const SizedBox(height: 12),
          GridView.extent(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            maxCrossAxisExtent: 180,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: .8,
            children: [
              for (final s in list)
                Card(
                  child: InkWell(
                    key: Key('sign_${s.code}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showSignDetails(context, s),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        SignImage(sign: s, size: 80),
                        const SizedBox(height: 8),
                        Text(context.bi(s.name), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text(s.code, style: const TextStyle(color: Colors.black45, fontSize: 11)),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${context.tr('Chanzo', 'Source')}: ${context.bi(content.signSource)}',
            style: const TextStyle(color: Colors.black45, fontSize: 12),
          ),
        ]),
      ),
    ]);
  }
}

/// The list of sign lessons.
class SignLessonsPage extends StatelessWidget {
  const SignLessonsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lessons = context.watch<AppState>().content.signLessons;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Masomo ya alama', 'Sign lessons')), actions: const [LangSwitch()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < lessons.length; i++)
              Card(
                child: ListTile(
                  key: Key('sign_lesson_${lessons[i].id}'),
                  leading: CircleAvatar(backgroundColor: kGreen, foregroundColor: Colors.white, child: Text('${i + 1}')),
                  title: Text(context.bi(lessons[i].title)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => SignLessonPage(lesson: lessons[i]))),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class SignLessonPage extends StatelessWidget {
  final SignLesson lesson;
  const SignLessonPage({super.key, required this.lesson});

  @override
  Widget build(BuildContext context) {
    final content = context.watch<AppState>().content;
    final signs = [for (final c in lesson.signs) ?content.sign(c)];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Somo la alama', 'Sign lesson')), actions: const [LangSwitch()]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Body(
          maxWidth: 700,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.bi(lesson.title),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (signs.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(spacing: 12, runSpacing: 12, children: [
                for (final s in signs)
                  InkWell(
                    onTap: () => showSignDetails(context, s),
                    child: SizedBox(
                      width: 96,
                      child: Column(children: [
                        SignImage(sign: s, size: 72),
                        const SizedBox(height: 4),
                        Text(context.bi(s.name),
                            textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ]),
                    ),
                  ),
              ]),
            ],
            const SizedBox(height: 16),
            Text(context.bi(lesson.body), style: const TextStyle(fontSize: 18, height: 1.5)),
            const SizedBox(height: 24),
            Text('${context.tr('Chanzo', 'Source')}: ${context.bi(content.signSource)}, ${lesson.ref}',
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
          ]),
        ),
      ),
    );
  }
}

class SignQuizPage extends StatefulWidget {
  const SignQuizPage({super.key});

  @override
  State<SignQuizPage> createState() => _SignQuizPageState();
}

class _SignQuizPageState extends State<SignQuizPage> {
  final rng = Random();
  late final List<RoadSign> all = context.read<AppState>().content.signs;
  late final List<RoadSign> deck = (List.of(all)..shuffle(rng)).take(10).toList();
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
    final card = deck[i];
    // Wrong answers come from the same group first, so the shape alone does not give the answer away.
    final same = all.where((s) => s != card && s.group == card.group).toList()..shuffle(rng);
    final rest = all.where((s) => s != card && s.group != card.group).toList()..shuffle(rng);
    final wrong = <RoadSign>[];
    for (final s in [...same, ...rest]) {
      if (wrong.length == 3) break;
      if (s.name.en != card.name.en && wrong.every((w) => w.name.en != s.name.en)) wrong.add(s);
    }
    options = [card, ...wrong]..shuffle(rng);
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
                  Center(child: SignImage(sign: deck[i], size: 160)),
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
