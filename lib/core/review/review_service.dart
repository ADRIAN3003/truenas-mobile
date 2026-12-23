import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../instances/instance_repository.dart';
import '../logging/app_log.dart';
import 'review_prompter.dart';

/// What the app remembers to decide when to ask for a rating.
class ReviewHistory {
  const ReviewHistory({
    this.firstUse,
    this.daysUsed = 0,
    this.lastDay,
    this.timesAsked = 0,
    this.lastAsked,
    this.lastAskedVersion,
  });

  factory ReviewHistory.fromJson(Map<String, dynamic> json) => ReviewHistory(
    firstUse: DateTime.tryParse(json['firstUse'] as String? ?? ''),
    daysUsed: json['daysUsed'] as int? ?? 0,
    lastDay: json['lastDay'] as String?,
    timesAsked: json['timesAsked'] as int? ?? 0,
    lastAsked: DateTime.tryParse(json['lastAsked'] as String? ?? ''),
    lastAskedVersion: json['lastAskedVersion'] as String?,
  );

  /// The first time a server was opened.
  final DateTime? firstUse;

  /// On how many different days a server was opened.
  final int daysUsed;

  /// The last of those days, `yyyy-mm-dd` in local time.
  final String? lastDay;

  final int timesAsked;
  final DateTime? lastAsked;

  /// The app version that asked last.
  final String? lastAskedVersion;

  Map<String, dynamic> toJson() => {
    'firstUse': firstUse?.toIso8601String(),
    'daysUsed': daysUsed,
    'lastDay': lastDay,
    'timesAsked': timesAsked,
    'lastAsked': lastAsked?.toIso8601String(),
    'lastAskedVersion': lastAskedVersion,
  };

  /// The history after a server was opened at [now].
  ReviewHistory usedAt(DateTime now) {
    final day = now.toIso8601String().substring(0, 10);
    if (day == lastDay) return this;
    return ReviewHistory(
      firstUse: firstUse ?? now,
      daysUsed: daysUsed + 1,
      lastDay: day,
      timesAsked: timesAsked,
      lastAsked: lastAsked,
      lastAskedVersion: lastAskedVersion,
    );
  }

  /// The history after the store was asked at [now] by [version].
  ReviewHistory askedAt(DateTime now, String version) => ReviewHistory(
    firstUse: firstUse,
    daysUsed: daysUsed,
    lastDay: lastDay,
    timesAsked: timesAsked + 1,
    lastAsked: now,
    lastAskedVersion: version,
  );

  /// Enough real use to have an opinion, and not asked lately: see the limits
  /// on [ReviewService].
  bool isDue(DateTime now, String version) {
    final first = firstUse;
    if (first == null || daysUsed < ReviewService.minDaysUsed) return false;
    if (now.difference(first) < ReviewService.minAge) return false;
    if (timesAsked >= ReviewService.maxAsks) return false;
    final asked = lastAsked;
    if (asked == null) return true;
    return version != lastAskedVersion &&
        now.difference(asked) >= ReviewService.minGap;
  }
}

/// Decides when to show the store's rating sheet, sparingly: after the app was
/// used on [minDaysUsed] different days over at least [minAge], then at most
/// once per version, [minGap] apart and [maxAsks] times in all. The stores add
/// their own limits on top.
class ReviewService {
  ReviewService({
    required this._store,
    required this._prompter,
    required this._appVersion,
    this._now = DateTime.now,
  });

  static const minDaysUsed = 5;
  static const minAge = Duration(days: 7);
  static const minGap = Duration(days: 120);
  static const maxAsks = 3;

  static const storageKey = 'review.v1';

  final KeyValueStore _store;
  final ReviewPrompter _prompter;
  final Future<String> Function() _appVersion;
  final DateTime Function() _now;

  /// Counts a day of use. Never throws: a rating is not worth an error.
  Future<void> recordUse() => _quietly(() async {
    final history = await _load();
    final next = history.usedAt(_now());
    if (!identical(next, history)) await _save(next);
  });

  /// Shows the store's sheet if the time has come. Never throws.
  Future<void> askIfDue() => _quietly(() async {
    final history = await _load();
    final version = await _appVersion();
    final now = _now();
    if (!history.isDue(now, version)) return;
    if (!await _prompter.isAvailable()) return;
    // Saved first, so a failure to save cannot make the app ask again and
    // again.
    await _save(history.askedAt(now, version));
    await _prompter.request();
  });

  Future<ReviewHistory> _load() async {
    final raw = await _store.read(storageKey);
    if (raw == null || raw.isEmpty) return const ReviewHistory();
    try {
      return ReviewHistory.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Damaged: start counting again.
      return const ReviewHistory();
    }
  }

  Future<void> _save(ReviewHistory history) =>
      _store.write(storageKey, jsonEncode(history.toJson()));

  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      AppLog.instance.warning('review', 'Rating prompt: $error');
    }
  }
}

/// Null when this build has no store to be rated on (the GitHub builds) and in
/// tests; `main` overrides it in the Google Play and App Store builds.
final reviewServiceProvider = Provider<ReviewService?>((ref) => null);

/// How long an open server's dashboard is left alone before the app may ask.
final reviewDelayProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 20),
);
