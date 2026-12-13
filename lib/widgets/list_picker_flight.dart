import 'package:flutter/material.dart';

import '../engine/list_picker_transition.dart';

/// Keys and measured plates for the From card Lists zoom.
class ListPickerFlight extends ChangeNotifier {
  final GlobalKey headerKey = GlobalKey();
  final Map<String, GlobalKey> _cardKeys = {};

  Animation<double>? motion;
  bool cardZoom = false;
  String sourceId = '';
  String title = '';
  ListPickerBox? cardBox;
  ListPickerBox? headerBox;

  GlobalKey cardKey(String id) => _cardKeys.putIfAbsent(id, GlobalKey.new);

  bool get flying {
    final t = motion?.value ?? 0;
    return cardZoom && t > 0 && t < 1 && cardBox != null;
  }

  bool hidesCard(String id) => flying && id == sourceId;

  void touch() => notifyListeners();
}

class ListPickerFlightScope extends InheritedNotifier<ListPickerFlight> {
  const ListPickerFlightScope({
    super.key,
    required ListPickerFlight flight,
    required super.child,
  }) : super(notifier: flight);

  static ListPickerFlight? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ListPickerFlightScope>()?.notifier;
  }
}

/// Grows the open list from the selection card to the full page, and shrinks it back.
class ListPickerCardExpand extends StatelessWidget {
  final ListPickerFlight flight;
  final Widget child;

  const ListPickerCardExpand({
    super.key,
    required this.flight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flight,
      child: child,
      builder: (context, child) {
        final t = flight.motion?.value ?? 0;
        if (!flight.cardZoom || t <= 0) return child!;
        if (flight.cardBox == null) {
          return IgnorePointer(child: Opacity(opacity: 0, child: child));
        }
        if (t >= 1) {
          return IgnorePointer(child: Opacity(opacity: 0, child: child));
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final pageWidth = constraints.maxWidth;
            final pageHeight = constraints.maxHeight;
            final box = listPickerCardPageBox(
              card: flight.cardBox!,
              pageWidth: pageWidth,
              pageHeight: pageHeight,
              t: t,
            );
            final scaleX = pageWidth == 0 ? 1.0 : box.width / pageWidth;
            final scaleY = pageHeight == 0 ? 1.0 : box.height / pageHeight;
            return Stack(
              children: [
                Positioned(
                  left: box.left,
                  top: box.top,
                  width: box.width,
                  height: box.height,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(box.radius),
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: pageWidth,
                      maxWidth: pageWidth,
                      minHeight: pageHeight,
                      maxHeight: pageHeight,
                      child: Transform(
                        alignment: Alignment.topLeft,
                        transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                        child: SizedBox(
                          width: pageWidth,
                          height: pageHeight,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Hides the source card while the flying plate is between the card and the header.
class ListPickerCardHide extends StatelessWidget {
  final String id;
  final Widget child;

  const ListPickerCardHide({super.key, required this.id, required this.child});

  @override
  Widget build(BuildContext context) {
    final flight = ListPickerFlightScope.maybeOf(context);
    if (flight == null) return child;
    return AnimatedBuilder(
      animation: flight.motion ?? kAlwaysCompleteAnimation,
      builder: (context, child) {
        return Opacity(opacity: flight.hidesCard(id) ? 0 : 1, child: child);
      },
      child: child,
    );
  }
}

/// Hides the open-list plate while the flying plate is between the card and the header.
class ListPickerHeaderHide extends StatelessWidget {
  final Widget child;

  const ListPickerHeaderHide({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final flight = ListPickerFlightScope.maybeOf(context);
    if (flight == null) return child;
    return child;
  }
}
