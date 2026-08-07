import 'dart:async';
import 'package:flutter/foundation.dart';

/// Utility class for debouncing repetitive rapid calls (such as search field keystrokes).
class Debouncer {
  Debouncer({this.milliseconds = 300});

  final int milliseconds;
  Timer? _timer;

  /// Delays the execution of [action] by [milliseconds]. Cancels any previously scheduled execution.
  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  /// Cancels active timer upon disposal.
  void dispose() {
    _timer?.cancel();
  }
}

