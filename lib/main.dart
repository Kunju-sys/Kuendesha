import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend/backend.dart';
import 'backend/local_backend.dart';
import 'backend/supabase_backend.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/content.dart';
import 'screens/root.dart';

/// Pass these at build time to use the online backend:
///   flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Without them the app runs fully on the device.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final content = await Content.load();
  Backend backend;
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
    backend = SupabaseBackend();
  } else {
    backend = LocalBackend(prefs);
  }
  final state = AppState(prefs: prefs, backend: backend, content: content);
  await state.init();
  runApp(KuendeshaApp(state: state));
}

class KuendeshaApp extends StatelessWidget {
  final AppState state;
  const KuendeshaApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: Consumer<AppState>(
        builder: (context, s, _) => MaterialApp(
          title: 'Kuendesha',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: Locale(s.lang),
          supportedLocales: const [Locale('sw'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Root(),
        ),
      ),
    );
  }
}
