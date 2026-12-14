import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/item_layout_engine.dart';
import 'package:listicle_v2/engine/sort_mode_engine.dart';
import 'package:listicle_v2/engine/sticky_header_engine.dart';
import 'package:listicle_v2/models/list_item.dart';
import 'package:listicle_v2/theme/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a short title with no tags uses one title line and no tag rows', () {
    final metrics = ItemLayoutEngine.measure(
      title: 'Milk',
      tags: const [],
      viewportWidth: 400,
      textScale: 1,
    );

    expect(metrics, isNotNull);
    expect(metrics!.nWrap, 0);
    expect(metrics.nTagRows, 0);
  });

  test('the same title measures the same wrap for a list and a shopping trip', () {
    const title = 'A very long grocery name that should wrap onto another line in a narrow row';
    final list = ItemLayoutEngine.measure(
      title: title,
      tags: const ['Organic'],
      viewportWidth: 320,
      textScale: 1,
    );
    final shopping = ItemLayoutEngine.measure(
      title: title,
      tags: const ['Organic'],
      viewportWidth: 320,
      textScale: 1,
    );

    expect(shopping, isNotNull);
    expect(list, isNotNull);
    expect(shopping!.nWrap, list!.nWrap);
    expect(shopping.nTagRows, list.nTagRows);
    expect(list.nTagRows, greaterThan(0));
  });

  test('the name band leaves a short gap before the shop pill', () {
    final geometry = FluidGeometry(1);

    expect(
      geometry.itemNameBandHeight(0),
      AppConstants.cardTopPadding + geometry.iconSize + AppConstants.titleBadgeGap,
    );
    expect(AppConstants.titleBadgeGap, 4);

    final namedStore = StickyHeaderEngine.calculateSpatialCache([
      ListItem(id: '1', title: 'Milk', type: 'Costco'),
      ListItem(id: '2', title: 'Eggs', type: 'Costco'),
    ]);
    expect(namedStore[1], geometry.itemNameBandHeight(0) + geometry.attributeRowHeight);

    final anyStore = StickyHeaderEngine.calculateSpatialCache([
      ListItem(id: '1', title: 'Milk'),
      ListItem(id: '2', title: 'Eggs'),
    ]);
    expect(
      anyStore[1],
      (AppConstants.nameRowVerticalPadding * 2) + geometry.iconSize,
    );

    final groupedByStore = StickyHeaderEngine.calculateSpatialCache(
      [
        ListItem(id: '1', title: 'Milk'),
        ListItem(id: '2', title: 'Eggs'),
      ],
      sortMode: SortMode.types,
    );
    expect(groupedByStore[1], geometry.itemNameBandHeight(0) + geometry.attributeRowHeight);
  });

  test('a collapsing row keeps a matching share of the scroll height', () {
    final full = StickyHeaderEngine.calculateSpatialCache([
      ListItem(id: '1', title: 'Milk', type: 'Costco'),
      ListItem(id: '2', title: 'Eggs', type: 'Costco'),
    ]);
    final half = StickyHeaderEngine.calculateSpatialCache(
      [
        ListItem(id: '1', title: 'Milk', type: 'Costco'),
        ListItem(id: '2', title: 'Eggs', type: 'Costco'),
      ],
      heightFactors: const {'1': 0.5},
    );
    expect(half[1], full[1] * 0.5);
  });

  test('one compact section shortens only that section\'s rows', () {
    final geometry = FluidGeometry(1);
    final open = geometry.listItemHeight(
      nWrap: 0,
      showContextBadge: true,
      showTagRows: false,
      nTagRows: 0,
      pillReveal: 1,
    );
    final compact = geometry.listItemHeight(
      nWrap: 0,
      showContextBadge: true,
      showTagRows: false,
      nTagRows: 0,
      pillReveal: 0,
    );
    final display = [
      'Costco',
      ListItem(id: '1', title: 'Milk', type: 'Costco'),
      'Target',
      ListItem(id: '2', title: 'Eggs', type: 'Target'),
      ListItem(id: '3', title: 'Bread', type: 'Target'),
    ];
    final mixed = StickyHeaderEngine.calculateSpatialCache(
      display,
      pillReveals: const {'1': 0},
    );
    expect(mixed[2] - mixed[1], compact);
    expect(mixed[4] - mixed[3], open);
  });

  test('a pill row eases halfway between the open height and the compact height', () {
    final geometry = FluidGeometry(1);
    double height(double reveal) => geometry.listItemHeight(
          nWrap: 0,
          showContextBadge: true,
          showTagRows: false,
          nTagRows: 0,
          pillReveal: reveal,
        );

    final open = height(1);
    final compact = height(0);
    expect(open, greaterThan(compact));
    expect(height(0.5), closeTo((open + compact) / 2, 0.001));

    double bare(double reveal) => geometry.listItemHeight(
          nWrap: 0,
          showContextBadge: false,
          showTagRows: false,
          nTagRows: 0,
          pillReveal: reveal,
        );
    expect(bare(0), bare(1));
  });

  test('the title width is the row after the checkbox and the gap beside it', () {
    const viewport = 400.0;
    final geometry = FluidGeometry(1);

    expect(
      geometry.titleAvailableWidth(viewport),
      viewport -
          (AppConstants.horizontalPadding * 2) -
          AppConstants.checkSlotWidth -
          AppConstants.checkTitleGap,
    );
    expect(
      geometry.tagAvailableWidth(viewport),
      viewport - (AppConstants.horizontalPadding * 2) - geometry.pillIconNameOffset,
    );
    expect(
      geometry.pillIconNameOffset,
      AppConstants.checkSlotWidth + AppConstants.checkTitleGap - AppConstants.badgeHorizontalPadding,
    );
    expect(geometry.checkHitTargetWidth, AppConstants.checkSlotWidth * 1.15);
    expect(geometry.checkHitTargetHeight(0), geometry.titleRowHeight(0) * 1.15);
  });
}
