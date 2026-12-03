import 'dart:async';
import 'package:flutter/material.dart';

/// Rate limiter to prevent excessive API calls
class RateLimiter {
  final Map<String, Timer?> _debounceTimers = {};
  final Map<String, DateTime> _throttleTimestamps = {};

  /// Debounce: Execute after delay if no new calls
  void debounce(String key, Duration delay, VoidCallback action) {
    // Cancel existing timer
    _debounceTimers[key]?.cancel();

    // Create new timer
    _debounceTimers[key] = Timer(delay, () {
      action();
      _debounceTimers.remove(key);
    });
  }

  /// Throttle: Execute at most once per interval
  void throttle(String key, Duration interval, VoidCallback action) {
    final now = DateTime.now();
    final lastCall = _throttleTimestamps[key];

    if (lastCall == null || now.difference(lastCall) >= interval) {
      _throttleTimestamps[key] = now;
      action();
    } else {
      debugPrint('Throttled: $key (wait ${interval.inMilliseconds}ms)');
    }
  }

  /// Cancel all pending debounce timers
  void cancelAll() {
    for (var timer in _debounceTimers.values) {
      timer?.cancel();
    }
    _debounceTimers.clear();
  }

  /// Cancel specific debounce timer
  void cancel(String key) {
    _debounceTimers[key]?.cancel();
    _debounceTimers.remove(key);
  }
}

/// Global rate limiter instance
final rateLimiter = RateLimiter();
