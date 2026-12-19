import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  en('en', 'English', 'Bahasa Inggeris'),
  ms('ms', 'Bahasa Melayu', 'Malay');

  const AppLanguage(this.code, this.label, this.subtitle);
  final String code;
  final String label;
  final String subtitle;
  Locale get locale => Locale(code);
}

class AppLocaleController extends ChangeNotifier {
  static const _prefKey = 'mosqscape.language.v1';
  AppLanguage _language = AppLanguage.en;

  AppLanguage get language => _language;
  bool get isMalay => _language == AppLanguage.ms;

  String tr(String en, String ms) => isMalay ? ms : en;

  Future<void> load() async {
    try {
      final code = (await SharedPreferences.getInstance()).getString(_prefKey);
      if (code != null) {
        _language = AppLanguage.values.firstWhere(
          (l) => l.code == code,
          orElse: () => AppLanguage.en,
        );
        notifyListeners();
      }
    } catch (_) {
      // Keep default English locale when storage is unavailable.
    }
  }

  Future<void> setLanguage(AppLanguage next) async {
    if (_language == next) return;
    _language = next;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setString(
        _prefKey,
        next.code,
      );
    } catch (_) {}
  }
}

class LocaleScope extends InheritedNotifier<AppLocaleController> {
  const LocaleScope({
    super.key,
    required AppLocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppLocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LocaleScope>();
    return scope?.notifier ?? _fallback;
  }

  static final _fallback = AppLocaleController();
}
