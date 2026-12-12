import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../backend/models.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../widgets/common.dart';
import 'admin/admin_shell.dart';
import 'instructor/instructor_shell.dart';
import 'learner/learner_shell.dart';
import 'profile.dart';
import 'sign_in.dart';

/// Chooses what to show: language picker, sign-in, or the shell for the user's role.
class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (!s.langChosen) return const LanguagePage();
    final u = s.user;
    if (u == null) return const SignInPage();
    return switch (u.role) {
      Role.learner => const LearnerShell(),
      Role.instructor => const InstructorShell(),
      Role.schoolAdmin || Role.reviewer => const AdminShell(),
    };
  }
}

class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      backgroundColor: kGreen,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Icon(Icons.directions_car_filled, size: 72, color: kYellow),
                const SizedBox(height: 12),
                const Text('Kuendesha',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Jifunze udereva, jipime, weka miadi.\nLearn to drive, test yourself, book lessons.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 36),
                const Text('Chagua lugha / Choose language',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white)),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('lang_sw'),
                  style: FilledButton.styleFrom(backgroundColor: kYellow, foregroundColor: Colors.black),
                  onPressed: () => s.setLang('sw'),
                  child: const Text('Kiswahili'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('lang_en'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white)),
                  onPressed: () => s.setLang('en'),
                  child: const Text('English'),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// One destination in a role shell.
class Dest {
  final IconData icon;
  final String label;
  final Widget page;
  Dest(this.icon, this.label, this.page);
}

/// Bottom navigation on phones, side rail on wide screens (Windows).
class RoleShell extends StatefulWidget {
  final List<Dest> dests;
  final String title;
  const RoleShell({super.key, required this.dests, required this.title});

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int i = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final d = widget.dests;
    if (i >= d.length) i = 0;
    final appBar = AppBar(
      title: Text(d[i].label),
      actions: [
        const LangSwitch(),
        IconButton(
          tooltip: context.tr('Wasifu', 'Profile'),
          icon: const Icon(Icons.account_circle),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
        ),
      ],
    );
    if (wide) {
      return Scaffold(
        appBar: appBar,
        body: Row(children: [
          NavigationRail(
            selectedIndex: i,
            onDestinationSelected: (v) => setState(() => i = v),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
            ),
            destinations: [for (final x in d) NavigationRailDestination(icon: Icon(x.icon), label: Text(x.label))],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: d[i].page),
        ]),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: d[i].page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: [for (final x in d) NavigationDestination(icon: Icon(x.icon), label: x.label)],
      ),
    );
  }
}
