import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/content.dart';
import '../../widgets/common.dart';

/// All laws in the app.
class LawsPage extends StatelessWidget {
  const LawsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Sheria za barabarani', 'Road laws')), actions: const [LangSwitch()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Body(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _SummaryNotice(),
            for (final l in s.content.laws)
              Card(
                child: ListTile(
                  key: Key('law_${l.id}'),
                  leading: const Icon(Icons.gavel, color: kGreen),
                  title: Text(context.bi(l.title), style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(context.bi(l.about)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LawPage(law: l))),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// The sections of one law.
class LawPage extends StatelessWidget {
  final Law law;
  const LawPage({super.key, required this.law});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.bi(law.shortTitle)), actions: const [LangSwitch()]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Body(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(context.bi(law.title),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(context.bi(law.note), style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 12),
              for (var i = 0; i < law.sections.length; i++)
                Card(
                  child: ListTile(
                    key: Key('section_${law.id}_$i'),
                    title: Text(context.bi(law.sections[i].title)),
                    subtitle: Text(law.sections[i].ref),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => LawSectionPage(law: law, index: i))),
                  ),
                ),
            ]),
          ),
        ]),
      );
}

class LawSectionPage extends StatelessWidget {
  final Law law;
  final int index;
  const LawSectionPage({super.key, required this.law, required this.index});

  @override
  Widget build(BuildContext context) {
    final x = law.sections[index];
    return Scaffold(
      appBar: AppBar(title: Text(context.bi(law.shortTitle)), actions: const [LangSwitch()]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Body(
          maxWidth: 700,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.bi(x.title),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text(context.bi(x.body), style: const TextStyle(fontSize: 18, height: 1.5)),
            const SizedBox(height: 24),
            Text('${context.tr('Chanzo', 'Source')}: ${context.bi(law.title)}, ${x.ref}',
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
            const SizedBox(height: 16),
            const _SummaryNotice(),
          ]),
        ),
      ),
    );
  }
}

class _SummaryNotice extends StatelessWidget {
  const _SummaryNotice();

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFFFFF8E1),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(context.tr(
            'Huu ni muhtasari wa kujifunzia, si maandishi rasmi ya sheria. Sheria zinaweza kubadilika.',
            'This is a study summary, not the official text of the law. Laws can change.',
          )),
        ),
      );
}
