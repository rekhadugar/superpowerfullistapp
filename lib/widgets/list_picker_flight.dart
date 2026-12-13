import 'package:flutter/material.dart';

import '../engine/list_picker_transition.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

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
    return cardZoom && t > 0 && t < 1 && cardBox != null && headerBox != null;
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

/// The plate that grows from the list card into the open-list header.
class ListPickerFlightPlate extends StatelessWidget {
  final ListPickerFlight flight;

  const ListPickerFlightPlate({super.key, required this.flight});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flight.motion ?? kAlwaysCompleteAnimation,
      builder: (context, _) {
        if (!flight.flying) return const SizedBox.shrink();
        final card = flight.cardBox!;
        final header = flight.headerBox!;
        final box = card.lerp(header, listPickerCardProgress(flight.motion!.value));
        final theme = Theme.of(context);
        return Positioned(
          left: box.left,
          top: box.top,
          width: box.width,
          height: box.height,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(box.radius),
                boxShadow: AppSurfaces.plate(theme.brightness),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppConstants.horizontalPadding),
                  child: Text(
                    flight.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
            ),
          ),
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
    return AnimatedBuilder(
      animation: flight.motion ?? kAlwaysCompleteAnimation,
      builder: (context, child) {
        return Opacity(opacity: flight.flying ? 0 : 1, child: child);
      },
      child: child,
    );
  }
}
