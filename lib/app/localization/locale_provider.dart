import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// موفر اللغة (العربية ar كافتراضي / الإنجليزية en).
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => const Locale('ar');

  void setLocale(Locale locale) {
    state = locale;
  }

  void toggleLocale() {
    state = state.languageCode == 'ar'
        ? const Locale('en')
        : const Locale('ar');
  }
}

final localeProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);
