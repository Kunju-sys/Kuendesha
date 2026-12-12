import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/app_state.dart';

/// SW | EN toggle used in app bars.
class LangSwitch extends StatelessWidget {
  final Color? color;
  const LangSwitch({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = color ?? Colors.white;
    Widget opt(String code, String label) => InkWell(
          onTap: () => s.setLang(code),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: s.lang == code ? kYellow : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: s.lang == code ? Colors.black : c, fontSize: 13)),
          ),
        );
    return Container(
      key: const Key('lang_switch'),
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(border: Border.all(color: c.withValues(alpha: .6)), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [opt('sw', 'SW'), opt('en', 'EN')]),
    );
  }
}

/// Constrains content width on wide (Windows) screens.
class Body extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const Body({super.key, required this.child, this.maxWidth = 820});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
          ?trailing,
        ]),
      );
}

class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyNote({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(children: [
          Icon(icon, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
        ]),
      );
}

/// Shows a FutureBuilder with a spinner and an error message.
class Loader<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  const Loader({super.key, required this.future, required this.builder});

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (context, snap) {
          if (snap.hasError) {
            return EmptyNote(
              icon: Icons.cloud_off,
              text: '${context.tr('Imeshindikana kupakia. Angalia mtandao.', 'Could not load. Check your connection.')}\n${snap.error}',
            );
          }
          if (!snap.hasData) return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
          return builder(context, snap.data as T);
        },
      );
}

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

String tzs(int amount) {
  final s = amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return 'TZS $s';
}
