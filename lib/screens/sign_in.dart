import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../backend/models.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../widgets/common.dart';

String roleLabel(BuildContext c, Role r) => switch (r) {
      Role.learner => c.tr('Mwanafunzi', 'Learner'),
      Role.instructor => c.tr('Mkufunzi', 'Instructor'),
      Role.schoolAdmin => c.tr('Msimamizi wa shule', 'School admin'),
      Role.reviewer => c.tr('Mhakiki wa maswali', 'Question reviewer'),
    };

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final name = TextEditingController();
  final phone = TextEditingController(text: '+255');
  final code = TextEditingController();
  Role role = Role.learner;
  String? instructorId;
  bool codeSent = false;
  bool busy = false;

  Future<void> run(Future<void> Function() f) async {
    setState(() => busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) toast(context, '${context.tr('Imeshindikana', 'Failed')}: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool get phoneOk => RegExp(r'^\+?\d{9,15}$').hasMatch(phone.text.replaceAll(' ', ''));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final remote = s.backend.isRemote;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Ingia', 'Sign in')), actions: const [LangSwitch()]),
      body: SingleChildScrollView(
        child: Body(
          maxWidth: 480,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.directions_car_filled, size: 56, color: kGreen),
              const SizedBox(height: 8),
              Text(
                context.tr('Karibu Kuendesha', 'Welcome to Kuendesha'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('Tanzania • Daraja B (gari dogo)', 'Tanzania • Class B (private car)'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 24),
              if (remote) ..._remote(s) else ..._local(s),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _remote(AppState s) => [
        if (!codeSent) ...[
          TextField(
            controller: name,
            decoration: InputDecoration(labelText: context.tr('Jina lako', 'Your name')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: context.tr('Namba ya simu', 'Phone number'), hintText: '+2557XXXXXXXX'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy || !phoneOk
                ? null
                : () => run(() async {
                      await s.backend.sendOtp(phone.text.replaceAll(' ', ''));
                      setState(() => codeSent = true);
                    }),
            child: Text(context.tr('Tuma namba ya uthibitisho kwa SMS', 'Send SMS code')),
          ),
        ] else ...[
          Text(context.tr('Weka namba uliyotumiwa kwa SMS kwenda ${phone.text}', 'Enter the code sent by SMS to ${phone.text}')),
          const SizedBox(height: 12),
          TextField(
            controller: code,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: context.tr('Namba ya uthibitisho', 'Code')),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                      final u = await s.backend.verifyOtp(
                          phone: phone.text.replaceAll(' ', ''), code: code.text.trim(), name: name.text.trim());
                      s.setUser(u);
                    }),
            child: Text(context.tr('Ingia', 'Sign in')),
          ),
          TextButton(onPressed: () => setState(() => codeSent = false), child: Text(context.tr('Badilisha namba', 'Change number'))),
        ],
      ];

  List<Widget> _local(AppState s) => [
        Card(
          color: const Color(0xFFFFF8E1),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(context.tr(
              'Hali ya kifaa hiki: akaunti, miadi na matokeo yanahifadhiwa kwenye kifaa hiki tu. Unaweza kuingia kama mwanafunzi, mkufunzi au msimamizi ili kujaribu programu.',
              'On-device mode: accounts, bookings and results are kept on this device only. You can sign in as a learner, instructor or admin to try the app.',
            )),
          ),
        ),
        const SizedBox(height: 16),
        Text(context.tr('Wewe ni nani?', 'Who are you?'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in Role.values)
            ChoiceChip(
              key: Key('role_${r.name}'),
              label: Text(roleLabel(context, r)),
              selected: role == r,
              onSelected: (_) => setState(() => role = r),
            ),
        ]),
        const SizedBox(height: 16),
        if (role == Role.instructor)
          Loader(
            future: s.backend.instructors(),
            builder: (context, list) => DropdownButtonFormField<String>(
              initialValue: instructorId,
              decoration: InputDecoration(labelText: context.tr('Chagua jina lako', 'Choose your name')),
              items: [for (final i in list) DropdownMenuItem(value: i.id, child: Text(i.name))],
              onChanged: (v) => setState(() {
                instructorId = v;
                final i = list.firstWhere((x) => x.id == v);
                name.text = i.name;
                phone.text = i.phone;
              }),
            ),
          )
        else ...[
          TextField(
            key: const Key('name_field'),
            controller: name,
            decoration: InputDecoration(labelText: context.tr('Jina lako', 'Your name')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('phone_field'),
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: context.tr('Namba ya simu', 'Phone number')),
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('sign_in_btn'),
          onPressed: busy || name.text.trim().isEmpty || !phoneOk
              ? null
              : () => run(() async {
                    final u = await s.backend
                        .signInLocal(name: name.text.trim(), phone: phone.text.trim(), role: role);
                    s.setUser(u);
                  }),
          child: Text(context.tr('Endelea', 'Continue')),
        ),
      ];
}
