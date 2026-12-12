import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';

/// A piece of text in both app languages.
class Bi {
  final String sw;
  final String en;
  const Bi(this.sw, this.en);

  factory Bi.fromJson(dynamic j) =>
      j is Map ? Bi('${j['sw'] ?? ''}', '${j['en'] ?? j['sw'] ?? ''}') : Bi('$j', '$j');

  Map<String, String> toJson() => {'sw': sw, 'en': en};

  String of(String lang) => lang == 'en' ? en : sw;
}

extension Tr on BuildContext {
  /// Current language code: 'sw' or 'en'.
  String get lang => watch<AppState>().lang;

  /// Pick the Kiswahili or English string for the current language.
  String tr(String sw, String en) => lang == 'en' ? en : sw;

  String bi(Bi b) => b.of(lang);
}
