import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/review/review_service.dart';

import '../../support/memory_store.dart';
import '../../support/review_fakes.dart';

void main() {
  late MemoryStore store;
  late FakeReviewPrompter prompter;
  late DateTime now;
  var version = '1.0.0';

  ReviewService service() => ReviewService(
    store: store,
    prompter: prompter,
    appVersion: () async => version,
    now: () => now,
  );

  setUp(() {
    store = MemoryStore();
    prompter = FakeReviewPrompter();
    now = DateTime(2026, 1, 1, 12);
    version = '1.0.0';
  });

  void pass(Duration time) => now = now.add(time);

  /// Opens a server once a day for [days] days, [apart] days between them.
  Future<void> use(int days, {int apart = 1}) async {
    for (var i = 0; i < days; i++) {
      await service().recordUse();
      pass(Duration(days: apart));
    }
  }

  test('does not ask a new user', () async {
    await service().askIfDue();
    await use(1);
    await service().askIfDue();
    expect(prompter.requests, 0);
  });

  test('wants enough different days of use', () async {
    for (var i = 0; i < 20; i++) {
      await service().recordUse();
    }
    pass(const Duration(days: 30));
    await service().askIfDue();
    expect(prompter.requests, 0);

    await use(3);
    await service().askIfDue();
    expect(prompter.requests, 0, reason: 'four days of use');

    await use(1);
    await service().askIfDue();
    expect(prompter.requests, 1);
  });

  test('wants a week since the first use', () async {
    await use(5);
    await service().askIfDue();
    expect(prompter.requests, 0);

    pass(const Duration(days: 2));
    await service().askIfDue();
    expect(prompter.requests, 1);
  });

  test('asks once per version, months apart', () async {
    await use(5, apart: 2);
    await service().askIfDue();
    await service().askIfDue();
    expect(prompter.requests, 1);

    version = '1.1.0';
    pass(const Duration(days: 119));
    await service().askIfDue();
    expect(prompter.requests, 1, reason: 'too soon');

    version = '1.0.0';
    pass(const Duration(days: 2));
    await service().askIfDue();
    expect(prompter.requests, 1, reason: 'the same version');

    version = '1.1.0';
    await service().askIfDue();
    expect(prompter.requests, 2);
  });

  test('gives up after three times', () async {
    await use(5, apart: 2);
    for (var i = 0; i < 6; i++) {
      version = '1.$i.0';
      await service().askIfDue();
      pass(const Duration(days: 200));
    }
    expect(prompter.requests, ReviewService.maxAsks);
  });

  test('keeps its turn where the phone cannot be asked', () async {
    await use(5, apart: 2);
    prompter.available = false;
    await service().askIfDue();
    prompter.available = true;
    await service().askIfDue();
    expect(prompter.requests, 1);
  });

  test('a failing store sheet is not tried again and throws nothing', () async {
    await use(5, apart: 2);
    prompter.failure = StateError('no store');
    await service().askIfDue();
    prompter.failure = null;
    await service().askIfDue();
    expect(prompter.requests, 0);
  });

  test('damaged data starts over', () async {
    store.values[ReviewService.storageKey] = 'not json';
    await service().askIfDue();
    await use(5, apart: 2);
    await service().askIfDue();
    expect(prompter.requests, 1);
  });

  test('storage that cannot be read asks nothing and throws nothing', () async {
    final flaky = FlakyStore()..failReads = 2;
    final service = ReviewService(
      store: flaky,
      prompter: prompter,
      appVersion: () async => version,
    );
    await service.recordUse();
    await service.askIfDue();
    expect(prompter.requests, 0);
  });
}
