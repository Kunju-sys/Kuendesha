import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/content.dart';

/// The picture of an official road sign, taken from A Guide to Traffic Signing (2009).
class SignImage extends StatelessWidget {
  final RoadSign sign;
  final double size;
  const SignImage({super.key, required this.sign, this.size = 96});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          sign.image,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          semanticLabel: sign.name.en,
          errorBuilder: (_, _, _) => Center(child: Text(sign.code)),
        ),
      );
}

/// The sign a question asks about, or nothing when the question has none.
class QuestionSign extends StatelessWidget {
  final String? code;
  final double size;
  const QuestionSign({super.key, required this.code, this.size = 140});

  @override
  Widget build(BuildContext context) {
    final sign = context.read<AppState>().content.sign(code);
    if (sign == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(child: SignImage(key: Key('qsign_${sign.code}'), sign: sign, size: size)),
    );
  }
}
