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

  testWidgets('a section tap leaves the other sections still', (tester) async {
    final provider = ListProvider();

    Future<void> runMotion() async {
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    provider.toggleCompactView();
    await runMotion();
    provider.toggleCompactView();
    await runMotion();
    expect(provider.compactReveal, 1);

    final other = <double>[];
    provider.addListener(() => other.add(provider.sectionReveal('Target')));
    provider.toggleSectionCompact('Costco');
    await runMotion();

    expect(other, isNotEmpty);
    expect(other.every((reveal) => reveal == 1), isTrue);
    expect(provider.sectionReveal('Target'), 1);
    expect(provider.sectionReveal('Costco'), 0);
    provider.dispose();
  });
}
