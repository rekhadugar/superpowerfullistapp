import 'canonical_aisles.dart';

/// Picks the aisle with the most votes.
///
/// A tie uses the earlier aisle in [canonicalAisles]. That keeps a bare name
/// such as shampoo on Personal Care when a pet listing ties it, and it keeps
/// meat ahead of a single meatless row when the counts are equal.
String winningAisle(Map<String, int> counts) {
  var best = '';
  var bestCount = -1;
  var bestIndex = canonicalAisles.length;
  counts.forEach((aisle, count) {
    if (count <= 0) return;
    final index = canonicalAisles.indexOf(aisle);
    if (index < 0) return;
    if (count > bestCount || (count == bestCount && index < bestIndex)) {
      best = aisle;
      bestCount = count;
      bestIndex = index;
    }
  });
  if (best.isEmpty) {
    throw StateError('No aisle votes');
  }
  return best;
}
