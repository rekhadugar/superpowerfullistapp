import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/providers/list_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> runMotion(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('a store header compacts only that store', (tester) async {
    final provider = ListProvider();

    provider.toggleSectionCompact('Costco');
    expect(provider.sectionIsCompact('Costco'), isTrue);
    expect(provider.sectionIsCompact('Target'), isFalse);
    expect(provider.isCompactView, isFalse);
    expect(provider.sectionReveal('Costco'), 1);

    await runMotion(tester);
    expect(provider.sectionReveal('Costco'), 0);
    expect(provider.sectionReveal('Target'), 1);

    provider.toggleCompactView();
    expect(provider.isCompactView, isTrue);
    expect(provider.sectionIsCompact('Costco'), isTrue);
    expect(provider.sectionIsCompact('Target'), isTrue);
    await runMotion(tester);
    provider.dispose();
  });

  testWidgets('a section tap leaves the other sections still', (tester) async {
    final provider = ListProvider();

    provider.toggleCompactView();
    await runMotion(tester);
    provider.toggleCompactView();
    await runMotion(tester);
    expect(provider.compactReveal, 1);

    final other = <double>[];
    provider.addListener(() => other.add(provider.sectionReveal('Target')));
    provider.toggleSectionCompact('Costco');
    await runMotion(tester);

    expect(other, isNotEmpty);
    expect(other.every((reveal) => reveal == 1), isTrue);
    expect(provider.sectionReveal('Target'), 1);
    expect(provider.sectionReveal('Costco'), 0);
    provider.dispose();
  });

  testWidgets('the first section tap starts from the open height', (tester) async {
    final provider = ListProvider();

    provider.toggleSectionCompact('Costco');
    expect(provider.sectionIsCompact('Costco'), isTrue);
    expect(provider.sectionReveal('Costco'), 1);

    await tester.pump(const Duration(milliseconds: 16));
    expect(provider.sectionReveal('Costco'), 1);

    await runMotion(tester);
    expect(provider.sectionReveal('Costco'), 0);
    provider.dispose();
  });

  testWidgets('the first section expand starts from the compact height', (tester) async {
    final provider = ListProvider();

    provider.toggleCompactView();
    await runMotion(tester);
    expect(provider.compactReveal, 0);

    provider.toggleSectionCompact('Costco');
    expect(provider.sectionIsCompact('Costco'), isFalse);
    expect(provider.sectionReveal('Costco'), 0);

    await runMotion(tester);
    expect(provider.sectionReveal('Costco'), 1);
    provider.dispose();
  });
}
