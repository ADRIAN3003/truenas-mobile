import 'package:in_app_review/in_app_review.dart';

/// The store's own "rate this app" sheet (Google Play In-App Review, Apple's
/// `requestReview`). The store decides whether it really shows, and never says
/// whether it did or what the user chose.
abstract interface class ReviewPrompter {
  /// Whether this phone can be asked at all (e.g. it has Google Play).
  Future<bool> isAvailable();

  Future<void> request();
}

class StoreReviewPrompter implements ReviewPrompter {
  const StoreReviewPrompter();

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> request() => InAppReview.instance.requestReview();
}
