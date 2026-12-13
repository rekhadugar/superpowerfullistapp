import 'dart:math' as math;
import 'dart:ui';

import 'lists_tab_destination.dart';

/// Motion between the open list and the Lists selection page.
/// Slide is the current side motion and stays the default.
enum ListPickerTransition { slide, slideUp, slideDown, flip, zoomIn, zoomOut, cardZoom }

/// A missing or unknown value stays on the side slide.
ListPickerTransition listPickerTransitionFromStored(String? raw) {
  switch (raw) {
    case 'slide_up':
      return ListPickerTransition.slideUp;
    case 'slide_down':
      return ListPickerTransition.slideDown;
    case 'flip':
      return ListPickerTransition.flip;
    case 'zoom_in':
      return ListPickerTransition.zoomIn;
    case 'zoom_out':
      return ListPickerTransition.zoomOut;
    case 'card_zoom':
      return ListPickerTransition.cardZoom;
    default:
      return ListPickerTransition.slide;
  }
}

String listPickerTransitionStorageValue(ListPickerTransition choice) {
  switch (choice) {
    case ListPickerTransition.slide:
      return 'slide';
    case ListPickerTransition.slideUp:
      return 'slide_up';
    case ListPickerTransition.slideDown:
      return 'slide_down';
    case ListPickerTransition.flip:
      return 'flip';
    case ListPickerTransition.zoomIn:
      return 'zoom_in';
    case ListPickerTransition.zoomOut:
      return 'zoom_out';
    case ListPickerTransition.cardZoom:
      return 'card_zoom';
  }
}

String listPickerTransitionLabel(ListPickerTransition choice) {
  switch (choice) {
    case ListPickerTransition.slide:
      return 'Slide';
    case ListPickerTransition.slideUp:
      return 'Slide up';
    case ListPickerTransition.slideDown:
      return 'Slide down';
    case ListPickerTransition.flip:
      return 'Flip';
    case ListPickerTransition.zoomIn:
      return 'Zoom in';
    case ListPickerTransition.zoomOut:
      return 'Zoom out';
    case ListPickerTransition.cardZoom:
      return 'From card';
  }
}

/// Where one Lists page sits while the picker moves.
/// `t` is 0 on the open list and 1 when the selection page covers it.
class ListPickerPose {
  final Offset translation;
  final double scale;
  final double opacity;
  final double rotationY;

  const ListPickerPose({
    this.translation = Offset.zero,
    this.scale = 1,
    this.opacity = 1,
    this.rotationY = 0,
  });
}

const double listPickerPerspective = 0.0012;
const double listPickerZoom = 0.16;

ListPickerPose listPickerListPose(ListPickerTransition kind, double t) {
  final p = t.clamp(0.0, 1.0);
  switch (kind) {
    case ListPickerTransition.slide:
      return ListPickerPose(translation: ListPickerSlide.listOffset(p));
    case ListPickerTransition.slideUp:
      return ListPickerPose(translation: Offset(0, -p));
    case ListPickerTransition.slideDown:
      return ListPickerPose(translation: Offset(0, p));
    case ListPickerTransition.flip:
      return ListPickerPose(
        rotationY: (p < 0.5 ? p : 0.5) * math.pi,
        opacity: p < 0.5 ? 1 : 0,
      );
    case ListPickerTransition.zoomIn:
      return ListPickerPose(scale: 1 + listPickerZoom * p, opacity: 1 - p);
    case ListPickerTransition.zoomOut:
      return ListPickerPose(scale: 1 - listPickerZoom * p, opacity: 1 - p);
    case ListPickerTransition.cardZoom:
      return const ListPickerPose();
  }
}

ListPickerPose listPickerSelectionPose(ListPickerTransition kind, double t) {
  final p = t.clamp(0.0, 1.0);
  switch (kind) {
    case ListPickerTransition.slide:
      return ListPickerPose(translation: ListPickerSlide.selectionOffset(p));
    case ListPickerTransition.slideUp:
      return ListPickerPose(translation: Offset(0, 1 - p));
    case ListPickerTransition.slideDown:
      return ListPickerPose(translation: Offset(0, p - 1));
    case ListPickerTransition.flip:
      return ListPickerPose(
        rotationY: (p - 1) * math.pi,
        opacity: p < 0.5 ? 0 : 1,
      );
    case ListPickerTransition.zoomIn:
      return ListPickerPose(scale: 1 - listPickerZoom * (1 - p), opacity: p);
    case ListPickerTransition.zoomOut:
      return ListPickerPose(scale: 1 + listPickerZoom * (1 - p), opacity: p);
    case ListPickerTransition.cardZoom:
      return const ListPickerPose();
  }
}

/// The card the Lists zoom grows from. All Shopping uses its own card id.
String listPickerCardId({String? combinedTypeId, String? listId}) {
  if (combinedTypeId != null && combinedTypeId.isNotEmpty) return 'combined:$combinedTypeId';
  return listId ?? '';
}

/// One rounded plate on screen. `progress` 0 is the card and 1 is the header.
class ListPickerBox {
  final double left;
  final double top;
  final double width;
  final double height;
  final double radius;

  const ListPickerBox({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.radius,
  });

  ListPickerBox lerp(ListPickerBox other, double progress) {
    final t = progress.clamp(0.0, 1.0);
    return ListPickerBox(
      left: left + (other.left - left) * t,
      top: top + (other.top - top) * t,
      width: width + (other.width - width) * t,
      height: height + (other.height - height) * t,
      radius: radius + (other.radius - radius) * t,
    );
  }
}

/// Page progress while the Lists page is open at `t`. 0 is the card, 1 is the full page.
double listPickerCardProgress(double t) => 1 - t.clamp(0.0, 1.0);

/// The list page box while it grows from the card to the full page.
ListPickerBox listPickerCardPageBox({
  required ListPickerBox card,
  required double pageWidth,
  required double pageHeight,
  required double t,
}) {
  const radius = 0.0;
  final full = ListPickerBox(
    left: 0,
    top: 0,
    width: pageWidth,
    height: pageHeight,
    radius: radius,
  );
  return card.lerp(full, listPickerCardProgress(t));
}
