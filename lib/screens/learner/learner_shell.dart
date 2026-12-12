import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../root.dart';
import 'bookings.dart';
import 'home.dart';
import 'modules.dart';
import 'signs.dart';
import 'tests.dart';

class LearnerShell extends StatelessWidget {
  const LearnerShell({super.key});

  @override
  Widget build(BuildContext context) => RoleShell(
        title: context.tr('Mwanafunzi', 'Learner'),
        dests: [
          Dest(Icons.home, context.tr('Nyumbani', 'Home'), const HomePage()),
          Dest(Icons.menu_book, context.tr('Moduli', 'Modules'), const ModulesPage()),
          Dest(Icons.quiz, context.tr('Mitihani', 'Tests'), const TestsPage()),
          Dest(Icons.traffic, context.tr('Alama', 'Signs'), const SignsPage()),
          Dest(Icons.event, context.tr('Miadi', 'Bookings'), const BookingsPage()),
        ],
      );
}
