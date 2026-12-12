import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../backend/models.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../widgets/common.dart';
import 'sign_in.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController name, licence;
  DateTime? expiry;

  @override
  void initState() {
    super.initState();
    final u = context.read<AppState>().user!;
    name = TextEditingController(text: u.name);
    licence = TextEditingController(text: u.licenceNumber ?? '');
    expiry = u.licenceExpiry;
  }

  Future<void> save() async {
    final s = context.read<AppState>();
    try {
      final u = await s.backend.updateProfile(
          s.user!.copyWith(name: name.text.trim(), licenceNumber: licence.text.trim(), licenceExpiry: expiry));
      s.setUser(u);
      if (mounted) toast(context, context.tr('Imehifadhiwa', 'Saved'));
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    final daysLeft = expiry?.difference(DateTime.now()).inDays;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Wasifu na mipangilio', 'Profile and settings')), actions: const [LangSwitch()]),
      body: ListView(children: [
        Body(
          maxWidth: 600,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ListTile(
                leading: const CircleAvatar(backgroundColor: kGreen, child: Icon(Icons.person, color: Colors.white)),
                title: Text(u.name),
                subtitle: Text('${u.phone} • ${roleLabel(context, u.role)}'),
              ),
              const SizedBox(height: 8),
              TextField(controller: name, decoration: InputDecoration(labelText: context.tr('Jina', 'Name'))),
              if (u.role == Role.learner) ...[
                SectionTitle(context.tr('Leseni ya kujifunzia', 'Learner licence')),
                TextField(
                  controller: licence,
                  decoration: InputDecoration(labelText: context.tr('Namba ya leseni ya kujifunzia', 'Learner licence number')),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('Tarehe ya kuisha', 'Expiry date')),
                  subtitle: Text(expiry == null ? '-' : fmtDate(expiry!, context.lang)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDate: expiry ?? DateTime.now().add(const Duration(days: 90)),
                    );
                    if (d != null) setState(() => expiry = d);
                  },
                ),
                if (daysLeft != null && daysLeft <= 21)
                  Card(
                    color: daysLeft < 0 ? const Color(0xFFFFEBEE) : const Color(0xFFFFF8E1),
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber),
                      title: Text(daysLeft < 0
                          ? context.tr('Leseni yako ya kujifunzia imeisha muda.', 'Your learner licence has expired.')
                          : context.tr('Leseni yako ya kujifunzia inaisha baada ya siku $daysLeft.',
                              'Your learner licence expires in $daysLeft days.')),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              FilledButton(onPressed: save, child: Text(context.tr('Hifadhi', 'Save'))),
              SectionTitle(context.tr('Lugha', 'Language')),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'sw', label: Text('Kiswahili')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {s.lang},
                onSelectionChanged: (v) => s.setLang(v.first),
              ),
              if (s.canPreviewDrafts) ...[
                SectionTitle(context.tr('Maswali', 'Questions')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.previewDrafts,
                  onChanged: s.setPreviewDrafts,
                  title: Text(context.tr('Jaribu maswali ambayo bado hayajaidhinishwa', 'Preview questions not yet approved')),
                  subtitle: Text(context.tr(
                      'Kwa mhakiki tu, kwenye kifaa hiki. Wanafunzi huona maswali yaliyoidhinishwa pekee.',
                      'Reviewers only, on this device. Learners only ever see approved questions.')),
                ),
              ],
              SectionTitle(context.tr('Kuhusu', 'About')),
              Text(
                s.backend.isRemote
                    ? context.tr('Imeunganishwa na seva: miadi na matokeo yanashirikiwa.',
                        'Connected to the server: bookings and results are shared.')
                    : context.tr('Hali ya kifaa hiki: data inakaa kwenye kifaa hiki tu.',
                        'On-device mode: data stays on this device only.'),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('Maudhui: ${s.content.curriculumSource}; ${s.content.bookSource}.',
                    'Content: ${s.content.curriculumSource}; ${s.content.bookSource}.'),
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await s.signOut();
                  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                },
                label: Text(context.tr('Toka', 'Sign out')),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
