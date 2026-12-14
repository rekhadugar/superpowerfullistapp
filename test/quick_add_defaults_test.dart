import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/quick_add_defaults.dart';

void main() {
  test('a unit written in the name wins over the default', () {
    expect(unitWhenUnsaid('lbs', fallback: 'pcs'), 'lbs');
    expect(unitWhenUnsaid(null, fallback: 'gal'), 'gal');
    expect(unitWhenUnsaid('  ', fallback: ''), 'pcs');
    expect(unitWhenUnsaid(null), 'pcs');
  });

  test('a saved list wins, then the last list, then the first', () {
    expect(
      destinationWhenUnsaid(memberIds: const ['a', 'b'], preferredId: 'b', lastUsedId: 'a'),
      'b',
    );
    expect(
      destinationWhenUnsaid(memberIds: const ['a', 'b'], preferredId: 'gone', lastUsedId: 'b'),
      'b',
    );
    expect(
      destinationWhenUnsaid(memberIds: const ['a', 'b'], preferredId: null, lastUsedId: null),
      'a',
    );
    expect(
      destinationWhenUnsaid(memberIds: const [], preferredId: 'a', lastUsedId: 'a'),
      isNull,
    );
  });

  test('pieces is the first offered unit', () {
    expect(quickAddUnits.first, 'pcs');
  });
}
