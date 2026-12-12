import 'package:material_ui/material_ui.dart';

import '../backend/models.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

String statusLabel(BuildContext c, BookingStatus s) => switch (s) {
      BookingStatus.pending => c.tr('Inasubiri', 'Pending'),
      BookingStatus.accepted => c.tr('Imekubaliwa', 'Accepted'),
      BookingStatus.declined => c.tr('Imekataliwa', 'Declined'),
      BookingStatus.cancelled => c.tr('Imeghairiwa', 'Cancelled'),
      BookingStatus.done => c.tr('Imekamilika', 'Done'),
    };

Color statusColor(BookingStatus s) => switch (s) {
      BookingStatus.pending => kYellow,
      BookingStatus.accepted => kGreen,
      BookingStatus.done => Colors.blueGrey,
      _ => kRed,
    };

String kindLabel(BuildContext c, BookingKind k) =>
    k == BookingKind.lesson ? c.tr('Somo la udereva', 'Driving lesson') : c.tr('Mtihani wa majaribio', 'Mock test session');

class BookingTile extends StatelessWidget {
  final Booking b;
  final bool showLearner;
  final List<Widget> actions;
  const BookingTile({super.key, required this.b, this.showLearner = false, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(b.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(b.kind == BookingKind.lesson ? Icons.directions_car : Icons.quiz, color: kGreen),
            const SizedBox(width: 8),
            Expanded(child: Text(kindLabel(context, b.kind), style: const TextStyle(fontWeight: FontWeight.bold))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: c.withValues(alpha: .15), borderRadius: BorderRadius.circular(10)),
              child: Text(statusLabel(context, b.status), style: TextStyle(color: c == kYellow ? Colors.brown : c, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(fmtDateTime(b.start, context.lang)),
          Text(showLearner ? '${b.learnerName}  ${b.learnerPhone}' : '${context.tr('Mkufunzi', 'Instructor')}: ${b.instructorName}',
              style: const TextStyle(color: Colors.black54)),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(alignment: WrapAlignment.end, spacing: 8, children: actions),
          ],
        ]),
      ),
    );
  }
}
