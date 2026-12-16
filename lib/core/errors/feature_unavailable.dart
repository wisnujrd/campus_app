/// Thrown by a repository provider when its feature has no backend
/// implementation in the current mode (Stage 4 is integrated per unit).
///
/// It extends [Error] so that Riverpod does not retry it: the feature stays
/// unavailable until the app runs in another mode.
final class FeatureUnavailable extends Error {
  FeatureUnavailable(this.feature);

  /// Short feature name, for logs only. Never shown to users.
  final String feature;

  @override
  String toString() => 'FeatureUnavailable: $feature has no backend yet.';
}
