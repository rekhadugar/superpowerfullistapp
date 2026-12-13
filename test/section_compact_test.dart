import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/providers/list_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a store header compacts only that store', (tester) async {
    final provider = ListProvider();

    provider.toggleSectionCompact('Costco');
    expect(provider.sectionIsCompact('Costco'), isTrue);
    expect(provider.sectionIsCompact('Target'), isFalse);
    expect(provider.isCompactView, isFalse);

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump();
    expect(provider.sectionReveal('Costco'), 0);
    expect(provider.sectionReveal('Target'), 1);

    provider.toggleCompactView();
    expect(provider.isCompactView, isTrue);
    expect(provider.sectionIsCompact('Costco'), isTrue);
    expect(provider.sectionIsCompact('Target'), isTrue);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump();
    provider.dispose();
  });
}
