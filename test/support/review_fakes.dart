import 'package:truenas_mobile/core/review/review_prompter.dart';

/// The store's rating sheet, without a store.
class FakeReviewPrompter implements ReviewPrompter {
  bool available = true;

  /// Set to make [request] fail, as a plugin without a store would.
  Object? failure;

  int requests = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> request() async {
    if (failure case final error?) throw error;
    requests++;
  }
}
