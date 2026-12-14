import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/appearance.dart';

void main() {
  test('appearance keeps light, dark, and match phone', () {
    expect(appearanceFromStored(null), AppearanceChoice.matchPhone);
    expect(appearanceFromStored('nope'), AppearanceChoice.matchPhone);
    expect(appearanceFromStored('system'), AppearanceChoice.matchPhone);
    expect(appearanceFromStored('light'), AppearanceChoice.light);
    expect(appearanceFromStored('dark'), AppearanceChoice.dark);

    expect(appearanceStorageValue(AppearanceChoice.light), 'light');
    expect(appearanceStorageValue(AppearanceChoice.dark), 'dark');
    expect(appearanceStorageValue(AppearanceChoice.matchPhone), 'system');
    expect(appearanceFromStored(appearanceStorageValue(AppearanceChoice.dark)), AppearanceChoice.dark);

    expect(appearanceLabel(AppearanceChoice.light), 'Light');
    expect(appearanceLabel(AppearanceChoice.dark), 'Dark');
    expect(appearanceLabel(AppearanceChoice.matchPhone), 'Match phone');
  });
}
