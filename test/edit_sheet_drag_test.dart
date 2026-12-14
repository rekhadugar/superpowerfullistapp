import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/edit_sheet_drag.dart';

void main() {
  test('a downward swipe dismisses and an upward swipe opens the sheet', () {
    expect(
      resolveEditSheetDrag(
        velocity: 600,
        startedFullScreen: false,
        currentHeight: 400,
        minHeight: 380,
        maxHeight: 700,
        screenHeight: 800,
      ),
      EditSheetDrag.dismiss,
    );
    expect(
      resolveEditSheetDrag(
        velocity: -600,
        startedFullScreen: false,
        currentHeight: 400,
        minHeight: 380,
        maxHeight: 700,
        screenHeight: 800,
      ),
      EditSheetDrag.expand,
    );
  });

  test('dragging past the close line dismisses from either height', () {
    expect(
      resolveEditSheetDrag(
        velocity: 0,
        startedFullScreen: true,
        currentHeight: 640,
        minHeight: 380,
        maxHeight: 700,
        screenHeight: 800,
      ),
      EditSheetDrag.dismiss,
    );
    expect(
      resolveEditSheetDrag(
        velocity: 0,
        startedFullScreen: false,
        currentHeight: 300,
        minHeight: 380,
        maxHeight: 700,
        screenHeight: 800,
      ),
      EditSheetDrag.dismiss,
    );
  });

  test('a short drag leaves the sheet where it started', () {
    expect(
      resolveEditSheetDrag(
        velocity: 0,
        startedFullScreen: false,
        currentHeight: 400,
        minHeight: 380,
        maxHeight: 700,
        screenHeight: 800,
      ),
      EditSheetDrag.stay,
    );
    expect(
      resolveEditSheetDrag(
        velocity: 0,
        startedFullScreen: true,
        currentHeight: 680,
        minHeight: 380,
        maxHeight: 700,
        screenHeight: 800,
      ),
      EditSheetDrag.stay,
    );
  });
}
