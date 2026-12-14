/// What a vertical drag on the edit sheet should do when the finger lifts.
enum EditSheetDrag { expand, stay, dismiss }

const double editSheetFlickVelocity = 500;
const double editSheetCloseSlop = 50;
const double editSheetExpandFraction = 0.70;

/// A fast swipe up opens the sheet. A fast swipe down, or a drag past the
/// close line, dismisses it. That dismiss does not write the draft.
EditSheetDrag resolveEditSheetDrag({
  required double velocity,
  required bool startedFullScreen,
  required double currentHeight,
  required double minHeight,
  required double maxHeight,
  required double screenHeight,
}) {
  if (velocity < -editSheetFlickVelocity) return EditSheetDrag.expand;
  if (velocity > editSheetFlickVelocity) return EditSheetDrag.dismiss;
  if (startedFullScreen) {
    if (currentHeight < maxHeight - editSheetCloseSlop) return EditSheetDrag.dismiss;
    return EditSheetDrag.stay;
  }
  if (currentHeight > screenHeight * editSheetExpandFraction) return EditSheetDrag.expand;
  if (currentHeight < minHeight - editSheetCloseSlop) return EditSheetDrag.dismiss;
  return EditSheetDrag.stay;
}
